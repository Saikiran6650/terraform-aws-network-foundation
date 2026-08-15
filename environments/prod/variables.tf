variable "region" {
  description = "AWS region for this environment."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the VPC and its child resources."
  type        = string
  default     = "network-prod"
}

variable "cidr_block" {
  description = "VPC CIDR. Deliberately non-overlapping with dev so the two can be peered or attached to a Transit Gateway later."
  type        = string
  default     = "10.20.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones to span. Three zones so the loss of one leaves a majority intact."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs, one per availability zone."
  type        = list(string)
  default     = ["10.20.0.0/20", "10.20.16.0/20", "10.20.32.0/20"]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs, one per availability zone."
  type        = list(string)
  default     = ["10.20.64.0/20", "10.20.80.0/20", "10.20.96.0/20"]
}

variable "data_subnet_cidrs" {
  description = "Isolated data subnet CIDRs, one per availability zone."
  type        = list(string)
  default     = ["10.20.128.0/22", "10.20.132.0/22", "10.20.136.0/22"]
}
