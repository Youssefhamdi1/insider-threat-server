# FREE Cloud Deployment Guide for Insider Threat Detection System

This guide shows you how to deploy your insider threat detection system **completely FREE** using various cloud platforms' free tiers.

## 🆓 **Best FREE Options (2024)**

### **1. Render.com** ⭐ **RECOMMENDED**
- **Free Tier**: 750 hours/month
- **RAM**: 512MB
- **CPU**: Shared
- **Storage**: 1GB
- **Sleep**: After 15 min inactivity
- **Perfect for**: Development, testing, small production

### **2. Railway.app**
- **Free Tier**: $5 credit monthly
- **RAM**: 512MB
- **CPU**: Shared
- **Storage**: 1GB
- **No sleep**: Always running
- **Perfect for**: Small production apps

### **3. Fly.io**
- **Free Tier**: 3 shared-cpu-1x VMs
- **RAM**: 256MB per VM
- **CPU**: Shared
- **Storage**: 3GB
- **Global**: Multiple regions
- **Perfect for**: Global distribution

### **4. Google Cloud Run**
- **Free Tier**: 2 million requests/month
- **RAM**: 512MB
- **CPU**: 1 vCPU
- **Storage**: 1GB
- **Serverless**: Pay per use
- **Perfect for**: Variable traffic

### **5. AWS Free Tier**
- **Free Tier**: 12 months
- **EC2**: t2.micro (1GB RAM)
- **Storage**: 30GB
- **Perfect for**: Learning AWS

## 🚀 **Quick Start - Render.com (Easiest)**

### **Step 1: Prepare Your Repository**
```bash
# Create a new GitHub repository
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/yourusername/insider-threat-server.git
git push -u origin main
```

### **Step 2: Deploy on Render**
1. Go to [render.com](https://render.com)
2. Sign up with GitHub
3. Click "New +" → "Web Service"
4. Connect your GitHub repository
5. Configure:
   - **Name**: `insider-threat-server`
   - **Environment**: `Docker`
   - **Dockerfile Path**: `./Dockerfile`
   - **Port**: `5000`
   - **Plan**: `Free`

### **Step 3: Environment Variables**
Add these in Render dashboard:
```
SECRET_KEY=your-secret-key-here
MONGO_URI=mongodb+srv://username:password@cluster.mongodb.net/insider_threat_db
FLASK_ENV=production
FLASK_DEBUG=false
```

### **Step 4: Database Setup**
Use **MongoDB Atlas Free Tier** (512MB):
1. Go to [mongodb.com/cloud/atlas](https://mongodb.com/cloud/atlas)
2. Create free cluster
3. Get connection string
4. Add to Render environment variables

## 🛠️ **Optimized Dockerfile for Free Tiers**

```dockerfile
# Lightweight Dockerfile for free tier deployment
FROM python:3.11-slim

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    FLASK_ENV=production \
    PORT=5000

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create app directory
WORKDIR /app

# Copy requirements and install Python packages
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Create non-root user
RUN useradd --create-home --shell /bin/bash app && \
    chown -R app:app /app
USER app

# Expose port
EXPOSE 5000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:5000/health || exit 1

# Run application
CMD ["python", "app.py"]
```

## 📱 **Railway.app Deployment**

### **Step 1: Install Railway CLI**
```bash
# Install Railway CLI
npm install -g @railway/cli

# Login to Railway
railway login
```

### **Step 2: Deploy**
```bash
# Initialize Railway project
railway init

# Deploy
railway up
```

### **Step 3: Configure Environment**
```bash
# Set environment variables
railway variables set SECRET_KEY=your-secret-key
railway variables set MONGO_URI=your-mongodb-uri
railway variables set FLASK_ENV=production
```

## ✈️ **Fly.io Deployment**

### **Step 1: Install Fly CLI**
```bash
# Install flyctl
curl -L https://fly.io/install.sh | sh

# Login
fly auth login
```

### **Step 2: Create Fly App**
```bash
# Create fly.toml configuration
cat > fly.toml << 'EOF'
app = "insider-threat-server"
primary_region = "iad"

[build]

[http_service]
  internal_port = 5000
  force_https = true
  auto_stop_machines = true
  auto_start_machines = true
  min_machines_running = 0
  processes = ["app"]

[[vm]]
  cpu_kind = "shared"
  cpus = 1
  memory_mb = 256

[env]
  PORT = "5000"
  FLASK_ENV = "production"
EOF

# Deploy
fly deploy
```

## ☁️ **Google Cloud Run Deployment**

### **Step 1: Setup Google Cloud**
```bash
# Install gcloud CLI
curl https://sdk.cloud.google.com | bash

# Login
gcloud auth login

# Set project
gcloud config set project YOUR_PROJECT_ID
```

### **Step 2: Deploy**
```bash
# Build and deploy
gcloud run deploy insider-threat-server \
    --source . \
    --platform managed \
    --region us-central1 \
    --allow-unauthenticated \
    --memory 512Mi \
    --cpu 1 \
    --port 5000
```

## 🆓 **AWS Free Tier Deployment**

### **Step 1: Launch EC2 Instance**
```bash
# Using AWS CLI
aws ec2 run-instances \
    --image-id ami-0c02fb55956c7d316 \
    --count 1 \
    --instance-type t2.micro \
    --key-name your-key-pair \
    --security-group-ids sg-xxxxxxxxx
```

### **Step 2: Connect and Deploy**
```bash
# SSH to instance
ssh -i your-key.pem ubuntu@your-instance-ip

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Clone and deploy
git clone https://github.com/yourusername/insider-threat-server.git
cd insider-threat-server
docker-compose up -d
```

## 💾 **Free Database Options**

### **1. MongoDB Atlas** (Recommended)
- **Free Tier**: 512MB storage
- **Connection**: Up to 500 connections
- **Perfect for**: Production use

### **2. PlanetScale**
- **Free Tier**: 1 database, 1GB storage
- **MySQL**: Serverless
- **Perfect for**: MySQL-based apps

### **3. Supabase**
- **Free Tier**: 500MB database
- **PostgreSQL**: With real-time features
- **Perfect for**: Modern web apps

## 🔧 **Optimization for Free Tiers**

### **Memory Optimization**
```python
# In app.py, add memory optimization
import os
os.environ['PYTHONHASHSEED'] = '0'

# Use smaller worker count for Gunicorn
CMD ["gunicorn", "--workers", "1", "--threads", "2", "--bind", "0.0.0.0:5000", "app:app"]
```

### **Database Optimization**
```python
# Use connection pooling
from pymongo import MongoClient
client = MongoClient(uri, maxPoolSize=10, minPoolSize=1)
```

### **Static File Serving**
```python
# Serve static files efficiently
from flask import send_from_directory

@app.route('/static/<path:filename>')
def static_files(filename):
    return send_from_directory('static', filename)
```

## 📊 **Free Tier Limitations & Solutions**

| Platform | Limitation | Solution |
|----------|------------|----------|
| **Render** | Sleeps after 15min | Use uptime monitoring |
| **Railway** | $5 credit/month | Monitor usage |
| **Fly.io** | 3 VMs max | Use single VM |
| **Cloud Run** | Cold starts | Keep warm with cron |
| **AWS** | 12 months only | Plan migration |

## 🚨 **Important Notes**

### **Security Considerations**
- Change default passwords
- Use environment variables for secrets
- Enable HTTPS (most platforms provide free SSL)
- Regular backups

### **Monitoring**
```bash
# Add health check endpoint
@app.route('/health')
def health_check():
    return {'status': 'healthy', 'timestamp': datetime.now().isoformat()}
```

### **Backup Strategy**
```bash
# Automated backup script
#!/bin/bash
# Backup to free cloud storage (Google Drive, Dropbox)
mongodump --uri="$MONGO_URI" --archive | gzip > backup_$(date +%Y%m%d).gz
```

## 🎯 **Recommended Free Stack**

### **For Development/Testing:**
- **Platform**: Render.com
- **Database**: MongoDB Atlas
- **Storage**: GitHub (code)
- **Monitoring**: UptimeRobot (free)

### **For Small Production:**
- **Platform**: Railway.app
- **Database**: MongoDB Atlas
- **CDN**: Cloudflare (free)
- **Monitoring**: Built-in platform monitoring

## 📈 **Scaling from Free Tier**

When you outgrow free tiers:
1. **Render**: Upgrade to Starter ($7/month)
2. **Railway**: Pay-as-you-go pricing
3. **Fly.io**: Scale to paid instances
4. **Cloud Run**: Pay per request
5. **AWS**: Move to paid instances

## 🆘 **Troubleshooting Free Tier Issues**

### **Common Problems:**
1. **Out of Memory**: Reduce worker count
2. **Cold Starts**: Implement health checks
3. **Sleep Mode**: Use uptime monitoring
4. **Database Limits**: Optimize queries

### **Debug Commands:**
```bash
# Check memory usage
docker stats

# Check logs
docker logs container_name

# Monitor resources
htop
```

## 🎉 **Success Checklist**

- [ ] Application deployed successfully
- [ ] Database connected and working
- [ ] SSL certificate active
- [ ] Health checks responding
- [ ] Admin user created
- [ ] Monitoring configured
- [ ] Backup strategy implemented

**Your insider threat detection system is now running completely FREE in the cloud!** 🚀
