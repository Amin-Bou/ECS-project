resource "aws_ecr_repository" "backend_ecr" {
  name = var.ecr_rep_name

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  force_delete = true
}