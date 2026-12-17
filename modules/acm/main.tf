resource "aws_acm_certificate" "alb_cert" {
  domain_name       = "ecs.aminbourenane.com"
  validation_method = "DNS"

  tags = {
    Environment = "test-ecs-acm"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "CNAME_validation" {
  for_each = {
    for dvo in aws_acm_certificate.alb_cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = var.route53_zone_id
}

resource "aws_acm_certificate_validation" "acm_validation" {
  certificate_arn         = aws_acm_certificate.alb_cert.arn
  validation_record_fqdns = [for record in aws_route53_record.CNAME_validation : record.fqdn]
}
