output "state_bucket" {
  description = "Bucket holding the Terraform state."
  value       = module.state_bucket.id
}

output "backend_config" {
  description = "Contents of live/backend.hcl. \"make bootstrap\" writes the file for you."
  value       = <<-EOT
    bucket = "${module.state_bucket.id}"
    region = "${var.region}"
  EOT
}

output "github_role_arns" {
  description = "Set each one as the AWS_ROLE_ARN variable of its GitHub environment."
  value       = try(module.github[0].role_arns, {})
}
