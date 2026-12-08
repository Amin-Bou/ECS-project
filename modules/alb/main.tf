resource "aws_alb" "alb" {
  name               = "alb-test"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_sg_id]
  subnets            = [var.subnet_public_1_id, var.subnet_public_2_id]

  enable_deletion_protection = false

  # access_logs {
  #   bucket  = var.s3_bucket_id
  #   prefix  = "(source path - not name)"
  #   enabled = true
  # }

  tags = {
    Environment = "test"
  }
}


#LISTENERS

resource "aws_alb_listener" "listener_tg" {
  load_balancer_arn = aws_alb.alb.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"
  certificate_arn   = var.acm_validation_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_alb_target_group.alb_tg.arn
  }
}

resource "aws_alb_listener" "listener_redirect" {
  load_balancer_arn = aws_alb.alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

#TARGET GROUP

resource "aws_alb_target_group" "alb_tg" {
  name        = "ALB-Target-Group"
  target_type = "ip"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id

  lifecycle {
    create_before_destroy = true
  }
}