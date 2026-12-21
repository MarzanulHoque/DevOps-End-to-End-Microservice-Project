output "state_bucket" {
  description = "S3 bucket holding Terraform state"
  value       = aws_s3_bucket.state.id
}

output "backend_hcl" {
  description = "Paste into terraform/cluster/backend.hcl (git-ignored)"
  value       = <<-EOT
    bucket       = "${aws_s3_bucket.state.id}"
    region       = "${var.region}"
    use_lockfile = true
    encrypt      = true
  EOT
}
