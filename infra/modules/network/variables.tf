variable "project" {
  type        = string
  description = "Project name prefix used for tagging/naming all resources"
}

variable "environment" {
  type        = string
  description = "Environment name, e.g. dev or prod"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC"
}

variable "azs" {
  type        = list(string)
  description = "Availability zones to spread subnets across (hardcoded so plan works without an AWS API lookup)"
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for public subnets, one per AZ"
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "CIDR blocks for private subnets, one per AZ"
}

variable "single_nat_gateway" {
  type        = bool
  description = "If true, one shared NAT gateway (cheap, dev). If false, one NAT per AZ (prod, resilient)."
  default     = true
}
