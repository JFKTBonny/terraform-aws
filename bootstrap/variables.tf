variable "region" {
  description = "Region of the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Short project name, used as a prefix."
  type        = string
  default     = "tfref"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,18}[a-z0-9]$", var.project))
    error_message = "Use 3-20 lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "budget" {
  description = "Email alerts at 50% of actual and 100% of forecasted monthly spend. Null disables it."
  type = object({
    email     = string
    limit_usd = number
  })
  default = null
}

variable "github" {
  description = <<-EOT
    GitHub Actions access. Null disables it.
      subject_prefix  - start of the token's "sub" claim, normally "repo:ORG/REPO"
      environments    - GitHub environments that get a role
      policy_arns     - what the roles may do. Deploying live/ creates IAM roles,
                        so it needs broad rights: treat these roles as admin
      create_provider - false if the account already has the GitHub provider
  EOT
  type = object({
    subject_prefix  = string
    environments    = optional(list(string), ["dev", "prod"])
    policy_arns     = list(string)
    create_provider = optional(bool, true)
  })
  default = null
}
