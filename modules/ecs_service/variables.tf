variable "cluster_id" {
  description = "ID of the ECS cluster"
  type        = string
}

variable "task_definition_arn" {
  description = "ARN of task definition"
  type        = string
}

variable "target_group_arn" {
  description = "ARN of target group"
  type        = string
}

variable "subnet_private_1_id" {
  description = "ID of private subnet 1"
  type        = string
}

variable "subnet_private_2_id" {
  description = "ID of private subnet 2"
  type        = string
}

variable "ecs_task_sg_id" {
  description = "the ID of the security group of the task definition"
  type        = string
}