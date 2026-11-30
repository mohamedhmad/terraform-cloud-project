# Aucune valeur sensible ici
aws_region                     = "us-east-1"
project_name                   = "cloud5"
environment                    = "prod"
owner                          = "mohamed"
vpc_cidr                       = "10.40.0.0/16"
single_nat_gateway             = false
instance_type                  = "t3.small"
min_size                       = 2
max_size                       = 6
desired_capacity               = 3
db_instance_class              = "db.t3.small"
db_multi_az                    = true
existing_instance_profile_name = "LabInstanceProfile" # compte AWS Academy : création de rôles IAM interdite
lab_mode                       = true                 # compte AWS Academy
