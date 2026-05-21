# DevOps-Ready AWS GitOps Template

This repository demonstrates a reusable DevOps delivery pattern for AWS.
It is designed for platform teams, DevOps engineers, and anyone who wants to copy a production-style deployment model.

## What this repo shows

- **AWS ECR** as a reusable image registry module
- **AWS EKS** as a reusable Kubernetes cluster module
- **Argo CD** for GitOps-driven deployment sync
- **Helm** for reusable application packaging
- **GitHub Actions** for CI/CD automation
- **SonarQube** for code quality validation

## DevOps modules

- `modules/aws_ecr_repository/` — reusable Terraform module for creating ECR repositories
- `modules/aws_eks_cluster/` — reusable Terraform module for provisioning EKS clusters and node groups
- `charts/app/` — generic Helm chart for deploying containerized apps
- `argocd/application.yaml` — reusable Argo CD application manifest
- `.github/workflows/terraform.yml` — reusable CI/CD pipeline for build, scan, infra, and GitOps deploy

## Repo structure

- `providers.tf` — AWS provider configuration
- `variables.tf` — root variables for environment, cluster, and image configuration
- `main.tf` — module orchestration pattern for infrastructure provisioning
- `outputs.tf` — cluster and repository outputs for downstream use
- `terraform.tfvars.example` — sample environment values
- `app/` — minimal example app used to validate the pipeline

## Reuse workflow

1. Copy the `modules/` folders into a new project.
2. Use the `main.tf` pattern to call `aws_ecr_repository` and `aws_eks_cluster`.
3. Update `terraform.tfvars` for your AWS account and environment.
4. Use `charts/app/` and `argocd/application.yaml` as the application deployment template.
5. Configure GitHub Secrets for AWS, ECR, SonarQube, and EKS cluster connection.

## DevOps benefits

- **Portable infrastructure**: isolated Terraform modules are easy to reuse in other repos.
- **Standardized delivery**: the GitHub Actions workflow defines a repeatable build/scan/deploy process.
- **GitOps readiness**: Argo CD manifest and Helm chart support declarative app delivery.
- **Platform clarity**: the repo separates infrastructure, application packaging, and deployment logic.

> Use this repo as a reusable DevOps template for AWS application delivery across teams and projects.
