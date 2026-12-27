# A private, encrypted, versioned bucket. A good first real deployment.
#
#   echo hello | aws s3 cp - s3://$(terraform output -raw bucket)/hello.txt

data "aws_caller_identity" "current" {}

module "bucket" {
  source = "../../modules/s3-bucket"

  # The account ID makes the name globally unique.
  bucket_name   = "${var.name}-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # demo only: lets destroy delete the objects too
}

output "bucket" {
  value = module.bucket.id
}
