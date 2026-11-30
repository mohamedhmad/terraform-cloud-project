variable "aws_region" {
  description = "Région AWS."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Préfixe de nommage."
  type        = string
  default     = "cloud5"
}

variable "owner" {
  description = "Responsable (tag Owner)."
  type        = string
  default     = "mohamed"
}

variable "github_repository" {
  description = "Dépôt GitHub autorisé à assumer le rôle, au format owner/repo."
  type        = string
  default     = "none/none"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "Format attendu : owner/repo."
  }
}

variable "create_oidc_provider" {
  description = "Créer le fournisseur OIDC GitHub (false s'il existe déjà dans le compte)."
  type        = bool
  default     = true
}

variable "create_pipeline_role" {
  description = "Créer le fournisseur OIDC et le rôle IAM du pipeline (false sur AWS Academy)."
  type        = bool
  default     = true
}
