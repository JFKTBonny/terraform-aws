# terraform-aws-modules/lambda: zips src/, creates the function, its role and logs,
# and runs it every hour. ~0 USD. Needs python3 on your computer for the packaging.
#
#   aws lambda invoke --function-name "$(terraform output -raw function_name)" /dev/stdout

module "function" {
  source  = "terraform-aws-modules/lambda/aws"
  version = "~> 8.0"

  function_name = var.name
  description   = "Example function"
  handler       = "index.handler" # file.function
  runtime       = "python3.13"
  architectures = ["arm64"] # cheaper than x86_64
  memory_size   = 256
  timeout       = 10

  # A requirements.txt in this folder would be installed with pip. Add
  # build_in_docker = true if packages contain compiled code.
  source_path   = "${path.module}/src"
  artifacts_dir = "${path.root}/.build"

  environment_variables = {
    STAGE = "dev"
  }

  # Otherwise logs are kept, and billed, forever.
  cloudwatch_logs_retention_in_days = 14

  # Permissions beyond writing logs. Both lines are needed.
  attach_policy_statements = true
  policy_statements = {
    read_config = {
      effect    = "Allow"
      actions   = ["ssm:GetParameter"]
      resources = ["arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:parameter/${var.name}/*"]
    }
  }

  # Who may call the function. These apply to a published version by default;
  # switch that off to allow calls to the function itself ($LATEST).
  create_current_version_allowed_triggers = false
  allowed_triggers = {
    schedule = {
      principal  = "events.amazonaws.com"
      source_arn = aws_cloudwatch_event_rule.hourly.arn
    }
  }
}

data "aws_caller_identity" "current" {}

resource "aws_cloudwatch_event_rule" "hourly" {
  name                = "${var.name}-hourly"
  schedule_expression = "rate(1 hour)"
}

resource "aws_cloudwatch_event_target" "function" {
  rule = aws_cloudwatch_event_rule.hourly.name
  arn  = module.function.lambda_function_arn
}

output "function_name" {
  value = module.function.lambda_function_name
}

output "log_group" {
  value = module.function.lambda_cloudwatch_log_group_name
}
