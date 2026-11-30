# Module `compute`

Launch Template (Amazon Linux 2023 via paramètre SSM, IMDSv2 obligatoire, EBS gp3 chiffré, user_data nginx) et Auto Scaling Group réparti sur les sous-réseaux privés applicatifs, rattaché au Target Group, avec health check ELB et politique Target Tracking sur le CPU.

La page Web affiche le hostname, l'ID d'instance, la zone et l'IP privée : en actualisant l'URL de l'ALB on observe la répartition.

## Entrées

| Nom | Type | Défaut |
|---|---|---|
| instance_type | string | t3.micro (validé) |
| app_subnet_ids | list(string) | - (≥ 2) |
| app_sg_id, instance_profile_name, target_group_arn | string | - |
| min_size | number | 2 (≥ 2, validé) |
| max_size | number | 4 |
| desired_capacity | number | 2 |
| cpu_target | number | 60 |
| tags | map(string) | {} |

## Sorties

`asg_name`, `launch_template_id`, `ami_id`.
