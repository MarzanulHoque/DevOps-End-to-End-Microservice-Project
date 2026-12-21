variable "cluster_name" {
  description = "EKS cluster name"
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,99}$", var.cluster_name))
    error_message = "Start with a letter; letters, digits and hyphens only."
  }
}

variable "cluster_version" {
  description = "Kubernetes version (minor), e.g. 1.36"
  type        = string
}

variable "cluster_subnet_ids" {
  description = "Subnets for the control-plane network interfaces (private subnets)"
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "Subnets for worker nodes (private with NAT, public without)"
  type        = list(string)
}

variable "public_access_cidrs" {
  description = "CIDRs allowed to reach the public Kubernetes API endpoint (e.g. your IP as x.x.x.x/32)"
  type        = list(string)

  validation {
    condition     = length(var.public_access_cidrs) > 0 && alltrue([for c in var.public_access_cidrs : can(cidrhost(c, 0))])
    error_message = "Give at least one valid CIDR."
  }
}

variable "cluster_log_types" {
  description = "Control-plane log types sent to CloudWatch (billed per GB). \"audit\" is the most useful and the noisiest"
  type        = list(string)
  default     = ["authenticator"]
}

variable "log_retention_days" {
  description = "CloudWatch retention for control-plane logs"
  type        = number
  default     = 7
}

variable "node_groups" {
  description = "Managed node groups, keyed by name"
  type = map(object({
    instance_types = list(string)
    capacity_type  = optional(string, "ON_DEMAND")
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size_gb   = optional(number, 20)
    labels         = optional(map(string), {})
  }))

  validation {
    condition     = alltrue([for g in values(var.node_groups) : contains(["ON_DEMAND", "SPOT"], g.capacity_type)])
    error_message = "capacity_type must be ON_DEMAND or SPOT."
  }
}
