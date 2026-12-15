output "connection" {
  description = "Database connection metadata, without the password."
  value       = module.rds.connection
}

output "master_secret_arn" {
  description = "ARN of the Secrets Manager secret managed by RDS."
  value       = module.rds.master_secret_arn
}

output "security_group_id" {
  description = "ID of the database security group."
  value       = module.rds.security_group_id
}

output "subnet_group_name" {
  description = "Name of the database subnet group."
  value       = module.rds.subnet_group_name
}
