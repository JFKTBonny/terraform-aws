variable "name" {
  description = "Name prefix, unique per environment."
  type        = string
}

variable "production" {
  description = "Turns on the safety and availability features together: Multi-AZ database, deletion protection, longer backups and logs, flow logs, detailed metrics."
  type        = bool
}

variable "cidr_block" {
  description = "VPC range. Use a different one per environment."
  type        = string
}

variable "az_count" {
  description = "Availability Zones to use."
  type        = number
  default     = 2
}

variable "nat_gateway_mode" {
  description = "single or per_az. The tasks need outbound internet."
  type        = string
  default     = "single"

  validation {
    condition     = contains(["single", "per_az"], var.nat_gateway_mode)
    error_message = "Must be single or per_az."
  }
}

variable "certificate_arn" {
  description = "Existing ACM certificate. Null serves plain HTTP."
  type        = string
  default     = null
}

variable "image" {
  description = "Container image of the application."
  type        = string
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Path that answers 2xx/3xx when healthy."
  type        = string
  default     = "/"
}

variable "cpu" {
  description = "CPU units per task."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory per task in MiB."
  type        = number
  default     = 512
}

variable "min_tasks" {
  description = "Minimum number of tasks."
  type        = number
  default     = 1
}

variable "max_tasks" {
  description = "Maximum number of tasks."
  type        = number
  default     = 2
}

variable "database_instance_class" {
  description = "Database size."
  type        = string
  default     = "db.t4g.micro"
}
