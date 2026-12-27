# HTTP API -> Lambda (Python) -> DynamoDB. Costs practically nothing when idle.
#
#   curl "$(terraform output -raw url)/any/path"     # counts visits per path

resource "aws_dynamodb_table" "visits" {
  name         = "${var.name}-visits"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "path"

  attribute {
    name = "path"
    type = "S"
  }
}

# Least privilege: one action on one table.
data "aws_iam_policy_document" "table" {
  statement {
    actions   = ["dynamodb:UpdateItem"]
    resources = [aws_dynamodb_table.visits.arn]
  }
}

module "api" {
  source = "../../modules/lambda-api"

  name        = var.name
  source_dir  = "${path.module}/src"
  environment = { TABLE_NAME = aws_dynamodb_table.visits.name }
  policies    = { table = data.aws_iam_policy_document.table.json }
}

output "url" {
  value = module.api.url
}

output "logs" {
  value = "aws logs tail --region ${var.region} --follow ${module.api.log_group_name}"
}
