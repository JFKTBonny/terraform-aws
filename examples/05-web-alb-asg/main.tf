# Load balancer -> Auto Scaling group of nginx servers in private subnets.
#
# Refresh the URL to see different servers answer. Then edit user_data.sh and
# apply again to watch a rolling replacement without downtime.

module "vpc" {
  source = "../../modules/vpc"

  name             = var.name
  nat_gateway_mode = "single"
}

module "alb" {
  source = "../../modules/alb"

  name           = var.name
  vpc_id         = module.vpc.vpc_id
  vpc_cidr_block = module.vpc.cidr_block
  subnet_ids     = module.vpc.public_subnet_ids
}

module "web" {
  source = "../../modules/web-asg"

  name                  = var.name
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.private_subnet_ids
  target_group_arn      = module.alb.target_group_arn
  alb_security_group_id = module.alb.security_group_id
  user_data             = file("${path.module}/user_data.sh")
  min_size              = 2
  max_size              = 4
}

output "url" {
  description = "Takes two or three minutes to answer after the first apply."
  value       = module.alb.url
}
