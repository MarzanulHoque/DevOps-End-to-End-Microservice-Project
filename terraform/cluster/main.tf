data "aws_availability_zones" "available" {
  state = "available"

  # Skip Local Zones / Wavelength zones
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

module "vpc" {
  source = "../modules/vpc"

  name                    = var.cluster_name
  vpc_cidr                = var.vpc_cidr
  azs                     = local.azs
  enable_nat_gateway      = var.enable_nat_gateway
  one_nat_gateway_per_az  = var.one_nat_gateway_per_az
  map_public_ip_on_launch = !var.enable_nat_gateway # nodes in public subnets need a public IP for egress
}

module "eks" {
  source = "../modules/eks"

  cluster_name       = var.cluster_name
  cluster_version    = var.cluster_version
  cluster_subnet_ids = module.vpc.private_subnet_ids
  # Without NAT, private subnets have no internet route, so nodes couldn't pull images
  node_subnet_ids     = var.enable_nat_gateway ? module.vpc.private_subnet_ids : module.vpc.public_subnet_ids
  public_access_cidrs = var.api_allowed_cidrs
  cluster_log_types   = var.cluster_log_types
  node_groups         = var.node_groups
}
