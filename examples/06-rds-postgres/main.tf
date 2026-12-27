# A private PostgreSQL database and a small server to reach it from.
#
# 1. Open a shell on the client:   terraform output -raw connect
# 2. On it, run psql:              terraform output -raw psql
#    The password prompt wants the value printed by:
#                                  terraform output -raw show_password

module "vpc" {
  source = "../../modules/vpc"

  name = var.name
}

module "client" {
  source = "../../modules/ec2-instance"

  name                = "${var.name}-client"
  vpc_id              = module.vpc.vpc_id
  subnet_id           = module.vpc.public_subnet_ids[0]
  associate_public_ip = true

  user_data = <<-EOT
    #!/bin/bash
    set -euo pipefail
    dnf install -y postgresql17
  EOT
}

module "database" {
  source = "../../modules/rds-postgres"

  name                      = var.name
  vpc_id                    = module.vpc.vpc_id
  subnet_ids                = module.vpc.database_subnet_ids
  client_security_group_ids = { client = module.client.security_group_id }

  # Demo settings so that destroy works in one step. Keep the module's safe
  # defaults for any database you care about.
  backup_retention_days = 1
  deletion_protection   = false
  skip_final_snapshot   = true
}

output "connect" {
  value = "aws ssm start-session --region ${var.region} --target ${module.client.instance_id}"
}

output "psql" {
  value = "psql 'host=${module.database.address} dbname=${module.database.database_name} user=app_admin sslmode=require'"
}

output "show_password" {
  value = "aws secretsmanager get-secret-value --region ${var.region} --secret-id '${module.database.secret_arn}' --query SecretString --output text"
}
