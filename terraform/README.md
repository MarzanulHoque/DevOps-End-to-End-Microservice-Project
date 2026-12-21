# Terraform: AWS infrastructure

```
bootstrap/        S3 state bucket (+ optional budget alert). Local state, run once.
cluster/          VPC + EKS for one environment. State in the bootstrap bucket.
modules/vpc       VPC, subnets per AZ, optional NAT
modules/eks       EKS control plane, managed node groups, add-ons
```

## Cost (us-east-1, default settings, approximate)

| Item | Price | Notes |
|---|---|---|
| EKS control plane | $0.10/h | Fixed while the cluster exists |
| 2 × t3.large Spot nodes | ~$0.03/h each | On-demand would be $0.083/h each |
| Public IPv4 on nodes | $0.005/h each | Only because NAT is off |
| EBS gp3 2 × 20 GB | ~$3.20/month | |
| KMS key (secrets encryption) | $1/month | |
| CloudWatch logs (authenticator only) | cents | 7-day retention |
| **Total** | **~$0.18/h, ~$4.30/day** | **~$130/month if left running** |
| NAT gateway (`enable_nat_gateway = true`) | +$0.045/h + $0.045/GB | Per gateway |

**Destroy the cluster at the end of every session.** The bootstrap bucket costs cents and stays.

Load balancers created later from Kubernetes (Ingress / `Service type: LoadBalancer`) are **not** in Terraform state. Delete them with `kubectl` *before* `terraform destroy`. Otherwise they keep billing and block the VPC deletion.

## First time

```bash
# 1. State bucket (once per account)
cd terraform/bootstrap
cp terraform.tfvars.example terraform.tfvars    # budget alert email (optional)
terraform init
terraform apply
terraform output -raw backend_hcl > ../cluster/backend.hcl

# 2. Cluster
cd ../cluster
cp terraform.tfvars.example terraform.tfvars    # set api_allowed_cidrs to your IP/32
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan                     # read it before applying
terraform apply tfplan                         # ~15 min
aws eks update-kubeconfig --region us-east-1 --name devops-microservice
kubectl get nodes
```

## End of session

```bash
cd terraform/cluster
terraform destroy
```

## Checks (no AWS access needed)

```bash
terraform fmt -recursive -check
terraform -chdir=cluster validate
tflint --recursive --config "$PWD/.tflint.hcl"
trivy config .
```
