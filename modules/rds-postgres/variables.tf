variable "name" {
  description = "Name prefix for every resource in this module."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.name))
    error_message = "Use 3-24 characters: lowercase letters, digits and hyphens, starting with a letter. (AWS caps some names at 32, so this leaves room for suffixes.)"
  }
}

variable "vpc_id" {
  description = "VPC of the database."
  type        = string
}

variable "subnet_ids" {
  description = "Isolated subnets in at least two AZs."
  type        = list(string)
}

# A map rather than a list: the keys are known while planning even when the
# security group IDs are not, which is what for_each needs.
variable "client_security_group_ids" {
  description = "Security groups allowed to connect, keyed by a label, e.g. { app = module.app.security_group_id }."
  type        = map(string)
  default     = {}
}

variable "engine_version" {
  description = "PostgreSQL major version. Minor upgrades are automatic."
  type        = string
  default     = "17"

  validation {
    condition     = can(regex("^[0-9]{2}$", var.engine_version))
    error_message = "Use the major version only, e.g. 17."
  }
}

variable "instance_class" {
  description = "Database size."
  type        = string
  default     = "db.t4g.micro"
}

variable "database_name" {
  description = "Database created at launch."
  type        = string
  default     = "app"
}

variable "username" {
  description = "Master user name."
  type        = string
  default     = "app_admin"
}

variable "allocated_storage" {
  description = "Initial disk size in GiB."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "The disk grows automatically up to this size in GiB."
  type        = number
  default     = 100
}

variable "multi_az" {
  description = "Keep a standby in another AZ with automatic failover. Doubles the cost."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Days of point-in-time recovery. 0 disables backups."
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Block deletion. To destroy on purpose, apply with false first."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Delete without a last snapshot. Only for throwaway environments."
  type        = bool
  default     = false
}
