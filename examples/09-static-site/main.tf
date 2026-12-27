# Static website: private S3 bucket served over HTTPS by CloudFront.
# Put your own build output in site/ and apply.

data "aws_caller_identity" "current" {}

module "bucket" {
  source = "../../modules/s3-bucket"

  bucket_name      = "${var.name}-${data.aws_caller_identity.current.account_id}"
  force_destroy    = true # the content lives in this repository
  policy_documents = [data.aws_iam_policy_document.cloudfront.json]
}

# Only this distribution may read the bucket.
data "aws_iam_policy_document" "cloudfront" {
  statement {
    sid       = "AllowCloudFront"
    actions   = ["s3:GetObject"]
    resources = ["${module.bucket.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.this.arn]
    }
  }
}

locals {
  content_types = {
    html  = "text/html; charset=utf-8"
    css   = "text/css; charset=utf-8"
    js    = "text/javascript; charset=utf-8"
    json  = "application/json"
    svg   = "image/svg+xml"
    png   = "image/png"
    jpg   = "image/jpeg"
    webp  = "image/webp"
    ico   = "image/x-icon"
    woff2 = "font/woff2"
    txt   = "text/plain; charset=utf-8"
  }
}

# Fine for small sites. For large ones use "aws s3 sync" in CI instead, so the
# state doesn't have to track every file.
resource "aws_s3_object" "site" {
  for_each = fileset("${path.module}/site", "**")

  bucket       = module.bucket.id
  key          = each.value
  source       = "${path.module}/site/${each.value}"
  source_hash  = filemd5("${path.module}/site/${each.value}") # detects edits
  content_type = lookup(local.content_types, lower(reverse(split(".", each.value))[0]), "application/octet-stream")

  # Browsers and CloudFront recheck after a minute, so no invalidation needed.
  cache_control = "public, max-age=60"
}

resource "aws_cloudfront_origin_access_control" "this" {
  name                              = var.name
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

data "aws_cloudfront_cache_policy" "optimized" {
  name = "Managed-CachingOptimized"
}

data "aws_cloudfront_response_headers_policy" "security" {
  name = "Managed-SecurityHeadersPolicy"
}

resource "aws_cloudfront_distribution" "this" {
  comment             = var.name
  enabled             = true
  is_ipv6_enabled     = true
  http_version        = "http2and3"
  default_root_object = "index.html"
  price_class         = "PriceClass_100" # North America and Europe, cheapest

  origin {
    origin_id                = "s3"
    domain_name              = module.bucket.regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.this.id
  }

  default_cache_behavior {
    target_origin_id           = "s3"
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = data.aws_cloudfront_cache_policy.optimized.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security.id
  }

  # S3 answers 403 for missing files because CloudFront may not list the bucket.
  # For a single-page app, use response_code = 200 and "/index.html".
  custom_error_response {
    error_code         = 403
    response_code      = 404
    response_page_path = "/404.html"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # For your own domain: add aliases plus an ACM certificate from us-east-1.
  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

output "url" {
  value = "https://${aws_cloudfront_distribution.this.domain_name}"
}
