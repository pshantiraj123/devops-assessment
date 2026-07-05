aws_region  = "us-east-1"
project     = "hotelbookings"
environment = "dev"

vpc_cidr             = "10.10.0.0/16"
azs                  = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.10.0.0/24", "10.10.1.0/24"]
private_subnet_cidrs = ["10.10.10.0/24", "10.10.11.0/24"]

container_image = "nginx:latest"
container_port  = 80
task_cpu        = "256"
task_memory     = "512"
desired_count   = 1

db_engine                  = "postgres"
db_instance_class          = "db.t4g.micro"
db_allocated_storage        = 20
db_backup_retention_period = 1
db_deletion_protection     = false
db_multi_az                = false
