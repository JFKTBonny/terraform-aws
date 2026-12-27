# ecs-service

Runs a container image on ECS Fargate behind a load balancer. There are no servers
to patch: you choose CPU, memory and how many copies.

## Usage

```hcl
module "app" {
  source = "../../modules/ecs-service"

  name                  = "shop"
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.private_subnet_ids
  target_group_arn      = module.alb.target_group_arn
  alb_security_group_id = module.alb.security_group_id

  image          = "123456789012.dkr.ecr.us-east-1.amazonaws.com/shop:1.4.2"
  container_port = 3000
  environment    = { LOG_LEVEL = "info" }
}
```

Runnable: [examples/08-ecs-fargate](../../examples/08-ecs-fargate). The load balancer
needs `target_type = "ip"`.

## Two IAM roles

| Role | Used by | Change it with |
| --- | --- | --- |
| Execution role | ECS, to pull the image and write logs | Nothing to do |
| Task role | Your code, to call AWS | `task_policies` |

```hcl
task_policies = { uploads = data.aws_iam_policy_document.uploads.json }
```

## Deploying a new version

Change `image` and apply. ECS starts new tasks, waits until they are healthy, then
stops the old ones. If they never become healthy, ECS restores the previous version
and the apply fails, so a broken release is visible in CI.

Use a new tag for each release. With a reused tag such as `latest`, Terraform sees no
change and deploys nothing.

## Secrets

`environment` is readable in the console and in the state. For passwords, pass the ARN
of a Secrets Manager secret, allow the task role to read it, and fetch it in your
code. [stacks/webapp](../../stacks/webapp/main.tf) does this for the database.

## Good to know

- Tasks need outbound internet (NAT) to pull images.
- The default CPU is ARM64. An image built only for x86 fails with
  `exec format error`. Build for both, or set `cpu_architecture = "X86_64"`.
- Fargate accepts only certain CPU and memory pairs, for example 256/512, 512/1024 or
  1024/2048.
- The default size costs about 7 USD/month per task, plus load balancer and NAT.
- When tasks keep stopping, read the reason first:
  `aws ecs describe-services --cluster NAME --services NAME --query 'services[0].events[:5]'`
- Each service gets its own cluster. Clusters are free.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| alb\_security\_group\_id | Security group of the load balancer, the only allowed client. | `string` | n/a | yes |
| image | Container image. Pin a version or digest rather than latest. | `string` | n/a | yes |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| subnet\_ids | Private subnets with outbound internet (NAT), needed to pull images. | `list(string)` | n/a | yes |
| target\_group\_arn | Load balancer target group (target\_type = ip). | `string` | n/a | yes |
| vpc\_id | VPC of the tasks. | `string` | n/a | yes |
| container\_insights | Detailed container metrics (billed as custom metrics). | `bool` | `false` | no |
| container\_port | Port the container listens on. | `number` | `80` | no |
| cpu | CPU units (1024 = 1 vCPU). | `number` | `256` | no |
| cpu\_architecture | ARM64 is about 20% cheaper. Must match how the image was built. | `string` | `"ARM64"` | no |
| cpu\_target\_percent | Add or remove tasks to keep average CPU near this value. | `number` | `60` | no |
| environment | Plain environment variables. Visible in the console, so never put secrets here. | `map(string)` | `{}` | no |
| log\_retention\_days | How long to keep container logs. | `number` | `14` | no |
| max\_tasks | Maximum number of tasks. | `number` | `4` | no |
| memory | Memory in MiB. Fargate only accepts certain CPU and memory pairs, e.g. 256/512, 512/1024, 1024/2048. | `number` | `512` | no |
| min\_tasks | Minimum number of tasks. | `number` | `1` | no |
| task\_policies | IAM policy documents (JSON) for the application, keyed by name. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| cluster\_name | ECS cluster name. |
| log\_group\_name | CloudWatch log group. Follow it with: aws logs tail NAME --follow |
| security\_group\_id | Security group of the tasks, e.g. to grant them database access. |
| service\_name | ECS service name. |
<!-- END_TF_DOCS -->
