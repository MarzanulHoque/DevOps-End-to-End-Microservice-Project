variable "region" {
  description = "AWS region for the state bucket"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name, used as a prefix in resource names"
  type        = string
  default     = "devops-microservice"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,30}$", var.project))
    error_message = "Use 3-30 lowercase letters, digits or hyphens (it becomes part of an S3 bucket name)."
  }
}

variable "noncurrent_version_retention_days" {
  description = "Days to keep old state versions before they expire"
  type        = number
  default     = 90
}

variable "monthly_budget_usd" {
  description = "Monthly AWS spend that triggers budget alerts"
  type        = number
  default     = 20
}

variable "budget_alert_emails" {
  description = "Emails for budget alerts (empty = no budget). Set in terraform.tfvars, not in Git"
  type        = list(string)
  default     = []
}
