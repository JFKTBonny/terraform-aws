variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "vpc_id" {
  description = "VPC to create the security group in."
  type        = string
}

variable "subnet_id" {
  description = "Subnet to launch in."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type. The matching arm64 or x86_64 AMI is selected automatically."
  type        = string
  default     = "t4g.micro"
}

variable "associate_public_ip" {
  description = "Assign a public IP. Needed for SSM in a public subnet without NAT."
  type        = bool
  default     = false
}

variable "ingress_rules" {
  description = "Inbound TCP rules, keyed by a short description. Empty means nothing can connect in."
  type = map(object({
    port = number
    cidr = string
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.ingress_rules) : !(r.port == 22 && r.cidr == "0.0.0.0/0")])
    error_message = "Refusing to open SSH to the whole internet. Use SSM Session Manager, or restrict the CIDR."
  }
}

variable "user_data" {
  description = "Boot script. Changing it replaces the instance."
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root disk size in GiB."
  type        = number
  default     = 8
}
