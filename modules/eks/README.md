# eks

A managed Kubernetes cluster with one group of worker nodes, the essential add-ons and
IAM roles for pods.

```
kubectl -> Kubernetes API (run by AWS)
                 |
           worker nodes (private subnets) -> your pods
```

## Usage

```hcl
module "eks" {
  source = "../../modules/eks"

  name                 = "shop"
  subnet_ids           = module.vpc.private_subnet_ids
  public_access_cidrs  = ["203.0.113.10/32"]
  admin_principal_arns = { platform = "arn:aws:iam::123456789012:role/platform-team" }
}
```

Runnable: [examples/11-eks](../../examples/11-eks). Daily use, upgrades, cleanup and
troubleshooting: [docs/kubernetes.md](../../docs/kubernetes.md)

## What is installed

| Add-on | Purpose |
| --- | --- |
| `vpc-cni` | Gives every pod an IP address from the VPC |
| `kube-proxy` | Routes traffic to services |
| `coredns` | Finds services by name |
| `eks-pod-identity-agent` | Delivers AWS credentials to pods |
| `aws-ebs-csi-driver` | Disks for pods, can be turned off with `enable_ebs_csi` |

Not included: a node autoscaler, a controller for load balancers, and monitoring.
Install them with Helm when you need them.

## AWS permissions for pods

Pods can't use the node's role. Each application gets its own:

```hcl
pod_roles = {
  orders = {
    namespace       = "shop"
    service_account = "orders"
    policy          = data.aws_iam_policy_document.orders.json
  }
}
```

Set `serviceAccountName: orders` in the pod. The AWS SDK finds the credentials by itself.

## Good to know

- About 125 USD/month with the defaults: 73 for the control plane, the rest for two nodes
  and their disks. NAT and logs come on top.
- With `public_access_cidrs = []` the API is reachable only from inside the VPC, so
  kubectl needs a VPN or a server in the network.
- Use IAM role ARNs in `admin_principal_arns`. The `assumed-role` ARN printed by
  `aws sts get-caller-identity` doesn't work.
- Upgrade one minor version at a time. There is no way back.
- Changing `instance_types` replaces the nodes, creating the new ones first.
- `max_nodes` is only a limit. Without an autoscaler, the number of nodes stays the same.
- Use the `security_group_id` output to let pods reach an
  [rds-postgres](../rds-postgres) database.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| admin\_principal\_arns | IAM users or roles with full cluster access, keyed by a label, e.g. { ci = aws\_iam\_role.ci.arn }. For a role use its IAM ARN, not the sts assumed-role ARN. | `map(string)` | n/a | yes |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| subnet\_ids | Private subnets in at least two AZs, with outbound internet (NAT) to pull images. | `list(string)` | n/a | yes |
| deletion\_protection | Block deletion of the cluster. Turn on in production. | `bool` | `false` | no |
| enable\_ebs\_csi | Install the EBS driver, needed for PersistentVolumeClaims. | `bool` | `true` | no |
| instance\_types | Node instance types, all of the same architecture. With Spot, several types make interruptions rarer. | `list(string)` | <pre>[<br/>  "t4g.medium"<br/>]</pre> | no |
| kubernetes\_version | Kubernetes minor version. Upgrade one minor version at a time; downgrades are impossible. | `string` | `"1.37"` | no |
| log\_retention\_days | How long to keep control plane logs. | `number` | `14` | no |
| log\_types | Control plane logs to keep: api, audit, authenticator, controllerManager, scheduler. Audit is by far the largest. | `list(string)` | <pre>[<br/>  "api",<br/>  "audit",<br/>  "authenticator"<br/>]</pre> | no |
| max\_nodes | Maximum number of nodes. Reaching it takes an autoscaler, which this module doesn't install. | `number` | `4` | no |
| min\_nodes | Minimum and initial number of nodes. | `number` | `2` | no |
| node\_disk\_size | Node disk size in GiB. Images and container logs live here. | `number` | `20` | no |
| pod\_roles | IAM permissions for pods, keyed by a short role name. Pods using the service account get the policy (JSON). | <pre>map(object({<br/>    namespace       = string<br/>    service_account = string<br/>    policy          = string<br/>  }))</pre> | `{}` | no |
| public\_access\_cidrs | Networks that may reach the Kubernetes API over the internet. Empty makes it private to the VPC. | `list(string)` | `[]` | no |
| use\_spot | Use spare capacity, up to 90% cheaper, that AWS can reclaim with two minutes' notice. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| certificate\_authority\_data | Base64 CA certificate, for the kubernetes and helm providers. |
| cluster\_name | Cluster name. |
| endpoint | Kubernetes API URL. |
| node\_role\_name | IAM role name of the nodes. |
| security\_group\_id | Security group of the nodes and pods, e.g. to grant them database access. |
<!-- END_TF_DOCS -->
