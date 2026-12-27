variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "source_dir" {
  description = "Directory with the function code. It is zipped as is, so vendor dependencies into it."
  type        = string
}

variable "handler" {
  description = "Entry point as file.function."
  type        = string
  default     = "handler.handler"
}

variable "runtime" {
  description = "Lambda runtime."
  type        = string
  default     = "python3.13"
}

variable "memory_size" {
  description = "Memory in MB. CPU scales with it."
  type        = number
  default     = 256
}

variable "timeout" {
  description = "Seconds before the function is stopped. HTTP APIs give up after 30."
  type        = number
  default     = 10

  validation {
    condition     = var.timeout >= 1 && var.timeout <= 30
    error_message = "Must be between 1 and 30."
  }
}

variable "environment" {
  description = "Environment variables."
  type        = map(string)
  default     = {}
}

variable "policies" {
  description = "IAM policy documents (JSON) for the function, keyed by name."
  type        = map(string)
  default     = {}
}

variable "throttling_rate_limit" {
  description = "Sustained requests per second."
  type        = number
  default     = 50
}

variable "throttling_burst_limit" {
  description = "Short burst of concurrent requests allowed."
  type        = number
  default     = 100
}

variable "log_retention_days" {
  description = "How long to keep function and access logs."
  type        = number
  default     = 14
}
