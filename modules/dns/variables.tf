variable "alb_dns_name" {
  description = "needed to add a record for the alb"
  type        = string
}

variable "alb_dns_zone" {
  description = "needed to add a record for the alb"
  type        = string
}

variable "acm_arm" {
  description = "arm of acm certificate"
  type        = string
}
