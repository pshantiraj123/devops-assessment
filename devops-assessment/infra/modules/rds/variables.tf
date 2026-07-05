variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "ecs_security_group_id" {
  type        = string
  description = "Only this security group is allowed to reach RDS"
}

variable "engine" {
  type    = string
  default = "postgres"
}

variable "engine_version" {
  type    = string
  default = "15.4"
}

variable "instance_class" {
  type = string
}

variable "allocated_storage" {
  type = number
}

variable "db_name" {
  type    = string
  default = "appdb"
}

variable "db_username" {
  type      = string
  sensitive = true
  default   = "app_admin"
}

variable "db_password" {
  type      = string
  sensitive = true
  description = "Set via TF_VAR_db_password env var or a tfvars file that is NOT committed to git"
}

variable "backup_retention_period" {
  type        = number
  description = "Days to retain automated backups. Dev: short, Prod: long."
}

variable "deletion_protection" {
  type        = bool
  description = "Dev: false. Prod: true."
}

variable "multi_az" {
  type    = bool
  default = false
}
