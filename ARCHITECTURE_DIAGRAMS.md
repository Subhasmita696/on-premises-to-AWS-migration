# Architecture Diagram

This architecture diagram shows the current demo layout for local development, AWS deployment, Helm, and Argo CD.

```mermaid
flowchart LR
  subgraph Local_Development [Local Development]
    direction TB
    DC[Docker Compose]
    US[user-service]
    OS[order-service]
    PS[payment-service]
    PG[PostgreSQL]
    REDIS[Redis]
    DC --> US
    DC --> OS
    DC --> PS
    US --> PG
    OS --> PG
    PS --> PG
    US --> REDIS
    OS --> REDIS
    PS --> REDIS
  end

  subgraph AWS_Infrastructure [AWS Infrastructure]
    direction TB
    VPC[VPC / Subnets]
    EKS[EKS Cluster]
    ALB[ALB / Ingress]
    ECR[ECR Registry]
    RDS[RDS]
    CACHE[ElastiCache Redis]
    ARGO[Argo CD]
    HELM[Helm Charts]

    ALB --> EKS
    EKS --> US2[user-service pod]
    EKS --> OS2[order-service pod]
    EKS --> PS2[payment-service pod]
    US2 --> RDS
    OS2 --> RDS
    PS2 --> RDS
    US2 --> CACHE
    OS2 --> CACHE
    PS2 --> CACHE
    US2 --> ECR
    OS2 --> ECR
    PS2 --> ECR
    ARGO --> HELM
    ARGO --> EKS
  end

  subgraph DevOps [DevOps]
    direction TB
    CI[GitHub Actions]
    TF[CloudFormation / EKS Templates]
    CI --> HELM
    CI --> ECR
    CI --> ARGO
    TF --> VPC
    TF --> EKS
  end

  Local_Development --- AWS_Infrastructure
  AWS_Infrastructure --- DevOps
```
```

## Diagram Notes

- `docker-compose.yml` runs the three services locally with PostgreSQL and Redis.
- `infrastructure/` contains EKS VPC, cluster, nodegroup and ECS task definition artifacts.
- `helm/` contains separate Helm charts for each microservice.
- `argocd/` contains Argo CD applications and an app-of-apps manifest.
- GitHub Actions automate Helm lint/package, tests, security scanning, and deployment.
