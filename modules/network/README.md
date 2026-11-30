# Module `network`

Crée le VPC multi-AZ : sous-réseaux publics, privés applicatifs et privés base de données, Internet Gateway, NAT Gateway (sortie contrôlée), tables de routage et endpoint S3 de type Gateway.

Les sous-réseaux DB n'ont aucune route vers Internet.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| project_name | string | - | Préfixe de nommage |
| environment | string | - | dev / test / prod |
| aws_region | string | - | Région (endpoint S3) |
| vpc_cidr | string | - | CIDR du VPC (validé) |
| availability_zones | list(string) | - | ≥ 2 AZ (validé) |
| public_subnet_cidrs | list(string) | - | Un CIDR par AZ |
| app_subnet_cidrs | list(string) | - | Un CIDR par AZ |
| db_subnet_cidrs | list(string) | - | Un CIDR par AZ |
| enable_nat_gateway | bool | true | Crée la NAT |
| single_nat_gateway | bool | true | Une NAT partagée (true) ou une par AZ (false) |

## Sorties

`vpc_id`, `vpc_cidr`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids`, `nat_gateway_ids`.

## Exemple

```hcl
module "network" {
  source              = "../../modules/network"
  project_name        = "cloud5"
  environment         = "dev"
  aws_region          = "us-east-1"
  vpc_cidr            = "10.20.0.0/16"
  availability_zones  = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs = ["10.20.1.0/24", "10.20.2.0/24"]
  app_subnet_cidrs    = ["10.20.11.0/24", "10.20.12.0/24"]
  db_subnet_cidrs     = ["10.20.21.0/24", "10.20.22.0/24"]
}
```
