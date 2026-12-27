# alb

An Application Load Balancer with one target group. It spreads requests over
healthy servers or containers and is the only part of the application exposed to the
internet.

```
clients -> :80 / :443 -> load balancer -> target_port -> servers or tasks
```

## Usage

```hcl
module "alb" {
  source = "../../modules/alb"

  name              = "shop"
  vpc_id            = module.vpc.vpc_id
  vpc_cidr_block    = module.vpc.cidr_block
  subnet_ids        = module.vpc.public_subnet_ids
  target_type       = "ip"
  target_port       = 3000
  health_check_path = "/health"
}
```

Runnable: [examples/05-web-alb-asg](../../examples/05-web-alb-asg) and
[examples/08-ecs-fargate](../../examples/08-ecs-fargate)

Use `target_type = "instance"` with [web-asg](../web-asg) and `"ip"` with
[ecs-service](../ecs-service).

## HTTPS

By default only HTTP is served, because a certificate needs a domain you own. With
one, request it in AWS Certificate Manager and add:

```hcl
enable_https    = true
certificate_arn = aws_acm_certificate_validation.this.certificate_arn
```

Port 80 then redirects to 443. Point your domain at the load balancer with a Route 53
alias record, using the `dns_name` and `zone_id` outputs.

## Good to know

- Costs about 24 USD/month with two AZs, including its public IP addresses, even
  without traffic.
- A `502` or `503` usually means no target is healthy. Check that the application
  listens on `target_port` and that `health_check_path` answers 200-399 within five
  seconds:
  `aws elbv2 describe-target-health --target-group-arn ARN`
- Targets must also allow traffic from `security_group_id`. The modules here do that
  for you.
- `deregistration_delay` is how long old targets may finish their requests. Raise it
  if yours take longer than 30 seconds.
- Turn on `deletion_protection` in production.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| subnet\_ids | Subnets in at least two AZs: public ones for an internet-facing load balancer. | `list(string)` | n/a | yes |
| vpc\_cidr\_block | VPC range, used to limit outbound traffic to targets. | `string` | n/a | yes |
| vpc\_id | VPC of the load balancer and its targets. | `string` | n/a | yes |
| allowed\_cidrs | Who may connect to the load balancer. | `set(string)` | <pre>[<br/>  "0.0.0.0/0"<br/>]</pre> | no |
| certificate\_arn | Issued ACM certificate in the same region. | `string` | `null` | no |
| deletion\_protection | Block deletion of the load balancer. Turn on in production. | `bool` | `false` | no |
| deregistration\_delay | Seconds to let in-flight requests finish before removing a target. | `number` | `30` | no |
| enable\_https | Serve HTTPS on 443 and redirect HTTP to it. Requires certificate\_arn. | `bool` | `false` | no |
| health\_check\_path | Path that answers 2xx/3xx when the application is healthy. | `string` | `"/"` | no |
| internal | Make the load balancer reachable only from inside the VPC. | `bool` | `false` | no |
| target\_port | Port the application listens on. | `number` | `80` | no |
| target\_type | instance for EC2 Auto Scaling groups, ip for Fargate. | `string` | `"instance"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| dns\_name | Public DNS name. Point a Route 53 alias record here. |
| security\_group\_id | Allow inbound traffic from this group on your targets. |
| target\_group\_arn | Target group to register instances or tasks in. |
| url | URL of the load balancer. With HTTPS, use your certificate's domain instead. |
| zone\_id | Hosted zone ID for Route 53 alias records. |
<!-- END_TF_DOCS -->
