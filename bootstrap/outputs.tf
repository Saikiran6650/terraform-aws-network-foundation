output "state_bucket_name" {
  description = "S3 bucket holding Terraform state. Use this in each environment's backend block."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_arn" {
  description = "ARN of the state bucket."
  value       = aws_s3_bucket.state.arn
}

output "lock_table_name" {
  description = "DynamoDB table used for state locking. Use this in each environment's backend block."
  value       = aws_dynamodb_table.locks.name
}

output "github_oidc_provider_arn" {
  description = "ARN of the GitHub OIDC identity provider, whether created here or supplied."
  value       = local.oidc_provider_arn
}

output "plan_role_arn" {
  description = "Role GitHub Actions assumes on pull requests. Set this as the AWS_PLAN_ROLE_ARN repository variable."
  value       = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  description = "Role GitHub Actions assumes on the protected branch. Set this as the AWS_APPLY_ROLE_ARN repository variable."
  value       = aws_iam_role.apply.arn
}

output "backend_config" {
  description = "Ready-to-paste backend configuration for an environment root module."
  value       = <<-EOT
    terraform {
      backend "s3" {
        bucket         = "${aws_s3_bucket.state.id}"
        key            = "network-foundation/<environment>/terraform.tfstate"
        region         = "${var.region}"
        dynamodb_table = "${aws_dynamodb_table.locks.name}"
        encrypt        = true
      }
    }
  EOT
}
