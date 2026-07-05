aws_region  = "us-east-1"
project     = "hotelbookings"
environment = "prod"

vpc_cidr             = "10.20.0.0/16"
azs                  = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.20.0.0/24", "10.20.1.0/24"]
private_subnet_cidrs = ["10.20.10.0/24", "10.20.11.0/24"]

container_image = "nginx:latest"
container_port  = 80
task_cpu        = "512"
task_memory     = "1024"
desired_count   = 2

db_engine                  = "postgres"
db_instance_class          = "db.r6g.large"
db_allocated_storage        = 100
db_backup_retention_period = 14
db_deletion_protection     = true
db_multi_az                = true
