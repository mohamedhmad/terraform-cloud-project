variable "project_name" {
  description = "Préfixe de nommage des ressources."
  type        = string
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string
}

variable "db_subnet_ids" {
  description = "Sous-réseaux privés DB (au moins deux AZ)."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_ids) >= 2
    error_message = "Un DB subnet group nécessite au moins deux sous-réseaux."
  }
}

variable "db_sg_id" {
  description = "Security Group de la base."
  type        = string
}

variable "db_instance_class" {
  description = "Classe d'instance RDS."
  type        = string
  default     = "db.t3.micro"

  validation {
    condition     = startswith(var.db_instance_class, "db.")
    error_message = "db_instance_class doit commencer par 'db.'."
  }
}

variable "engine_version" {
  description = "Version MySQL."
  type        = string
  default     = "8.0"
}

variable "allocated_storage" {
  description = "Stockage initial (Go)."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Stockage maximal en autoscaling (Go)."
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Nom de la base initiale."
  type        = string
  default     = "appdb"
}

variable "db_username" {
  description = "Utilisateur administrateur (le mot de passe est géré par Secrets Manager)."
  type        = string
  default     = "dbadmin"
}

variable "multi_az" {
  description = "Déploiement Multi-AZ (recommandé en prod)."
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Rétention des sauvegardes automatiques (jours)."
  type        = number
  default     = 1
}

variable "deletion_protection" {
  description = "Protection contre la suppression."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Ne pas créer de snapshot final à la destruction (dev/test)."
  type        = bool
  default     = true
}
