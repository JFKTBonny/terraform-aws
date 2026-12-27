# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

variables {
  # Used by the runs that test the module directly.
  source_dir          = "./src"
  platform            = "Python 3.13"
  vpc_id              = "vpc-1"
  instance_subnet_ids = ["subnet-2", "subnet-1"]
}

run "deploys_single_server" {
  assert {
    condition     = startswith(output.url, "http://")
    error_message = "url is missing"
  }
}

run "deploys_load_balanced" {
  variables {
    load_balanced = true
  }
}

run "single_server_has_no_load_balancer_options" {
  module {
    source = "../../modules/beanstalk"
  }

  variables {
    name          = "test-single"
    load_balanced = false
  }

  assert {
    condition     = length([for s in aws_elastic_beanstalk_environment.this.setting : s if startswith(s.name, "ELB") || s.name == "MinSize"]) == 0
    error_message = "load balancer options must not be set on a single server"
  }

  assert {
    condition     = one([for s in aws_elastic_beanstalk_environment.this.setting : s.value if s.name == "AssociatePublicIpAddress"]) == "true"
    error_message = "a single server needs a public IP"
  }
}

run "https_redirects_http" {
  module {
    source = "../../modules/beanstalk"
  }

  variables {
    name                     = "test-https"
    load_balancer_subnet_ids = ["subnet-3", "subnet-4"]
    enable_https             = true
    certificate_arn          = "arn:aws:acm:us-east-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
  }

  assert {
    condition     = length(aws_lb_listener_rule.https_redirect) == 1
    error_message = "port 80 must redirect to HTTPS"
  }

  assert {
    condition     = one([for s in aws_elastic_beanstalk_environment.this.setting : s.value if s.namespace == "aws:elbv2:listener:443" && s.name == "Protocol"]) == "HTTPS"
    error_message = "the HTTPS listener is missing"
  }

  assert {
    condition     = one([for s in aws_elastic_beanstalk_environment.this.setting : s.value if s.name == "AssociatePublicIpAddress"]) == "false"
    error_message = "servers behind a load balancer must stay private"
  }
}

run "platform_dots_are_literal" {
  command = plan

  module {
    source = "../../modules/beanstalk"
  }

  variables {
    name          = "test-regex"
    load_balanced = false
  }

  assert {
    condition = (
      can(regex(data.aws_elastic_beanstalk_solution_stack.this.name_regex, "64bit Amazon Linux 2023 v4.15.1 running Python 3.13")) &&
      !can(regex(data.aws_elastic_beanstalk_solution_stack.this.name_regex, "64bit Amazon Linux 2023 v4.15.1 running Python 3.14"))
    )
    error_message = "the platform pattern doesn't match AWS names"
  }
}

run "https_needs_load_balancer" {
  command = plan

  module {
    source = "../../modules/beanstalk"
  }

  variables {
    name            = "test-invalid"
    load_balanced   = false
    enable_https    = true
    certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
  }

  expect_failures = [var.enable_https]
}

run "load_balancer_needs_two_subnets" {
  command = plan

  module {
    source = "../../modules/beanstalk"
  }

  variables {
    name                     = "test-invalid"
    load_balancer_subnet_ids = ["subnet-3"]
  }

  expect_failures = [var.load_balancer_subnet_ids]
}
