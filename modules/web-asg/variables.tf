variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "vpc_id" {
  description = "VPC of the servers."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets to spread the servers over."
  type        = list(string)
}

variable "target_group_arn" {
  description = "Load balancer target group (target_type = instance)."
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group of the load balancer, the only allowed client."
  type        = string
}

variable "port" {
  description = "Port the application listens on."
  type        = number
  default     = 80
}

variable "instance_type" {
  description = "EC2 instance type. The matching arm64 or x86_64 AMI is selected automatically."
  type        = string
  default     = "t4g.micro"
}

variable "ami_id" {
  description = "Pin an AMI. Null follows the latest Amazon Linux 2023, so an apply after an AWS release rolls the fleet."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Boot script that installs and starts the application."
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root disk size in GiB."
  type        = number
  default     = 8
}

variable "min_size" {
  description = "Minimum number of servers."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of servers."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= var.min_size
    error_message = "max_size must be at least min_size."
  }
}

variable "cpu_target_percent" {
  description = "Add or remove servers to keep average CPU near this value."
  type        = number
  default     = 60
}
