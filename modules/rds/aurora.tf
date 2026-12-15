resource "aws_rds_cluster_parameter_group" "this" {
  count = var.use_aurora && local.postgres ? 1 : 0

  name_prefix = "${var.identifier}-cluster-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  tags        = var.tags

  dynamic "parameter" {
    for_each = local.postgres_parameters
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

resource "aws_rds_cluster" "this" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier          = var.identifier
  engine                      = local.engine
  engine_version              = data.aws_rds_engine_version.selected.version_actual
  engine_mode                 = "provisioned"
  database_name               = var.database_name
  master_username             = var.master_username
  manage_master_user_password = true
  port                        = local.port
  storage_encrypted           = true

  db_subnet_group_name            = aws_db_subnet_group.this.name
  vpc_security_group_ids          = [aws_security_group.this.id]
  db_cluster_parameter_group_name = one(aws_rds_cluster_parameter_group.this[*].name)

  backup_retention_period   = var.backup_retention_period
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.identifier}-final"
  copy_tags_to_snapshot     = true
  tags                      = var.tags
}

resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier              = "${var.identifier}-writer"
  cluster_identifier      = aws_rds_cluster.this[0].id
  instance_class          = local.instance_class
  engine                  = aws_rds_cluster.this[0].engine
  db_subnet_group_name    = aws_db_subnet_group.this.name
  db_parameter_group_name = one(aws_db_parameter_group.this[*].name)
  availability_zone       = local.subnet_zones[0]
  publicly_accessible     = false
  tags                    = var.tags
}

resource "aws_rds_cluster_instance" "reader" {
  count = var.use_aurora && var.multi_az ? 1 : 0

  identifier              = "${var.identifier}-reader"
  cluster_identifier      = aws_rds_cluster.this[0].id
  instance_class          = local.instance_class
  engine                  = aws_rds_cluster.this[0].engine
  db_subnet_group_name    = aws_db_subnet_group.this.name
  db_parameter_group_name = one(aws_db_parameter_group.this[*].name)
  availability_zone       = local.subnet_zones[1]
  publicly_accessible     = false
  tags                    = var.tags

  depends_on = [aws_rds_cluster_instance.writer]
}
