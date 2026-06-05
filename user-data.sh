#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# EC2 User Data Script - Node.js Application Bootstrap
# ══════════════════════════════════════════════════════════════════════════════

set -e

# Variables from Terraform
APP_NAME="${app_name}"
ENVIRONMENT="${environment}"
AWS_REGION="${aws_region}"
NODEJS_VERSION="${nodejs_version}"
APP_PORT="${app_port}"
PARAM_PREFIX="${name_prefix}"

# Logging
exec > >(tee /var/log/user-data.log)
exec 2>&1

echo "=========================================="
echo "Starting EC2 Bootstrap"
echo "App: $APP_NAME"
echo "Environment: $ENVIRONMENT"
echo "Region: $AWS_REGION"
echo "=========================================="

# ── System Updates ────────────────────────────────────────────────────────────

echo "[1/8] Updating system packages..."
dnf update -y

# ── Install Node.js ───────────────────────────────────────────────────────────

echo "[2/8] Installing Node.js $NODEJS_VERSION..."
curl -fsSL https://rpm.nodesource.com/setup_$${NODEJS_VERSION}.x | bash -
dnf install -y nodejs

# Verify installation
node --version
npm --version

# ── Install CloudWatch Agent ──────────────────────────────────────────────────

echo "[3/8] Installing CloudWatch Agent..."
dnf install -y amazon-cloudwatch-agent

# Configure CloudWatch Agent
cat > /opt/aws/amazon-cloudwatch-agent/etc/config.json <<'EOF'
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root"
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/nodejs-app/app.log",
            "log_group_name": "/aws/ec2/$${PARAM_PREFIX}",
            "log_stream_name": "{instance_id}/application",
            "timezone": "UTC"
          },
          {
            "file_path": "/var/log/user-data.log",
            "log_group_name": "/aws/ec2/$${PARAM_PREFIX}",
            "log_stream_name": "{instance_id}/user-data",
            "timezone": "UTC"
          }
        ]
      }
    }
  },
  "metrics": {
    "namespace": "$${PARAM_PREFIX}",
    "metrics_collected": {
      "mem": {
        "measurement": [
          {
            "name": "mem_used_percent",
            "rename": "MemoryUtilization",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60
      },
      "disk": {
        "measurement": [
          {
            "name": "used_percent",
            "rename": "DiskUtilization",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60,
        "resources": [
          "/"
        ]
      }
    }
  }
}
EOF

# Start CloudWatch Agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -s \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/config.json

# ── Create Application Directory ──────────────────────────────────────────────

echo "[4/8] Setting up application directory..."
mkdir -p /opt/nodejs-app
mkdir -p /var/log/nodejs-app
cd /opt/nodejs-app

# ── Fetch Database Credentials ────────────────────────────────────────────────

echo "[5/8] Fetching database credentials from Parameter Store..."
DB_HOST=$(aws ssm get-parameter --name "/$${PARAM_PREFIX}/db/host" --region $AWS_REGION --query 'Parameter.Value' --output text)
DB_NAME=$(aws ssm get-parameter --name "/$${PARAM_PREFIX}/db/name" --region $AWS_REGION --query 'Parameter.Value' --output text)
DB_USER=$(aws ssm get-parameter --name "/$${PARAM_PREFIX}/db/username" --region $AWS_REGION --with-decryption --query 'Parameter.Value' --output text)
DB_PASS=$(aws ssm get-parameter --name "/$${PARAM_PREFIX}/db/password" --region $AWS_REGION --with-decryption --query 'Parameter.Value' --output text)

# ── Create Node.js Application ────────────────────────────────────────────────

echo "[6/8] Creating Node.js application..."

# Create package.json
cat > package.json <<'EOF'
{
  "name": "nodejs-app",
  "version": "1.0.0",
  "description": "AWS Node.js Demo Application",
  "main": "server.js",
  "scripts": {
    "start": "node server.js"
  },
  "dependencies": {
    "express": "^4.18.2",
    "mysql2": "^3.6.5"
  }
}
EOF

# Create server.js
cat > server.js <<'EOFJS'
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

// Middleware
app.use(express.json());

// Health check endpoint
app.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ 
      status: 'healthy', 
      database: 'connected',
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('Health check failed:', error);
    res.status(503).json({ 
      status: 'unhealthy', 
      database: 'disconnected',
      error: error.message 
    });
  }
});

// Main route
app.get('/', (req, res) => {
  const html = `
    <!DOCTYPE html>
    <html lang="en">
    <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>$${process.env.APP_NAME || 'AWS Demo'}</title>
      <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
          font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
          background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
          display: flex;
          align-items: center;
          justify-content: center;
          min-height: 100vh;
          padding: 20px;
        }
        .card {
          background: white;
          border-radius: 16px;
          padding: 48px;
          box-shadow: 0 20px 60px rgba(0,0,0,0.3);
          text-align: center;
          max-width: 600px;
          width: 100%;
        }
        .logo { font-size: 64px; margin-bottom: 24px; }
        h1 { font-size: 32px; color: #1a202c; margin-bottom: 12px; }
        .subtitle { color: #718096; font-size: 16px; margin-bottom: 32px; line-height: 1.6; }
        .badge {
          display: inline-block;
          background: #ebf8ff;
          color: #2b6cb0;
          border-radius: 9999px;
          padding: 8px 16px;
          font-size: 14px;
          font-weight: 600;
          margin: 6px;
        }
        .badge.green { background: #f0fff4; color: #276749; }
        .badge.purple { background: #faf5ff; color: #6b46c1; }
        .meta { 
          margin-top: 32px; 
          padding-top: 32px;
          border-top: 1px solid #e2e8f0;
          font-size: 13px; 
          color: #a0aec0; 
        }
        .info { 
          background: #f7fafc;
          border-radius: 8px;
          padding: 16px;
          margin-top: 24px;
          text-align: left;
        }
        .info-item {
          display: flex;
          justify-content: space-between;
          padding: 8px 0;
          border-bottom: 1px solid #e2e8f0;
        }
        .info-item:last-child { border-bottom: none; }
        .info-label { font-weight: 600; color: #4a5568; }
        .info-value { color: #718096; font-family: monospace; }
      </style>
    </head>
    <body>
      <div class="card">
        <div class="logo">☁️</div>
        <h1>$${process.env.APP_NAME || 'AWS Demo'}</h1>
        <p class="subtitle">
          Node.js application running on AWS with Auto Scaling, 
          Application Load Balancer, and RDS MySQL
        </p>
        <span class="badge green">● Healthy</span>
        <span class="badge">Environment: $${process.env.ENVIRONMENT || 'development'}</span>
        <span class="badge purple">Region: $${process.env.AWS_REGION || 'us-east-1'}</span>
        
        <div class="info">
          <div class="info-item">
            <span class="info-label">Instance ID</span>
            <span class="info-value">$${process.env.INSTANCE_ID || 'N/A'}</span>
          </div>
          <div class="info-item">
            <span class="info-label">Availability Zone</span>
            <span class="info-value">$${process.env.AVAILABILITY_ZONE || 'N/A'}</span>
          </div>
          <div class="info-item">
            <span class="info-label">Node.js Version</span>
            <span class="info-value">$${process.version}</span>
          </div>
        </div>
        
        <div class="meta">
          EC2 · Auto Scaling · ALB · RDS MySQL · Terraform
        </div>
      </div>
    </body>
    </html>
  `;
  res.send(html);
});

// API endpoint to test database
app.get('/api/db-test', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT VERSION() as version, NOW() as current_time');
    res.json({
      success: true,
      database: {
        version: rows[0].version,
        current_time: rows[0].current_time
      }
    });
  } catch (error) {
    console.error('Database test failed:', error);
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Graceful shutdown
process.on('SIGTERM', async () => {
  console.log('SIGTERM received, closing server gracefully...');
  await pool.end();
  process.exit(0);
});

process.on('SIGINT', async () => {
  console.log('SIGINT received, closing server gracefully...');
  await pool.end();
  process.exit(0);
});

// Start server
app.listen(port, () => {
  console.log(`Server running on port $${port}`);
  console.log(`Environment: $${process.env.ENVIRONMENT}`);
  console.log(`Database: $${process.env.DB_HOST}`);
});
EOFJS

# Install dependencies
echo "Installing npm dependencies..."
npm install

# ── Create Systemd Service ────────────────────────────────────────────────────

echo "[7/8] Creating systemd service..."

# Get instance metadata
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)
AVAILABILITY_ZONE=$(ec2-metadata --availability-zone | cut -d " " -f 2)

# Create environment file
cat > /opt/nodejs-app/.env <<EOF
PORT=$APP_PORT
APP_NAME=$APP_NAME
ENVIRONMENT=$ENVIRONMENT
AWS_REGION=$AWS_REGION
DB_HOST=$DB_HOST
DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASS
INSTANCE_ID=$INSTANCE_ID
AVAILABILITY_ZONE=$AVAILABILITY_ZONE
NODE_ENV=production
EOF

# Create systemd service file
cat > /etc/systemd/system/nodejs-app.service <<EOF
[Unit]
Description=Node.js Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/nodejs-app
EnvironmentFile=/opt/nodejs-app/.env
ExecStart=/usr/bin/node server.js
Restart=always
RestartSec=10
StandardOutput=append:/var/log/nodejs-app/app.log
StandardError=append:/var/log/nodejs-app/app.log

# Security
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

# ── Start Application ─────────────────────────────────────────────────────────

echo "[8/8] Starting application..."
systemctl daemon-reload
systemctl enable nodejs-app
systemctl start nodejs-app

# Wait for application to start
sleep 5

# Check status
systemctl status nodejs-app --no-pager

echo "=========================================="
echo "Bootstrap completed successfully!"
echo "Application is running on port $APP_PORT"
echo "=========================================="

# Made with Bob
