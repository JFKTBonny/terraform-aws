variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfmod-alb"
}

variable "certificate_arn" {
  description = "ACM certificate in the same region. Leave empty to serve plain HTTP."
  type        = string
  default     = null
}
