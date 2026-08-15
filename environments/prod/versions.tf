terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Separate state key from dev. Replace `bucket` with the state_bucket_name output
  # from the bootstrap layer.
  backend "s3" {
    bucket         = "tfstate-CHANGEME-123456789012"
    key            = "network-foundation/prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-locks"
    encrypt        = true
  }
}
