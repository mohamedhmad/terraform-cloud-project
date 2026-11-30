output "state_bucket" {
  description = "Bucket du backend (variable GitHub TF_STATE_BUCKET)."
  value       = aws_s3_bucket.state.bucket
}

output "github_actions_role_arn" {
  description = "Rôle du pipeline (variable GitHub AWS_ROLE_ARN)."
  value       = var.create_pipeline_role ? aws_iam_role.gha[0].arn : null
}
