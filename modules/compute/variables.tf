variable "project_name" {
  description = "Préfixe de nommage des ressources."
  type        = string
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^t3\\.|^t3a\\.|^t2\\.|^m5\\.|^m6i\\.", var.instance_type))
    error_message = "Familles autorisées : t2, t3, t3a, m5, m6i."
  }
}

variable "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs (au moins deux AZ)."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_ids) >= 2
    error_message = "Au moins deux sous-réseaux applicatifs sont requis."
  }
}

variable "app_sg_id" {
  description = "Security Group des instances."
  type        = string
}

variable "instance_profile_name" {
  description = "Profil d'instance IAM."
  type        = string
}

variable "target_group_arn" {
  description = "Target Group de l'ALB."
  type        = string
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 2
    error_message = "min_size doit être au moins 2 pour la haute disponibilité."
  }
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Capacité souhaitée."
  type        = number
  default     = 2
}

variable "cpu_target" {
  description = "Cible d'utilisation CPU (%) de la politique d'Auto Scaling."
  type        = number
  default     = 60
}

variable "tags" {
  description = "Tags propagés aux instances de l'ASG."
  type        = map(string)
  default     = {}
}
