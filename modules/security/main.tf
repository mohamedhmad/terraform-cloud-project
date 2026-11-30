locals {
  name = "${var.project_name}-${var.environment}"
}

# ---------- Security Group ALB : HTTP/HTTPS depuis Internet ----------
resource "aws_security_group" "alb" {
  name        = "${local.name}-sg-alb"
  description = "ALB - HTTP/HTTPS depuis Internet"
  vpc_id      = var.vpc_id
  tags        = { Name = "${local.name}-sg-alb" }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each          = toset(var.allowed_http_cidrs)
  security_group_id = aws_security_group.alb.id
  description       = "HTTP"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each          = toset(var.allowed_http_cidrs)
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Vers les instances applicatives"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.app.id
}

# ---------- Security Group App : Web uniquement depuis l'ALB ----------
resource "aws_security_group" "app" {
  name        = "${local.name}-sg-app"
  description = "Instances applicatives - trafic Web depuis ALB uniquement"
  vpc_id      = var.vpc_id
  tags        = { Name = "${local.name}-sg-app" }
}

resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "HTTP depuis le SG ALB"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.alb.id
}

# Sortie HTTPS/HTTP (mises à jour paquets, SSM) via NAT / endpoint S3
resource "aws_vpc_security_group_egress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  description       = "HTTPS sortant (paquets, SSM)"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_http" {
  security_group_id = aws_security_group.app.id
  description       = "HTTP sortant (depots de paquets)"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "app_to_db" {
  security_group_id            = aws_security_group.app.id
  description                  = "Vers la base de donnees"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.db.id
}

# ---------- Security Group DB : uniquement depuis le SG App ----------
resource "aws_security_group" "db" {
  name        = "${local.name}-sg-db"
  description = "RDS - connexions depuis le SG applicatif uniquement"
  vpc_id      = var.vpc_id
  tags        = { Name = "${local.name}-sg-db" }
}

resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "MySQL depuis le SG applicatif"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.app.id
}

# ---------- IAM : rôle EC2 au moindre privilège ----------
# Si existing_instance_profile_name est fourni (ex. AWS Academy : LabInstanceProfile),
# aucun rôle n'est créé : les comptes de laboratoire interdisent iam:CreateRole.
locals {
  create_iam = var.existing_instance_profile_name == null
}

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2" {
  count              = local.create_iam ? 1 : 0
  name               = "${local.name}-role-ec2"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

# Accès administratif via SSM Session Manager (pas de SSH, pas de port 22 ouvert)
resource "aws_iam_role_policy_attachment" "ssm" {
  count      = local.create_iam ? 1 : 0
  role       = aws_iam_role.ec2[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Écriture limitée au préfixe logs/ du bucket applicatif
data "aws_iam_policy_document" "s3_logs" {
  statement {
    sid       = "WriteAppLogs"
    actions   = ["s3:PutObject"]
    resources = ["${var.app_bucket_arn}/logs/*"]
  }
}

resource "aws_iam_role_policy" "s3_logs" {
  count  = local.create_iam ? 1 : 0
  name   = "${local.name}-policy-s3-logs"
  role   = aws_iam_role.ec2[0].id
  policy = data.aws_iam_policy_document.s3_logs.json
}

resource "aws_iam_instance_profile" "ec2" {
  count = local.create_iam ? 1 : 0
  name  = "${local.name}-profile-ec2"
  role  = aws_iam_role.ec2[0].name
}
