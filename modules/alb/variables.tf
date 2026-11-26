variable "alb_sg_id" {
  description = "the ID of the alb security group"
  type        = string
}

variable "subnet_public_1_id" {
  description = "the ID of the first public subnet"
  type        = string
}

variable "subnet_public_2_id" {
  description = "the ID of the second public subnet"
  type        = string
}

variable "vpc_id" {
  description = "the ID of the vpc"
  type        = string
}

variable "s3_bucket_id" {
  description = "the ID of the S3 bucket"
  type        = string
}

variable "acm_validation_arn" {
  description = "the ARN of the acm validation resource"
  type        = string
}
