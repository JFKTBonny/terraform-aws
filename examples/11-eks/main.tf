# A Kubernetes cluster with two nodes, ready for kubectl.
# The first apply takes about 15 minutes. COSTS MONEY: about 0.23 USD per hour.
#
#   $(terraform output -raw configure_kubectl)
#   kubectl get nodes
#   kubectl apply -f k8s/app.yaml
#   kubectl port-forward service/web 8080:80    # then open http://localhost:8080
#
# Applications are deployed with kubectl or Helm, not from this directory.
# Managing a cluster and its contents in one state makes both harder to change
# and to destroy. More in docs/kubernetes.md.

# Whoever runs Terraform becomes cluster administrator. For an assumed role (SSO,
# CI), issuer_arn is the underlying IAM role, which is what EKS expects.
data "aws_caller_identity" "current" {}

data "aws_iam_session_context" "current" {
  arn = data.aws_caller_identity.current.arn
}

# If your IP changes, kubectl times out. Run apply again to allow the new one.
data "http" "my_ip" {
  count = var.allowed_cidrs == null ? 1 : 0

  url = "https://checkip.amazonaws.com"
}

locals {
  allowed_cidrs = (
    var.allowed_cidrs == null
    ? ["${chomp(data.http.my_ip[0].response_body)}/32"]
    : var.allowed_cidrs
  )
}

module "vpc" {
  source = "../../modules/vpc"

  name             = var.name
  nat_gateway_mode = "single"

  # Tell Kubernetes where it may create load balancers.
  public_subnet_tags  = { "kubernetes.io/role/elb" = "1" }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = "1" }
}

module "eks" {
  source = "../../modules/eks"

  name                 = var.name
  kubernetes_version   = var.kubernetes_version
  subnet_ids           = module.vpc.private_subnet_ids
  public_access_cidrs  = local.allowed_cidrs
  admin_principal_arns = { me = data.aws_iam_session_context.current.issuer_arn }

  # Give pods AWS permissions like this:
  # pod_roles = {
  #   web = {
  #     namespace       = "default"
  #     service_account = "web"
  #     policy          = data.aws_iam_policy_document.web.json
  #   }
  # }
}

output "configure_kubectl" {
  description = "Adds the cluster to ~/.kube/config and selects it."
  value       = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name}"
}

output "allowed_cidrs" {
  description = "Networks that can reach the Kubernetes API."
  value       = local.allowed_cidrs
}
