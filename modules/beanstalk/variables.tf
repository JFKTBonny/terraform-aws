variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "source_dir" {
  description = "Directory with the application source. It is zipped and deployed as is."
  type        = string
}

variable "platform" {
  description = <<-EOT
    Language and version as AWS names it, e.g. "Python 3.13", "Node.js 24", "Corretto 21", "PHP 8.4" or "Docker".
    List them with: aws elasticbeanstalk list-available-solution-stacks
  EOT
  type        = string
}

variable "vpc_id" {
  description = "VPC of the environment."
  type        = string
}

variable "load_balanced" {
  description = "true: load balancer and auto scaling. false: one public server, cheap but with downtime during updates."
  type        = bool
  default     = true
}

variable "instance_subnet_ids" {
  description = "Subnets for the servers: private ones with NAT when load balanced, public ones otherwise."
  type        = list(string)
}

variable "load_balancer_subnet_ids" {
  description = "Public subnets in at least two AZs. Required when load balanced."
  type        = list(string)
  default     = []

  validation {
    condition     = !var.load_balanced || length(var.load_balancer_subnet_ids) >= 2
    error_message = "A load balanced environment needs at least two load balancer subnets."
  }
}

variable "instance_type" {
  description = "EC2 instance type. Dependencies with compiled code must support its architecture (t4g is arm64)."
  type        = string
  default     = "t4g.micro"
}

variable "min_size" {
  description = "Minimum number of servers when load balanced."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of servers when load balanced."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= var.min_size
    error_message = "max_size must be at least min_size."
  }
}

variable "health_check_path" {
  description = "Path that answers 200 when the application is healthy. Used when load balanced."
  type        = string
  default     = "/"
}

variable "environment" {
  description = "Environment variables. Visible in the console, so never put secrets here."
  type        = map(string)
  default     = {}
}

variable "policies" {
  description = "IAM policy documents (JSON) for the application, keyed by name."
  type        = map(string)
  default     = {}
}

# Separate from certificate_arn for the same reason as in the alb module.
variable "enable_https" {
  description = "Serve HTTPS on 443 and redirect HTTP to it. Requires load_balanced and certificate_arn."
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_https || var.load_balanced
    error_message = "enable_https needs load_balanced = true, because the certificate lives on the load balancer."
  }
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

variable "maintenance_window" {
  description = "Weekly start of automatic platform updates, in UTC."
  type        = string
  default     = "Sun:03:00"

  validation {
    condition     = can(regex("^(Mon|Tue|Wed|Thu|Fri|Sat|Sun):([01][0-9]|2[0-3]):[0-5][0-9]$", var.maintenance_window))
    error_message = "Use Day:HH:MM, e.g. Sun:03:00."
  }
}

variable "log_retention_days" {
  description = "How long to keep logs."
  type        = number
  default     = 14
}
