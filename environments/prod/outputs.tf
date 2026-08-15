output "vpc_id" {
  description = "ID of the production VPC. Consumed by downstream stacks via a terraform_remote_state data source."
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR of the production VPC."
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs, ordered by availability zone."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs, ordered by availability zone."
  value       = module.vpc.private_subnet_ids
}

output "data_subnet_ids" {
  description = "Isolated data subnet IDs, for RDS and ElastiCache subnet groups."
  value       = module.vpc.data_subnet_ids
}

output "private_subnets_by_az" {
  description = "Map of availability zone to private subnet ID."
  value       = module.vpc.private_subnets_by_az
}

output "nat_public_ips" {
  description = "Source addresses the production private tier presents to the internet. These are what a third party would allowlist."
  value       = module.vpc.nat_public_ips
}

output "availability_zones" {
  description = "Availability zones this environment spans."
  value       = module.vpc.availability_zones
}
