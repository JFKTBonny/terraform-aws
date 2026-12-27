variable "region" {
  description = "AWS region to deploy to."
  type        = string
  default     = "us-east-1"
}

variable "image" {
  description = "Container image of the application."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:stable"
}
