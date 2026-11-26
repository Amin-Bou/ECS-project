output "alb_dns_name" {
  value = aws_alb.alb.dns_name
}

output "alb_dns_zone" {
  value = aws_alb.alb.zone_id
}

output "target_group_arn" {
  value = aws_alb_target_group.alb_tg.arn
}