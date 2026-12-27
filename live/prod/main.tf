# Same code as dev, sized for availability: three AZs, a NAT gateway in each,
# redundant tasks, Multi-AZ database, deletion protection.

module "webapp" {
  source = "../../stacks/webapp"

  name                    = "tfref-prod"
  production              = true
  cidr_block              = "10.30.0.0/16"
  az_count                = 3
  nat_gateway_mode        = "per_az"
  certificate_arn         = var.certificate_arn
  image                   = var.image
  cpu                     = 512
  memory                  = 1024
  min_tasks               = 3
  max_tasks               = 12
  database_instance_class = "db.t4g.medium"
}
