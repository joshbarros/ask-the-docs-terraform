output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "alb_url" {
  value = "http://${aws_lb.this.dns_name}"
}

output "rds_endpoint" {
  value = aws_db_instance.this.endpoint
}

output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.app.name
}

output "docs_bucket" {
  value = aws_s3_bucket.docs.bucket
}

output "openrouter_secret_arn" {
  value = aws_secretsmanager_secret.openrouter.arn
}
