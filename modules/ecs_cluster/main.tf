resource "aws_ecs_cluster" "cluster" {
  name = "Threat-composer-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}
