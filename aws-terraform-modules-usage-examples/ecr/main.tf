# terraform-aws-modules/ecr: a private image registry that scans images and removes
# old ones. 0.10 USD per GB and month.
#
#   URL=$(terraform output -raw repository_url)
#   aws ecr get-login-password | docker login --username AWS --password-stdin "${URL%%/*}"
#   docker build -t "$URL:1.0.0" . && docker push "$URL:1.0.0"

module "ecr" {
  source  = "terraform-aws-modules/ecr/aws"
  version = "~> 3.0"

  repository_name = var.name

  # A tag always means the same image. Use new tags instead of "latest".
  repository_image_tag_mutability = "IMMUTABLE"
  repository_image_scan_on_push   = true

  # Deletes the repository with its images. Demo only.
  repository_force_delete = true

  # Who may pull, and who may push. Within one account, IAM policies are enough;
  # this is mainly for sharing with other accounts.
  repository_read_access_arns       = var.pull_arns
  repository_read_write_access_arns = var.push_arns
  attach_repository_policy          = length(concat(var.pull_arns, var.push_arns)) > 0

  repository_lifecycle_policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Remove untagged images after a week"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2 # "any" must have the highest number
        description  = "Keep the last 30 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 30
        }
        action = { type = "expire" }
      },
    ]
  })
}

output "repository_url" {
  value = module.ecr.repository_url
}
