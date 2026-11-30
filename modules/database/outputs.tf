output "db_endpoint" {
  description = "Point de terminaison RDS (résolu en IP privée uniquement)."
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "Port RDS."
  value       = aws_db_instance.this.port
}

output "db_identifier" {
  description = "Identifiant de l'instance RDS."
  value       = aws_db_instance.this.identifier
}

output "db_secret_arn" {
  description = "ARN du secret Secrets Manager contenant le mot de passe."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}
