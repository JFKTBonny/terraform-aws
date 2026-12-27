terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Bucket and region come from ../backend.hcl, because backend blocks can't use
  # variables. Only the key differs between environments.
  backend "s3" {
    key          = "prod/webapp.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "tfref"
      Environment = "prod"
      ManagedBy   = "terraform"
    }
  }
}
