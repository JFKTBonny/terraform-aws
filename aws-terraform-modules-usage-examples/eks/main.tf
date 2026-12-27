# terraform-aws-modules/eks: Kubernetes with two managed nodes. ~160 USD/month, so
# destroy it when done. Takes about 15 minutes to create.
#
#   terraform apply -var 'admin_cidrs=["203.0.113.7/32"]'   # your IP address
#   $(terraform output -raw kubeconfig_command)
#   kubectl get nodes

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  # Version 21 dropped the cluster_ prefix: cluster_name is now name, and
  # cluster_version is kubernetes_version.
  name               = var.name
  kubernetes_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Nodes always use the private endpoint. The public one is for your kubectl.
  endpoint_public_access       = length(var.admin_cidrs) > 0
  endpoint_public_access_cidrs = var.admin_cidrs

  # Whoever runs apply becomes cluster admin. Add others with access_entries.
  enable_cluster_creator_admin_permissions = true

  # before_compute: nodes can't become ready without networking.
  addons = {
    vpc-cni                = { before_compute = true }
    eks-pod-identity-agent = { before_compute = true }
    kube-proxy             = {}
    coredns                = {}
  }

  eks_managed_node_groups = {
    default = {
      ami_type       = "AL2023_ARM_64_STANDARD"
      instance_types = ["t4g.medium"]

      # desired_size only counts at creation, so an autoscaler can change it.
      min_size     = 1
      max_size     = 3
      desired_size = 2
    }
  }

  # Alternative without node groups, EKS Auto Mode. AWS manages nodes and addons:
  #
  #   compute_config = {
  #     enabled    = true
  #     node_pools = ["general-purpose"]
  #   }
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name}"
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

##### Network: see ../vpc for the options

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"] # skip Local Zones
  }
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = var.name
  cidr = "10.0.0.0/16"
  azs  = slice(data.aws_availability_zones.available.names, 0, 2)

  public_subnets  = ["10.0.0.0/24", "10.0.1.0/24"]
  private_subnets = ["10.0.10.0/24", "10.0.11.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true # ~33 USD/month

  # Where Kubernetes may place load balancers.
  public_subnet_tags  = { "kubernetes.io/role/elb" = 1 }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = 1 }
}
