variable "project_name" {
  description = "Préfixe de nommage des ressources."
  type        = string
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC."
  type        = string
}

variable "public_subnet_ids" {
  description = "Sous-réseaux publics de l'ALB (au moins deux AZ)."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "L'ALB nécessite au moins deux sous-réseaux publics."
  }
}

variable "alb_sg_id" {
  description = "Security Group de l'ALB."
  type        = string
}

variable "app_port" {
  description = "Port des instances cibles."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Chemin du health check."
  type        = string
  default     = "/"
}

variable "certificate_arn" {
  description = "ARN d'un certificat ACM pour activer HTTPS (null = HTTP seul)."
  type        = string
  default     = null
}

variable "enable_deletion_protection" {
  description = "Protection contre la suppression (recommandé en prod)."
  type        = bool
  default     = false
}
