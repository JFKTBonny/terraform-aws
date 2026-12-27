# Terraform AWS reference

Working Terraform for common AWS setups: small modules to copy from, numbered
examples to learn with, and a dev/prod layout to start a real project on.

## Start here

You need Terraform 1.11 or newer. Nothing below touches AWS:

```sh
make                              # list all commands
make apply EX=01-language-basics  # the language itself, no AWS involved
make check                        # validate and test everything against a fake AWS
```

To deploy for real, sign in to AWS (`aws configure sso` or `aws configure`),
then:

```sh
make whoami                   # is this the account you expect?
make plan    EX=02-s3-bucket  # preview
make apply   EX=02-s3-bucket  # deploy, after you type "yes"
make destroy EX=02-s3-bucket  # remove it again
```

## Examples

Each one is independent. Read its `main.tf`: the comment at the top says what it
builds and what to try.

| Example | You learn | Left running, USD/month |
| --- | --- | --- |
| [01-language-basics](examples/01-language-basics) | `for_each`, `for`, types, validation, functions | 0 |
| [02-s3-bucket](examples/02-s3-bucket) | Using a module, a secure bucket | ~0 |
| [03-ec2-ssm](examples/03-ec2-ssm) | A server without SSH or open ports | ~10 |
| [04-vpc](examples/04-vpc) | Subnets, routing, NAT | 0 (each NAT: ~33) |
| [05-web-alb-asg](examples/05-web-alb-asg) | Load balancing, auto scaling, rolling updates | ~75 |
| [06-rds-postgres](examples/06-rds-postgres) | Private database, managed password | ~25 |
| [07-serverless-api](examples/07-serverless-api) | Lambda, API Gateway, DynamoDB, least privilege | ~0 |
| [08-ecs-fargate](examples/08-ecs-fargate) | Containers without servers | ~65 |
| [09-static-site](examples/09-static-site) | CloudFront in front of a private bucket | ~0 |
| [10-beanstalk](examples/10-beanstalk) | Deploying source code with Elastic Beanstalk | ~10 (load balanced: ~75) |
| [11-eks](examples/11-eks) | A Kubernetes cluster, access control, a first app | ~165 |

Costs are rough us-east-1 estimates with no traffic, before any free tier or
credits. Even the most expensive one, EKS, costs about 0.23 USD per hour, so the
habit that matters is running `make destroy` when you finish.

## Layout

```
modules/     reusable building blocks, each with typed, documented variables
examples/    one runnable lesson per directory, with local state
stacks/      webapp: modules combined into a full application
live/        dev and prod: the same stack with different sizes, remote state
bootstrap/   once per account: state bucket, budget alert, GitHub access
tests/mocks/ the fake AWS used by the tests
docs/        cheatsheet, state, conventions, Kubernetes, CI

aws-terraform-modules-usage-examples/   the community modules from the Terraform Registry
```

## Using the Terraform Registry modules

The examples above use this repository's own modules. To use the popular
community ones (`terraform-aws-modules`) instead, see
[aws-terraform-modules-usage-examples](aws-terraform-modules-usage-examples/README.md):
15 configurations covering VPC, EC2, S3, IAM, RDS, Lambda, ECS, EKS and more, with
costs.

`make plan`, `make apply` and `make check` don't cover that directory. Run Terraform
in it directly:

```sh
terraform -chdir=aws-terraform-modules-usage-examples/s3-bucket init
terraform -chdir=aws-terraform-modules-usage-examples/s3-bucket plan
```

and test it without an AWS account:

```sh
./scripts/check.sh aws-terraform-modules-usage-examples/*/
```

## Running dev and prod

```sh
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars  # then edit it
make bootstrap             # creates the state bucket, writes live/backend.hcl
make live-plan  ENV=dev    # saves a plan for you to review
make live-apply ENV=dev    # applies exactly that plan
make live-destroy ENV=dev
```

As configured, dev costs roughly 80 USD/month and prod several hundred (three NAT
gateways, Multi-AZ database). Prod serves plain HTTP until you set
`certificate_arn`.

Prod is protected from deletion. To remove it on purpose, set
`production = false` in `live/prod/main.tf`, apply, then destroy.

## Documentation

- [Cheatsheet](docs/cheatsheet.md): commands, language, fixes for common errors
- [State](docs/state.md): remote state, importing, renaming, recovering
- [Conventions](docs/conventions.md): the rules this repository follows, and why
- [Kubernetes](docs/kubernetes.md): using, upgrading and cleaning up an EKS cluster
- [CI](docs/ci.md): GitHub Actions without stored AWS keys
- [Modules](modules/README.md): which one to use, with snippets

## What the tests do and don't prove

`make check` runs every configuration in `bootstrap`, `examples` and `live` through
the real AWS provider's validation and a simulated apply. That catches wrong arguments, broken references and logic
errors. It can't catch what only AWS knows: quotas, missing permissions, names
already taken, or whether a server boots properly. For that, run `make apply`.
