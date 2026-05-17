#!/bin/bash

# AWS Environment Setup Script
# This script sets up the AWS environment for microservices migration

set -e

echo "================================"
echo "AWS Environment Setup"
echo "================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

if ! command -v aws &> /dev/null; then
    echo -e "${RED}AWS CLI is not installed. Please install it first.${NC}"
    exit 1
fi

if ! command -v docker &> /dev/null; then
    echo -e "${RED}Docker is not installed. Please install it first.${NC}"
    exit 1
fi

# Configure AWS credentials
echo -e "${YELLOW}Configuring AWS credentials...${NC}"
aws configure

# Get AWS account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo -e "${GREEN}AWS Account ID: $ACCOUNT_ID${NC}"

# Create S3 bucket for Terraform state
echo -e "${YELLOW}Creating S3 bucket for Terraform state...${NC}"
BUCKET_NAME="terraform-state-${ACCOUNT_ID}"
if aws s3 ls "s3://${BUCKET_NAME}" 2>&1 | grep -q 'NoSuchBucket'; then
    aws s3 mb "s3://${BUCKET_NAME}" --region us-east-1
    echo -e "${GREEN}S3 bucket created: $BUCKET_NAME${NC}"
else
    echo -e "${GREEN}S3 bucket already exists: $BUCKET_NAME${NC}"
fi

# Enable versioning
aws s3api put-bucket-versioning \
    --bucket "$BUCKET_NAME" \
    --versioning-configuration Status=Enabled

# Create ECR repositories
echo -e "${YELLOW}Creating ECR repositories...${NC}"

for service in user-service order-service payment-service; do
    if aws ecr describe-repositories --repository-names "$service" --region us-east-1 2>/dev/null; then
        echo -e "${GREEN}ECR repository already exists: $service${NC}"
    else
        aws ecr create-repository \
            --repository-name "$service" \
            --region us-east-1 \
            --encryption-configuration encryptionType=AES
        echo -e "${GREEN}ECR repository created: $service${NC}"
    fi
done

# Create IAM roles
echo -e "${YELLOW}Creating IAM roles...${NC}"

# Create ECS Task Execution Role
TRUST_POLICY='{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ecs-tasks.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}'

aws iam create-role \
    --role-name ecsTaskExecutionRole \
    --assume-role-policy-document "$TRUST_POLICY" 2>/dev/null || echo "Role already exists"

aws iam attach-role-policy \
    --role-name ecsTaskExecutionRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy

# Create ECS Task Role
aws iam create-role \
    --role-name ecsTaskRole \
    --assume-role-policy-document "$TRUST_POLICY" 2>/dev/null || echo "Role already exists"

aws iam put-role-policy \
    --role-name ecsTaskRole \
    --policy-name ecsTaskPolicy \
    --policy-document '{
      "Version": "2012-10-17",
      "Statement": [
        {
          "Effect": "Allow",
          "Action": [
            "s3:GetObject",
            "s3:PutObject"
          ],
          "Resource": "arn:aws:s3:::*"
        },
        {
          "Effect": "Allow",
          "Action": [
            "secretsmanager:GetSecretValue"
          ],
          "Resource": "arn:aws:secretsmanager:*:*:secret:prod/*"
        }
      ]
    }'

# Create VPC
echo -e "${YELLOW}Creating VPC...${NC}"
VPC_ID=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --query 'Vpc.VpcId' --output text 2>/dev/null || echo "")

if [ -n "$VPC_ID" ]; then
    echo -e "${GREEN}VPC created: $VPC_ID${NC}"
    
    # Tag the VPC
    aws ec2 create-tags \
        --resources "$VPC_ID" \
        --tags Key=Name,Value=microservices-vpc Key=Environment,Value=production
fi

# Create CloudWatch Log Group
echo -e "${YELLOW}Creating CloudWatch Log Group...${NC}"
aws logs create-log-group \
    --log-group-name /ecs/user-service 2>/dev/null || echo "Log group already exists"

aws logs create-log-group \
    --log-group-name /ecs/order-service 2>/dev/null || echo "Log group already exists"

aws logs create-log-group \
    --log-group-name /ecs/payment-service 2>/dev/null || echo "Log group already exists"

# Create Secrets Manager secrets for database
echo -e "${YELLOW}Creating Secrets Manager secrets...${NC}"
aws secretsmanager create-secret \
    --name prod/rds/postgres \
    --secret-string '{
      "username": "dbadmin",
      "password": "ChangeMe123!",
      "engine": "postgres",
      "host": "prod-postgres.xxxxx.rds.amazonaws.com",
      "port": 5432,
      "dbname": "production"
    }' 2>/dev/null || echo "Secret already exists"

echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}AWS Environment Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"

echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Update terraform.tfvars with your configuration"
echo "2. Run: terraform init"
echo "3. Run: terraform plan"
echo "4. Run: terraform apply"
echo ""
echo -e "${YELLOW}GitHub Actions Setup:${NC}"
echo "1. Create GitHub Personal Access Token"
echo "2. Create GitHub Environment secrets:${NC}"
echo "   - AWS_ACCOUNT_ID: $ACCOUNT_ID"
echo "   - ECR_REGISTRY: $ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com"
echo ""
