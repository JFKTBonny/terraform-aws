# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"

  # The module builds policy ARNs from this.
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
}

run "plans" {
  command = plan
}
