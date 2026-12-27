variable "bucket_name" {
  description = "Globally unique bucket name. Including the account ID is an easy way to get one."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "Use 3-63 lowercase letters, digits and hyphens (dots break TLS on virtual-hosted URLs)."
  }
}

variable "force_destroy" {
  description = "Let terraform destroy delete a bucket that still has objects. Keep false for real data."
  type        = bool
  default     = false
}

variable "versioning" {
  description = "Keep previous versions of overwritten and deleted objects."
  type        = bool
  default     = true
}

variable "noncurrent_version_expiration_days" {
  description = "Delete previous object versions after this many days."
  type        = number
  default     = 90
}

variable "kms_key_arn" {
  description = "Customer managed KMS key. Null uses S3-managed encryption (SSE-S3), which is free."
  type        = string
  default     = null
}

variable "policy_documents" {
  description = "Extra bucket policy documents (JSON) merged with the built-in TLS-only statement."
  type        = list(string)
  default     = []
}
