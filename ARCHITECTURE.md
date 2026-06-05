# AWS Infrastructure Architecture Plan

## Overview
Development/testing AWS infrastructure for a Node.js application with MySQL database, Auto Scaling, and Load Balancing. Designed with cost optimization and future Cloudability integration in mind.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         AWS Account                              │
│                                                                   │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │                    VPC (10.0.0.0/16)                       │ │
│  │                                                             │ │
│  │  ┌──────────────────┐         ┌──────────────────┐        │ │
│  │  │  Public Subnet   │         │  Public Subnet   │        │ │
│  │  │  (10.0.1.0/24)   │         │  (10.0.2.0/24)   │        │ │
│  │  │   AZ: us-east-1a │         │   AZ: us-east-1b │        │ │
│  │  │                  │         │                  │        │ │
│  │  │  ┌────────────┐  │         │  ┌────────────┐  │        │ │
│  │  │  │ NAT Gateway│  │         │  │    ALB     │  │        │ │
│  │  │  └────────────┘  │         │  └────────────┘  │        │ │
│  │  │                  │         │                  │        │ │
│  │  │  ┌────────────┐  │         │                  │        │ │
│  │  │  │    ALB     │◄─┼─────────┼──────────────────┘        │ │
│  │  │  └────────────┘  │         │                            │ │
│  │  └──────────────────┘         └──────────────────┘        │ │
│  │           │                            │                   │ │
│  │           │                            │                   │ │
│  │  ┌────────▼──────────┐       ┌────────▼──────────┐        │ │
│  │  │  Private Subnet   │       │  Private Subnet   │        │ │
│  │  │  (10.0.11.0/24)   │       │  (10.0.12.0/24)   │        │ │
│  │  │   AZ: us-east-1a  │       │   AZ: us-east-1b  │        │ │
│  │  │                   │       │                   │        │ │
│  │  │  ┌─────────────┐  │       │  ┌─────────────┐  │        │ │
│  │  │  │ EC2 Instance│  │       │  │ EC2 Instance│  │        │ │
│  │  │  │  (Node.js)  │  │       │  │  (Node.js)  │  │        │ │
│  │  │  └─────────────┘  │       │  └─────────────┘  │        │ │
│  │  │                   │       │                   │        │ │
│  │  └───────────────────┘       └───────────────────┘        │ │
│  │           │                            │                   │ │
│  │           │                            │                   │ │
│  │  ┌────────▼──────────┐       ┌────────▼──────────┐        │ │
│  │  │  Database Subnet  │       │  Database Subnet  │        │ │
│  │  │  (10.0.21.0/24)   │       │  (10.0.22.0/24)   │        │ │
│  │  │   AZ: us-east-1a  │       │   AZ: us-east-1b  │        │ │
│  │  │                   │       │                   │        │ │
│  │  │  ┌─────────────┐  │       │                   │        │ │
│  │  │  │RDS MySQL    │  │       │  (Standby for    │        │ │
│  │  │  │(Single-AZ)  │  │       │   future upgrade)│        │ │
│  │  │  └─────────────┘  │       │                   │        │ │
│  │  └───────────────────┘       └───────────────────┘        │ │
│  │                                                             │ │
│  └─────────────────────────────────────────────────────────────┘ │
│                                                                   │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │                    Supporting Services                       │ │
│  │                                                               │ │
│  │  • Auto Scaling Group (min: 1, max: 3, desired: 2)          │ │
│  │  • Launch Template (AMI, instance type, user data)           │ │
│  │  • IAM Roles & Instance Profiles                             │ │
│  │  • CloudWatch Alarms & Metrics                               │ │
│  │  • Systems Manager Parameter Store (secrets)                 │ │
│  └─────────────────────────────────────────────────────────────┘ │
│                                                                   │
└───────────────────────────────────────────────────────────────────┘
                              │
                              │ Future Integration
                              ▼
                    ┌──────────────────┐
                    │   Cloudability   │
                    │  (To be added)   │
                    └──────────────────┘
```

## Components

### 1. Network Architecture

#### VPC Configuration
- **CIDR Block**: 10.0.0.0/16
- **DNS Support**: Enabled
- **DNS Hostnames**: Enabled
- **Multi-AZ**: us-east-1a, us-east-1b (cost-optimized)

#### Subnets
| Type | CIDR | AZ | Purpose |
|------|------|----|---------| 
| Public | 10.0.1.0/24 | us-east-1a | ALB, NAT Gateway |
| Public | 10.0.2.0/24 | us-east-1b | ALB (HA) |
| Private | 10.0.11.0/24 | us-east-1a | EC2 Application Servers |
| Private | 10.0.12.0/24 | us-east-1b | EC2 Application Servers |
| Database | 10.0.21.0/24 | us-east-1a | RDS MySQL |
| Database | 10.0.22.0/24 | us-east-1b | Reserved for future Multi-AZ |

#### Internet Connectivity
- **Internet Gateway**: Attached to VPC for public subnet internet access
- **NAT Gateway**: Single NAT Gateway in us-east-1a (cost optimization for dev/test)
- **Route Tables**: 
  - Public: Routes to Internet Gateway
  - Private: Routes to NAT Gateway
  - Database: No internet access (isolated)

### 2. Security Groups

#### ALB Security Group
- **Inbound**: 
  - HTTP (80) from 0.0.0.0/0
  - HTTPS (443) from 0.0.0.0/0 (optional, for future SSL)
- **Outbound**: All traffic to EC2 security group

#### EC2 Security Group
- **Inbound**:
  - HTTP (3000) from ALB security group (Node.js default port)
  - SSH (22) from your IP address (for debugging)
- **Outbound**: 
  - MySQL (3306) to RDS security group
  - HTTPS (443) to 0.0.0.0/0 (for npm packages)

#### RDS Security Group
- **Inbound**: MySQL (3306) from EC2 security group
- **Outbound**: None required

### 3. Compute Layer

#### Application Load Balancer
- **Type**: Application Load Balancer
- **Scheme**: Internet-facing
- **Subnets**: Public subnets in both AZs
- **Target Group**: 
  - Protocol: HTTP
  - Port: 3000
  - Health Check: `/health` or `/`
  - Healthy Threshold: 2
  - Unhealthy Threshold: 2
  - Timeout: 5s
  - Interval: 30s

#### EC2 Auto Scaling (Development Configuration)
- **Launch Template**:
  - AMI: Amazon Linux 2023 (latest)
  - Instance Type: t3.micro (free tier eligible) or t3.small
  - User Data: Bootstrap script to install Node.js, npm, and application
  - IAM Instance Profile: EC2 role with SSM, CloudWatch access
  
- **Auto Scaling Group**:
  - Min Size: 1 (cost optimization)
  - Max Size: 3
  - Desired Capacity: 2
  - Health Check Type: ELB
  - Health Check Grace Period: 300s
  - Subnets: Private subnets in both AZs
  
- **Scaling Policies**:
  - Scale Up: CPU > 70% for 2 consecutive periods (5 min)
  - Scale Down: CPU < 30% for 5 consecutive periods (5 min)

### 4. Database Layer

#### RDS MySQL (Development Configuration)
- **Engine**: MySQL 8.0
- **Instance Class**: db.t3.micro (free tier eligible) or db.t3.small
- **Storage**: 
  - Type: gp3
  - Size: 20 GB (minimum)
  - Auto-scaling: Disabled (cost optimization)
  
- **High Availability**:
  - Multi-AZ: Disabled (dev/test environment)
  - Automated Backups: 3 days retention (minimum)
  - Backup Window: 03:00-04:00 UTC
  - Maintenance Window: Sun 04:00-05:00 UTC
  
- **Security**:
  - Encryption at Rest: Enabled
  - Encryption in Transit: Required (SSL)
  - Public Access: Disabled
  - DB Subnet Group: Database subnets
  
- **Performance**:
  - Parameter Group: Custom (adjust for development workload)
  - Max Connections: 100 (default for t3.micro)

### 5. IAM Configuration

#### EC2 Instance Role
- **Policies**:
  - `AmazonSSMManagedInstanceCore` (Systems Manager access)
  - `CloudWatchAgentServerPolicy` (CloudWatch metrics/logs)
  - Custom policy for Secrets Manager (database credentials)
  - Custom policy for S3 (if needed for application assets)

#### Terraform Execution Role
- **Policies**:
  - EC2, VPC, RDS, IAM, Auto Scaling full access
  - CloudWatch, Systems Manager read/write
  - Cost Explorer read access (for future Cloudability integration)

### 6. Monitoring & Logging

#### CloudWatch
- **Metrics**:
  - EC2: CPU, Network (basic monitoring)
  - ALB: Request count, latency, HTTP errors
  - RDS: CPU, connections, storage
  - Auto Scaling: Group size, scaling activities
  
- **Alarms** (Basic Set):
  - High CPU (EC2 > 80%)
  - Unhealthy target count (< 1)
  - Database connection errors
  
- **Logs**:
  - Application logs from EC2 instances (via CloudWatch agent)
  - ALB access logs (optional, stored in S3)

### 7. Cost Optimization & Tagging

#### Cost Tagging Strategy (Cloudability-Ready)
All resources tagged with:
- `Environment`: development
- `Application`: aws-nodejs-app
- `ManagedBy`: terraform
- `CostCenter`: [your cost center]
- `Owner`: [team/owner]
- `Project`: aws-demo

#### Development Cost Optimization
- **Single NAT Gateway**: ~$32/month savings vs dual NAT
- **Single-AZ RDS**: ~50% cost savings vs Multi-AZ
- **t3.micro instances**: Free tier eligible (750 hours/month)
- **Minimal backup retention**: 3 days vs 7+ days
- **No Reserved Instances**: Pay-as-you-go for flexibility

#### Future Cloudability Integration
When ready to add Cloudability:
1. Enable AWS Cost and Usage Report
2. Create S3 bucket for cost data export
3. Configure Cloudability API integration
4. Set up budget alerts and dashboards
5. Enable right-sizing recommendations

### 8. Application Architecture

#### Node.js Application Structure
```
nodejs-app/
├── package.json
├── server.js
├── routes/
│   ├── index.js
│   └── health.js
├── config/
│   └── database.js
└── public/
    └── index.html
```

#### Key Features
- **Express.js**: Web framework
- **mysql2**: MySQL client with connection pooling
- **Environment Variables**: Database credentials from Parameter Store
- **Health Check**: `/health` endpoint for ALB
- **Graceful Shutdown**: Handle SIGTERM for Auto Scaling
- **Error Handling**: Proper error responses and logging

#### User Data Bootstrap Script
```bash
#!/bin/bash
# Update system
yum update -y

# Install Node.js 18.x
curl -fsSL https://rpm.nodesource.com/setup_18.x | bash -
yum install -y nodejs

# Install CloudWatch agent
yum install -y amazon-cloudwatch-agent

# Create app directory
mkdir -p /opt/nodejs-app
cd /opt/nodejs-app

# Download application code (from S3 or Git)
# Install dependencies
npm install

# Configure environment variables from Parameter Store
# Start application as systemd service
systemctl enable nodejs-app
systemctl start nodejs-app
```

### 9. Sample Node.js Application

#### server.js
```javascript
const express = require('express');
const mysql = require('mysql2/promise');
const app = express();
const port = process.env.PORT || 3000;

// Database connection pool
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

// Health check endpoint
app.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'healthy', database: 'connected' });
  } catch (error) {
    res.status(503).json({ status: 'unhealthy', error: error.message });
  }
});

// Main route
app.get('/', (req, res) => {
  res.send(`
    <html>
      <head><title>AWS Node.js Demo</title></head>
      <body>
        <h1>AWS Node.js Application</h1>
        <p>Running on EC2 with Auto Scaling and RDS MySQL</p>
        <p>Environment: ${process.env.ENVIRONMENT || 'development'}</p>
      </body>
    </html>
  `);
});

// Graceful shutdown
process.on('SIGTERM', async () => {
  console.log('SIGTERM received, closing server...');
  await pool.end();
  process.exit(0);
});

app.listen(port, () => {
  console.log(`Server running on port ${port}`);
});
```

## Security Best Practices

1. **Network Isolation**: Multi-tier architecture with isolated subnets
2. **Least Privilege**: IAM roles with minimal required permissions
3. **Encryption**: Data encrypted at rest (RDS, EBS) and in transit (SSL/TLS)
4. **Secrets Management**: Database credentials in AWS Secrets Manager or Parameter Store
5. **SSH Access**: Restricted to specific IP addresses or use Systems Manager Session Manager
6. **Security Groups**: Principle of least privilege for all traffic
7. **Regular Updates**: Automated patching via Systems Manager

## Development vs Production Differences

| Feature | Development | Production |
|---------|-------------|------------|
| NAT Gateway | Single (1 AZ) | Dual (2 AZs) |
| RDS Multi-AZ | Disabled | Enabled |
| Instance Type | t3.micro/small | t3.medium+ |
| Min Instances | 1 | 2 |
| Backup Retention | 3 days | 7-30 days |
| Monitoring | Basic | Detailed |
| SSL Certificate | Optional | Required |
| Cloudability | Tagging only | Full integration |

## Cost Estimates (Development)

**Monthly Costs (us-east-1)**:
- EC2 (2x t3.micro): ~$15 (or free tier)
- RDS (db.t3.micro): ~$15 (or free tier)
- ALB: ~$20
- NAT Gateway: ~$35
- Data Transfer: ~$5-10
- **Total**: ~$90/month (or ~$70 with free tier)

## Disaster Recovery (Development)

- **RTO**: 30-60 minutes (manual recovery)
- **RPO**: 24 hours (daily automated backups)
- **Backup Strategy**: 3-day automated backups
- **Recovery Testing**: As needed

## Scalability Path

1. **Current**: 1-3 instances, single-AZ RDS
2. **Phase 2**: Add Multi-AZ RDS, increase max instances to 6
3. **Phase 3**: Add read replicas, implement caching (ElastiCache)
4. **Phase 4**: Multi-region deployment, CloudFront CDN

## Next Steps

1. Review and approve this architecture design
2. Implement Terraform modules for each component
3. Create sample Node.js application
4. Deploy to AWS and test functionality
5. Set up basic monitoring and alerts
6. Document Cloudability integration process for future use
7. Perform load testing and optimization