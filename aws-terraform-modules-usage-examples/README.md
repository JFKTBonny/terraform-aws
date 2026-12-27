# AWS Terraform modules: usage examples

How to use and configure the modules published as
[terraform-aws-modules](https://registry.terraform.io/namespaces/terraform-aws-modules)
on the Terraform Registry. They are the ones most people mean by "the official
AWS modules", but the community maintains them, not AWS or HashiCorp.

This repository's own, smaller modules are in [../modules](../modules).

## Examples

Each directory works on its own. Start with the comment at the top of `main.tf`.

| Example | Module version | Shows | Left running, USD/month |
| --- | --- | --- | --- |
| [vpc](vpc) | 6.x | Subnets, NAT layouts, flow logs, endpoints | ~33 |
| [security-group](security-group) | 6.x | Web, app and database rules | 0 |
| [ec2-instance](ec2-instance) | 6.x | Server without SSH, extra disk | ~12 |
| [s3-bucket](s3-bucket) | 5.x | Encryption, versioning, lifecycle, access logs | ~0 |
| [iam](iam) | 6.x | Policy, EC2 role, GitHub Actions without keys | 0 |
| [kms](kms) | 4.x | Key, alias, key policy | 1 |
| [rds](rds) | 7.x | Private PostgreSQL, managed password | ~15 |
| [alb](alb) | 10.x | Listener rules, optional HTTPS | ~25 |
| [autoscaling](autoscaling) | 9.x | Servers behind a load balancer, rolling updates | ~80 |
| [lambda](lambda) | 8.x | Packaging, permissions, schedule | ~0 |
| [dynamodb-table](dynamodb-table) | 5.x | Keys, index, expiry, backups | ~0 |
| [sqs-sns](sqs-sns) | 5.x, 7.x | One topic to many queues, dead letters | ~0 |
| [ecr](ecr) | 3.x | Image registry with cleanup | ~0 |
| [ecs](ecs) | 7.x | Fargate service behind a load balancer | ~80 |
| [eks](eks) | 21.x | Kubernetes with managed nodes | ~160 |

Costs are rough estimates for us-east-1.

## Running one

From this directory:

```sh
aws sts get-caller-identity       # is this the account you expect?
terraform -chdir=s3-bucket init
terraform -chdir=s3-bucket plan
terraform -chdir=s3-bucket apply
terraform -chdir=s3-bucket destroy
```

To check them without an AWS account, from the repository root:

```sh
./scripts/check.sh aws-terraform-modules-usage-examples/*/
```

That proves the arguments are valid and the plan works against a fake AWS. It does
not prove that AWS accepts everything: only `apply` does.

## Using a module in your own code

```hcl
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws" # <namespace>/<module>/<provider>
  version = "~> 6.0"                        # any 6.x, never 7.0

  name = "my-network"                       # inputs
}

module "endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints" # a submodule
  version = "~> 6.0"

  vpc_id = module.vpc.vpc_id                # an output of the first module
}
```

- **Always set `version`.** Without it, `init` takes the newest release, and major
  releases rename inputs. `.terraform.lock.hcl` pins providers, not modules.
- **Check that a tutorial uses the same major version.** Many online examples are
  for older ones. The input list on the Registry page has a version selector.
- **Before a major upgrade**, read the `UPGRADE` guide in the module's GitHub
  repository, then look for unexpected replacements in the plan.
- **After adding a module or changing its version**, run `terraform init -upgrade`.
