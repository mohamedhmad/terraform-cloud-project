variable "project_name" {
  description = "Préfixe de nommage des ressources."
  type        = string
}

variable "environment" {
  description = "Nom de l'environnement (dev, test, prod)."
  type        = string
}

variable "aws_region" {
  description = "Région AWS (utilisée pour le nom du VPC endpoint S3)."
  type        = string
}

variable "vpc_cidr" {
  description = "Bloc CIDR principal du VPC."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr doit être un bloc CIDR IPv4 valide."
  }
}

variable "availability_zones" {
  description = "Zones de disponibilité utilisées (au moins deux)."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Au moins deux zones de disponibilité sont requises."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR des sous-réseaux publics (ALB, NAT), un par AZ."
  type        = list(string)
}

variable "app_subnet_cidrs" {
  description = "CIDR des sous-réseaux privés applicatifs, un par AZ."
  type        = list(string)
}

variable "db_subnet_cidrs" {
  description = "CIDR des sous-réseaux privés base de données, un par AZ."
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "Crée une NAT Gateway pour la sortie Internet des instances privées."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "true = une seule NAT partagée (économique), false = une NAT par AZ (haute dispo)."
  type        = bool
  default     = true
}
