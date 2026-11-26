variable "aws_region" {
  description = "Specify the region you would like to use"
  type        = string
}

variable "ecr_rep_name" {
  description = "name of ecr repository"
  type        = string
}

variable "cidr_range_vpc" {
  description = "CIDR range for your vpc"
  type        = string
}

variable "cidr_subnet_public_1" {
  description = "CIDR range for first public subnet"
  type        = string
}

variable "cidr_subnet_public_2" {
  description = "CIDR range for second public subnet"
  type        = string
}

variable "cidr_subnet_private_1" {
  description = "CIDR range for first private subnet"
  type        = string
}

variable "cidr_subnet_private_2" {
  description = "CIDR range for second private subnet"
  type        = string
}

variable "az1" {
  description = "Region of first AZ"
  type        = string
}

variable "az2" {
  description = "Region of second AZ"
  type        = string
}



