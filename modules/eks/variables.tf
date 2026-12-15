variable "name" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "admin_cidr" {
  type = string
}

variable "cluster_role_arn" {
  type = string
}

variable "node_role_arn" {
  type = string
}

variable "ebs_role_arn" {
  type = string
}

variable "ci_role_arn" {
  type = string
}
