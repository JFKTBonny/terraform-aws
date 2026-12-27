# terraform-aws-modules/ec2-instance: one server without SSH, reached through
# Session Manager. ~12 USD/month: instance, disk and public IPv4 address.
#
#   aws ssm start-session --target "$(terraform output -raw instance_id)"

module "ec2" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 6.0"

  name          = var.name
  instance_type = "t4g.micro"

  # Latest Amazon Linux 2023. The architecture must match the instance type: t4g is arm64.
  ami_ssm_parameter = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"

  # A newer AMI would otherwise replace the server on the next apply.
  ignore_ami_changes = true

  # A public address is the cheap way out to the internet. In production, use a
  # private subnet with a NAT gateway.
  subnet_id                   = module.vpc.public_subnets[0]
  associate_public_ip_address = true

  # The module creates the security group. No ingress rules: nothing can connect.
  # The default egress rules allow everything.
  create_security_group = true
  security_group_vpc_id = module.vpc.vpc_id

  # The module creates the role as well. This policy enables Session Manager.
  create_iam_instance_profile = true
  iam_role_policies = {
    ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }

  root_block_device = {
    type      = "gp3"
    size      = 10
    encrypted = true
  }

  # Extra data disk. It still needs formatting and mounting inside the server.
  ebs_volumes = {
    "/dev/sdf" = {
      type      = "gp3"
      size      = 5
      encrypted = true
    }
  }

  user_data = <<-EOT
    #!/bin/bash
    dnf install -y nginx
    systemctl enable --now nginx
  EOT

  # user_data only runs on first boot, so a change needs a new server.
  user_data_replace_on_change = true
}

output "instance_id" {
  value = module.ec2.id
}

output "private_ip" {
  value = module.ec2.private_ip
}

##### Network: see ../vpc for the options

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"] # skip Local Zones
  }
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = var.name
  cidr = "10.0.0.0/16"
  azs  = slice(data.aws_availability_zones.available.names, 0, 2)

  public_subnets = ["10.0.0.0/24", "10.0.1.0/24"]
}
