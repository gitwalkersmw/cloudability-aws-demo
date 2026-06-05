# AWS Node.js Demo — Terraform Infrastructure

A production-ready AWS infrastructure for Node.js applications with Auto Scaling, Application Load Balancer, and RDS MySQL. Optimized for development/testing with a clear upgrade path to production. Includes cost tagging strategy for future Cloudability integration.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                         AWS VPC                              │
│  ┌────────────────┐         ┌────────────────┐             │
│  │ Public Subnet  │         │ Public Subnet  │             │
│  │   (ALB, NAT)   │         │     (ALB)      │             │
│  └────────┬───────┘         └────────┬───────┘             │
│           │                          │                      │
│  ┌────────▼──────────┐      ┌────────▼──────────┐         │
│  │ Private Subnet    │      │ Private Subnet    │         │
│  │  (EC2 Instances)  │      │  (EC2 Instances)  │         │
│  └────────┬──────────┘      └────────┬──────────┘         │
│           │                          │                      │
│  ┌────────▼──────────┐      ┌───────────────────┐         │
│  │ Database Subnet   │      │ Database Subnet   │         │
│  │   (RDS MySQL)     │      │    (Reserved)     │         │
│  └───────────────────┘      └───────────────────┘         │
└─────────────────────────────────────────────────────────────┘
```

**Key Components:**
- **VPC**: Multi-AZ deployment across 2 availability zones
- **Application Load Balancer**: Internet-facing with health checks
- **Auto Scaling Group**: 1-3 EC2 instances (t3.micro)
- **RDS MySQL**: Single-AZ for development (upgradeable to Multi-AZ)
- **CloudWatch**: Monitoring, logging, and auto-scaling triggers
- **IAM**: Least-privilege roles for EC2 instances
- **Parameter Store**: Secure storage for database credentials

## 📋 Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.9.0
- AWS Account with appropriate permissions
- AWS CLI configured with credentials
- (Optional) EC2 key pair for SSH access

### Required AWS Permissions

Your AWS credentials need the following permissions:
- EC2, VPC, Auto Scaling (full access)
- RDS (full access)
- IAM (role and policy management)
- CloudWatch, Systems Manager (read/write)
- Application Load Balancer (full access)

## 🚀 Quick Start

### 1. Clone and Configure

```bash
# Clone the repository
git clone <your-repo-url>
cd aws-nodejs-demo

# Copy and edit variables
cp terraform.tfvars.example terraform.tfvars
```

### 2. Update terraform.tfvars

**Minimum required changes:**

```hcl
# General
aws_region  = "us-east-1"
environment = "development"
app_name    = "nodejs-app"

# Database credentials (CHANGE THESE!)
db_password = "YourSecurePassword123!"

# Optional: Cost tracking
cost_center = "engineering"
owner       = "your-team"
```

### 3. Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy (takes ~10-15 minutes)
terraform apply
```

### 4. Access Your Application

After deployment completes, Terraform will output the ALB URL:

```bash
# Get the application URL
terraform output alb_url

# Access the application
curl $(terraform output -raw alb_url)

# Check health endpoint
curl $(terraform output -raw alb_url)/health
```

## 💰 Cost Estimates

### Development Environment (Default Configuration)

| Resource | Configuration | Monthly Cost |
|----------|--------------|--------------|
| EC2 Instances | 2x t3.micro | $15 (or free tier) |
| RDS MySQL | db.t3.micro, 20GB | $15 (or free tier) |
| Application Load Balancer | Standard | $20 |
| NAT Gateway | Single AZ | $35 |
| Data Transfer | ~5 GB | $5 |
| EBS Volumes | 2x 8GB gp3 | $2 |
| **Total** | | **~$92/month** |
| **With Free Tier** | | **~$62/month** |

### Cost Optimization Tips

1. **Free Tier**: t3.micro and db.t3.micro are free tier eligible (first 12 months)
2. **Development Hours**: Stop instances during non-working hours
3. **Single NAT Gateway**: Saves $32/month vs dual NAT (already configured)
4. **Single-AZ RDS**: Saves ~50% vs Multi-AZ (already configured)
5. **Right-sizing**: Monitor CloudWatch metrics and adjust instance types

## 📊 Cloudability Integration (Future)

The infrastructure is tagged and ready for Cloudability integration:

### Current Setup
- ✅ All resources tagged with Environment, Application, CostCenter, Owner
- ✅ Consistent naming convention across resources
- ✅ CloudWatch metrics enabled for cost analysis
- ✅ Resource grouping by application and environment

### When to Add Cloudability

Add Cloudability when:
- Monthly AWS spend exceeds $500
- Managing multiple environments/projects
- Need automated right-sizing recommendations
- Require detailed cost allocation and chargeback

### Cloudability Setup Steps

1. **Enable AWS Cost and Usage Report**
   ```bash
   # Create S3 bucket for cost reports
   aws s3 mb s3://your-org-cost-reports --region us-east-1
   
   # Enable Cost and Usage Report in AWS Console
   # Billing → Cost & Usage Reports → Create report
   ```

2. **Configure Cloudability**
   - Sign up at [cloudability.com](https://www.cloudability.com)
   - Connect AWS account using IAM role
   - Configure cost allocation tags
   - Set up budget alerts

3. **Integrate with Terraform**
   ```hcl
   # Add to terraform.tfvars
   cloudability_api_key = "your-api-key"
   enable_cloudability  = true
   ```

4. **Key Cloudability Features**
   - Real-time cost monitoring per resource
   - Budget alerts and forecasting
   - Right-sizing recommendations
   - Reserved Instance planning
   - Anomaly detection

## 🔧 Configuration

### Scaling Configuration

Adjust Auto Scaling in `terraform.tfvars`:

```hcl
# Development (cost-optimized)
asg_min_size         = 1
asg_max_size         = 3
asg_desired_capacity = 2

# Production (high availability)
asg_min_size         = 2
asg_max_size         = 6
asg_desired_capacity = 3
```

### Database Configuration

```hcl
# Development
db_instance_class = "db.t3.micro"
db_multi_az       = false

# Production
db_instance_class = "db.t3.medium"
db_multi_az       = true
```

### Monitoring

```hcl
# Enable detailed monitoring (additional cost)
enable_detailed_monitoring = true

# Set up alarm notifications
alarm_email = "alerts@example.com"
```

## 🔐 Security Best Practices

### Implemented Security Features

- ✅ **Network Isolation**: 3-tier architecture (public, private, database subnets)
- ✅ **Encryption**: RDS encryption at rest, SSL/TLS in transit
- ✅ **Secrets Management**: Database credentials in Parameter Store
- ✅ **Least Privilege IAM**: Minimal permissions for EC2 instances
- ✅ **Security Groups**: Restrictive ingress/egress rules
- ✅ **IMDSv2**: Required for EC2 metadata access
- ✅ **No Public Database**: RDS in private subnet only

### Additional Recommendations

1. **SSH Access**: Only enable if necessary, restrict to your IP
   ```hcl
   allowed_ssh_cidr_blocks = ["1.2.3.4/32"]
   ```

2. **Database Passwords**: Use AWS Secrets Manager in production
   ```bash
   # Store password in Secrets Manager
   aws secretsmanager create-secret \
     --name /nodejs-app/db/password \
     --secret-string "YourSecurePassword"
   ```

3. **SSL/TLS**: Add ACM certificate for HTTPS
   ```hcl
   # Add to variables
   acm_certificate_arn = "arn:aws:acm:..."
   ```

4. **WAF**: Add AWS WAF for additional protection
5. **VPC Flow Logs**: Enable for network traffic analysis

## 📈 Monitoring and Logging

### CloudWatch Dashboards

Access CloudWatch dashboards in AWS Console:
- EC2 metrics: CPU, memory, disk, network
- ALB metrics: Request count, latency, errors
- RDS metrics: CPU, connections, storage
- Auto Scaling: Group size, scaling activities

### Application Logs

Logs are automatically sent to CloudWatch Logs:
```bash
# View application logs
aws logs tail /aws/ec2/nodejs-app-development --follow

# View user-data logs (bootstrap)
aws logs tail /aws/ec2/nodejs-app-development --follow --filter-pattern "user-data"
```

### CloudWatch Alarms

Pre-configured alarms:
- High CPU utilization (EC2 and RDS)
- Unhealthy target count (< 1)
- Auto Scaling triggers (scale up/down)

## 🔄 Deployment Workflow

### Initial Deployment

```bash
terraform init
terraform plan
terraform apply
```

### Update Application Code

The user-data script runs only on instance launch. To update application code:

1. **Option A: Create new AMI**
   ```bash
   # Create AMI from running instance
   aws ec2 create-image --instance-id i-xxx --name nodejs-app-v2
   
   # Update launch template with new AMI
   # Trigger instance refresh
   ```

2. **Option B: Use deployment tool**
   - AWS CodeDeploy
   - Ansible
   - Custom deployment script

### Infrastructure Updates

```bash
# Review changes
terraform plan

# Apply updates
terraform apply

# Rollback if needed
terraform apply -var="ec2_instance_type=t3.micro"
```

### Destroy Infrastructure

```bash
# Remove all resources
terraform destroy

# Confirm deletion
# Type 'yes' when prompted
```

## 🎯 Upgrade Path to Production

### Phase 1: High Availability
```hcl
db_multi_az          = true
asg_min_size         = 2
asg_desired_capacity = 3
```

### Phase 2: Performance
```hcl
ec2_instance_type = "t3.medium"
db_instance_class = "db.t3.medium"
```

### Phase 3: Security
- Add SSL certificate (ACM)
- Enable WAF
- Implement AWS Secrets Manager
- Add VPC Flow Logs

### Phase 4: Observability
- Enable detailed monitoring
- Set up CloudWatch dashboards
- Configure SNS for alerts
- Integrate with Cloudability

## 📝 Outputs

After deployment, Terraform provides these outputs:

```bash
# Application URL
terraform output alb_url

# Database endpoint
terraform output rds_endpoint

# All outputs
terraform output
```

## 🐛 Troubleshooting

### Application Not Accessible

```bash
# Check ALB health
aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw target_group_arn)

# Check EC2 instances
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $(terraform output -raw autoscaling_group_name)

# View application logs
aws logs tail /aws/ec2/nodejs-app-development --follow
```

### Database Connection Issues

```bash
# Test from EC2 instance
aws ssm start-session --target i-xxx

# Inside instance
mysql -h $(aws ssm get-parameter --name /nodejs-app-development/db/host --query 'Parameter.Value' --output text) \
      -u admin -p
```

### High Costs

```bash
# Check running resources
aws ec2 describe-instances --filters "Name=tag:Application,Values=nodejs-app"
aws rds describe-db-instances
aws elbv2 describe-load-balancers

# Review CloudWatch metrics for right-sizing opportunities
```

## 📚 Additional Resources

- [Architecture Diagram](ARCHITECTURE.md) - Detailed architecture documentation
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [Cloudability Documentation](https://docs.cloudability.com/)

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For issues and questions:
- Open an issue in the repository
- Contact the DevOps team
- Check AWS documentation

---

**Note**: This infrastructure is optimized for development/testing. Review and adjust security settings, instance types, and high availability configuration before using in production.
