variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfmod-eks"
}

variable "kubernetes_version" {
  description = "Kubernetes version. Old versions cost six times as much per hour."
  type        = string
  default     = "1.37"
}

variable "admin_cidrs" {
  description = "Networks that may reach the Kubernetes API. Empty: only from inside the VPC."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.admin_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"])
    error_message = "Use CIDR blocks such as 203.0.113.7/32, and not the whole internet."
  }
}
