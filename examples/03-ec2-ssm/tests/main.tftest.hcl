# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "deploys" {
  assert {
    condition     = strcontains(output.connect, "start-session")
    error_message = "connect command is missing"
  }
}

run "server_is_hardened" {
  module {
    source = "../../modules/ec2-instance"
  }

  variables {
    name      = "test"
    vpc_id    = "vpc-1"
    subnet_id = "subnet-1"
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.this) == 0
    error_message = "no port should be open by default"
  }

  assert {
    condition     = aws_instance.this.metadata_options[0].http_tokens == "required" && aws_instance.this.root_block_device[0].encrypted
    error_message = "IMDSv2 and disk encryption are mandatory"
  }
}

run "picks_x86_image_for_x86_type" {
  command = plan

  module {
    source = "../../modules/ec2-instance"
  }

  variables {
    name          = "test"
    vpc_id        = "vpc-1"
    subnet_id     = "subnet-1"
    instance_type = "t3.micro"
  }

  override_data {
    target = data.aws_ec2_instance_type.this
    values = { supported_architectures = ["x86_64"] }
  }

  assert {
    condition     = endswith(data.aws_ssm_parameter.al2023.name, "x86_64")
    error_message = "wrong AMI architecture"
  }
}

run "refuses_open_ssh" {
  command = plan

  module {
    source = "../../modules/ec2-instance"
  }

  variables {
    name          = "test"
    vpc_id        = "vpc-1"
    subnet_id     = "subnet-1"
    ingress_rules = { ssh = { port = 22, cidr = "0.0.0.0/0" } }
  }

  expect_failures = [var.ingress_rules]
}
