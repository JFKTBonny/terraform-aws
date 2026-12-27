output "url" {
  description = "URL of the environment. With HTTPS, use your certificate's domain instead."
  value       = "http://${aws_elastic_beanstalk_environment.this.cname}"
}

output "cname" {
  description = "Host name of the environment. Point your DNS record here."
  value       = aws_elastic_beanstalk_environment.this.cname
}

output "environment_name" {
  description = "Environment name, as used by the eb and aws command line tools."
  value       = aws_elastic_beanstalk_environment.this.name
}

output "security_group_id" {
  description = "Security group of the servers, e.g. to grant them database access."
  value       = aws_security_group.this.id
}

output "role_name" {
  description = "IAM role name of the servers."
  value       = aws_iam_role.instance.name
}
