# web-asg

A group of identical servers behind a load balancer. Broken ones are replaced, more
are added under load, and new versions roll out without downtime.

## Usage

```hcl
module "web" {
  source = "../../modules/web-asg"

  name                  = "shop"
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.private_subnet_ids
  target_group_arn      = module.alb.target_group_arn
  alb_security_group_id = module.alb.security_group_id

  user_data = <<-EOT
    #!/bin/bash
    dnf install -y nginx
    systemctl enable --now nginx
  EOT
}
```

Runnable: [examples/05-web-alb-asg](../../examples/05-web-alb-asg)

## How it behaves

- **Health:** the load balancer's check decides. A server whose application stopped
  answering is replaced, not only one that crashed. New servers get 120 seconds
  before failed checks count.
- **Scaling:** servers are added and removed to keep average CPU near
  `cpu_target_percent`, between `min_size` and `max_size`.
- **Deployments:** changing `user_data`, the instance type or the image starts a
  rolling replacement. New servers start before old ones stop, and a failed rollout
  is rolled back.

`terraform apply` returns when the rollout starts, not when it ends. Follow it with:

```sh
aws autoscaling describe-instance-refreshes --auto-scaling-group-name NAME
```

## Good to know

- Servers come and go, so they must not store anything important. Use a database or
  S3, and keep sessions out of local memory.
- With `ami_id = null`, an apply after a new Amazon Linux release replaces all
  servers. Good for security patches, surprising if unexpected. Pin `ami_id` if you
  want to choose the moment.
- If servers are replaced over and over, the application doesn't become healthy in
  time. Connect with `aws ssm start-session` and read
  `/var/log/cloud-init-output.log`.
- Installing software at boot makes scaling slow. For larger applications, build an
  image with Packer and pass it as `ami_id`.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| alb\_security\_group\_id | Security group of the load balancer, the only allowed client. | `string` | n/a | yes |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| subnet\_ids | Private subnets to spread the servers over. | `list(string)` | n/a | yes |
| target\_group\_arn | Load balancer target group (target\_type = instance). | `string` | n/a | yes |
| vpc\_id | VPC of the servers. | `string` | n/a | yes |
| ami\_id | Pin an AMI. Null follows the latest Amazon Linux 2023, so an apply after an AWS release rolls the fleet. | `string` | `null` | no |
| cpu\_target\_percent | Add or remove servers to keep average CPU near this value. | `number` | `60` | no |
| instance\_type | EC2 instance type. The matching arm64 or x86\_64 AMI is selected automatically. | `string` | `"t4g.micro"` | no |
| max\_size | Maximum number of servers. | `number` | `4` | no |
| min\_size | Minimum number of servers. | `number` | `2` | no |
| port | Port the application listens on. | `number` | `80` | no |
| root\_volume\_size | Root disk size in GiB. | `number` | `8` | no |
| user\_data | Boot script that installs and starts the application. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| autoscaling\_group\_name | Auto Scaling group name. |
| role\_name | IAM role name. Attach policies to it to grant the servers AWS permissions. |
| security\_group\_id | Security group of the servers, e.g. to grant them database access. |
<!-- END_TF_DOCS -->
