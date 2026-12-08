module "acm" {
  source          = "./acm"
  route53_zone_id = module.dns.route53_zone_id
}

module "alb" {
  source             = "./alb"
  alb_sg_id          = module.security_groups.alb_sg_id
  subnet_public_1_id = module.networking.subnet_public_1_id
  subnet_public_2_id = module.networking.subnet_public_2_id
  vpc_id             = module.networking.vpc_id
  s3_bucket_id       = module.backend.s3_bucket_id
  acm_validation_arn = module.acm.acm_validation_arn
}

module "ecr" {
  source       = "./ecr"
  ecr_rep_name = var.ecr_rep_name
}

module "ecs_cluster" {
  source = "./ecs_cluster"
}

module "ecs_service" {
  source              = "./ecs_service"
  cluster_id          = module.ecs_cluster.cluster_id
  task_definition_arn = module.ecs_task_definition.task_definition_arn
  target_group_arn    = module.alb.target_group_arn
  subnet_private_1_id = module.networking.subnet_private_1_id
  subnet_private_2_id = module.networking.subnet_private_2_id
  ecs_task_sg_id      = module.security_groups.ecs_task_sg_id
  depends_on          = [module.alb]
}

module "ecs_task_definition" {
  source             = "./ecs_task_definition"
  aws_region         = var.aws_region
  task_exec_role_arn = module.IAM.task_exec_role_arn
  repository_url     = module.ecr.repository_url
}

module "IAM" {
  source = "./IAM"
}

module "networking" {
  source                = "./networking"
  cidr_range_vpc        = var.cidr_range_vpc
  cidr_subnet_public_1  = var.cidr_subnet_public_1
  cidr_subnet_public_2  = var.cidr_subnet_public_2
  cidr_subnet_private_1 = var.cidr_subnet_private_1
  cidr_subnet_private_2 = var.cidr_subnet_private_2
  az1                   = var.az1
  az2                   = var.az2
}

module "security_groups" {
  source         = "./security_groups"
  vpc_id         = module.networking.vpc_id
  cidr_range_vpc = var.cidr_range_vpc

}

module "backend" {
  source = "./backend"
}

module "dns" {
  source       = "./dns"
  alb_dns_name = module.alb.alb_dns_name
  alb_dns_zone = module.alb.alb_dns_zone
}