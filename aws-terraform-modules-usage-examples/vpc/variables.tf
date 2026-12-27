variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfmod-vpc"
}

variable "enable_nat_gateway" {
  description = "Give private subnets outbound internet access."
  type        = bool
  default     = true
}

variable "high_availability" {
  description = "One NAT gateway per AZ instead of a single shared one."
  type        = bool
  default     = false
}
