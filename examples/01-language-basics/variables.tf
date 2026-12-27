variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Must be dev, staging or prod."
  }
}

variable "app_version" {
  description = "Version to release."
  type        = string
  default     = "1.0.0"
}

variable "extra_tags" {
  description = "Tags added to (or overriding) the defaults."
  type        = map(string)
  default     = {}
}

variable "services" {
  description = "Services to run. optional() attributes fall back to their default."
  type = map(object({
    port          = number
    public        = optional(bool, false)
    allowed_cidrs = optional(list(string), ["10.0.0.0/16"])
  }))
  default = {
    web    = { port = 80, public = true, allowed_cidrs = ["0.0.0.0/0"] }
    api    = { port = 3000 }
    worker = { port = 9000, allowed_cidrs = ["10.0.1.0/24", "10.0.2.0/24"] }
  }
}
