variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "container_image" {
  type        = string
  description = "Image to run, e.g. nginx:latest or a placeholder backend"
  default     = "nginx:latest"
}

variable "container_port" {
  type    = number
  default = 80
}

variable "task_cpu" {
  type        = string
  description = "Fargate task CPU units, e.g. 256"
}

variable "task_memory" {
  type        = string
  description = "Fargate task memory in MB, e.g. 512"
}

variable "desired_count" {
  type        = number
  description = "Number of running tasks"
}
