variable "region" {
  description = "AWS region for the state bucket, lock table and IAM resources."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = <<-EOT
    Globally unique name for the Terraform state bucket. S3 bucket names are global across all AWS
    accounts, so include something account-specific. Example: "tfstate-saikiran-1234567890".
  EOT
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "The state_bucket_name must be a valid S3 bucket name: 3-63 lowercase alphanumerics, hyphens or dots, not starting or ending with a separator."
  }
}

variable "lock_table_name" {
  description = "DynamoDB table used for Terraform state locking."
  type        = string
  default     = "terraform-state-locks"
}

variable "github_owner" {
  description = "GitHub account that owns the repositories allowed to assume the CI roles."
  type        = string
}

variable "github_repositories" {
  description = <<-EOT
    Repository names permitted to assume the CI roles, without the owner prefix.
    Each entry becomes a separate condition on the OIDC trust policy.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.github_repositories) > 0
    error_message = "At least one repository must be listed, otherwise the CI roles can never be assumed."
  }
}

variable "apply_branch" {
  description = "Branch from which the apply role may be assumed. Plan is allowed from any pull request; apply is restricted to this branch alone."
  type        = string
  default     = "main"
}

variable "create_github_oidc_provider" {
  description = <<-EOT
    Create the GitHub OIDC identity provider. An AWS account may only have one provider per URL,
    so set this to false if something else in the account already created it and pass the existing
    ARN via existing_github_oidc_provider_arn.
  EOT
  type        = bool
  default     = true
}

variable "existing_github_oidc_provider_arn" {
  description = "ARN of an existing GitHub OIDC provider, used when create_github_oidc_provider is false."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource this layer creates."
  type        = map(string)
  default = {
    Project   = "network-foundation"
    Layer     = "bootstrap"
    ManagedBy = "terraform"
  }
}
