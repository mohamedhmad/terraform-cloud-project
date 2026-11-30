# Module `storage`

Bucket S3 pour ressources, journaux et sauvegardes : accès public entièrement bloqué, propriété `BucketOwnerEnforced` (ACL désactivées), versioning, chiffrement SSE-S3, politique refusant les requêtes non TLS, cycle de vie (logs → STANDARD_IA à 30 j puis expiration, anciennes versions supprimées à 30 j).

## Entrées

| Nom | Type | Défaut |
|---|---|---|
| project_name / environment | string | - |
| log_retention_days | number | 90 (> 30, validé) |
| force_destroy | bool | false |

## Sorties

`bucket_name`, `bucket_arn`.
