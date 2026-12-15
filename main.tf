provider "aws" {
  region = var.region

  allowed_account_ids = var.allowed_account_ids
}

module "rds" {
  source = "./modules/rds"

  identifier                 = var.identifier
  vpc_id                     = var.vpc_id
  subnet_ids                 = var.subnet_ids
  allowed_ipv4_cidrs         = var.allowed_ipv4_cidrs
  allowed_security_group_ids = var.allowed_security_group_ids
  use_aurora                 = var.use_aurora
  engine                     = var.engine
  engine_version             = var.engine_version
  instance_class             = var.instance_class
  multi_az                   = var.multi_az
  deletion_protection        = var.deletion_protection
  skip_final_snapshot        = var.skip_final_snapshot
  database_name              = var.database_name
  master_username            = var.master_username
  allocated_storage          = var.allocated_storage
  backup_retention_period    = var.backup_retention_period
  parameters                 = var.parameters
  tags                       = var.tags
}
