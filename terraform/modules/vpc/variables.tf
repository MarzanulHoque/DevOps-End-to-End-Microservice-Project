variable "name" {
  description = "Name prefix for VPC resources (usually the cluster name)"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block; must be a /16 (subnets are carved from it)"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr must be a valid /16 CIDR block."
  }
}

variable "azs" {
  description = "Availability zones to use (EKS needs at least 2)"
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2 && length(var.azs) <= 4
    error_message = "Use 2 to 4 availability zones."
  }
}

variable "enable_nat_gateway" {
  description = "Create NAT gateway(s) so private subnets get outbound internet (~$33/month each + data)"
  type        = bool
  default     = false
}

variable "one_nat_gateway_per_az" {
  description = "One NAT gateway per AZ (HA) instead of a single shared one. Only used when enable_nat_gateway = true"
  type        = bool
  default     = false
}

variable "map_public_ip_on_launch" {
  description = "Give instances in public subnets a public IP (needed when nodes run there without NAT)"
  type        = bool
  default     = false
}
