# terraform-aws-modules/autoscaling: 2 to 4 web servers behind a load balancer,
# replaced gradually when the configuration changes. ~80 USD/month.
#
#   curl "$(terraform output -raw url)"

module "asg" {
  source  = "terraform-aws-modules/autoscaling/aws"
  version = "~> 9.0"

  name          = var.name
  instance_name = var.name

  min_size         = 2
  max_size         = 4
  desired_capacity = 2

  # The scaling policy changes the size; don't reset it on every apply.
  ignore_desired_capacity_changes = true

  vpc_zone_identifier = module.vpc.private_subnets
  security_groups     = [module.app_sg.id]

  # Replace servers the load balancer finds unhealthy, not only crashed ones.
  health_check_type         = "ELB"
  health_check_grace_period = 120

  # Register the servers with the load balancer.
  traffic_source_attachments = {
    alb = {
      traffic_source_identifier = module.alb.target_groups["web"].arn
    }
  }

  # Launch template. AWS looks up the newest image each time a server starts.
  image_id               = "resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
  instance_type          = "t4g.micro"
  update_default_version = true
  enable_monitoring      = false # detailed monitoring costs extra

  # This module wants user_data base64 encoded.
  user_data = base64encode(<<-EOT
    #!/bin/bash
    dnf install -y nginx
    echo "Hello from $(hostname)" > /usr/share/nginx/html/index.html
    systemctl enable --now nginx
  EOT
  )

  block_device_mappings = [{
    device_name = "/dev/xvda"
    ebs = {
      volume_type           = "gp3"
      volume_size           = 10
      encrypted             = true
      delete_on_termination = true
    }
  }]

  # Shell access through Session Manager.
  create_iam_instance_profile = true
  iam_role_name               = var.name # required here, no default
  iam_role_policies = {
    ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }

  # Rolling update whenever the launch template changes.
  instance_refresh = {
    strategy = "Rolling"
    preferences = {
      min_healthy_percentage = 100
      max_healthy_percentage = 150
      auto_rollback          = false # not possible with a resolve:ssm image
    }
  }

  # Keep average CPU around 60%.
  scaling_policies = {
    cpu = {
      policy_type = "TargetTrackingScaling"
      target_tracking_configuration = {
        predefined_metric_specification = {
          predefined_metric_type = "ASGAverageCPUUtilization"
        }
        target_value = 60
      }
    }
  }
}

module "alb" {
  source  = "terraform-aws-modules/alb/aws"
  version = "~> 10.0"

  name                       = var.name
  vpc_id                     = module.vpc.vpc_id
  subnets                    = module.vpc.public_subnets
  enable_deletion_protection = false
  drop_invalid_header_fields = true

  security_group_ingress_rules = {
    http = {
      from_port   = 80
      to_port     = 80
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
  security_group_egress_rules = {
    vpc = {
      ip_protocol = "-1"
      cidr_ipv4   = module.vpc.vpc_cidr_block
    }
  }

  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"
      forward  = { target_group_key = "web" }
    }
  }

  target_groups = {
    web = {
      name_prefix          = "web-"
      port                 = 80
      protocol             = "HTTP"
      target_type          = "instance"
      deregistration_delay = 30
      create_attachment    = false # the Auto Scaling group registers its servers
    }
  }
}

module "app_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 6.0"

  name        = "${var.name}-app"
  description = "Web servers"
  vpc_id      = module.vpc.vpc_id

  ingress_rules = {
    alb = {
      from_port                    = 80
      referenced_security_group_id = module.alb.security_group_id
      description                  = "From the load balancer only"
    }
  }
  egress_rules = {
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
      description = "Package repositories and AWS APIs"
    }
  }
}

output "url" {
  value = "http://${module.alb.dns_name}"
}

output "autoscaling_group_name" {
  value = module.asg.autoscaling_group_name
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

  public_subnets  = ["10.0.0.0/24", "10.0.1.0/24"]
  private_subnets = ["10.0.10.0/24", "10.0.11.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true # ~33 USD/month
}
