locals {
  postgres       = var.engine == "postgres"
  engine         = var.use_aurora ? (local.postgres ? "aurora-postgresql" : "aurora-mysql") : var.engine
  instance_class = coalesce(var.instance_class, var.use_aurora ? "db.r6g.large" : "db.t4g.micro")
  port           = local.postgres ? 5432 : 3306
  subnet_zones   = sort(distinct([for subnet in data.aws_subnet.selected : subnet.availability_zone]))

  postgres_parameters = {
    max_connections = { value = tostring(var.parameters.max_connections), apply_method = "pending-reboot" }
    log_statement   = { value = var.parameters.log_statement, apply_method = "immediate" }
    work_mem        = { value = tostring(var.parameters.work_mem), apply_method = "immediate" }
  }
  mysql_parameters = {
    max_connections  = { value = tostring(var.parameters.max_connections), apply_method = "immediate" }
    sort_buffer_size = { value = tostring(var.parameters.sort_buffer_size), apply_method = "immediate" }
    general_log      = { value = var.parameters.general_log ? "1" : "0", apply_method = "immediate" }
  }
  instance_parameters = local.postgres ? (var.use_aurora ? tomap({}) : tomap(local.postgres_parameters)) : tomap(local.mysql_parameters)
}

data "aws_rds_engine_version" "selected" {
  engine  = local.engine
  version = var.engine_version
}

data "aws_subnet" "selected" {
  for_each = var.subnet_ids

  id = each.value
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.identifier}-db"
  subnet_ids = var.subnet_ids
  tags       = var.tags

  lifecycle {
    precondition {
      condition     = alltrue([for subnet in data.aws_subnet.selected : subnet.vpc_id == var.vpc_id])
      error_message = "All database subnets must belong to the configured VPC."
    }

    precondition {
      condition     = length(local.subnet_zones) >= 2
      error_message = "Choose database subnets in at least two availability zones."
    }
  }
}

resource "aws_security_group" "this" {
  name_prefix = "${var.identifier}-db-"
  description = "Database connections from explicitly configured clients"
  vpc_id      = var.vpc_id
  tags        = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "cidr" {
  for_each = var.allowed_ipv4_cidrs

  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = local.port
  to_port           = local.port
}

resource "aws_vpc_security_group_ingress_rule" "client" {
  for_each = var.allowed_security_group_ids

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = local.port
  to_port                      = local.port
}

resource "aws_db_parameter_group" "this" {
  count = length(local.instance_parameters) > 0 ? 1 : 0

  name_prefix = "${var.identifier}-db-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  tags        = var.tags

  dynamic "parameter" {
    for_each = local.instance_parameters
    content {
      name         = parameter.key
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}
