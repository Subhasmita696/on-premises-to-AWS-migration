# Security Best Practices for AWS Microservices

## 1. Network Security

### VPC Configuration
```bash
# Create VPC with private subnets only for containers
aws ec2 create-vpc --cidr-block 10.0.0.0/16

# Enable VPC Flow Logs
aws ec2 create-flow-logs \
  --resource-type VPC \
  --resource-ids vpc-xxxxx \
  --traffic-type ALL \
  --log-destination-type cloud-watch-logs
```

### Security Groups
```bash
# ALB Security Group
aws ec2 authorize-security-group-ingress \
  --group-id sg-alb-xxxxx \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0

aws ec2 authorize-security-group-ingress \
  --group-id sg-alb-xxxxx \
  --protocol tcp \
  --port 443 \
  --cidr 0.0.0.0/0

# ECS Task Security Group
aws ec2 authorize-security-group-ingress \
  --group-id sg-ecs-xxxxx \
  --protocol tcp \
  --port 3000 \
  --source-group sg-alb-xxxxx

# RDS Security Group
aws ec2 authorize-security-group-ingress \
  --group-id sg-rds-xxxxx \
  --protocol tcp \
  --port 5432 \
  --source-group sg-ecs-xxxxx
```

## 2. Identity and Access Management (IAM)

### Task Execution Role
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue"
      ],
      "Resource": "arn:aws:secretsmanager:*:*:secret:prod/*"
    }
  ]
}
```

### Task Role (Application Permissions)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::app-bucket/*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "dynamodb:Query",
        "dynamodb:Scan",
        "dynamodb:GetItem",
        "dynamodb:PutItem"
      ],
      "Resource": "arn:aws:dynamodb:*:*:table/orders"
    }
  ]
}
```

## 3. Data Protection

### Encryption at Rest
```bash
# Enable encryption for RDS
aws rds modify-db-instance \
  --db-instance-identifier prod-postgres \
  --storage-encrypted \
  --kms-key-id arn:aws:kms:region:account:key/id

# Enable encryption for S3
aws s3api put-bucket-encryption \
  --bucket app-bucket \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "aws:kms",
        "KMSMasterKeyID": "arn:aws:kms:..."
      }
    }]
  }'
```

### Secrets Management
```bash
# Store database credentials
aws secretsmanager create-secret \
  --name prod/rds/postgres \
  --secret-string '{
    "username": "dbadmin",
    "password": "SecurePassword123!",
    "engine": "postgres",
    "host": "prod-postgres.xxxxx.rds.amazonaws.com",
    "port": 5432,
    "dbname": "production"
  }'

# Retrieve in application
aws secretsmanager get-secret-value \
  --secret-id prod/rds/postgres
```

### SSL/TLS Configuration
```bash
# Request SSL certificate
aws acm request-certificate \
  --domain-name example.com \
  --validation-method DNS

# Use in ALB listener
aws elbv2 create-listener \
  --load-balancer-arn arn:aws:... \
  --protocol HTTPS \
  --port 443 \
  --certificates CertificateArn=arn:aws:acm:...
```

## 4. Application Security

### Container Scanning
```bash
# Scan ECR images for vulnerabilities
aws ecr describe-images \
  --repository-name user-service \
  --image-ids imageTag=latest

# Enable automatic scanning
aws ecr put-image-scan-configuration \
  --repository-name user-service \
  --image-scan-configuration scanOnPush=true
```

### Network Policies
```dockerfile
# Dockerfile with security hardening
FROM node:18-alpine

# Run as non-root user
RUN addgroup -g 1001 -S nodejs
RUN adduser -S nodejs -u 1001

WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

COPY --chown=nodejs:nodejs . .

USER nodejs

# Health check
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD node healthcheck.js

EXPOSE 3000
CMD ["node", "server.js"]
```

## 5. Monitoring & Audit

### CloudTrail Setup
```bash
# Enable CloudTrail
aws cloudtrail create-trail \
  --name prod-trail \
  --s3-bucket-name audit-logs-bucket

# Enable logging
aws cloudtrail start-logging \
  --trail-name prod-trail

# Event selectors for data events
aws cloudtrail put-event-selectors \
  --trail-name prod-trail \
  --event-selectors readWriteType=All,IncludeManagementEvents=true
```

### CloudWatch Alarms
```bash
# Alert on unauthorized API calls
aws cloudwatch put-metric-alarm \
  --alarm-name UnauthorizedAPICallsAlarm \
  --alarm-description "Alert on unauthorized API calls" \
  --metric-name UnauthorizedOperationCount \
  --namespace CloudTrailMetrics \
  --statistic Sum \
  --period 300 \
  --threshold 1 \
  --comparison-operator GreaterThanOrEqualToThreshold

# Alert on root account usage
aws cloudwatch put-metric-alarm \
  --alarm-name RootAccountUsageAlarm \
  --alarm-description "Alert on root account usage" \
  --metric-name RootAccountUsageCount \
  --namespace CloudTrailMetrics \
  --statistic Sum \
  --period 60 \
  --threshold 1 \
  --comparison-operator GreaterThanOrEqualToThreshold
```

## 6. Compliance & Governance

### AWS Config
```bash
# Enable AWS Config
aws configservice put-config-recorder \
  --config-recorder-name prod-recorder \
  --role-arn arn:aws:iam::account:role/ConfigRole

# Start recording
aws configservice start-config-recorder \
  --config-recorder-name prod-recorder
```

### Security Hub
```bash
# Enable Security Hub
aws securityhub enable-security-hub

# Get compliance summary
aws securityhub get-compliance-summary
```

## 7. Incident Response

### Incident Response Plan
```
Detection → Analysis → Containment → Eradication → Recovery → Lessons Learned

1. Detection: CloudWatch, Security Hub, GuardDuty
2. Analysis: CloudTrail logs, VPC Flow Logs
3. Containment: Isolate affected resources
4. Eradication: Remove threats, patch vulnerabilities
5. Recovery: Restore from backups, redeploy
6. Review: Post-incident analysis, process improvement
```

### Emergency Access Procedure
```bash
# Temporarily grant access via IAM
aws iam create-access-key \
  --user-name incident-responder

# Document the action
# Revoke access after incident resolution
aws iam delete-access-key \
  --user-name incident-responder \
  --access-key-id AKIAIOSFODNN7EXAMPLE
```

## 8. Secrets Rotation

### Automatic Password Rotation
```bash
# Enable automatic rotation for RDS
aws secretsmanager rotate-secret \
  --secret-id prod/rds/postgres \
  --rotation-rules AutomaticallyAfterDays=30

# Create Lambda function for rotation
# Attach to Secrets Manager
```

## 9. Regular Security Reviews

### Checklist
- [ ] Review CloudTrail logs weekly
- [ ] Analyze security group rules monthly
- [ ] Rotate credentials quarterly
- [ ] Run penetration tests semi-annually
- [ ] Update security patches immediately
- [ ] Review IAM permissions quarterly
- [ ] Audit S3 bucket policies monthly
- [ ] Test disaster recovery monthly

## 10. Security Contacts

| Role | Contact | Escalation |
|------|---------|-----------|
| Security Team Lead | security-lead@company.com | CTO |
| Incident Commander | on-call@company.com | Security Team Lead |
| AWS TAM | tam@company.com | AWS Account Manager |
| External SOAR | incident@soar-provider.com | Incident Commander |

---

**Last Reviewed**: May 17, 2026  
**Next Review**: August 17, 2026
