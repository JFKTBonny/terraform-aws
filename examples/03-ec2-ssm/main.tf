# One server with a shell but no SSH key and no open ports.
# Connecting needs the AWS CLI's Session Manager plugin:
# https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html

module "vpc" {
  source = "../../modules/vpc"

  name = var.name
}

module "server" {
  source = "../../modules/ec2-instance"

  name                = var.name
  vpc_id              = module.vpc.vpc_id
  subnet_id           = module.vpc.public_subnet_ids[0]
  associate_public_ip = true # outbound access without paying for a NAT gateway

  user_data = <<-EOT
    #!/bin/bash
    set -euo pipefail
    dnf install -y nginx
    systemctl enable --now nginx
  EOT

  # Uncomment to open the web server to your own IP only:
  # ingress_rules = {
  #   "HTTP from me" = { port = 80, cidr = "203.0.113.10/32" }
  # }
}

output "connect" {
  description = "Open a shell on the server."
  value       = "aws ssm start-session --region ${var.region} --target ${module.server.instance_id}"
}

output "port_forward" {
  description = "Browse nginx at http://localhost:8080 through a tunnel."
  value       = "aws ssm start-session --region ${var.region} --target ${module.server.instance_id} --document-name AWS-StartPortForwardingSession --parameters portNumber=80,localPortNumber=8080"
}

output "public_ip" {
  value = module.server.public_ip
}
