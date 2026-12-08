resource "aws_ecs_service" "tc_service" {
  name                              = "fargate_tc"
  launch_type                       = "FARGATE"
  cluster                           = var.cluster_id
  task_definition                   = var.task_definition_arn
  desired_count                     = 3
  health_check_grace_period_seconds = 90
  # ^^^ Allows the tasks to fully boot up 
  # iam_role        = aws_iam_role.foo.arn
  # depends_on      = [aws_iam_role_policy.foo]

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "tc-app"
    container_port   = 3000
  }

  network_configuration {
    subnets         = [var.subnet_private_1_id, var.subnet_private_2_id]
    security_groups = [var.ecs_task_sg_id]
  }

  force_new_deployment = true
}
