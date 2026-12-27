# Source code in, running website out: a Python app on Elastic Beanstalk.
# The first apply takes 5 to 10 minutes.
#
# Edit src/application.py and apply again to deploy a new version. For the
# production shape, with two servers and no downtime while deploying:
#
#   terraform apply -var load_balanced=true

module "vpc" {
  source = "../../modules/vpc"

  name             = var.name
  nat_gateway_mode = var.load_balanced ? "single" : "none"
}

module "app" {
  source = "../../modules/beanstalk"

  name       = var.name
  source_dir = "${path.module}/src"
  platform   = "Python 3.13"
  vpc_id     = module.vpc.vpc_id

  load_balanced            = var.load_balanced
  instance_subnet_ids      = var.load_balanced ? module.vpc.private_subnet_ids : module.vpc.public_subnet_ids
  load_balancer_subnet_ids = module.vpc.public_subnet_ids

  environment = { GREETING = "Hello from Elastic Beanstalk" }
}

output "url" {
  value = module.app.url
}

output "events" {
  description = "What Beanstalk has been doing. Look here first when a deployment fails."
  value       = "aws elasticbeanstalk describe-events --region ${var.region} --environment-name ${module.app.environment_name} --max-items 20 --output table"
}
