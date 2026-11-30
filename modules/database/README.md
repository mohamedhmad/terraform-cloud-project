# Module `database`

Instance RDS MySQL 8.0 dans un DB subnet group privé, `publicly_accessible = false`, stockage chiffré, TLS obligatoire (`require_secure_transport`), accessible uniquement depuis le SG applicatif.

Le mot de passe administrateur n'existe nulle part dans le code : `manage_master_user_password = true` le fait générer et stocker par AWS dans Secrets Manager.

## Entrées

| Nom | Type | Défaut |
|---|---|---|
| db_subnet_ids | list(string) | - (≥ 2) |
| db_sg_id | string | - |
| db_instance_class | string | db.t3.micro |
| engine_version | string | 8.0 |
| allocated_storage / max_allocated_storage | number | 20 / 50 |
| db_name / db_username | string | appdb / dbadmin |
| multi_az | bool | false |
| backup_retention_period | number | 1 |
| deletion_protection | bool | false |
| skip_final_snapshot | bool | true |

## Sorties

`db_endpoint`, `db_port`, `db_identifier`, `db_secret_arn`.
