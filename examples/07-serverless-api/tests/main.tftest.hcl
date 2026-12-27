# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "deploys" {
  assert {
    condition     = strcontains(output.logs, "/aws/lambda/tfref-api")
    error_message = "log command points to the wrong group"
  }

  assert {
    condition     = data.aws_iam_policy_document.table.statement[0].actions == toset(["dynamodb:UpdateItem"])
    error_message = "the function should only be able to update items"
  }
}
