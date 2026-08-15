provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Environment = "prod"
      Project     = "network-foundation"
      ManagedBy   = "terraform"
      Repository  = "Saikiran6650/terraform-aws-network-foundation"
    }
  }
}

module "vpc" {
  # Same pinned version as dev. Promoting a module change means bumping this ref in a
  # pull request after it has already been applied in dev — the promotion is a diff,
  # not a redeploy of something different.
  source = "git::https://github.com/Saikiran6650/terraform-modules-library.git//modules/vpc?ref=v0.1.0"

  name               = var.name
  cidr_block         = var.cidr_block
  availability_zones = var.availability_zones

  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  data_subnet_cidrs    = var.data_subnet_cidrs

  enable_nat_gateway = true

  # One NAT gateway per availability zone. Egress in one zone then survives the loss
  # of another. Roughly $100/month at idle versus $33 for a shared gateway; that is the
  # price of not having a single AZ be a dependency for the entire environment.
  single_nat_gateway = false

  enable_flow_logs = true

  # Longer than dev because an investigation into a production network event may not
  # start within a week of the event.
  flow_logs_retention_days = 90

  enable_s3_endpoint       = true
  enable_dynamodb_endpoint = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = {
    Environment = "prod"
  }
}
