# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "deploys" {
  assert {
    condition     = strcontains(output.psql, "sslmode=require")
    error_message = "connections must use TLS"
  }
}

run "safe_by_default" {
  module {
    source = "../../modules/rds-postgres"
  }

  variables {
    name       = "test"
    vpc_id     = "vpc-1"
    subnet_ids = ["subnet-1", "subnet-2"]
  }

  assert {
    condition = alltrue([
      aws_db_instance.this.storage_encrypted,
      aws_db_instance.this.deletion_protection,
      aws_db_instance.this.manage_master_user_password,
      !aws_db_instance.this.publicly_accessible,
      !aws_db_instance.this.skip_final_snapshot,
    ])
    error_message = "a safety setting is off"
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.clients) == 0
    error_message = "nobody should have access by default"
  }
}
