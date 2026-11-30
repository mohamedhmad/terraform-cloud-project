locals {
  name = "${var.project_name}-${var.environment}"
}

data "aws_caller_identity" "current" {}

locals {
  # Le numéro de compte garantit l'unicité globale du nom
  bucket_name = "${local.name}-assets-${data.aws_caller_identity.current.account_id}"
  bucket_id   = var.lab_mode ? terraform_data.app_bucket[0].output : aws_s3_bucket.app[0].id
  bucket_arn  = "arn:aws:s3:::${local.bucket_id}"
}

resource "aws_s3_bucket" "app" {
  count         = var.lab_mode ? 0 : 1
  bucket        = local.bucket_name
  force_destroy = var.force_destroy
  tags          = { Name = "${local.name}-assets" }
}

# Mode laboratoire (AWS Academy) : l'API s3:GetObjectLockConfiguration est refusée,
# or la ressource aws_s3_bucket l'appelle à chaque lecture. Le bucket lui-même est
# donc créé/supprimé par l'AWS CLI ; toute sa configuration (versioning, chiffrement,
# blocage d'accès public, cycle de vie, politique) reste gérée par Terraform ci-dessous.
resource "terraform_data" "app_bucket" {
  count = var.lab_mode ? 1 : 0
  input = local.bucket_name

  provisioner "local-exec" {
    command = "aws s3api head-bucket --bucket ${self.input} 2>/dev/null || aws s3api create-bucket --bucket ${self.input} --region us-east-1"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "aws s3 rb s3://${self.input} --force"
  }
}

resource "aws_s3_bucket_public_access_block" "app" {
  bucket                  = local.bucket_id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "app" {
  bucket = local.bucket_id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "app" {
  bucket = local.bucket_id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app" {
  bucket = local.bucket_id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "app" {
  bucket = local.bucket_id

  rule {
    id     = "logs-expiration"
    status = "Enabled"
    filter {
      prefix = "logs/"
    }
    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
    expiration {
      days = var.log_retention_days
    }
  }

  rule {
    id     = "old-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.app]
}

# Refuser toute requête non chiffrée en transit
data "aws_iam_policy_document" "tls_only" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      local.bucket_arn,
      "${local.bucket_arn}/*",
    ]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "app" {
  bucket     = local.bucket_id
  policy     = data.aws_iam_policy_document.tls_only.json
  depends_on = [aws_s3_bucket_public_access_block.app]
}
