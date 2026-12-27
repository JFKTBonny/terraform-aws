output "instance_id" {
  description = "Instance ID."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Private IP address."
  value       = aws_instance.this.private_ip
}

output "public_ip" {
  description = "Public IP address, empty if none was assigned."
  value       = aws_instance.this.public_ip
}

output "security_group_id" {
  description = "Security group of the instance."
  value       = aws_security_group.this.id
}

output "role_name" {
  description = "IAM role name. Attach policies to it to grant the instance AWS permissions."
  value       = aws_iam_role.this.name
}
