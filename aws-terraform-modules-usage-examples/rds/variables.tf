variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfmod-rds"
}

variable "production" {
  description = "Standby in a second AZ, deletion protection and a final snapshot."
  type        = bool
  default     = false
}
