variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "vpc_id" {
  description = "VPC of the tasks."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets with outbound internet (NAT), needed to pull images."
  type        = list(string)
}

variable "target_group_arn" {
  description = "Load balancer target group (target_type = ip)."
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group of the load balancer, the only allowed client."
  type        = string
}

variable "image" {
  description = "Container image. Pin a version or digest rather than latest."
  type        = string
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 80
}

variable "cpu_architecture" {
  description = "ARM64 is about 20% cheaper. Must match how the image was built."
  type        = string
  default     = "ARM64"

  validation {
    condition     = contains(["ARM64", "X86_64"], var.cpu_architecture)
    error_message = "Must be ARM64 or X86_64."
  }
}

variable "cpu" {
  description = "CPU units (1024 = 1 vCPU)."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory in MiB. Fargate only accepts certain CPU and memory pairs, e.g. 256/512, 512/1024, 1024/2048."
  type        = number
  default     = 512
}

variable "environment" {
  description = "Plain environment variables. Visible in the console, so never put secrets here."
  type        = map(string)
  default     = {}
}

variable "task_policies" {
  description = "IAM policy documents (JSON) for the application, keyed by name."
  type        = map(string)
  default     = {}
}

variable "min_tasks" {
  description = "Minimum number of tasks."
  type        = number
  default     = 1
}

variable "max_tasks" {
  description = "Maximum number of tasks."
  type        = number
  default     = 4

  validation {
    condition     = var.max_tasks >= var.min_tasks
    error_message = "max_tasks must be at least min_tasks."
  }
}

variable "cpu_target_percent" {
  description = "Add or remove tasks to keep average CPU near this value."
  type        = number
  default     = 60
}

variable "container_insights" {
  description = "Detailed container metrics (billed as custom metrics)."
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "How long to keep container logs."
  type        = number
  default     = 14
}
