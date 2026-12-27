# Modules

Each module has its own README with usage, behaviour, pitfalls and a full list of inputs
and outputs. Defaults are the safe choice, and usually the cheap one.

After changing a module's variables or outputs, run `make docs` to update its tables.

| Module | Creates | Seen in |
| --- | --- | --- |
| [`vpc`](vpc) | Public, private and database subnets, optional NAT and flow logs | `04-vpc` |
| [`s3-bucket`](s3-bucket) | Private, encrypted, versioned bucket | `02-s3-bucket` |
| [`ec2-instance`](ec2-instance) | One server with Session Manager access | `03-ec2-ssm` |
| [`alb`](alb) | Load balancer, target group, optional HTTPS | `05-web-alb-asg` |
| [`web-asg`](web-asg) | Auto scaling servers behind an `alb` | `05-web-alb-asg` |
| [`ecs-service`](ecs-service) | Fargate service behind an `alb` | `08-ecs-fargate` |
| [`eks`](eks) | Kubernetes cluster, nodes, add-ons, IAM roles for pods | `11-eks` |
| [`rds-postgres`](rds-postgres) | PostgreSQL with a managed, rotated password | `06-rds-postgres` |
| [`lambda-api`](lambda-api) | Lambda function with a public HTTP API | `07-serverless-api` |
| [`beanstalk`](beanstalk) | Elastic Beanstalk app from source code, single server or load balanced | `10-beanstalk` |
| [`github-oidc`](github-oidc) | Roles for GitHub Actions, no access keys | `bootstrap/` |

## Connecting modules

Modules never look each other up. The caller passes one module's outputs to the
next, which keeps dependencies visible:

```hcl
module "database" {
  source = "../../modules/rds-postgres"

  name       = "shop"
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.database_subnet_ids

  # Access is granted to security groups, not IP addresses.
  client_security_group_ids = { app = module.app.security_group_id }
}
```

## HTTPS

```hcl
module "alb" {
  # ...
  enable_https    = true
  certificate_arn = aws_acm_certificate_validation.this.certificate_arn
}
```

## Where to run an application

| Choose | When |
| --- | --- |
| [`lambda-api`](lambda-api) | Requests are short and traffic is irregular |
| [`ecs-service`](ecs-service) | You build container images. A good default |
| [`beanstalk`](beanstalk) | You want to hand over source code and manage little else |
| [`eks`](eks) | You already use Kubernetes or need its ecosystem. The most to learn and maintain |
| [`web-asg`](web-asg) | You need full control of the servers |

## Using a module from another repository

Pin a tag, so that changes here don't surprise you there:

```hcl
source = "git::https://github.com/ORG/REPO.git//modules/vpc?ref=v1.0.0"
```
