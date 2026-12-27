# Small and cheap: one NAT gateway, one task, single-AZ database, easy to destroy.

module "webapp" {
  source = "../../stacks/webapp"

  name       = "tfref-dev"
  production = false
  cidr_block = "10.10.0.0/16"
  image      = var.image
}
