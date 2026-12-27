#!/bin/bash
# Runs once as root at first boot. Output: /var/log/cloud-init-output.log
set -euo pipefail

dnf install -y nginx

# IMDSv2: get a token first, then ask for metadata.
token=$(curl -sf -X PUT http://169.254.169.254/latest/api/token \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
instance_id=$(curl -sf -H "X-aws-ec2-metadata-token: $token" \
  http://169.254.169.254/latest/meta-data/instance-id)

echo "<h1>Hello from $instance_id</h1>" > /usr/share/nginx/html/index.html

systemctl enable --now nginx
