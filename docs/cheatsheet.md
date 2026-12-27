# Cheatsheet

## Commands

| Command | Purpose |
| --- | --- |
| `terraform init` | Download providers and modules, set up the backend |
| `terraform init -upgrade` | Move to newer provider versions and update the lock file |
| `terraform fmt -recursive` | Format |
| `terraform validate` | Check syntax and types |
| `terraform test` | Run `tests/*.tftest.hcl` |
| `terraform plan -out=x.tfplan` | Preview and save |
| `terraform apply x.tfplan` | Apply exactly that preview |
| `terraform plan -refresh-only` | Show changes made outside Terraform |
| `terraform apply -replace=ADDRESS` | Recreate one resource |
| `terraform plan -target=ADDRESS` | Limit to one resource (emergencies only) |
| `terraform output -raw NAME` | Print one output, for scripts |
| `terraform console` | Try expressions |
| `terraform state list` | List managed resources |
| `terraform state show ADDRESS` | Show one resource |
| `terraform force-unlock ID` | Remove a stale lock |
| `terraform destroy` | Delete everything in this directory's state |

Quote addresses with keys: `'aws_subnet.public["us-east-1a"]'`.

## Reading a plan

| Symbol | Meaning |
| --- | --- |
| `+` | create |
| `~` | change in place |
| `-` | destroy |
| `-/+` | destroy, then create again (**possible downtime or data loss**) |
| `+/-` | create the new one first, then destroy the old |

Look for `# forces replacement` to see which argument causes a replacement.

## Variable precedence, lowest to highest

1. `default` in the variable block
2. `TF_VAR_name` environment variables
3. `terraform.tfvars`
4. `*.auto.tfvars`, in alphabetical order
5. `-var` and `-var-file`, in the order given

## Language patterns

Run them in [01-language-basics](../examples/01-language-basics).

```hcl
[for s in var.names : upper(s)]                    # list to list
{ for k, v in var.map : k => v.id if v.enabled }   # filter a map
aws_subnet.public[*].id                            # splat, for count resources
[for s in aws_subnet.public : s.id]                # the same, for for_each
try(var.config.port, 8080)                         # fallback
coalesce(var.name, "default")                      # first non-null, non-empty
one(aws_instance.optional[*].id)                   # 0 or 1 items: null or value
merge(local.defaults, var.overrides)               # later maps win
cidrsubnet("10.0.0.0/16", 8, 2)                    # 10.0.2.0/24
```

Optional nested block:

```hcl
dynamic "redirect" {
  for_each = var.enable_https ? [1] : []
  content {
    protocol = "HTTPS"
  }
}
```

## Common errors

**`Invalid for_each argument ... known only after apply`**
The keys depend on something not created yet. Use a map with fixed keys and put
the unknown part in the value, as `client_security_group_ids` in
`modules/rds-postgres` does.

**`No valid credential sources found`**
Not signed in. Check `aws sts get-caller-identity`, `AWS_PROFILE`, or run
`aws sso login`.

**`Error acquiring the state lock`**
Someone else is applying, or a run crashed. Make sure nobody is, then use
`terraform force-unlock ID`.

**`BucketAlreadyExists`**
Bucket names are global across all AWS customers. Choose another `name`.

**`already exists` for a resource you made by hand**
Import it, see [state](state.md#adopt-an-existing-resource).

**`DependencyViolation` on destroy**
Something outside Terraform uses the resource, often a network interface. Find it
in the console, delete it, and run destroy again.

**`Cycle: ...`**
Two resources need each other. With security groups, use separate
`aws_vpc_security_group_*_rule` resources instead of inline rules.

**Checksum errors for a provider on another operating system**
Record the checksums of every platform your team uses:
`terraform providers lock -platform=linux_amd64 -platform=darwin_arm64`

Still stuck? `TF_LOG=DEBUG terraform plan 2> debug.log`. Check the file for
secrets before sharing it.
