# Choix de sécurité

| Exigence | Mise en œuvre |
|---|---|
| ALB accepte HTTP/HTTPS depuis Internet | `sg-alb` : 80 et 443 depuis `allowed_http_cidrs` (0.0.0.0/0 par défaut), sortie limitée au `sg-app` |
| Instances : Web uniquement depuis l'ALB | `sg-app` : port 80 autorisé uniquement avec `referenced_security_group_id = sg-alb` ; instances sans IP publique, en sous-réseaux privés |
| DB : uniquement depuis l'App | `sg-db` : 3306 uniquement depuis `sg-app` ; `publicly_accessible = false` ; sous-réseaux DB sans aucune route vers Internet |
| Aucun secret dans Git | OIDC pour le pipeline, profil AWS CLI en local, mot de passe RDS géré par Secrets Manager, `.gitignore` excluant états, plans, clés et `*.auto.tfvars` |
| Accès administratif limité et justifié | Aucun port SSH ouvert, aucune paire de clés ; administration via **SSM Session Manager** (journalisé dans CloudTrail) grâce à `AmazonSSMManagedInstanceCore` |
| S3 sans accès public | Public Access Block (4 options), `BucketOwnerEnforced`, politique refusant les requêtes non TLS |
| Chiffrement | EBS chiffré, RDS `storage_encrypted`, TLS MySQL obligatoire (`require_secure_transport=1`), S3 SSE, état Terraform `encrypt = true` dans un bucket chiffré et versionné |
| IAM au moindre privilège | Rôle EC2 : SSM + `s3:PutObject` sur `logs/*` uniquement. Rôle pipeline : assumable seulement par ce dépôt GitHub via OIDC, limité à la région us-east-1, aux services gérés et aux rôles IAM préfixés `cloud5-` |
| Métadonnées d'instance | IMDSv2 obligatoire, hop limit 1 |
| ALB | `drop_invalid_header_fields = true`, politique TLS 1.3 si HTTPS |
| État Terraform | Bucket dédié, versionné, chiffré, privé, TLS obligatoire, verrouillage `use_lockfile`, une clé par environnement, `prevent_destroy` |
| Déploiement prod | Uniquement depuis `main`, approbation manuelle obligatoire (GitHub Environment `prod`), deletion protection ALB et RDS, snapshot final |
