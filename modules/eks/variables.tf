variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "kubernetes_version" {
  description = "Kubernetes minor version. Upgrade one minor version at a time; downgrades are impossible."
  type        = string
  default     = "1.37"

  validation {
    condition     = can(regex("^1\\.[0-9]{2}$", var.kubernetes_version))
    error_message = "Use the minor version only, e.g. 1.37."
  }
}

variable "subnet_ids" {
  description = "Private subnets in at least two AZs, with outbound internet (NAT) to pull images."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "EKS needs subnets in at least two Availability Zones."
  }
}

variable "public_access_cidrs" {
  description = "Networks that may reach the Kubernetes API over the internet. Empty makes it private to the VPC."
  type        = list(string)
  default     = []
}

# A map so that the keys are known while planning, even for roles created in the
# same apply.
variable "admin_principal_arns" {
  description = "IAM users or roles with full cluster access, keyed by a label, e.g. { ci = aws_iam_role.ci.arn }. For a role use its IAM ARN, not the sts assumed-role ARN."
  type        = map(string)

  validation {
    condition     = length(var.admin_principal_arns) > 0
    error_message = "List at least one administrator, or nobody will be able to use the cluster."
  }
}

variable "instance_types" {
  description = "Node instance types, all of the same architecture. With Spot, several types make interruptions rarer."
  type        = list(string)
  default     = ["t4g.medium"]

  validation {
    condition     = length(var.instance_types) > 0
    error_message = "Set at least one instance type."
  }
}

variable "use_spot" {
  description = "Use spare capacity, up to 90% cheaper, that AWS can reclaim with two minutes' notice."
  type        = bool
  default     = false
}

variable "min_nodes" {
  description = "Minimum and initial number of nodes."
  type        = number
  default     = 2
}

variable "max_nodes" {
  description = "Maximum number of nodes. Reaching it takes an autoscaler, which this module doesn't install."
  type        = number
  default     = 4

  validation {
    condition     = var.max_nodes >= var.min_nodes
    error_message = "max_nodes must be at least min_nodes."
  }
}

variable "node_disk_size" {
  description = "Node disk size in GiB. Images and container logs live here."
  type        = number
  default     = 20
}

variable "enable_ebs_csi" {
  description = "Install the EBS driver, needed for PersistentVolumeClaims."
  type        = bool
  default     = true
}

variable "pod_roles" {
  description = "IAM permissions for pods, keyed by a short role name. Pods using the service account get the policy (JSON)."
  type = map(object({
    namespace       = string
    service_account = string
    policy          = string
  }))
  default = {}
}

variable "log_types" {
  description = "Control plane logs to keep: api, audit, authenticator, controllerManager, scheduler. Audit is by far the largest."
  type        = list(string)
  default     = ["api", "audit", "authenticator"]
}

variable "log_retention_days" {
  description = "How long to keep control plane logs."
  type        = number
  default     = 14
}

variable "deletion_protection" {
  description = "Block deletion of the cluster. Turn on in production."
  type        = bool
  default     = false
}
