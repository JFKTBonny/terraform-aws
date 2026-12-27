variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "vpc_id" {
  description = "VPC of the load balancer and its targets."
  type        = string
}

variable "vpc_cidr_block" {
  description = "VPC range, used to limit outbound traffic to targets."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets in at least two AZs: public ones for an internet-facing load balancer."
  type        = list(string)
}

variable "internal" {
  description = "Make the load balancer reachable only from inside the VPC."
  type        = bool
  default     = false
}

variable "allowed_cidrs" {
  description = "Who may connect to the load balancer."
  type        = set(string)
  default     = ["0.0.0.0/0"]
}

variable "target_port" {
  description = "Port the application listens on."
  type        = number
  default     = 80
}

variable "target_type" {
  description = "instance for EC2 Auto Scaling groups, ip for Fargate."
  type        = string
  default     = "instance"

  validation {
    condition     = contains(["instance", "ip"], var.target_type)
    error_message = "Must be instance or ip."
  }
}

variable "health_check_path" {
  description = "Path that answers 2xx/3xx when the application is healthy."
  type        = string
  default     = "/"
}

variable "deregistration_delay" {
  description = "Seconds to let in-flight requests finish before removing a target."
  type        = number
  default     = 30
}

# Separate from certificate_arn on purpose: a count can't depend on an ARN that
# is only known after apply, which is the case if you create both together.
variable "enable_https" {
  description = "Serve HTTPS on 443 and redirect HTTP to it. Requires certificate_arn."
  type        = bool
  default     = false
}

variable "certificate_arn" {
  description = "Issued ACM certificate in the same region."
  type        = string
  default     = null

  validation {
    condition     = !var.enable_https || var.certificate_arn != null
    error_message = "certificate_arn is required when enable_https is true."
  }
}

variable "deletion_protection" {
  description = "Block deletion of the load balancer. Turn on in production."
  type        = bool
  default     = false
}
