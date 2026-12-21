locals {
  # /16 -> private /19 per AZ (pod IPs come from the VPC with the EKS VPC CNI)
  #     -> public  /24 per AZ from the top of the range (load balancers, NAT)
  private_subnets = { for i, az in var.azs : az => cidrsubnet(var.vpc_cidr, 3, i) }
  public_subnets  = { for i, az in var.azs : az => cidrsubnet(var.vpc_cidr, 8, 224 + i) }

  # AZs that get their own NAT gateway: none, the first one only, or all
  nat_azs = !var.enable_nat_gateway ? [] : (var.one_nat_gateway_per_az ? var.azs : [var.azs[0]])
}

#trivy:ignore:AWS-0178 Flow logs (CloudWatch ingestion cost) deferred for the learning environment
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true # required for EKS nodes and private endpoints

  tags = { Name = "${var.name}-vpc" }
}

# The default security group allows all traffic between its members. Strip its
# rules so nothing ends up in it by accident.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "${var.name}-default-unused" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "${var.name}-igw" }
}

# ---------- Public subnets: load balancers, NAT (and nodes when NAT is off) ----------

#trivy:ignore:AWS-0164 Public IPs only when map_public_ip_on_launch = true (nodes without NAT); inbound is blocked by security groups
resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = var.map_public_ip_on_launch

  tags = {
    Name                     = "${var.name}-public-${each.key}"
    "kubernetes.io/role/elb" = "1" # AWS Load Balancer Controller places internet-facing ALBs here
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = { Name = "${var.name}-public" }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# ---------- NAT ----------

resource "aws_eip" "nat" {
  for_each = toset(local.nat_azs)

  domain = "vpc"

  tags = { Name = "${var.name}-nat-${each.key}" }

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  for_each = toset(local.nat_azs)

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id

  tags = { Name = "${var.name}-nat-${each.key}" }
}

# ---------- Private subnets: worker nodes when NAT is on ----------

resource "aws_subnet" "private" {
  for_each = local.private_subnets

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value
  availability_zone = each.key

  tags = {
    Name                              = "${var.name}-private-${each.key}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# One route table per AZ so each can point at its own NAT gateway
resource "aws_route_table" "private" {
  for_each = local.private_subnets

  vpc_id = aws_vpc.this.id

  tags = { Name = "${var.name}-private-${each.key}" }
}

resource "aws_route" "private_nat" {
  for_each = var.enable_nat_gateway ? local.private_subnets : {}

  route_table_id         = aws_route_table.private[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  # Own AZ's NAT if there is one, otherwise the shared one (cross-AZ traffic)
  nat_gateway_id = try(aws_nat_gateway.this[each.key].id, aws_nat_gateway.this[local.nat_azs[0]].id)
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}
