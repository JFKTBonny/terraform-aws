# Containers without servers: load balancer -> ECS Fargate service.
#
# Deploy another version with: terraform apply -var image=...

module "vpc" {
  source = "../../modules/vpc"

  name             = var.name
  nat_gateway_mode = "single" # tasks need it to pull the image
}

module "alb" {
  source = "../../modules/alb"

  name           = var.name
  vpc_id         = module.vpc.vpc_id
  vpc_cidr_block = module.vpc.cidr_block
  subnet_ids     = module.vpc.public_subnet_ids
  target_type    = "ip" # Fargate tasks register by IP
}

module "service" {
  source = "../../modules/ecs-service"

  name                  = var.name
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.private_subnet_ids
  target_group_arn      = module.alb.target_group_arn
  alb_security_group_id = module.alb.security_group_id
  image                 = var.image
  min_tasks             = 1
  max_tasks             = 3
}

output "url" {
  value = module.alb.url
}

output "logs" {
  value = "aws logs tail --region ${var.region} --follow ${module.service.log_group_name}"
}
