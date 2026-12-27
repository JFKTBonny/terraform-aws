variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfref-beanstalk"
}

variable "load_balanced" {
  description = "Add a load balancer, auto scaling and a NAT gateway."
  type        = bool
  default     = false
}
