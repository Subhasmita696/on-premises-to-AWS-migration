# Infrastructure as Code - Terraform

This directory contains Terraform configurations for provisioning AWS infrastructure.

## Files

- `main.tf` - Main configuration
- `vpc.tf` - VPC and networking
- `rds.tf` - Database configuration
- `ecs.tf` - ECS cluster setup
- `alb.tf` - Load balancer configuration
- `variables.tf` - Input variables
- `outputs.tf` - Output values
- `terraform.tfvars` - Variable values

## Quick Start

```bash
# Initialize Terraform
terraform init

# Plan infrastructure
terraform plan -out=tfplan

# Apply configuration
terraform apply tfplan

# Destroy infrastructure (when done)
terraform destroy
```

## Prerequisites

- AWS account with appropriate permissions
- Terraform >= 1.0
- AWS CLI configured

## Variables

Set these in `terraform.tfvars`:

```hcl
aws_region           = "us-east-1"
environment          = "production"
vpc_cidr             = "10.0.0.0/16"
app_name             = "microservices-app"
container_port       = 3000
desired_count        = 3
```

---

**Note**: Populate with actual Terraform files from your environment or customize as needed.
