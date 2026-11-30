output "alb_url" {
  description = "URL publique de l'application."
  value       = "http://${module.load_balancer.alb_dns_name}"
}

output "vpc_id" {
  description = "ID du VPC."
  value       = module.network.vpc_id
}

output "asg_name" {
  description = "Nom de l'Auto Scaling Group."
  value       = module.compute.asg_name
}

output "target_group_arn" {
  description = "ARN du Target Group."
  value       = module.load_balancer.target_group_arn
}

output "db_endpoint" {
  description = "Endpoint RDS (privé)."
  value       = module.database.db_endpoint
}

output "db_secret_arn" {
  description = "Secret Secrets Manager du mot de passe RDS."
  value       = module.database.db_secret_arn
}

output "bucket_name" {
  description = "Bucket S3 applicatif."
  value       = module.storage.bucket_name
}
