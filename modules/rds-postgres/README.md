# rds-postgres

A private, encrypted PostgreSQL database with automatic backups. The password is
created by AWS and never passes through Terraform.

## Usage

```hcl
module "database" {
  source = "../../modules/rds-postgres"

  name       = "shop"
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.database_subnet_ids

  client_security_group_ids = { app = module.app.security_group_id }
}
```

Runnable: [examples/06-rds-postgres](../../examples/06-rds-postgres)

## Connecting

Only security groups listed in `client_security_group_ids` can connect, and only over
TLS. The user name and password are JSON in the secret at `secret_arn`:

```sh
aws secretsmanager get-secret-value --secret-id ARN --query SecretString --output text
```

**The password changes every seven days.** Applications must read the secret when they
open a connection, not once at deployment. To try again after a login failure, read it
again.

The master user is powerful. For real applications, create a separate database user
with fewer rights.

## Protection against data loss

| Setting | Default | Effect |
| --- | --- | --- |
| `deletion_protection` | `true` | AWS refuses to delete the database |
| `skip_final_snapshot` | `false` | A snapshot is taken before deletion |
| `backup_retention_days` | `7` | Restore to any moment in this period |

To delete it on purpose, apply with `deletion_protection = false`, then destroy. If a
snapshot named `NAME-final` is left from an earlier deletion, delete or rename it first.

## Good to know

- Some changes, such as `instance_class`, wait for the weekly maintenance window
  rather than happening at once, because they restart the database.
- Storage grows by itself up to `max_allocated_storage` and can never shrink.
- `multi_az` keeps a standby for failover. It doubles the cost and isn't a read
  replica.
- The default size costs about 15 USD/month, including storage.
- Some new AWS accounts on the free plan limit backup retention. If creation fails with
  a message about it, set `backup_retention_days = 1`.
- For a major upgrade, raise `engine_version` and try it on a restored snapshot first.
  There is no way back. Minor updates are automatic.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| subnet\_ids | Isolated subnets in at least two AZs. | `list(string)` | n/a | yes |
| vpc\_id | VPC of the database. | `string` | n/a | yes |
| allocated\_storage | Initial disk size in GiB. | `number` | `20` | no |
| backup\_retention\_days | Days of point-in-time recovery. 0 disables backups. | `number` | `7` | no |
| client\_security\_group\_ids | Security groups allowed to connect, keyed by a label, e.g. { app = module.app.security\_group\_id }. | `map(string)` | `{}` | no |
| database\_name | Database created at launch. | `string` | `"app"` | no |
| deletion\_protection | Block deletion. To destroy on purpose, apply with false first. | `bool` | `true` | no |
| engine\_version | PostgreSQL major version. Minor upgrades are automatic. | `string` | `"17"` | no |
| instance\_class | Database size. | `string` | `"db.t4g.micro"` | no |
| max\_allocated\_storage | The disk grows automatically up to this size in GiB. | `number` | `100` | no |
| multi\_az | Keep a standby in another AZ with automatic failover. Doubles the cost. | `bool` | `false` | no |
| skip\_final\_snapshot | Delete without a last snapshot. Only for throwaway environments. | `bool` | `false` | no |
| username | Master user name. | `string` | `"app_admin"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| address | Host name of the database. |
| database\_name | Name of the initial database. |
| port | Port of the database. |
| secret\_arn | Secrets Manager secret holding username and password as JSON. Rotated automatically, so read it when connecting instead of caching it. |
| security\_group\_id | Security group of the database. |
<!-- END_TF_DOCS -->
