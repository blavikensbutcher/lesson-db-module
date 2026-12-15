variable "region" {
  description = "AWS region of the existing VPC."
  type        = string
  default     = "us-east-1"
}

variable "allowed_account_ids" {
  description = "AWS accounts that the root provider may use."
  type        = list(string)
  default     = ["703697786238"]
}

variable "identifier" {
  description = "Unique DB name prefix. Use 3–40 lowercase letters, digits or hyphens."
  type        = string

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9-]{1,38}[a-z0-9]$", var.identifier)) &&
      !strcontains(var.identifier, "--")
    )
    error_message = "Use 3–40 lowercase letters, digits, or single hyphens. Start with a letter and end with a letter or digit."
  }
}

variable "vpc_id" {
  description = "ID of the existing VPC."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs from the VPC in at least two availability zones."
  type        = set(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Provide at least two private subnet IDs."
  }
}

variable "allowed_ipv4_cidrs" {
  description = "Trusted IPv4 CIDRs allowed to connect to the DB port."
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for cidr in var.allowed_ipv4_cidrs : can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) > 0, false)
    ])
    error_message = "Use IPv4 CIDRs with a prefix from /1 to /32."
  }
}

variable "allowed_security_group_ids" {
  description = "Client security group IDs allowed to connect to the DB port."
  type        = set(string)
  default     = []
}

variable "use_aurora" {
  description = "Create a provisioned Aurora cluster when true. Otherwise create an RDS instance."
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database family, postgres or mysql. The module maps it to the AWS Aurora engine when enabled."
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "Use postgres or mysql."
  }
}

variable "engine_version" {
  description = "Engine version, in the selected engine's AWS format. Null selects the AWS default."
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Instance class. Null uses db.t4g.micro for RDS and db.r6g.large for Aurora."
  type        = string
  default     = null
}

variable "multi_az" {
  description = "Use an RDS Multi-AZ standby or add an Aurora reader in another AZ."
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "Require an explicit change to disable deletion protection before destroying the DB."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot when deleting a database. Enable only for disposable deployments."
  type        = bool
  default     = false
}

variable "database_name" {
  description = "Initial database name."
  type        = string
  default     = "appdb"
}

variable "master_username" {
  description = "Initial administrator username. RDS manages the password through Secrets Manager."
  type        = string
  default     = "dbadmin"
}

variable "allocated_storage" {
  description = "Size in GiB of the standalone RDS gp3 volume."
  type        = number
  default     = 20
}

variable "backup_retention_period" {
  description = "Days to retain automated backups."
  type        = number
  default     = 7

  validation {
    condition     = floor(var.backup_retention_period) == var.backup_retention_period && var.backup_retention_period >= 1 && var.backup_retention_period <= 35
    error_message = "Use a whole number from 1 to 35."
  }
}

variable "parameters" {
  description = "Database tuning. PostgreSQL work_mem is in KiB. MySQL sort_buffer_size is in bytes."
  type = object({
    max_connections  = optional(number, 100)
    log_statement    = optional(string, "none")
    work_mem         = optional(number, 4096)
    general_log      = optional(bool, false)
    sort_buffer_size = optional(number, 262144)
  })
  default = {}

  validation {
    condition     = contains(["none", "ddl", "mod", "all"], var.parameters.log_statement)
    error_message = "log_statement must be none, ddl, mod, or all."
  }
}

variable "tags" {
  description = "Tags to attach to the database and its supporting resources."
  type        = map(string)
  default     = {}
}
