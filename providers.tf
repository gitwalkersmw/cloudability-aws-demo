terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Optional: Configure HCP Terraform backend
  # cloud {
  #   organization = "your-org-name"
  #   workspaces {
  #     name = "aws-nodejs-demo"
  #   }
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Application = var.app_name
      ManagedBy   = "terraform"
      Project     = "aws-demo"
    }
  }
}
