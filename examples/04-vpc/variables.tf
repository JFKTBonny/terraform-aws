variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfref-vpc"
}

variable "az_count" {
  description = "Availability Zones to use."
  type        = number
  default     = 2
}

variable "nat_gateway_mode" {
  description = "none, single or per_az. NAT gateways are billed per hour."
  type        = string
  default     = "none"
}
