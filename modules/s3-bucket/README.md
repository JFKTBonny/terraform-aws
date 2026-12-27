# s3-bucket

A private bucket with the settings every bucket should have. Secure S3 takes seven
separate Terraform resources, and forgetting one is easy. This module is there so
that you can't.

## Usage

```hcl
data "aws_caller_identity" "current" {}

module "uploads" {
  source = "../../modules/s3-bucket"

  bucket_name = "shop-uploads-${data.aws_caller_identity.current.account_id}"
}
```

Runnable: [examples/02-s3-bucket](../../examples/02-s3-bucket), and
[examples/09-static-site](../../examples/09-static-site) for use with CloudFront.

## What you get

| Setting | Why |
| --- | --- |
| All public access blocked | Overrides any policy that would expose the bucket |
| ACLs disabled | One way to grant access, policies, instead of two |
| Encryption at rest | SSE-S3 for free, or your KMS key |
| TLS required | Plain HTTP requests are denied |
| Versioning | Recover overwritten and deleted files |
| Cleanup rules | Old versions and failed uploads don't cost money forever |

## Adding to the bucket policy

A bucket has only one policy. A second `aws_s3_bucket_policy` would fight with this
module's, so pass your statements in instead:

```hcl
policy_documents = [data.aws_iam_policy_document.cloudfront.json]
```

To give your own roles in the same account access, you don't need a bucket policy:
attach an IAM policy to the role using the `arn` output.

## Good to know

- Names are unique across all AWS customers. Adding the account ID avoids clashes.
- `terraform destroy` fails while the bucket holds objects. That is intended. Use
  `force_destroy = true` only for data you can recreate.
- With a KMS key, readers also need `kms:Decrypt` on that key, and writers
  `kms:GenerateDataKey`.
- `versioning = false` suspends versioning. Versions that already exist stay until
  the cleanup rule removes them.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| bucket\_name | Globally unique bucket name. Including the account ID is an easy way to get one. | `string` | n/a | yes |
| force\_destroy | Let terraform destroy delete a bucket that still has objects. Keep false for real data. | `bool` | `false` | no |
| kms\_key\_arn | Customer managed KMS key. Null uses S3-managed encryption (SSE-S3), which is free. | `string` | `null` | no |
| noncurrent\_version\_expiration\_days | Delete previous object versions after this many days. | `number` | `90` | no |
| policy\_documents | Extra bucket policy documents (JSON) merged with the built-in TLS-only statement. | `list(string)` | `[]` | no |
| versioning | Keep previous versions of overwritten and deleted objects. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| arn | Bucket ARN. |
| id | Bucket name. |
| regional\_domain\_name | Regional endpoint, used as a CloudFront origin. |
<!-- END_TF_DOCS -->
