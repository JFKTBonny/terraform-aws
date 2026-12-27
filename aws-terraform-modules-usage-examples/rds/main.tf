# terraform-aws-modules/rds: a private PostgreSQL database whose password is kept in
# Secrets Manager. ~15 USD/month. Takes about 10 minutes to create.

module "db" {
  source  = "terraform-aws-modules/rds/aws"
  version = "~> 7.0"

  identifier = var.name

  engine         = "postgres"
  engine_version = "17" # major only: minor upgrades are automatic
  instance_class = "db.t4g.micro"

  allocated_storage     = 20
  max_allocated_storage = 100 # grows by itself up to this
  storage_type          = "gp3"

  db_name  = "app"
  username = "app_admin" # "user" and "admin" are reserved
  port     = 5432

  # RDS creates and rotates the password. It never appears in the state.
  manage_master_user_password = true

  # The subnet group comes from the vpc module (database_subnets).
  db_subnet_group_name   = module.vpc.database_subnet_group_name
  vpc_security_group_ids = [module.db_sg.id]

  # Must match engine and version.
  family = "postgres17"
  parameters = [
    { name = "rds.force_ssl", value = "1" },
    { name = "log_min_duration_statement", value = "1000" }, # log queries over 1 s
  ]

  # PostgreSQL has nothing to configure in an option group.
  create_db_option_group = false

  backup_retention_period = 7
  backup_window           = "03:00-04:00" # UTC
  maintenance_window      = "sun:04:30-sun:05:30"

  performance_insights_enabled    = true
  enabled_cloudwatch_logs_exports = ["postgresql"]
  create_cloudwatch_log_group     = true

  # production = true turns on the standby and the protection against deletion.
  multi_az            = var.production
  deletion_protection = var.production
  skip_final_snapshot = !var.production
}

module "db_sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 6.0"

  name        = "${var.name}-db"
  description = "PostgreSQL"
  vpc_id      = module.vpc.vpc_id

  # Better, once you have an app: referenced_security_group_id = <its group>.
  ingress_rules = {
    postgres = {
      from_port   = 5432
      cidr_ipv4   = module.vpc.vpc_cidr_block
      description = "From inside the VPC"
    }
  }
}

output "endpoint" {
  value = module.db.db_instance_endpoint
}

output "password_secret_arn" {
  description = "Read it with: aws secretsmanager get-secret-value --secret-id <arn>"
  value       = module.db.db_instance_master_user_secret_arn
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

  database_subnets                   = ["10.0.20.0/24", "10.0.21.0/24"]
  create_database_subnet_group       = true
  create_database_subnet_route_table = true
}
