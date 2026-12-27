# ec2-instance

One Amazon Linux 2023 server that you open a shell on through AWS Systems Manager.
No SSH keys, no open ports.

## Usage

```hcl
module "server" {
  source = "../../modules/ec2-instance"

  name                = "shop-tools"
  vpc_id              = module.vpc.vpc_id
  subnet_id           = module.vpc.public_subnet_ids[0]
  associate_public_ip = true

  user_data = <<-EOT
    #!/bin/bash
    dnf install -y postgresql17
  EOT
}
```

Runnable: [examples/03-ec2-ssm](../../examples/03-ec2-ssm)

## Connecting

Install the
[Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)
once, then:

```sh
aws ssm start-session --target INSTANCE_ID
```

The server needs outbound internet for this: a public IP in a public subnet, or a
private subnet with NAT. A public IP doesn't make it reachable, because the security
group allows nothing in.

## Giving it AWS permissions

Attach policies to its role. Never copy access keys onto a server.

```hcl
resource "aws_iam_role_policy_attachment" "read_s3" {
  role       = module.server.role_name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
}
```

## Good to know

- **Changing `user_data` replaces the server**, including its disk. Keep data
  elsewhere.
- New Amazon Linux images are ignored, so a routine apply never replaces the server.
  Upgrade on purpose with
  `terraform apply -replace=module.server.aws_instance.this`.
- The arm64 or x86_64 image is picked from the instance type.
- Opening port 22 to `0.0.0.0/0` is rejected.
- If the boot script failed, look at `/var/log/cloud-init-output.log`.
- One server is a single point of failure. For anything public, see
  [web-asg](../web-asg).

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| subnet\_id | Subnet to launch in. | `string` | n/a | yes |
| vpc\_id | VPC to create the security group in. | `string` | n/a | yes |
| associate\_public\_ip | Assign a public IP. Needed for SSM in a public subnet without NAT. | `bool` | `false` | no |
| ingress\_rules | Inbound TCP rules, keyed by a short description. Empty means nothing can connect in. | <pre>map(object({<br/>    port = number<br/>    cidr = string<br/>  }))</pre> | `{}` | no |
| instance\_type | EC2 instance type. The matching arm64 or x86\_64 AMI is selected automatically. | `string` | `"t4g.micro"` | no |
| root\_volume\_size | Root disk size in GiB. | `number` | `8` | no |
| user\_data | Boot script. Changing it replaces the instance. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| instance\_id | Instance ID. |
| private\_ip | Private IP address. |
| public\_ip | Public IP address, empty if none was assigned. |
| role\_name | IAM role name. Attach policies to it to grant the instance AWS permissions. |
| security\_group\_id | Security group of the instance. |
<!-- END_TF_DOCS -->
