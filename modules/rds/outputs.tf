output "connection" {
  description = "Database connection metadata, without the password."
  value = {
    hostname        = var.use_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].address
    reader_hostname = var.use_aurora && var.multi_az ? aws_rds_cluster.this[0].reader_endpoint : null
    port            = local.port
    database_name   = var.database_name
    engine          = local.engine
    engine_version  = data.aws_rds_engine_version.selected.version_actual
  }

  depends_on = [aws_rds_cluster_instance.writer]
}

output "master_secret_arn" {
  description = "ARN of the RDS-managed Secrets Manager secret."
  value       = var.use_aurora ? aws_rds_cluster.this[0].master_user_secret[0].secret_arn : aws_db_instance.this[0].master_user_secret[0].secret_arn
}

output "security_group_id" {
  description = "ID of the database security group."
  value       = aws_security_group.this.id
}

output "subnet_group_name" {
  description = "Name of the database subnet group."
  value       = aws_db_subnet_group.this.name
}
