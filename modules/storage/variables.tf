variable "project_name" {
  description = "Préfixe de nommage des ressources."
  type        = string
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string
}

variable "log_retention_days" {
  description = "Durée de conservation des journaux sous logs/ (jours)."
  type        = number
  default     = 90

  validation {
    condition     = var.log_retention_days > 30
    error_message = "log_retention_days doit être supérieur à 30 (transition STANDARD_IA à 30 jours)."
  }
}

variable "force_destroy" {
  description = "Autorise la suppression du bucket non vide (dev/test uniquement)."
  type        = bool
  default     = false
}

variable "lab_mode" {
  description = "Compte AWS Academy : création du bucket par l'AWS CLI (s3:GetObjectLockConfiguration refusé)."
  type        = bool
  default     = false
}
