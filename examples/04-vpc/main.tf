# The network on its own. Free with the defaults; try:
#
#   terraform plan -var az_count=3 -var nat_gateway_mode=per_az

module "vpc" {
  source = "../../modules/vpc"

  name             = var.name
  cidr_block       = "10.20.0.0/16"
  az_count         = var.az_count
  nat_gateway_mode = var.nat_gateway_mode
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "subnets" {
  value = {
    public   = module.vpc.public_subnet_ids
    private  = module.vpc.private_subnet_ids
    database = module.vpc.database_subnet_ids
  }
}
