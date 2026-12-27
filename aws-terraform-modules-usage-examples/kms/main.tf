# terraform-aws-modules/kms: an encryption key with a readable name, usable by
# CloudWatch Logs. 1 USD/month.

data "aws_caller_identity" "current" {}

module "kms" {
  source  = "terraform-aws-modules/kms/aws"
  version = "~> 4.0"

  description = "Encrypts ${var.name} data"
  aliases     = [var.name] # becomes alias/<name>

  # Replaces the key material yearly. Old data stays readable.
  enable_key_rotation = true

  # Destroying a key makes its data unreadable forever, so AWS waits (7-30 days).
  deletion_window_in_days = 7

  # The default policy lets IAM policies in this account grant access. To name
  # people and roles in the key itself, add their ARNs:
  #
  #   key_administrators = ["arn:aws:iam::123456789012:role/admin"]
  #   key_users          = ["arn:aws:iam::123456789012:role/app"]
  enable_default_policy = true

  # AWS services that aren't covered by IAM policies need their own statement.
  key_statements = [{
    sid       = "CloudWatchLogs"
    actions   = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    resources = ["*"] # in a key policy, "*" means this key

    principals = [{
      type        = "Service"
      identifiers = ["logs.${var.region}.amazonaws.com"]
    }]

    condition = [{
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:/${var.name}/*"]
    }]
  }]
}

# Something that uses the key.
resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.name}/app"
  retention_in_days = 14
  kms_key_id        = module.kms.key_arn
}

output "key_arn" {
  value = module.kms.key_arn
}
