# Module `security`

Security Groups en chaîne (Internet → ALB → App → DB) et rôle IAM EC2 au moindre privilège.

- **sg-alb** : 80/443 depuis `allowed_http_cidrs`, sortie uniquement vers sg-app.
- **sg-app** : port applicatif uniquement depuis sg-alb ; sortie 80/443 (paquets, SSM) et 3306 vers sg-db.
- **sg-db** : 3306 uniquement depuis sg-app.
- **Rôle EC2** : `AmazonSSMManagedInstanceCore` (administration via Session Manager, aucun port SSH ouvert) + `s3:PutObject` limité à `logs/*` du bucket applicatif.

## Entrées

| Nom | Type | Défaut |
|---|---|---|
| project_name | string | - |
| environment | string | - |
| vpc_id | string | - |
| allowed_http_cidrs | list(string) | ["0.0.0.0/0"] |
| app_port | number | 80 |
| db_port | number | 3306 |
| app_bucket_arn | string | - |

## Sorties

`alb_sg_id`, `app_sg_id`, `db_sg_id`, `instance_profile_name`, `ec2_role_arn`.
