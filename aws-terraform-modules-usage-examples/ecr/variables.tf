variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfmod-ecr"
}

variable "pull_arns" {
  description = "IAM ARNs that may pull images, e.g. from other accounts."
  type        = list(string)
  default     = []
}

variable "push_arns" {
  description = "IAM ARNs that may push and pull images."
  type        = list(string)
  default     = []
}
