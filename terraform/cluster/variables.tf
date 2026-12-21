variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name (tags and resource names)"
  type        = string
  default     = "devops-microservice"
}

variable "environment" {
  description = "Environment name (tags)"
  type        = string
  default     = "dev"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "devops-microservice"
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.36"
}

variable "vpc_cidr" {
  description = "VPC CIDR (/16)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones (EKS needs at least 2)"
  type        = number
  default     = 2
}

variable "enable_nat_gateway" {
  description = <<-EOT
    false (default, cheapest): nodes run in public subnets with public IPs; security groups block inbound.
    true: one NAT gateway (~$33/month + data) and nodes move to private subnets (production layout).
  EOT
  type        = bool
  default     = false
}

variable "one_nat_gateway_per_az" {
  description = "With NAT on: one NAT gateway per AZ (HA, multiplies the NAT cost)"
  type        = bool
  default     = false
}

variable "api_allowed_cidrs" {
  description = "CIDRs allowed to reach the Kubernetes API, e.g. [\"203.0.113.10/32\"] (your public IP)"
  type        = list(string)
}

variable "cluster_log_types" {
  description = "Control-plane log types sent to CloudWatch (billed per GB)"
  type        = list(string)
  default     = ["authenticator"]
}

variable "node_groups" {
  description = "Managed node groups (see modules/eks)"
  type = map(object({
    instance_types = list(string)
    capacity_type  = optional(string, "ON_DEMAND")
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size_gb   = optional(number, 20)
    labels         = optional(map(string), {})
  }))

  # Spot is ~70% cheaper; several types of the same size improve the chance of capacity
  default = {
    general = {
      instance_types = ["t3.large", "t3a.large"]
      capacity_type  = "SPOT"
      min_size       = 1
      max_size       = 3
      desired_size   = 2
    }
  }
}
