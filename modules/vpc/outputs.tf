output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "cidr_block" {
  description = "IPv4 range of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "availability_zones" {
  description = "AZs in use, in the same order as the subnet lists."
  value       = local.azs
}

# depends_on makes consumers wait for routing, not just for the subnet. Without
# it an instance can boot before it has internet access and fail its user data.
output "public_subnet_ids" {
  description = "Public subnet IDs, one per AZ."
  value       = [for az in local.azs : aws_subnet.public[az].id]
  depends_on  = [aws_route.public_internet, aws_route_table_association.public]
}

output "private_subnet_ids" {
  description = "Private subnet IDs, one per AZ."
  value       = [for az in local.azs : aws_subnet.private[az].id]
  depends_on  = [aws_route.private_nat, aws_route_table_association.private, aws_vpc_endpoint.s3]
}

output "database_subnet_ids" {
  description = "Isolated database subnet IDs, one per AZ."
  value       = [for az in local.azs : aws_subnet.database[az].id]
}

output "nat_public_ips" {
  description = "Outbound IPs of the private subnets, for third-party allow lists."
  value       = [for eip in aws_eip.nat : eip.public_ip]
}
