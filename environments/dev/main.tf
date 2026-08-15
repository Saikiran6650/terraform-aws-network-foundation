provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Environment = "dev"
      Project     = "network-foundation"
      ManagedBy   = "terraform"
      Repository  = "Saikiran6650/terraform-aws-network-foundation"
    }
  }
}

module "vpc" {
  # Pinned to an immutable tag rather than a branch. A branch source means a plan can change
  # because someone else pushed to the module repository, which makes plans unreproducible.
  source = "git::https://github.com/Saikiran6650/terraform-modules-library.git//modules/vpc?ref=v0.1.0"

  name               = var.name
  cidr_block         = var.cidr_block
  availability_zones = var.availability_zones

  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  data_subnet_cidrs    = var.data_subnet_cidrs

  enable_nat_gateway = true

  # Dev accepts the availability trade-off for roughly two thirds off the NAT bill.
  # An AZ failure takes out egress for the whole environment; in dev that is an
  # inconvenience rather than an incident.
  single_nat_gateway = true

  enable_flow_logs         = true
  flow_logs_retention_days = 7

  enable_s3_endpoint       = true
  enable_dynamodb_endpoint = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = {
    Environment = "dev"
  }
}
