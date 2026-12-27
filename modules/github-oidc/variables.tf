variable "create_provider" {
  description = "Set to false if this account already has the GitHub OIDC provider."
  type        = bool
  default     = true
}

variable "roles" {
  description = <<-EOT
    Roles to create, keyed by role name.
      subjects    - who may assume it, e.g. "repo:my-org/my-repo:environment:prod"
      policy_arns - managed policies to attach
  EOT
  type = map(object({
    subjects    = list(string)
    policy_arns = list(string)
  }))

  validation {
    condition = alltrue(flatten([
      for role in values(var.roles) : [
        for subject in role.subjects : can(regex("^repo:[^*/]+/[^*:]+:.+$", subject))
      ]
    ]))
    error_message = "Each subject must name one exact repository: repo:ORG/REPO:... (no wildcards in ORG or REPO)."
  }

  validation {
    condition     = alltrue([for role in values(var.roles) : length(role.subjects) > 0])
    error_message = "Each role needs at least one subject."
  }
}
