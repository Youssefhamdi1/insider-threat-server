# Cloud Deployment Guide for Insider Threat Detection System

This guide provides step-by-step instructions for deploying your insider threat detection system to various cloud providers.

## 🚀 Quick Start

### Automated Deployment (Recommended)
```bash
# Make the deployment script executable
chmod +x deploy.sh

# Run the automated deployment
./deploy.sh
```

The script will guide you through:
- Domain configuration
- Cloud provider selection
- SSL certificate setup
- Database initialization
- Security configuration

## 📋 Prerequisites

### System Requirements
- **CPU**: 2+ cores
- **RAM**: 4GB+ (8GB recommended)
- **Storage**: 20GB+ SSD
- **OS**: Ubuntu 20.04+ or CentOS 8+

### Software Requirements
- Docker 20.10+
- Docker Compose 2.0+
- Git
- OpenSSL (for certificate generation)

## ☁️ Cloud Provider Specific Instructions

### 1. AWS (Amazon Web Services)

#### EC2 Instance Setup
```bash
# Launch EC2 instance (t3.medium or larger)
# Security Group: Allow ports 22, 80, 443
# Storage: 20GB+ EBS volume

# Connect to instance
ssh -i your-key.pem ubuntu@your-instance-ip

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker ubuntu

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

#### SSL Certificates with ACM
1. Request certificate in AWS Certificate Manager
2. Validate domain ownership
3. Update `nginx.production.conf`:
```nginx
ssl_certificate /etc/ssl/certs/your-domain.crt;
ssl_certificate_key /etc/ssl/private/your-domain.key;
```

#### Load Balancer Setup
```bash
# Create Application Load Balancer
# Target Group: EC2 instance
# Health Check: /health endpoint
# SSL Certificate: ACM certificate
```

### 2. Google Cloud Platform

#### Compute Engine Setup
```bash
# Create VM instance
gcloud compute instances create insider-threat-server \
    --image-family=ubuntu-2004-lts \
    --image-project=ubuntu-os-cloud \
    --machine-type=e2-medium \
    --boot-disk-size=20GB \
    --tags=http-server,https-server

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
```

#### SSL with Google Cloud Load Balancer
1. Create managed SSL certificate
2. Configure load balancer
3. Update DNS records

### 3. Azure

#### Virtual Machine Setup
```bash
# Create VM using Azure CLI
az vm create \
    --resource-group myResourceGroup \
    --name insider-threat-vm \
    --image Ubuntu2004 \
    --size Standard_B2s \
    --admin-username azureuser \
    --generate-ssh-keys

# Open ports
az vm open-port --port 80 --resource-group myResourceGroup --name insider-threat-vm
az vm open-port --port 443 --resource-group myResourceGroup --name insider-threat-vm
```

#### Application Gateway Setup
1. Create Application Gateway
2. Configure SSL termination
3. Set up health probes

### 4. DigitalOcean

#### Droplet Setup
```bash
# Create droplet via web interface or API
# Size: 4GB RAM, 2 CPU, 80GB SSD
# Image: Ubuntu 20.04

# Connect to droplet
ssh root@your-droplet-ip

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
```

#### Load Balancer Setup
1. Create DigitalOcean Load Balancer
2. Add droplet as backend
3. Configure SSL certificate

### 5. Vultr

#### Cloud Compute Setup
```bash
# Create instance via web interface
# Plan: 4GB RAM, 2 CPU, 80GB SSD
# OS: Ubuntu 20.04

# Connect to instance
ssh root@your-instance-ip

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
```

## 🔧 Manual Deployment Steps

### 1. Server Preparation
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install required packages
sudo apt install -y curl wget git openssl

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

### 2. Application Deployment
```bash
# Clone repository
git clone https://github.com/your-username/insider-threat-server.git
cd insider-threat-server

# Generate production environment
cp env.production.example .env.production
# Edit .env.production with your settings

# Generate SSL certificates
mkdir -p certs/server
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout certs/server/server.key \
    -out certs/server/server.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=yourdomain.com"

# Deploy application
docker-compose -f docker-compose.production.yml --env-file .env.production up -d --build
```

### 3. Database Initialization
```bash
# Wait for MongoDB to start
sleep 30

# Initialize database with admin user
docker-compose -f docker-compose.production.yml exec mongo mongosh --username root --password your-mongo-password --authenticationDatabase admin --eval "
use insider_threat_db;
db.users.insertOne({
    username: 'admin',
    password_hash: 'your-hashed-password',
    role: 'admin',
    created_at: new Date(),
    last_login: null,
    session_token: null
});
"
```

## 🔒 Security Configuration

### Firewall Setup
```bash
# UFW (Ubuntu)
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable

# iptables (CentOS/RHEL)
sudo firewall-cmd --permanent --add-port=22/tcp
sudo firewall-cmd --permanent --add-port=80/tcp
sudo firewall-cmd --permanent --add-port=443/tcp
sudo firewall-cmd --reload
```

### SSL Certificate Management
```bash
# Let's Encrypt (recommended for production)
sudo apt install certbot
sudo certbot certonly --standalone -d yourdomain.com -d www.yourdomain.com

# Update nginx configuration to use Let's Encrypt certificates
# Certificates location: /etc/letsencrypt/live/yourdomain.com/
```

### Security Headers
The production nginx configuration includes:
- HSTS (HTTP Strict Transport Security)
- X-Frame-Options
- X-Content-Type-Options
- X-XSS-Protection
- Referrer-Policy

## 📊 Monitoring and Maintenance

### Health Checks
```bash
# Check application status
curl https://yourdomain.com/health

# Check Docker containers
docker-compose -f docker-compose.production.yml ps

# View logs
docker-compose -f docker-compose.production.yml logs -f
```

### Backup Strategy
```bash
# Create backup script
cat > backup.sh << 'EOF'
#!/bin/bash
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/backups/insider-threat-$DATE"

mkdir -p $BACKUP_DIR

# Backup MongoDB
docker-compose -f docker-compose.production.yml exec -T mongo mongodump --username root --password $MONGO_PASSWORD --authenticationDatabase admin --db insider_threat_db --archive > $BACKUP_DIR/mongodb-backup.archive

# Backup application data
cp -r logs $BACKUP_DIR/
cp -r certs $BACKUP_DIR/

# Compress backup
tar -czf $BACKUP_DIR.tar.gz $BACKUP_DIR
rm -rf $BACKUP_DIR

echo "Backup completed: $BACKUP_DIR.tar.gz"
EOF

chmod +x backup.sh
```

### Log Rotation
```bash
# Configure logrotate
sudo cat > /etc/logrotate.d/insider-threat << 'EOF'
/var/lib/docker/containers/*/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 0644 root root
}
EOF
```

## 🚨 Troubleshooting

### Common Issues

#### 1. Container Won't Start
```bash
# Check logs
docker-compose -f docker-compose.production.yml logs

# Check resource usage
docker stats

# Restart services
docker-compose -f docker-compose.production.yml restart
```

#### 2. Database Connection Issues
```bash
# Check MongoDB status
docker-compose -f docker-compose.production.yml exec mongo mongosh --eval "db.adminCommand('ping')"

# Check network connectivity
docker-compose -f docker-compose.production.yml exec flask_app ping mongo
```

#### 3. SSL Certificate Issues
```bash
# Test SSL certificate
openssl s_client -connect yourdomain.com:443 -servername yourdomain.com

# Check certificate validity
openssl x509 -in certs/server/server.crt -text -noout
```

#### 4. Performance Issues
```bash
# Monitor resource usage
htop
docker stats

# Check nginx logs
docker-compose -f docker-compose.production.yml logs nginx_proxy
```

## 📈 Scaling Considerations

### Horizontal Scaling
- Use load balancer with multiple application instances
- Implement database clustering (MongoDB replica set)
- Use Redis for session storage
- Implement CDN for static assets

### Vertical Scaling
- Increase server resources (CPU, RAM)
- Optimize Docker container resource limits
- Implement caching strategies
- Database query optimization

## 🔄 Updates and Maintenance

### Application Updates
```bash
# Pull latest changes
git pull origin main

# Rebuild and restart
docker-compose -f docker-compose.production.yml down
docker-compose -f docker-compose.production.yml up -d --build
```

### Security Updates
```bash
# Update system packages
sudo apt update && sudo apt upgrade -y

# Update Docker images
docker-compose -f docker-compose.production.yml pull
docker-compose -f docker-compose.production.yml up -d
```

## 📞 Support

For additional support:
- Check application logs: `docker-compose -f docker-compose.production.yml logs`
- Monitor system resources: `./monitor.sh`
- Review security configuration
- Test all endpoints and functionality

## 🎯 Production Checklist

- [ ] Domain DNS configured
- [ ] SSL certificates installed and valid
- [ ] Firewall rules configured
- [ ] Environment variables secured
- [ ] Database initialized with admin user
- [ ] Backup strategy implemented
- [ ] Monitoring configured
- [ ] Log rotation enabled
- [ ] Security headers configured
- [ ] Rate limiting enabled
- [ ] Health checks working
- [ ] Performance testing completed
