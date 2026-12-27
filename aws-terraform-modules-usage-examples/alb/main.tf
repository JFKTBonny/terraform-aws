# terraform-aws-modules/alb: a load balancer with listener rules, HTTPS when you
# have a certificate. ~25 USD/month. Without servers behind it, the default route
# answers 503; try /health. See ../autoscaling and ../ecs for real targets.

locals {
  https = var.certificate_arn != null

  # The routes, attached to whichever listener serves the site.
  routes = {
    rules = {
      health = {
        priority   = 10
        conditions = [{ path_pattern = { values = ["/health"] } }]
        actions = [{
          fixed_response = {
            content_type = "text/plain"
            message_body = "ok"
            status_code  = "200"
          }
        }]
      }
      api = {
        priority   = 20
        conditions = [{ path_pattern = { values = ["/api/*"] } }]
        actions    = [{ forward = { target_group_key = "api" } }]
      }
    }
  }
}

module "alb" {
  source  = "terraform-aws-modules/alb/aws"
  version = "~> 10.0"

  name    = var.name
  vpc_id  = module.vpc.vpc_id
  subnets = module.vpc.public_subnets # at least two AZs

  enable_deletion_protection = false # the default is true
  drop_invalid_header_fields = true

  # The module creates the security group.
  security_group_ingress_rules = {
    http = {
      from_port   = 80
      to_port     = 80
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
    https = {
      from_port   = 443
      to_port     = 443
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

  # With a certificate: HTTP redirects to HTTPS. Without: plain HTTP.
  listeners = merge(
    {
      for k, v in { http = local.routes } : k => merge(v, {
        port     = 80
        protocol = "HTTP"
        forward  = { target_group_key = "web" }
      }) if !local.https
    },
    {
      for k, v in { http-redirect = {} } : k => {
        port                      = 80
        protocol                  = "HTTP"
        redirect                  = { port = "443", protocol = "HTTPS", status_code = "HTTP_301" }
      } if local.https
    },
    {
      for k, v in { https = local.routes } : k => merge(v, {
        port            = 443
        protocol        = "HTTPS"
        certificate_arn = var.certificate_arn
        forward         = { target_group_key = "web" }
      }) if local.https
    },
  )

  target_groups = {
    web = {
      name_prefix = "web-" # 6 characters at most
      port        = 80
      protocol    = "HTTP"
      target_type = "instance"

      # Without this the module expects a target_id. Auto Scaling and ECS
      # register their own targets.
      create_attachment = false

      health_check = {
        path    = "/"
        matcher = "200-399"
      }
    }
    api = {
      name_prefix       = "api-"
      port              = 8080
      protocol          = "HTTP"
      target_type       = "ip"
      create_attachment = false

      health_check = {
        path = "/api/health"
      }
    }
  }
}

output "url" {
  value = "${local.https ? "https" : "http"}://${module.alb.dns_name}"
}

output "target_group_arns" {
  value = { for k, tg in module.alb.target_groups : k => tg.arn }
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
