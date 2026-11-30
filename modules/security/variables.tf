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

variable "allowed_http_cidrs" {
  description = "CIDR autorisés à joindre l'ALB en HTTP/HTTPS."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "app_port" {
  description = "Port d'écoute de l'application."
  type        = number
  default     = 80

  validation {
    condition     = var.app_port > 0 && var.app_port < 65536
    error_message = "app_port doit être compris entre 1 et 65535."
  }
}

variable "db_port" {
  description = "Port de la base de données."
  type        = number
  default     = 3306
}

variable "app_bucket_arn" {
  description = "ARN du bucket S3 applicatif (écriture des journaux)."
  type        = string
}

variable "existing_instance_profile_name" {
  description = "Profil d'instance existant à utiliser au lieu d'en créer un (null = création du rôle au moindre privilège)."
  type        = string
  default     = null
}
