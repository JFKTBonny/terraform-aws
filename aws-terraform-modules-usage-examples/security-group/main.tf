# terraform-aws-modules/security-group: firewall rules for a web -> app -> database
# setup. Free.
#
# Version 6 takes maps of rules. Older tutorials use ingress_with_cidr_blocks and
# ingress_rules = ["https-443-tcp"], which only work with version 5.

module "web_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 6.0"

  name        = "${var.name}-web"
  description = "Public web traffic"
  vpc_id      = module.vpc.vpc_id

  # The keys are yours to choose. to_port defaults to from_port, ip_protocol to tcp.
  ingress_rules = {
    http = {
      from_port   = 80
      cidr_ipv4   = "0.0.0.0/0"
      description = "HTTP from anywhere"
    }
    https = {
      from_port   = 443
      cidr_ipv4   = "0.0.0.0/0"
      description = "HTTPS from anywhere"
    }
  }

  egress_rules = {
    app = {
      from_port                    = 8080
      referenced_security_group_id = module.app_sg.id
      description                  = "To the app"
    }
  }
}

module "app_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 6.0"

  name        = "${var.name}-app"
  description = "Application servers"
  vpc_id      = module.vpc.vpc_id

  ingress_rules = {
    # Naming a group instead of an IP range keeps working as servers come and go.
    web = {
      from_port                    = 8080
      referenced_security_group_id = module.web_sg.id
      description                  = "From the web tier"
    }
    # "self": members of this group may talk to each other.
    cluster = {
      from_port                    = 7946
      to_port                      = 7950
      referenced_security_group_id = "self"
      description                  = "Between app servers"
    }
  }

  egress_rules = {
    all = {
      ip_protocol = "-1" # every protocol and port
      cidr_ipv4   = "0.0.0.0/0"
      description = "Anywhere"
    }
  }
}

module "db_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 6.0"

  name        = "${var.name}-db"
  description = "PostgreSQL"
  vpc_id      = module.vpc.vpc_id

  ingress_rules = {
    postgres = {
      from_port                    = 5432
      referenced_security_group_id = module.app_sg.id
      description                  = "From the app only"
    }
  }

  # No egress_rules: the database can't open connections itself.
}

output "security_group_ids" {
  value = {
    web = module.web_sg.id
    app = module.app_sg.id
    db  = module.db_sg.id
  }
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

  private_subnets = ["10.0.10.0/24", "10.0.11.0/24"]
}
