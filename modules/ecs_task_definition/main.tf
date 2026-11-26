# ECS task definition

resource "aws_ecs_task_definition" "tc_task_def" {
  family                   = "threat-composter-task-def"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"

  # Task-level resources
  cpu    = 256  
  memory = 512  

  # IAM roles
  execution_role_arn = var.task_exec_role_arn
  # task_role_arn      = app doesn't call to AWS so not needed

  # Container definitions
  container_definitions = jsonencode([
    {
      name      = "tc-app"
      image     = "${var.repository_url}:latest"
      essential = true

      portMappings = [
        {
          containerPort = 3000
          # hostPort      = 8080
          protocol      = "tcp"
        }
      ]

      # Logging
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.tc_app.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "app"
        }
      }

    
      # Health check
      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:3000/health || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = {
    Name = "threat-composer-task-def"
  }
}

# CloudWatch log group
resource "aws_cloudwatch_log_group" "tc_app" {
  name              = "/ecs/threatcomposer"
  retention_in_days = 30

  tags = {
    Name = "logs-threat-composer-app"
  }
}