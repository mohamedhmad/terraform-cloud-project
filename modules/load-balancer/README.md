# Module `load-balancer`

Application Load Balancer public, Target Group avec health check, listener HTTP et listener HTTPS optionnel (si `certificate_arn` est fourni, HTTP redirige en 301 vers HTTPS).

## Entrées

| Nom | Type | Défaut |
|---|---|---|
| project_name / environment | string | - |
| vpc_id | string | - |
| public_subnet_ids | list(string) | - (≥ 2, validé) |
| alb_sg_id | string | - |
| app_port | number | 80 |
| health_check_path | string | "/" |
| certificate_arn | string | null |
| enable_deletion_protection | bool | false |

## Sorties

`alb_dns_name`, `alb_arn`, `alb_arn_suffix`, `target_group_arn`, `target_group_arn_suffix`.
