# terraform-aws-modules/iam: a policy, a role for EC2, and a role GitHub Actions
# can use without stored keys. Free.
#
# This module has no root: always pick a submodule with //modules/<name>.
# Version 6 renamed them: iam-assumable-role is now iam-role, and
# iam-github-oidc-role is iam-role with enable_github_oidc.

data "aws_caller_identity" "current" {}

locals {
  bucket_arn = "arn:aws:s3:::${var.name}-${data.aws_caller_identity.current.account_id}"
}

module "read_bucket_policy" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-policy"
  version = "~> 6.0"

  name        = "${var.name}-read-bucket"
  description = "Read one bucket"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = "s3:ListBucket", Resource = local.bucket_arn },
      { Effect = "Allow", Action = "s3:GetObject", Resource = "${local.bucket_arn}/*" },
    ]
  })
}

# A role that EC2 servers can use.
module "ec2_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role"
  version = "~> 6.0"

  name = "${var.name}-ec2"

  # Who may use the role.
  trust_policy_permissions = {
    ec2 = {
      actions = ["sts:AssumeRole"]
      principals = [{
        type        = "Service"
        identifiers = ["ec2.amazonaws.com"]
      }]
    }
  }

  # What the role may do.
  policies = {
    ssm         = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    read_bucket = module.read_bucket_policy.arn
  }

  create_instance_profile = true
}

# Trust GitHub's identity provider. One per AWS account: if yours already has it,
# set create_github_oidc_provider = false.
module "github_oidc_provider" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-oidc-provider"
  version = "~> 6.0"

  create = var.create_github_oidc_provider
  url    = "https://token.actions.githubusercontent.com"
}

module "github_actions_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role"
  version = "~> 6.0"

  name               = "${var.name}-github"
  enable_github_oidc = true

  # Only this branch of this repository. Never use a bare "*" here.
  oidc_subjects = ["repo:${var.github_repository}:ref:refs/heads/main"]

  # Permissions written in place instead of in a separate policy.
  create_inline_policy = true
  inline_policy_permissions = {
    upload = {
      actions   = ["s3:PutObject"]
      resources = ["${local.bucket_arn}/*"]
    }
  }
}

output "instance_profile" {
  value = module.ec2_role.instance_profile_name
}

output "github_actions_role_arn" {
  description = "Use as role-to-assume in aws-actions/configure-aws-credentials."
  value       = module.github_actions_role.arn
}
