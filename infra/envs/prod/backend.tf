terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Local backend so `terraform init` works out of the box for review/plan.
  # For a real team environment, replace this with a remote backend, e.g.:
  #
  # backend "s3" {
  #   bucket         = "my-company-tfstate"
  #   key            = "hotel-bookings/prod/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
  backend "local" {
    path = "prod.tfstate"
  }
}

provider "aws" {
  region = var.aws_region

  # These three flags let `terraform plan` run without real AWS credentials,
  # which is useful for reviewers validating this repo offline.
  # Remove them before an actual `terraform apply` against a real account.
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_region_validation      = true
}
