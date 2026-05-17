#!/bin/bash

# Deploy Microservices to AWS ECS
# This script deploys all microservices to AWS ECS

set -e

echo "================================"
echo "Deploying Microservices to AWS"
echo "================================"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Configuration
AWS_REGION=${AWS_REGION:-us-east-1}
CLUSTER_NAME=${CLUSTER_NAME:-prod-cluster}
SERVICES=("user-service" "order-service" "payment-service")

echo -e "${YELLOW}Configuration:${NC}"
echo "Region: $AWS_REGION"
echo "Cluster: $CLUSTER_NAME"
echo ""

# Check AWS credentials
echo -e "${YELLOW}Checking AWS credentials...${NC}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo -e "${GREEN}Account ID: $ACCOUNT_ID${NC}"

# Create or get ECS cluster
echo -e "${YELLOW}Checking ECS cluster...${NC}"
CLUSTER_ARN=$(aws ecs describe-clusters \
    --cluster "$CLUSTER_NAME" \
    --region "$AWS_REGION" \
    --query 'clusters[0].clusterArn' \
    --output text 2>/dev/null || echo "")

if [ "$CLUSTER_ARN" = "None" ] || [ -z "$CLUSTER_ARN" ]; then
    echo -e "${YELLOW}Creating ECS cluster: $CLUSTER_NAME${NC}"
    CLUSTER_ARN=$(aws ecs create-cluster \
        --cluster-name "$CLUSTER_NAME" \
        --region "$AWS_REGION" \
        --query 'cluster.clusterArn' \
        --output text)
    echo -e "${GREEN}Cluster created: $CLUSTER_ARN${NC}"
else
    echo -e "${GREEN}Using existing cluster: $CLUSTER_ARN${NC}"
fi

# Deploy each service
for SERVICE in "${SERVICES[@]}"; do
    echo ""
    echo -e "${YELLOW}Deploying: $SERVICE${NC}"
    
    # Check if service exists
    SERVICE_ARN=$(aws ecs describe-services \
        --cluster "$CLUSTER_NAME" \
        --services "$SERVICE" \
        --region "$AWS_REGION" \
        --query 'services[0].serviceArn' \
        --output text 2>/dev/null || echo "")
    
    if [ "$SERVICE_ARN" = "None" ] || [ -z "$SERVICE_ARN" ]; then
        echo -e "${YELLOW}Service does not exist. Create it via AWS Console or Terraform.${NC}"
        continue
    fi
    
    # Update service to trigger new deployment
    echo "Updating service: $SERVICE"
    aws ecs update-service \
        --cluster "$CLUSTER_NAME" \
        --service "$SERVICE" \
        --region "$AWS_REGION" \
        --force-new-deployment
    
    echo -e "${GREEN}Service updated: $SERVICE${NC}"
    
    # Wait for service to stabilize
    echo "Waiting for service to stabilize..."
    aws ecs wait services-stable \
        --cluster "$CLUSTER_NAME" \
        --services "$SERVICE" \
        --region "$AWS_REGION" \
        --max-attempts 40 || echo -e "${YELLOW}Service stabilization timeout (may still be deploying)${NC}"
done

echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}================================${NC}"

echo ""
echo -e "${YELLOW}Checking service status:${NC}"

for SERVICE in "${SERVICES[@]}"; do
    echo ""
    echo "Service: $SERVICE"
    aws ecs describe-services \
        --cluster "$CLUSTER_NAME" \
        --services "$SERVICE" \
        --region "$AWS_REGION" \
        --query 'services[0].{
            Status: status,
            DesiredCount: desiredCount,
            RunningCount: runningCount,
            PendingCount: pendingCount,
            Deployments: deployments[0].[status,taskDefinition]
        }' \
        --output table
done

echo ""
echo -e "${YELLOW}View logs with:${NC}"
for SERVICE in "${SERVICES[@]}"; do
    echo "aws logs tail /ecs/$SERVICE --follow --region $AWS_REGION"
done
