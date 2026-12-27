# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "free_by_default" {
  module {
    source = "../../modules/vpc"
  }

  variables {
    name = "test"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_route.private_nat) == 0
    error_message = "no NAT gateway expected by default"
  }

  assert {
    condition     = aws_subnet.public["us-east-1a"].cidr_block == "10.0.0.0/20" && aws_subnet.database["us-east-1b"].cidr_block == "10.0.144.0/20"
    error_message = "unexpected subnet layout"
  }
}

run "single_nat_serves_every_az" {
  module {
    source = "../../modules/vpc"
  }

  variables {
    name             = "test-single"
    nat_gateway_mode = "single"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_route.private_nat) == 2
    error_message = "one NAT should serve both private route tables"
  }
}

run "nat_per_az_with_flow_logs" {
  module {
    source = "../../modules/vpc"
  }

  variables {
    name             = "test-ha"
    az_count         = 3
    nat_gateway_mode = "per_az"
    enable_flow_logs = true
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3 && length(aws_flow_log.this) == 1
    error_message = "expected one NAT per AZ and flow logs"
  }

  assert {
    condition     = alltrue([for az, r in aws_route.private_nat : r.nat_gateway_id == aws_nat_gateway.this[az].id])
    error_message = "each AZ must use its own NAT gateway"
  }
}

run "rejects_tiny_network" {
  command = plan

  module {
    source = "../../modules/vpc"
  }

  variables {
    name       = "test"
    cidr_block = "10.0.0.0/28"
  }

  expect_failures = [var.cidr_block]
}

run "example_deploys" {
  assert {
    condition     = length(output.subnets.private) == 2
    error_message = "expected two private subnets"
  }
}
