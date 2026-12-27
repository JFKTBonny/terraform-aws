# The complete application, shared by every environment in live/:
#
#   internet -> ALB (public) -> ECS Fargate (private) -> PostgreSQL (isolated)

module "vpc" {
  source = "../../modules/vpc"

  name             = var.name
  cidr_block       = var.cidr_block
  az_count         = var.az_count
  nat_gateway_mode = var.nat_gateway_mode
  enable_flow_logs = var.production
}

module "alb" {
  source = "../../modules/alb"

  name                = var.name
  vpc_id              = module.vpc.vpc_id
  vpc_cidr_block      = module.vpc.cidr_block
  subnet_ids          = module.vpc.public_subnet_ids
  target_type         = "ip"
  target_port         = var.container_port
  health_check_path   = var.health_check_path
  enable_https        = var.certificate_arn != null
  certificate_arn     = var.certificate_arn
  deletion_protection = var.production
}

module "database" {
  source = "../../modules/rds-postgres"

  name                      = var.name
  vpc_id                    = module.vpc.vpc_id
  subnet_ids                = module.vpc.database_subnet_ids
  client_security_group_ids = { app = module.app.security_group_id }
  instance_class            = var.database_instance_class
  multi_az                  = var.production
  backup_retention_days     = var.production ? 14 : 1
  deletion_protection       = var.production
  skip_final_snapshot       = !var.production
}

# The application reads the password at run time. Injecting it as an environment
# variable would break running tasks whenever RDS rotates it (every 7 days).
data "aws_iam_policy_document" "read_db_secret" {
  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [module.database.secret_arn]
  }
}

module "app" {
  source = "../../modules/ecs-service"

  name                  = var.name
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.private_subnet_ids
  target_group_arn      = module.alb.target_group_arn
  alb_security_group_id = module.alb.security_group_id
  image                 = var.image
  container_port        = var.container_port
  cpu                   = var.cpu
  memory                = var.memory
  min_tasks             = var.min_tasks
  max_tasks             = var.max_tasks
  container_insights    = var.production
  log_retention_days    = var.production ? 90 : 14

  environment = {
    DB_HOST       = module.database.address
    DB_PORT       = tostring(module.database.port)
    DB_NAME       = module.database.database_name
    DB_SECRET_ARN = module.database.secret_arn
  }

  task_policies = { read-db-secret = data.aws_iam_policy_document.read_db_secret.json }
}
