resource "aws_route53_record" "alias_record_alb" {
  zone_id = aws_route53_zone.primary.zone_id
  name    = "ecs.aminbourenane.com"
  type    = "A"

  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_dns_zone
    evaluate_target_health = true
  }
}

resource "aws_route53_zone" "primary" {
  name = "aminbourenane.com"

  lifecycle {
    prevent_destroy = true
  }
}
