output "role_arns" {
  description = "Role ARNs by role name, for role-to-assume in aws-actions/configure-aws-credentials."
  value       = { for name, role in aws_iam_role.this : name => role.arn }
}
