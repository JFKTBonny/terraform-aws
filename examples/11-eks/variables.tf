variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfref-eks"
}

variable "kubernetes_version" {
  description = "Kubernetes minor version."
  type        = string
  default     = "1.37"
}

variable "allowed_cidrs" {
  description = "Networks that may reach the Kubernetes API. Null allows only your current public IP."
  type        = list(string)
  default     = null
}
