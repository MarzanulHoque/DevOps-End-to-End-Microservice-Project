terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial config: bucket/region come from backend.hcl (git-ignored), see backend.hcl.example
  #   terraform init -backend-config=backend.hcl
  backend "s3" {
    key = "cluster/terraform.tfstate"
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "github.com/MarzanulHoque/DevOps-End-to-End-Microservice-Project"
    }
  }
}
