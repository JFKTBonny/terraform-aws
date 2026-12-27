output "url" {
  value = module.webapp.url
}

output "logs" {
  value = "aws logs tail --region ${var.region} --follow ${module.webapp.log_group_name}"
}
