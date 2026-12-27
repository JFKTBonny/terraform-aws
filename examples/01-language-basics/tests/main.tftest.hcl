run "defaults" {
  assert {
    condition     = output.instance_size == "t4g.micro"
    error_message = "dev should use the small size"
  }

  assert {
    condition     = jsonencode(output.services_by_visibility) == jsonencode({ private = ["api", "worker"], public = ["web"] })
    error_message = "services are grouped wrongly"
  }

  assert {
    condition     = output.subnets.b == "10.0.1.0/24" && length(output.rules) == 4
    error_message = "subnets or rules are computed wrongly"
  }

  assert {
    condition     = length(terraform_data.only_in_prod) == 0
    error_message = "monitoring should only exist in prod"
  }
}

run "prod" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = length(terraform_data.only_in_prod) == 1
    error_message = "prod should have monitoring"
  }
}

run "rejects_unknown_environment" {
  command = plan

  variables {
    environment = "production"
  }

  expect_failures = [var.environment]
}

run "rejects_beta_in_prod" {
  command = plan

  variables {
    environment = "prod"
    app_version = "2.0.0-beta"
  }

  expect_failures = [terraform_data.release]
}
