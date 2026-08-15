terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Each environment has its own state file under a distinct key. A mistake while working on
  # dev therefore cannot corrupt or lock prod, and the two can be applied concurrently.
  #
  # Replace `bucket` with the state_bucket_name output from the bootstrap layer. This is the
  # only value in the repository that must be edited after bootstrapping.
  backend "s3" {
    bucket         = "tfstate-CHANGEME-123456789012"
    key            = "network-foundation/dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-locks"
    encrypt        = true
  }
}
