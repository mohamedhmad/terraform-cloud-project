output "alb_sg_id" {
  description = "ID du Security Group de l'ALB."
  value       = aws_security_group.alb.id
}

output "app_sg_id" {
  description = "ID du Security Group applicatif."
  value       = aws_security_group.app.id
}

output "db_sg_id" {
  description = "ID du Security Group de la base."
  value       = aws_security_group.db.id
}

output "instance_profile_name" {
  description = "Nom du profil d'instance EC2."
  value       = local.create_iam ? aws_iam_instance_profile.ec2[0].name : var.existing_instance_profile_name
}

output "ec2_role_arn" {
  description = "ARN du rôle IAM créé pour les instances (null si profil existant)."
  value       = local.create_iam ? aws_iam_role.ec2[0].arn : null
}
