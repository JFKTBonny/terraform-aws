# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

run "deploys" {
  assert {
    condition     = output.url == "https://mock.cloudfront.net"
    error_message = "url is wrong"
  }

  assert {
    condition     = aws_s3_object.site["style.css"].content_type == "text/css; charset=utf-8"
    error_message = "css would be served with the wrong content type"
  }
}
