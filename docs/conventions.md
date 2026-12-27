# Conventions

## Structure

- **One state per environment and system.** Small states plan faster and limit
  the damage of a mistake.
- **Directories, not workspaces, for environments.** You can see which one you
  are in, and dev and prod can differ where they should.
- **Modules don't configure providers.** Only root directories do, so a module
  works in any region or account.
- **A module earns its place** by combining several resources or enforcing a
  rule. Don't wrap a single resource just to rename its arguments.

## Code

- `this` for the only resource of its type in a module, a role name otherwise.
- `for_each` with meaningful keys; `count` only for zero or one.
- Every variable has a type and a description, and a `validation` when a wrong
  value would fail late or be dangerous.
- `name_prefix` with `create_before_destroy` where AWS forbids changing
  something that is in use.
- Comments say why, not what.

## Versions

- Modules accept a range (`>= 6.0, < 7.0`); root directories narrow it (`~> 6.0`).
- `.terraform.lock.hcl` pins the exact version. Commit it. Upgrade on purpose
  with `terraform init -upgrade`.

## Security defaults

- No SSH: shell access goes through Session Manager, controlled by IAM.
- No long-lived keys: roles for workloads, OIDC for CI.
- IMDSv2 and encrypted disks everywhere. Beanstalk can't request encrypted disks
  itself: turn on "EBS encryption by default" for the region to cover it.
- Databases sit in subnets without an internet route and accept connections only
  from named security groups.
- Passwords never pass through Terraform. RDS creates and rotates its own in
  Secrets Manager, and applications read it at run time.
- `sensitive = true` only hides a value on screen. It is still in the state.
- IAM policies name exact actions and resources.

Exceptions are listed with their reason in [.trivyignore](../.trivyignore).

## Cost

- The usual surprises are NAT gateways, load balancers, public IPv4 addresses and
  forgotten databases.
- `default_tags` label nearly everything by project and environment. Activate
  the tags as cost allocation tags in the Billing console to split the bill. EC2
  servers started by an Auto Scaling group are an exception: they get only the
  tags set on the group.
- Set a budget alert in `bootstrap/terraform.tfvars`.
