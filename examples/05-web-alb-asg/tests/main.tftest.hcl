# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "deploys" {
  assert {
    condition     = startswith(output.url, "http://")
    error_message = "url is missing"
  }
}

run "https_redirects_http" {
  module {
    source = "../../modules/alb"
  }

  variables {
    name            = "test"
    vpc_id          = "vpc-1"
    vpc_cidr_block  = "10.0.0.0/16"
    subnet_ids      = ["subnet-1", "subnet-2"]
    enable_https    = true
    certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
  }

  assert {
    condition     = aws_lb_listener.http.default_action[0].type == "redirect" && length(aws_lb_listener.https) == 1
    error_message = "port 80 must redirect to HTTPS"
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.clients) == 2
    error_message = "ports 80 and 443 should be open"
  }
}

run "https_needs_certificate" {
  command = plan

  module {
    source = "../../modules/alb"
  }

  variables {
    name           = "test"
    vpc_id         = "vpc-1"
    vpc_cidr_block = "10.0.0.0/16"
    subnet_ids     = ["subnet-1", "subnet-2"]
    enable_https   = true
  }

  expect_failures = [var.certificate_arn]
}
