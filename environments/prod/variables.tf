variable "aws_region" {
  description = "Région de déploiement."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Préfixe de nommage (<projet>-<environnement>-<ressource>)."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,12}$", var.project_name))
    error_message = "project_name : 3 à 12 caractères minuscules, chiffres ou tirets."
  }
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}

variable "owner" {
  description = "Responsable des ressources (tag Owner)."
  type        = string
}

variable "vpc_cidr" {
  description = "Bloc réseau principal (/16 attendu)."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr doit être un CIDR IPv4 /16 valide."
  }
}

variable "single_nat_gateway" {
  description = "Une seule NAT partagée (true) ou une par AZ (false)."
  type        = bool
  default     = true
}

variable "allowed_http_cidrs" {
  description = "CIDR autorisés à joindre l'ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "Certificat ACM pour HTTPS (optionnel)."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= 2 && var.max_size <= 10
    error_message = "max_size doit être compris entre 2 et 10."
  }
}

variable "desired_capacity" {
  description = "Nombre d'instances souhaité."
  type        = number
  default     = 2
}

variable "db_instance_class" {
  description = "Classe RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  description = "RDS Multi-AZ."
  type        = bool
  default     = false
}

variable "existing_instance_profile_name" {
  description = "Profil d'instance existant (AWS Academy : LabInstanceProfile). null = rôle dédié créé par Terraform."
  type        = string
  default     = null
}

variable "lab_mode" {
  description = "Compte AWS Academy Learner Lab (contournement des API S3 refusées)."
  type        = bool
  default     = false
}
