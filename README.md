# Terraform Cloud Project — Infrastructure AWS avec CI/CD

Plateforme Web hautement disponible sur AWS, décrite en modules Terraform réutilisables, déployable en **dev / test / prod**, avec un état distant chiffré et un pipeline GitHub Actions (fmt → init → validate → plan → apply contrôlé).

![Architecture](docs/architecture.png)

## 1. Architecture

| Composant | Détail |
|---|---|
| VPC | `10.20.0.0/16` (dev), 2 zones de disponibilité (us-east-1a / 3b) |
| Sous-réseaux publics | `10.20.1.0/24`, `10.20.2.0/24` — ALB, NAT Gateway |
| Sous-réseaux privés App | `10.20.11.0/24`, `10.20.12.0/24` — instances EC2 |
| Sous-réseaux privés DB | `10.20.21.0/24`, `10.20.22.0/24` — RDS, sans route Internet |
| Sortie contrôlée | NAT Gateway (1 en dev/test, 1 par AZ en prod) + endpoint S3 Gateway |
| Load Balancer | ALB public, Target Group + health check `/` |
| Calcul | Launch Template AL2023 (IMDSv2, EBS chiffré) + Auto Scaling Group 2–4 instances, Target Tracking CPU 60 % |
| Base de données | RDS MySQL 8.0, `publicly_accessible = false`, chiffrée, TLS obligatoire, mot de passe dans Secrets Manager |
| Stockage | S3 privé, versionné, chiffré, cycle de vie |
| État Terraform | S3 chiffré + versionné, verrouillage natif `use_lockfile`, une clé par environnement |
| CI/CD | GitHub Actions, authentification **OIDC** (aucune clé AWS stockée) |

Flux : Développeurs → GitHub → GitHub Actions → Terraform → AWS (réseau, ALB, Auto Scaling, RDS, S3).

## 2. Arborescence

```
terraform-cloud-project/
├── .github/workflows/terraform.yml   # pipeline CI/CD
├── bootstrap/                        # bucket d'état + rôle OIDC du pipeline (appliqué une fois)
├── modules/
│   ├── network/  security/  load-balancer/
│   └── compute/  database/  storage/
├── environments/{dev,test,prod}/     # un état et des variables par environnement
├── scripts/                          # automatisation Windows (installation, déploiement, tests, captures)
├── docs/                             # architecture, sécurité, coûts, résultats de tests, captures
├── terraform.tfvars.example
├── README.md
└── LICENSE
```

## 3. Prérequis

- Compte AWS avec un utilisateur/role administrateur pour le bootstrap.
- Terraform ≥ 1.10 (requis par `use_lockfile`), AWS CLI v2, Git, GitHub CLI.
  Sous Windows : `scripts\00-install-tools.ps1` (winget).
- Un compte GitHub.

## 4. Authentification sans secret en clair

- **Poste local** : `aws login` (ou `aws configure sso`, ou à défaut `aws configure`). Les identifiants restent dans le profil AWS CLI de l'utilisateur, jamais dans le dépôt.
- **Pipeline** : fédération d'identité OIDC GitHub → rôle IAM `cloud5-github-actions`, limité au dépôt (`repo:<owner>/<repo>:*`), à la région et aux services du projet. Aucun `AWS_ACCESS_KEY_ID` dans GitHub.
- **Base de données** : `manage_master_user_password = true`, le mot de passe est généré par AWS dans Secrets Manager.

Variables GitHub (non secrètes) : `AWS_ROLE_ARN`, `TF_STATE_BUCKET`.

## 5. Procédure

### 5.1 Bootstrap (une fois)

```bash
cd bootstrap
terraform init
terraform apply -var="github_repository=<owner>/terraform-cloud-project"
# noter state_bucket et github_actions_role_arn
```

### 5.2 Déploiement d'un environnement

```bash
cd environments/dev
terraform init -backend-config="bucket=<state_bucket>"
terraform fmt -check -recursive ../..
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output alb_url
```

### 5.3 Destruction

```bash
terraform destroy
```

Sous Windows, `scripts\run-all.ps1` enchaîne toutes les étapes (installation, authentification, bootstrap, dépôt GitHub, pipeline, tests, captures, destruction).

## 6. Modules

| Module | Rôle | Sorties principales |
|---|---|---|
| network | VPC, subnets, IGW, NAT, routage, endpoint S3 | `vpc_id`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids` |
| security | SG ALB/App/DB chaînés, rôle IAM EC2 (SSM + écriture logs) | `alb_sg_id`, `app_sg_id`, `db_sg_id`, `instance_profile_name` |
| load-balancer | ALB, Target Group, listeners HTTP/HTTPS | `alb_dns_name`, `target_group_arn` |
| compute | Launch Template, user_data, ASG, politique CPU | `asg_name`, `launch_template_id` |
| database | RDS MySQL, subnet group, parameter group TLS | `db_endpoint`, `db_secret_arn` |
| storage | S3 privé, versioning, chiffrement, cycle de vie | `bucket_name`, `bucket_arn` |

Chaque module contient `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf` et un `README.md`.

## 7. Variables principales

| Variable | dev | test | prod |
|---|---|---|---|
| aws_region | us-east-1 | us-east-1 | us-east-1 |
| vpc_cidr | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 |
| instance_type | t3.micro | t3.micro | t3.small |
| min / max / desired | 2 / 4 / 2 | 2 / 4 / 2 | 2 / 6 / 3 |
| db_instance_class | db.t3.micro | db.t3.micro | db.t3.small |
| db_multi_az | false | false | true |
| single_nat_gateway | true | true | false |

Outputs : `alb_url`, `vpc_id`, `asg_name`, `target_group_arn`, `db_endpoint`, `db_secret_arn`, `bucket_name`.

## 8. CI/CD

`.github/workflows/terraform.yml` :

1. **quality** (matrice dev/test/prod, sans accès Cloud) : checkout, setup-terraform, `fmt -check -recursive`, `init -backend=false`, `validate`.
2. **plan** : authentification OIDC, `init` avec le backend, `validate`, `plan -out=tfplan`, `show > plan.txt`, plan publié en artefact, résumé dans le job et commentaire sur la Pull Request.
3. **apply** : uniquement depuis `main`, en réutilisant **le plan exact** produit. `dev` s'applique automatiquement après merge ; `test` et `prod` passent par `workflow_dispatch` et une **approbation manuelle** (GitHub Environments avec relecteur obligatoire, déploiement limité à la branche `main`).

Exécuté à chaque Pull Request vers `main`.

## 9. Coûts et limites

Voir [docs/couts.md](docs/couts.md). Ordre de grandeur dev en us-east-1 : **≈ 0,15 $/h** (≈ 110 $/mois si laissé allumé). Postes principaux : NAT Gateway, ALB, RDS, EC2, IPv4 publiques. **Détruire l'environnement juste après la démonstration.**

Limites : HTTPS nécessite un domaine et un certificat ACM (`certificate_arn`) ; en dev une seule NAT (point unique de défaillance pour la sortie Internet, pas pour le service Web) ; RDS mono-AZ hors prod.

## 10. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| `Error acquiring the state lock` | Exécution concurrente ou interrompue | Attendre ; sinon `terraform force-unlock <ID>` |
| `Unsupported argument use_lockfile` | Terraform < 1.10 | Mettre à jour Terraform |
| Target Group `unhealthy` | nginx non installé (pas de sortie Internet) | Vérifier NAT + routes App ; consulter la console système de l'instance |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | Mauvais `github_repository` au bootstrap | Ré-appliquer le bootstrap avec `owner/repo` exact |
| `EntityAlreadyExists` OIDC provider | Fournisseur déjà présent | `-var="create_oidc_provider=false"` |
| `BucketNotEmpty` au destroy | Objets dans le bucket | `force_destroy = true` hors prod (déjà le cas) |
| `fmt -check` échoue | Code non formaté | `terraform fmt -recursive` puis commit |

Sécurité détaillée : [docs/securite.md](docs/securite.md). Résultats des tests : [docs/tests/](docs/tests/).
