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

run "service_rolls_back_bad_deploys" {
  module {
    source = "../../modules/ecs-service"
  }

  variables {
    name                  = "test"
    vpc_id                = "vpc-1"
    subnet_ids            = ["subnet-1"]
    target_group_arn      = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/test/0123456789abcdef"
    alb_security_group_id = "sg-1"
    image                 = "nginx:1.28"
    environment           = { COLOR = "blue" }
  }

  assert {
    condition     = aws_ecs_service.this.deployment_circuit_breaker[0].rollback
    error_message = "rollback must be enabled"
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].environment == [{ name = "COLOR", value = "blue" }]
    error_message = "environment variables are not passed to the container"
  }
}
