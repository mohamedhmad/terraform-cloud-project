# Estimation des coûts (région us-east-1, N. Virginia, tarifs à la demande)

Tarifs indicatifs AWS, à vérifier dans l'AWS Pricing Calculator. Hors offre gratuite.

## Ressources facturées — environnement dev

| Ressource | Quantité | Prix unitaire approx. | Par heure | Par mois (730 h) |
|---|---|---|---|---|
| NAT Gateway | 1 | 0,048 $/h + 0,048 $/Go traité | 0,048 $ | 35,0 $ |
| Application Load Balancer | 1 | 0,0252 $/h + LCU | 0,025 $ | 18,4 $ (+ LCU) |
| EC2 t3.micro | 2 | 0,0118 $/h | 0,024 $ | 17,2 $ |
| EBS gp3 8 Go | 2 | 0,0928 $/Go-mois | – | 1,5 $ |
| RDS db.t3.micro MySQL (mono-AZ) | 1 | 0,018 $/h | 0,018 $ | 13,1 $ |
| Stockage RDS gp3 20 Go | 1 | 0,133 $/Go-mois | – | 2,7 $ |
| IPv4 publiques (NAT + 2 nœuds ALB) | 3 | 0,005 $/h | 0,015 $ | 11,0 $ |
| Secrets Manager (mot de passe RDS) | 1 | 0,40 $/mois | – | 0,4 $ |
| S3 (état + bucket applicatif) | < 1 Go | 0,024 $/Go-mois | – | < 0,1 $ |
| **Total dev** | | | **≈ 0,13 – 0,15 $/h** | **≈ 100 – 110 $/mois** |

Ressources gratuites : VPC, sous-réseaux, tables de routage, Internet Gateway, Security Groups, IAM, endpoint S3 Gateway, Launch Template, Auto Scaling Group.

Une séance de démonstration de 2 à 3 heures coûte donc **moins de 0,50 $**, si l'environnement est détruit ensuite (`terraform destroy`). L'offre gratuite (750 h EC2 t3.micro et RDS db.t3.micro les 12 premiers mois sur les anciens comptes, ou crédits sur les nouveaux comptes) peut réduire encore ce montant.

## test et prod

| Environnement | Différences | Ordre de grandeur |
|---|---|---|
| test | identique à dev | ≈ 105 $/mois |
| prod | 2 NAT, 3 × t3.small, RDS db.t3.small Multi-AZ, rétention 7 j | ≈ 260 – 300 $/mois |

## Mesures de maîtrise

- Destruction de dev/test immédiatement après la démonstration.
- Une seule NAT hors prod ; endpoint S3 gratuit pour éviter le trafic S3 via la NAT.
- Instances t3.micro, RDS mono-AZ hors prod, `skip_final_snapshot` hors prod.
- Tags `Project / Environment / Owner / ManagedBy` sur toutes les ressources pour le suivi dans Cost Explorer.
- Recommandé : un AWS Budget avec alerte à 5 $.
