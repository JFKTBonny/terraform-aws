variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the resources."
  type        = string
  default     = "tfref-ecs"
}

variable "image" {
  description = "Image listening on port 80, available for arm64."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:stable"
}
