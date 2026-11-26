# terraform {
#   backend "s3" {
#     bucket = "ecs-terraform-state-ab-2026"
#     key    = "terraform/state"
#  #region ommited:
#  #USE terraform init -backend-config="region=<your region>"
#     use_lockfile = true
#   }
# }
