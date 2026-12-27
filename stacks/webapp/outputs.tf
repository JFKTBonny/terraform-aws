output "url" {
  description = "Load balancer URL."
  value       = module.alb.url
}

output "alb_dns_name" {
  description = "Target for your DNS record."
  value       = module.alb.dns_name
}

output "log_group_name" {
  description = "Application logs."
  value       = module.app.log_group_name
}
