# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../tests/mocks"
}

run "state_bucket_only" {
  assert {
    condition     = output.state_bucket != null && length(module.github) == 0 && length(aws_budgets_budget.monthly) == 0
    error_message = "optional parts should be off by default"
  }
}

run "with_budget_and_github" {
  variables {
    budget = { email = "you@example.com", limit_usd = 20 }
    github = {
      subject_prefix = "repo:my-org/my-repo"
      policy_arns    = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
    }
  }

  assert {
    condition     = toset(keys(output.github_role_arns)) == toset(["tfref-github-dev", "tfref-github-prod"])
    error_message = "expected one role per environment"
  }
}

run "rejects_wildcard_repository" {
  command = plan

  module {
    source = "../modules/github-oidc"
  }

  variables {
    roles = {
      bad = { subjects = ["repo:*/*:ref:refs/heads/main"], policy_arns = [] }
    }
  }

  expect_failures = [var.roles]
}
