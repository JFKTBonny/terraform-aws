# terraform-aws-modules/s3-bucket: a private, versioned bucket with cleanup rules,
# and a second bucket that receives its access logs. ~0 USD while empty.

data "aws_caller_identity" "current" {}

module "bucket" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "~> 5.0"

  # Bucket names are global: a prefix gets a unique suffix. Use bucket = "..." for
  # an exact name.
  bucket_prefix = "${var.name}-"

  # Deletes the bucket even with files in it. Demo only.
  force_destroy = true

  # Public access is blocked by default, and ACLs are off.

  versioning = {
    enabled = true
  }

  # Without this S3 still encrypts, with its own key (AES256).
  server_side_encryption_configuration = {
    rule = {
      bucket_key_enabled = true # far fewer billed KMS calls
      apply_server_side_encryption_by_default = {
        sse_algorithm = "aws:kms" # add kms_master_key_id to use your own key
      }
    }
  }

  # Refuse unencrypted connections.
  attach_deny_insecure_transport_policy = true
  attach_require_latest_tls_policy      = true

  lifecycle_rule = [
    {
      id      = "tidy-up"
      enabled = true

      abort_incomplete_multipart_upload_days = 7
      noncurrent_version_expiration          = { days = 30 }
    },
    {
      id      = "archive-reports"
      enabled = true
      filter  = { prefix = "reports/" }

      transition = [
        { days = 30, storage_class = "STANDARD_IA" },
        { days = 90, storage_class = "GLACIER" },
      ]
      expiration = { days = 365 }
    },
  ]

  logging = {
    target_bucket = module.log_bucket.s3_bucket_id
    target_prefix = "access/"
  }
}

# S3 can't deliver access logs to a bucket that encrypts with KMS by default, so this
# one keeps S3's own encryption (AES256).
#trivy:ignore:AWS-0132
module "log_bucket" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "~> 5.0"

  bucket_prefix = "${var.name}-logs-"
  force_destroy = true

  # Let S3 write access logs here, for buckets in this account only.
  attach_access_log_delivery_policy          = true
  access_log_delivery_policy_source_accounts = [data.aws_caller_identity.current.account_id]
  attach_deny_insecure_transport_policy      = true

  lifecycle_rule = [{
    id         = "expire"
    enabled    = true
    expiration = { days = 90 }
  }]
}

# Submodule: upload a file.
module "readme_object" {
  source  = "terraform-aws-modules/s3-bucket/aws//modules/object"
  version = "~> 5.0"

  bucket       = module.bucket.s3_bucket_id
  key          = "hello.txt"
  content      = "Uploaded by Terraform\n"
  content_type = "text/plain"
}

output "bucket" {
  value = module.bucket.s3_bucket_id
}

output "bucket_arn" {
  value = module.bucket.s3_bucket_arn
}
