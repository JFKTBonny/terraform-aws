# State

State maps your code to real resource IDs. Lose it and Terraform forgets what it
manages; leak it and you may leak secrets, because values are stored in plain
text. So never commit it, and limit who can read the bucket.

## How it is set up here

- `examples/` keep state locally. Fine for experiments.
- `live/` keeps state in S3, with one file per environment. A mistake in dev
  can't touch prod.
- `use_lockfile = true` prevents simultaneous applies using a lock file in the
  same bucket. Older guides use a DynamoDB table, which is no longer needed.
- The bucket is versioned, so earlier states can be recovered.

`backend` blocks can't use variables. The bucket therefore comes from
`live/backend.hcl`, which `make bootstrap` writes. It holds no secrets: commit it.

## Move the bootstrap state into the bucket

Bootstrap creates the bucket, so it starts with local state. Optionally, move it
afterwards by creating `bootstrap/backend.tf`:

```hcl
terraform {
  backend "s3" {
    key          = "bootstrap.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
```

```sh
terraform -chdir=bootstrap init -migrate-state -backend-config=../live/backend.hcl
```

From then on, `make bootstrap` won't pass the backend settings if `.terraform` is
missing. Run `terraform init -backend-config=../live/backend.hcl` first.

## Adopt an existing resource

Write an `import` block. Unlike the `terraform import` command, it shows up in
the plan before anything happens:

```hcl
import {
  to = aws_s3_bucket.legacy
  id = "my-old-bucket"
}
```

Terraform can draft the resource for you:

```sh
terraform plan -generate-config-out=generated.tf
```

Clean up the draft until the plan shows no changes, apply, then delete the
`import` block.

## Rename or move without recreating

Changing a resource's name in code normally means destroy and create. Tell
Terraform it is the same object:

```hcl
moved {
  from = aws_s3_bucket.data
  to   = module.data_bucket.aws_s3_bucket.this
}
```

## Stop managing without deleting

```hcl
removed {
  from = aws_s3_bucket.legacy

  lifecycle {
    destroy = false
  }
}
```

## Recover a damaged state

1. Make sure nobody is running Terraform.
2. Save what you have: `terraform state pull > backup.tfstate`
3. List versions (bucket name in `live/backend.hcl`):
   `aws s3api list-object-versions --bucket BUCKET --prefix dev/webapp.tfstate`
4. Download a good one:
   `aws s3api get-object --bucket BUCKET --key dev/webapp.tfstate --version-id ID good.tfstate`
5. Increase `serial` in `good.tfstate` above the current one, then
   `terraform state push good.tfstate`
6. Run `terraform plan` and read it closely before applying anything.

Delete the local copies afterwards.
