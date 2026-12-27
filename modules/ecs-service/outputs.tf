output "cluster_name" {
  description = "ECS cluster name."
  value       = aws_ecs_cluster.this.name
}

output "service_name" {
  description = "ECS service name."
  value       = aws_ecs_service.this.name
}

output "security_group_id" {
  description = "Security group of the tasks, e.g. to grant them database access."
  value       = aws_security_group.this.id
}

output "log_group_name" {
  description = "CloudWatch log group. Follow it with: aws logs tail NAME --follow"
  value       = aws_cloudwatch_log_group.this.name
}
