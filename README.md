# On-Premises to AWS Migration - Microservices Demo

## Project Overview

This repository is now shaped for a microservices demo with a working local Docker Compose stack, AWS EKS infrastructure templates, Helm deployments, and Argo CD application manifests.

## Current Repository Structure

```
├── .github/
│   └── workflows/
│       ├── deploy.yml
│       ├── helm-lint-package.yml
│       ├── security-scan.yml
│       └── test.yml
├── argocd/
│   ├── app-of-apps.yaml
│   ├── user-service-app.yaml
│   ├── order-service-app.yaml
│   └── payment-service-app.yaml
├── helm/
│   ├── user-service/
│   ├── order-service/
│   └── payment-service/
├── infrastructure/
│   ├── eks-vpc.yaml
│   ├── eks-cluster.yaml
│   ├── eks-nodegroup.yaml
│   └── task-definition.json
├── microservices/
│   ├── user-service/
│   ├── order-service/
│   └── payment-service/
├── scripts/
│   ├── setup-aws.sh
│   ├── deploy-services.sh
│   └── init.sql
├── docker-compose.yml
├── ARCHITECTURE_DIAGRAMS.md     # System architecture diagram
└── LICENSE
```

> Note: The `docs/` folder is present but currently empty. The root `README.md` is the main documentation entry point.

## Microservices

Each service is packaged separately and includes its own Dockerfile, Node.js app, and package manifest:

- `microservices/user-service/`
- `microservices/order-service/`
- `microservices/payment-service/`

Each service exposes a health endpoint and supports basic CRUD-style API operations for the demo.

## DevOps / Deployment

### Local development
- `docker-compose.yml` runs the three microservices plus PostgreSQL and Redis
- `scripts/init.sql` initializes the local database schema for users, orders, and payments

### AWS infrastructure
- `infrastructure/eks-vpc.yaml` creates VPC, subnets, NAT gateway, and routing for EKS
- `infrastructure/eks-cluster.yaml` creates an EKS cluster with IAM role
- `infrastructure/eks-nodegroup.yaml` creates a managed node group for workers
- `infrastructure/task-definition.json` is a placeholder ECS task definition example

### Helm deployment
- `helm/user-service/`
- `helm/order-service/`
- `helm/payment-service/`

Each chart contains deployment and service manifests, plus values for image repository and environment variables.

### Argo CD
- `argocd/app-of-apps.yaml` defines a parent Argo CD application
- `argocd/user-service-app.yaml`
- `argocd/order-service-app.yaml`
- `argocd/payment-service-app.yaml`

These Argo CD manifests are ready to sync Helm charts from this repository.

### GitHub Actions
- `.github/workflows/deploy.yml` — deployment workflow
- `.github/workflows/test.yml` — unit/test workflow
- `.github/workflows/security-scan.yml` — scan workflow
- `.github/workflows/helm-lint-package.yml` — Helm lint/package workflow

## DevOps Notes

- The repository is currently focused on EKS and Helm deployment, not ECS production deployment.
- The local demo stack is ready to run with Docker Compose.
- Image repository values in `helm/*/values.yaml` should be updated with your registry.
- Argo CD apps assume a GitHub repo URL and a Kubernetes cluster with Argo CD installed.

## How to use

1. Build and run locally:
   ```bash
   docker compose up --build
   ```

2. Initialize local DB schema:
   - The `postgres` service mounts `scripts/init.sql` into the container.

3. Deploy Helm charts when ready:
   ```bash
   helm install user-service helm/user-service
   helm install order-service helm/order-service
   helm install payment-service helm/payment-service
   ```

4. Sync Argo CD apps after installing Argo CD:
   - Create the `argocd` namespace and apply `argocd/app-of-apps.yaml`

## What is complete

- Separate microservice apps are present and runnable
- Separate Dockerfiles exist for every service
- EKS infrastructure templates are provided
- Helm charts are provided for each service
- Argo CD application manifests are provided
- CI workflows exist for testing, security scanning, deployment, and Helm packaging

## What still needs configuration

- Replace `REPLACE_WITH_ECR_REGISTRY` values in `helm/*/values.yaml`
- Configure AWS credentials and cluster access
- Confirm the `docs/` folder contents if you want added documentation

## License

This project is licensed under the MIT License.
