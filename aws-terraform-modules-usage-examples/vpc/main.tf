# terraform-aws-modules/vpc: public, private and database subnets in several AZs.
# Costs ~33 USD/month per NAT gateway. For a free network:
#
#   terraform plan -var enable_nat_gateway=false

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"] # skip Local Zones
  }
}

locals {
  cidr = "10.0.0.0/16"
  azs  = slice(data.aws_availability_zones.available.names, 0, 3)
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = var.name
  cidr = local.cidr
  azs  = local.azs

  # One subnet of each kind per AZ. Private ones are larger: most things run there.
  private_subnets  = [for i, az in local.azs : cidrsubnet(local.cidr, 4, i)]      # 10.0.0.0/20, 10.0.16.0/20, ...
  public_subnets   = [for i, az in local.azs : cidrsubnet(local.cidr, 8, i + 48)] # 10.0.48.0/24, ...
  database_subnets = [for i, az in local.azs : cidrsubnet(local.cidr, 8, i + 56)] # 10.0.56.0/24, ...

  # Their own route table, so databases get no route to the internet.
  create_database_subnet_group       = true
  create_database_subnet_route_table = true

  # NAT layouts:
  #   single_nat_gateway = true       one for everything: cheapest, an AZ outage cuts off all
  #   one_nat_gateway_per_az = true   one per AZ: for production
  #   neither                         one per private subnet
  enable_nat_gateway     = var.enable_nat_gateway
  single_nat_gateway     = !var.high_availability
  one_nat_gateway_per_az = var.high_availability

  # Log rejected connections to CloudWatch.
  enable_flow_log                                 = true
  create_flow_log_cloudwatch_log_group            = true
  create_flow_log_cloudwatch_iam_role             = true
  flow_log_traffic_type                           = "REJECT"
  flow_log_cloudwatch_log_group_retention_in_days = 14

  # Kubernetes finds subnets for its load balancers through these tags.
  public_subnet_tags  = { "kubernetes.io/role/elb" = 1 }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = 1 }
}

# Submodule: private routes to AWS services. Gateway endpoints (S3, DynamoDB) are
# free and keep that traffic off the NAT gateway. Interface endpoints are billed
# per hour.
module "vpc_endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "~> 6.0"

  vpc_id = module.vpc.vpc_id

  endpoints = {
    s3 = {
      service         = "s3"
      service_type    = "Gateway"
      route_table_ids = module.vpc.private_route_table_ids
      tags            = { Name = "${var.name}-s3" }
    }
    dynamodb = {
      service         = "dynamodb"
      service_type    = "Gateway"
      route_table_ids = module.vpc.private_route_table_ids
      tags            = { Name = "${var.name}-dynamodb" }
    }
  }
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "subnets" {
  value = {
    public   = module.vpc.public_subnets
    private  = module.vpc.private_subnets
    database = module.vpc.database_subnets
  }
}

output "database_subnet_group" {
  description = "Pass this to the rds module as db_subnet_group_name."
  value       = module.vpc.database_subnet_group_name
}
