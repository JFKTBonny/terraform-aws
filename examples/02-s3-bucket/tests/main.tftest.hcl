# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "deploys" {
  assert {
    condition     = module.bucket.arn != null
    error_message = "bucket was not created"
  }
}

run "bucket_is_private_and_encrypted" {
  module {
    source = "../../modules/s3-bucket"
  }

  variables {
    bucket_name = "my-test-bucket"
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.this.block_public_acls,
      aws_s3_bucket_public_access_block.this.block_public_policy,
      aws_s3_bucket_public_access_block.this.ignore_public_acls,
      aws_s3_bucket_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "public access must be fully blocked"
  }

  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    error_message = "bucket must be encrypted"
  }
}

run "rejects_invalid_name" {
  command = plan

  module {
    source = "../../modules/s3-bucket"
  }

  variables {
    bucket_name = "My.Bucket"
  }

  expect_failures = [var.bucket_name]
}
