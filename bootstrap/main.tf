# Run once per AWS account, before live/. Creates:
#   - the S3 bucket that stores Terraform state for live/
#   - optionally, a monthly budget alert
#   - optionally, IAM roles for GitHub Actions
#
# Its own state stays local (chicken and egg). Keep terraform.tfstate safe, or
# move it into the new bucket as described in docs/state.md.

terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Stack     = "bootstrap"
    }
  }
}

data "aws_caller_identity" "current" {}

module "state_bucket" {
  source = "../modules/s3-bucket"

  # force_destroy stays false: AWS then refuses to delete a bucket with state in
  # it. Versioning lets you recover from a damaged state file.
  bucket_name                        = "${var.project}-tfstate-${data.aws_caller_identity.current.account_id}"
  noncurrent_version_expiration_days = 365
}

resource "aws_budgets_budget" "monthly" {
  count = var.budget == null ? 0 : 1

  name         = "${var.project}-monthly"
  budget_type  = "COST"
  time_unit    = "MONTHLY"
  limit_amount = tostring(var.budget.limit_usd)
  limit_unit   = "USD"

  notification {
    notification_type          = "ACTUAL"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 50
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.budget.email]
  }

  notification {
    notification_type          = "FORECASTED"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.budget.email]
  }
}

module "github" {
  source = "../modules/github-oidc"
  count  = var.github == null ? 0 : 1

  create_provider = var.github.create_provider

  # One role per GitHub environment, so protection rules on "prod" (required
  # reviewers, allowed branches) also guard the AWS credentials.
  roles = {
    for env in var.github.environments : "${var.project}-github-${env}" => {
      subjects    = ["${var.github.subject_prefix}:environment:${env}"]
      policy_arns = var.github.policy_arns
    }
  }
}
