variable "region" {
  description = "AWS region for this environment."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for the VPC and its child resources."
  type        = string
  default     = "network-dev"
}

variable "cidr_block" {
  description = "VPC CIDR. Must not overlap any other environment, so the environments can be peered or attached to a Transit Gateway later."
  type        = string
  default     = "10.10.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones to span. Dev uses two; production uses three."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs, one per availability zone."
  type        = list(string)
  default     = ["10.10.0.0/20", "10.10.16.0/20"]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs, one per availability zone."
  type        = list(string)
  default     = ["10.10.64.0/20", "10.10.80.0/20"]
}

variable "data_subnet_cidrs" {
  description = "Isolated data subnet CIDRs, one per availability zone."
  type        = list(string)
  default     = ["10.10.128.0/22", "10.10.132.0/22"]
}
