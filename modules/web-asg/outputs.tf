output "autoscaling_group_name" {
  description = "Auto Scaling group name."
  value       = aws_autoscaling_group.this.name
}

output "security_group_id" {
  description = "Security group of the servers, e.g. to grant them database access."
  value       = aws_security_group.this.id
}

output "role_name" {
  description = "IAM role name. Attach policies to it to grant the servers AWS permissions."
  value       = aws_iam_role.this.name
}
