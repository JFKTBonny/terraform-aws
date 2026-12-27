# terraform-aws-modules/ecs: a container on Fargate behind a load balancer.
# ~80 USD/month: NAT gateway, load balancer, two small tasks.
#
#   curl "$(terraform output -raw url)"

locals {
  container = "web"
  port      = 80
}

# The root module can do cluster and services in one call. Separate submodules
# let several projects share a cluster.
module "cluster" {
  source  = "terraform-aws-modules/ecs/aws//modules/cluster"
  version = "~> 7.0"

  name = var.name

  # FARGATE_SPOT is up to 70% cheaper, but AWS can stop those tasks.
  cluster_capacity_providers = ["FARGATE", "FARGATE_SPOT"]
  default_capacity_provider_strategy = {
    FARGATE = {
      base   = 1 # the first task is always on-demand
      weight = 1
    }
    FARGATE_SPOT = {
      weight = 1
    }
  }
}

module "service" {
  source  = "terraform-aws-modules/ecs/aws//modules/service"
  version = "~> 7.0"

  name        = var.name
  cluster_arn = module.cluster.arn

  # For the whole task. Only certain combinations exist: 256 allows 512-2048.
  cpu    = 256
  memory = 512

  runtime_platform = {
    cpu_architecture        = "ARM64"
    operating_system_family = "LINUX"
  }

  # Names follow the ECS API (camelCase). The module adds logs and IAM roles.
  container_definitions = {
    (local.container) = {
      image     = "public.ecr.aws/nginx/nginx:stable"
      essential = true

      portMappings = [{
        name          = local.container
        containerPort = local.port
        protocol      = "tcp"
      }]

      environment = [{ name = "STAGE", value = "dev" }]

      # The default is true. nginx writes temporary files.
      readonlyRootFilesystem = false

      cloudwatch_log_group_retention_in_days = 14
    }
  }

  load_balancer = {
    web = {
      target_group_arn = module.alb.target_groups["web"].arn
      container_name   = local.container
      container_port   = local.port
    }
  }

  subnet_ids = module.vpc.private_subnets
  security_group_ingress_rules = {
    alb = {
      from_port                    = local.port
      to_port                      = local.port
      ip_protocol                  = "tcp"
      referenced_security_group_id = module.alb.security_group_id
      description                  = "From the load balancer only"
    }
  }
  security_group_egress_rules = {
    all = {
      ip_protocol = "-1"
      cidr_ipv4   = "0.0.0.0/0"
      description = "Image registry and AWS APIs"
    }
  }

  # Autoscaling is on by default (CPU and memory at 75%). desired_count only
  # counts at creation.
  desired_count            = 2
  autoscaling_min_capacity = 2
  autoscaling_max_capacity = 4

  # Go back to the previous version when a deployment fails.
  deployment_circuit_breaker = {
    enable   = true
    rollback = true
  }

  # Create the listener first: ECS refuses a target group without one.
  depends_on = [module.alb]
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
      port                 = local.port
      protocol             = "HTTP"
      target_type          = "ip" # Fargate tasks have no instance
      deregistration_delay = 30
      create_attachment    = false # ECS registers its tasks
    }
  }
}

output "url" {
  value = "http://${module.alb.dns_name}"
}

output "cluster_name" {
  value = module.cluster.name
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
