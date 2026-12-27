output "dns_name" {
  description = "Public DNS name. Point a Route 53 alias record here."
  value       = aws_lb.this.dns_name
}

output "zone_id" {
  description = "Hosted zone ID for Route 53 alias records."
  value       = aws_lb.this.zone_id
}

output "url" {
  description = "URL of the load balancer. With HTTPS, use your certificate's domain instead."
  value       = "http://${aws_lb.this.dns_name}"
}

output "security_group_id" {
  description = "Allow inbound traffic from this group on your targets."
  value       = aws_security_group.this.id
}

# ECS refuses a target group that has no listener yet, hence depends_on.
output "target_group_arn" {
  description = "Target group to register instances or tasks in."
  value       = aws_lb_target_group.this.arn
  depends_on  = [aws_lb_listener.http, aws_lb_listener.https]
}
