variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "cidr_block" {
  description = "IPv4 range of the VPC. Avoid overlaps with networks you may later peer with."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0)) && try(tonumber(split("/", var.cidr_block)[1]) >= 16 && tonumber(split("/", var.cidr_block)[1]) <= 24, false)
    error_message = "Must be a valid IPv4 CIDR between /16 and /24."
  }
}

variable "az_count" {
  description = "How many Availability Zones to spread subnets over."
  type        = number
  default     = 2

  validation {
    condition     = contains([2, 3, 4], var.az_count)
    error_message = "Must be 2, 3 or 4 (load balancers and RDS need at least two)."
  }
}

variable "nat_gateway_mode" {
  description = <<-EOT
    Outbound internet for private subnets. Each NAT gateway costs about 33 USD/month plus traffic.
      none   - no outbound internet
      single - one shared NAT (cheap, but a single AZ failure cuts outbound traffic)
      per_az - one per AZ (highly available)
  EOT
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "single", "per_az"], var.nat_gateway_mode)
    error_message = "Must be none, single or per_az."
  }
}

variable "enable_flow_logs" {
  description = "Record all VPC traffic metadata to CloudWatch Logs (billed per GB)."
  type        = bool
  default     = false
}

variable "flow_logs_retention_days" {
  description = "How long to keep flow logs."
  type        = number
  default     = 30
}

variable "public_subnet_tags" {
  description = "Extra tags for public subnets. EKS finds subnets for load balancers by tag, see examples/11-eks."
  type        = map(string)
  default     = {}
}

variable "private_subnet_tags" {
  description = "Extra tags for private subnets."
  type        = map(string)
  default     = {}
}
