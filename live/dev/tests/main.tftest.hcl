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
