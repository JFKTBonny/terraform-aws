# Runs against a fake AWS: no credentials, no cost.
mock_provider "aws" {
  source = "../../tests/mocks"
}

mock_provider "http" {
  mock_data "http" {
    defaults = { response_body = "203.0.113.10\n" }
  }
}

variables {
  # Used by the runs that test the module directly.
  subnet_ids           = ["subnet-1", "subnet-2"]
  admin_principal_arns = { me = "arn:aws:iam::123456789012:user/me" }
}

run "deploys_open_to_my_ip_only" {
  assert {
    condition     = output.allowed_cidrs == tolist(["203.0.113.10/32"])
    error_message = "the API should only be open to the current IP"
  }
}

run "respects_explicit_networks" {
  variables {
    allowed_cidrs = ["198.51.100.0/24"]
  }

  assert {
    condition     = output.allowed_cidrs == tolist(["198.51.100.0/24"]) && length(data.http.my_ip) == 0
    error_message = "explicit networks should replace the detected IP"
  }
}

run "private_and_hardened_by_default" {
  module {
    source = "../../modules/eks"
  }

  variables {
    name = "test"
  }

  assert {
    condition     = !aws_eks_cluster.this.vpc_config[0].endpoint_public_access && aws_eks_cluster.this.vpc_config[0].endpoint_private_access
    error_message = "the API must be private unless networks are listed"
  }

  assert {
    condition     = !aws_eks_cluster.this.access_config[0].bootstrap_cluster_creator_admin_permissions && length(aws_eks_access_entry.admin) == 1
    error_message = "administrators must be listed explicitly"
  }

  assert {
    condition     = aws_launch_template.node.metadata_options[0].http_tokens == "required" && aws_launch_template.node.metadata_options[0].http_put_response_hop_limit == 1
    error_message = "pods must not reach the node's credentials"
  }

  assert {
    condition     = aws_eks_node_group.this.ami_type == "AL2023_ARM_64_STANDARD"
    error_message = "wrong image for arm64 nodes"
  }

  assert {
    condition     = length(aws_eks_addon.pod["aws-ebs-csi-driver"].pod_identity_association) == 1 && length(aws_eks_addon.pod["coredns"].pod_identity_association) == 0
    error_message = "only the EBS driver needs an IAM role"
  }
}

run "x86_spot_nodes_with_pod_role" {
  module {
    source = "../../modules/eks"
  }

  variables {
    name           = "test-x86"
    instance_types = ["t3.medium", "t3a.medium"]
    use_spot       = true
    enable_ebs_csi = false
    pod_roles = {
      web = {
        namespace       = "default"
        service_account = "web"
        policy          = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
      }
    }
  }

  override_data {
    target = data.aws_ec2_instance_type.this
    values = { supported_architectures = ["x86_64"] }
  }

  assert {
    condition     = aws_eks_node_group.this.ami_type == "AL2023_x86_64_STANDARD" && aws_eks_node_group.this.capacity_type == "SPOT"
    error_message = "expected x86 Spot nodes"
  }

  assert {
    condition     = aws_eks_pod_identity_association.pod["web"].service_account == "web" && length(aws_eks_addon.pod) == 1
    error_message = "expected a pod role and no EBS driver"
  }
}

run "needs_an_administrator" {
  command = plan

  module {
    source = "../../modules/eks"
  }

  variables {
    name                 = "test"
    admin_principal_arns = {}
  }

  expect_failures = [var.admin_principal_arns]
}
