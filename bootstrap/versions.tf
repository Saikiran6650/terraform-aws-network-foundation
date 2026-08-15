terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Deliberately no backend block.
  #
  # This is the chicken-and-egg layer: it creates the S3 bucket and DynamoDB table that every
  # other layer uses for remote state. It cannot itself use a backend that does not exist yet.
  #
  # Its state therefore stays local and is committed nowhere. That is acceptable because this
  # layer is applied roughly once per account and creates no secrets. If you need it to survive
  # a laptop rebuild, migrate it into the bucket it just created with `terraform init -migrate-state`
  # after the first apply. See README.md for the exact sequence.
}
