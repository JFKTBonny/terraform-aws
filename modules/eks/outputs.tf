output "cluster_name" {
  description = "Cluster name."
  value       = aws_eks_cluster.this.name
}

output "endpoint" {
  description = "Kubernetes API URL."
  value       = aws_eks_cluster.this.endpoint
}

output "certificate_authority_data" {
  description = "Base64 CA certificate, for the kubernetes and helm providers."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

# EKS attaches this group to the control plane and to every node.
output "security_group_id" {
  description = "Security group of the nodes and pods, e.g. to grant them database access."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "node_role_name" {
  description = "IAM role name of the nodes."
  value       = aws_iam_role.node.name
}
