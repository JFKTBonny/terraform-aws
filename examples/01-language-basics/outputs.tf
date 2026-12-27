output "instance_size" {
  value = local.instance_size
}

output "tags" {
  value = local.tags
}

output "service_urls" {
  value = local.service_urls
}

output "services_by_visibility" {
  value = local.services_by_visibility
}

output "subnets" {
  value = local.subnets
}

output "rules" {
  value = local.rules
}

output "api_port" {
  value = local.api_port
}

output "config_file" {
  description = "templatefile renders a file with variables, commonly used for user data."
  value       = templatefile("${path.module}/config.tftpl", { services = var.services })
}
