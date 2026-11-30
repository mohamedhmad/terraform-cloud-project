# Aucune valeur sensible ici (le mot de passe RDS est géré par Secrets Manager)
aws_region                     = "us-east-1"
project_name                   = "cloud5"
environment                    = "dev"
owner                          = "mohamed"
vpc_cidr                       = "10.20.0.0/16"
instance_type                  = "t3.micro"
min_size                       = 2
max_size                       = 4
desired_capacity               = 2
db_instance_class              = "db.t3.micro"
db_multi_az                    = false
existing_instance_profile_name = "LabInstanceProfile" # compte AWS Academy : création de rôles IAM interdite
lab_mode                       = true                 # compte AWS Academy
