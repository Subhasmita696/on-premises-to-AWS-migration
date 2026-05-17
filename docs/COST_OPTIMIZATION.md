# Cost Optimization Guide

## Overview
This guide provides strategies to optimize costs while maintaining performance and reliability in your AWS microservices environment.

## 1. Compute Optimization

### ECS Fargate Pricing
```
Fargate Spot: 70% discount on On-Demand pricing
- On-Demand: $0.04048 per vCPU-hour
- Spot: $0.01214 per vCPU-hour (savings ~$300/month for 3 services)
```

### Usage Strategy
```bash
# Mix On-Demand and Spot for resilience
On-Demand Tasks: 2 (baseline, guaranteed)
Spot Tasks: 3 (scale when available, 70% cheaper)
```

### Implementation
```json
{
  "capacityProviderStrategy": [
    {
      "capacityProvider": "FARGATE",
      "weight": 1,
      "base": 2
    },
    {
      "capacityProvider": "FARGATE_SPOT",
      "weight": 1
    }
  ]
}
```

### Savings Example
```
Baseline: 2 On-Demand × 0.04048 × 730 hours = $59.10/month
Scale: 3 Spot × 0.01214 × 730 hours = $26.59/month
Total: ~$85.69/month per service = $256/month for 3 services
Savings vs. full On-Demand: ~$640/month
```

## 2. Database Optimization

### RDS Strategies
```
Aurora Serverless: Auto-scales, pay per second
- Setup: aws rds create-db-cluster --engine aurora-postgresql --engine-mode provisioned

Reserved Instances: 1-year or 3-year discounts
- 1-year: 36-40% discount
- 3-year: 54-63% discount

Multi-AZ: Necessary for production but adds 50% cost
```

### Cost Breakdown
```
RDS Aurora db.t3.small (Multi-AZ): $0.152/hour
- Monthly: $111.36 × 2 (Multi-AZ) = ~$222.72

With 1-year RI (40% discount): ~$133/month
```

### Optimization Tips
```bash
# 1. Right-size instances based on CloudWatch metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/RDS \
  --metric-name CPUUtilization \
  --dimensions Name=DBInstanceIdentifier,Value=prod-postgres \
  --start-time 2024-05-01T00:00:00Z \
  --end-time 2024-05-17T00:00:00Z \
  --period 3600 \
  --statistics Average,Maximum

# 2. Enable automated minor version upgrades
aws rds modify-db-instance \
  --db-instance-identifier prod-postgres \
  --auto-minor-version-upgrade \
  --apply-immediately

# 3. Use read replicas for read-heavy workloads
aws rds create-db-instance-read-replica \
  --db-instance-identifier prod-postgres-read-replica \
  --source-db-instance-identifier prod-postgres
```

## 3. Caching Strategy

### ElastiCache Optimization
```
Without Cache:
- RDS Queries: 10,000 req/min
- Cost: db.t3.small × $0.152/hour

With Cache:
- Cache Hit Rate: 80%
- RDS Queries: 2,000 req/min (reduced 80%)
- ElastiCache: cache.t3.micro = $0.017/hour
- Savings: ~$0.135/hour
```

### Implementation
```javascript
// Node.js example with Redis
const redis = require('redis');
const client = redis.createClient({
  host: process.env.REDIS_ENDPOINT,
  port: 6379
});

app.get('/users/:id', async (req, res) => {
  const cacheKey = `user:${req.params.id}`;
  
  // Check cache first
  const cached = await client.get(cacheKey);
  if (cached) return res.json(JSON.parse(cached));
  
  // Query database
  const user = await db.query('SELECT * FROM users WHERE id = $1', [req.params.id]);
  
  // Store in cache for 1 hour
  await client.setex(cacheKey, 3600, JSON.stringify(user));
  
  res.json(user);
});
```

## 4. Storage Optimization

### S3 Strategies
```
Standard Tier: $0.023 per GB
Intelligent-Tiering: Automatically moves data
  - Frequent Access: $0.023/GB
  - Infrequent: $0.0125/GB
  - Archive: $0.004/GB
  - Savings: 45-80% depending on access patterns
```

### Implementation
```bash
# Enable S3 Intelligent-Tiering
aws s3api put-bucket-intelligent-tiering-configuration \
  --bucket app-bucket \
  --id auto-tiering \
  --intelligent-tiering-configuration '{
    "Id": "auto-tiering",
    "Filter": {
      "Prefix": "data/"
    },
    "Status": "Enabled",
    "Tierings": [
      {"Days": 90, "AccessTier": "ARCHIVE_ACCESS"},
      {"Days": 180, "AccessTier": "DEEP_ARCHIVE_ACCESS"}
    ]
  }'
```

## 5. Data Transfer Optimization

### CloudFront for CDN
```
Without CloudFront:
- Data Transfer: $0.09 per GB

With CloudFront:
- Data Transfer: $0.085 per GB (Inter-regional)
- Reduces origin load

For 1TB/day:
- Savings: $0.005 × 30 × 1000GB = $150/month
```

## 6. Monitoring Costs

### Cost Analysis Tools
```bash
# Export costs to S3
aws ce export-costs-to-s3 \
  --time-period Start=2024-05-01,End=2024-05-31 \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=DIMENSION,Key=SERVICE

# Analyze with AWS Cost Explorer
# - Identify top spending services
# - Review trends month-to-month
# - Set budget alerts
```

## 7. Budget Alerts

### Setup CloudWatch Alarms
```bash
aws cloudwatch put-metric-alarm \
  --alarm-name MonthlySpendAlert \
  --alarm-description "Alert when estimated monthly spend exceeds $1000" \
  --metric-name EstimatedCharges \
  --namespace AWS/Billing \
  --statistic Maximum \
  --period 3600 \
  --threshold 1000 \
  --comparison-operator GreaterThanOrEqualToThreshold
```

## 8. Cost Optimization Checklist

| Item | Status | Savings |
|------|--------|---------|
| [ ] Use Fargate Spot | - | ~$640/month |
| [ ] Reserved Instances (RDS) | - | ~$90/month |
| [ ] Enable S3 Intelligent-Tiering | - | ~$50/month |
| [ ] Implement caching | - | ~$100/month |
| [ ] Use CloudFront | - | ~$150/month |
| [ ] Remove unused resources | - | ~$50/month |
| [ ] Right-size instances | - | ~$100/month |
| **Total Potential Savings** | | **~$1,180/month** |

## 9. Estimated Monthly Costs

### Before Optimization
```
ECS Fargate (On-Demand): $1,300/month
RDS Aurora db.t3.small: $223/month
ElastiCache: $30/month
ALB: $25/month
Data Transfer: $100/month
Storage: $50/month
Monitoring: $50/month
Total: $1,778/month
```

### After Optimization
```
ECS Fargate (Mix): $650/month
RDS Aurora (RI): $133/month
ElastiCache: $20/month
ALB: $20/month
Data Transfer (CDN): $50/month
Storage (Intelligent): $30/month
Monitoring: $30/month
Total: ~$933/month
Savings: ~$845/month (47% reduction)
```

## 10. Quarterly Review Process

Every quarter:
1. Analyze cost trends
2. Identify unused resources
3. Review capacity utilization
4. Evaluate new AWS services
5. Update optimization strategies
6. Report to finance team

---

**Last Updated**: May 17, 2026
