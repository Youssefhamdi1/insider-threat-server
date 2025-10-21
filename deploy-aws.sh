#!/bin/bash

# AWS Deployment Script for Insider Threat Detection System
# This script automates deployment to AWS EC2

set -e

# Configuration
INSTANCE_TYPE="t3.medium"
AMI_ID="ami-0c02fb55956c7d316"  # Ubuntu 20.04 LTS
KEY_NAME=""
SECURITY_GROUP=""
SUBNET_ID=""
DOMAIN=""
EMAIL=""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check AWS CLI
check_aws_cli() {
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed. Please install it first."
        exit 1
    fi
    
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS CLI is not configured. Run 'aws configure' first."
        exit 1
    fi
    
    log_success "AWS CLI is configured"
}

# Create security group
create_security_group() {
    log_info "Creating security group..."
    
    SECURITY_GROUP=$(aws ec2 create-security-group \
        --group-name insider-threat-sg \
        --description "Security group for Insider Threat Detection System" \
        --query 'GroupId' --output text)
    
    # Allow SSH
    aws ec2 authorize-security-group-ingress \
        --group-id $SECURITY_GROUP \
        --protocol tcp --port 22 --cidr 0.0.0.0/0
    
    # Allow HTTP
    aws ec2 authorize-security-group-ingress \
        --group-id $SECURITY_GROUP \
        --protocol tcp --port 80 --cidr 0.0.0.0/0
    
    # Allow HTTPS
    aws ec2 authorize-security-group-ingress \
        --group-id $SECURITY_GROUP \
        --protocol tcp --port 443 --cidr 0.0.0.0/0
    
    log_success "Security group created: $SECURITY_GROUP"
}

# Create EC2 instance
create_instance() {
    log_info "Creating EC2 instance..."
    
    # Get user data script
    USER_DATA=$(cat << 'EOF'
#!/bin/bash
apt-get update
apt-get install -y curl wget git

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
usermod -aG docker ubuntu

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Clone repository
cd /home/ubuntu
git clone https://github.com/your-username/insider-threat-server.git
chown -R ubuntu:ubuntu insider-threat-server
EOF
)
    
    INSTANCE_ID=$(aws ec2 run-instances \
        --image-id $AMI_ID \
        --count 1 \
        --instance-type $INSTANCE_TYPE \
        --key-name $KEY_NAME \
        --security-group-ids $SECURITY_GROUP \
        --subnet-id $SUBNET_ID \
        --user-data "$USER_DATA" \
        --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=insider-threat-server}]' \
        --query 'Instances[0].InstanceId' --output text)
    
    log_success "Instance created: $INSTANCE_ID"
    
    # Wait for instance to be running
    log_info "Waiting for instance to be running..."
    aws ec2 wait instance-running --instance-ids $INSTANCE_ID
    
    # Get public IP
    PUBLIC_IP=$(aws ec2 describe-instances \
        --instance-ids $INSTANCE_ID \
        --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
    
    log_success "Instance is running at: $PUBLIC_IP"
}

# Setup SSL with ACM
setup_ssl() {
    log_info "Setting up SSL certificate with ACM..."
    
    # Request certificate
    CERT_ARN=$(aws acm request-certificate \
        --domain-name $DOMAIN \
        --subject-alternative-names www.$DOMAIN \
        --validation-method DNS \
        --query 'CertificateArn' --output text)
    
    log_success "Certificate requested: $CERT_ARN"
    log_warning "Please validate the certificate in AWS Console before proceeding"
}

# Create Application Load Balancer
create_load_balancer() {
    log_info "Creating Application Load Balancer..."
    
    # Create target group
    TARGET_GROUP_ARN=$(aws elbv2 create-target-group \
        --name insider-threat-tg \
        --protocol HTTP \
        --port 80 \
        --vpc-id $(aws ec2 describe-subnets --subnet-ids $SUBNET_ID --query 'Subnets[0].VpcId' --output text) \
        --health-check-path /health \
        --query 'TargetGroups[0].TargetGroupArn' --output text)
    
    # Register instance
    aws elbv2 register-targets \
        --target-group-arn $TARGET_GROUP_ARN \
        --targets Id=$INSTANCE_ID,Port=80
    
    # Create load balancer
    ALB_ARN=$(aws elbv2 create-load-balancer \
        --name insider-threat-alb \
        --subnets $SUBNET_ID \
        --security-groups $SECURITY_GROUP \
        --query 'LoadBalancers[0].LoadBalancerArn' --output text)
    
    # Create listener
    aws elbv2 create-listener \
        --load-balancer-arn $ALB_ARN \
        --protocol HTTPS \
        --port 443 \
        --certificates CertificateArn=$CERT_ARN \
        --default-actions Type=forward,TargetGroupArn=$TARGET_GROUP_ARN
    
    # Get load balancer DNS
    ALB_DNS=$(aws elbv2 describe-load-balancers \
        --load-balancer-arns $ALB_ARN \
        --query 'LoadBalancers[0].DNSName' --output text)
    
    log_success "Load balancer created: $ALB_DNS"
}

# Deploy application
deploy_application() {
    log_info "Deploying application to EC2 instance..."
    
    # Create deployment script
    cat > deploy_to_instance.sh << EOF
#!/bin/bash
cd /home/ubuntu/insider-threat-server

# Generate production environment
cat > .env.production << 'ENVEOF'
SECRET_KEY=$(openssl rand -hex 32)
MONGO_ROOT_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
SESSION_COOKIE_SECURE=true
NGINX_CLIENT_VERIFY=on
MONGO_URI=mongodb://root:\$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)@mongo:27017/insider_threat_db?authSource=admin
MONGO_DB=insider_threat_db
MONGO_ROOT_USER=root
FLASK_ENV=production
FLASK_DEBUG=false
PORT=5000
HOST=0.0.0.0
LOG_LEVEL=INFO
API_PORT=5000
HTTP_PORT=80
HTTPS_PORT=443
MONGO_PORT=27017
PASSWORD_MIN_LENGTH=8
SESSION_COOKIE_HTTPONLY=true
SESSION_COOKIE_SAMESITE=Lax
RATE_LIMIT_ENABLED=true
RATE_LIMIT_MAX_REQUESTS=100
RATE_LIMIT_WINDOW_SECONDS=60
CORS_ORIGINS=https://$DOMAIN,https://www.$DOMAIN
ENVEOF

# Generate SSL certificates
mkdir -p certs/server
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \\
    -keyout certs/server/server.key \\
    -out certs/server/server.crt \\
    -subj "/C=US/ST=State/L=City/O=Organization/CN=$DOMAIN"

# Deploy application
docker-compose -f docker-compose.production.yml --env-file .env.production up -d --build

# Initialize database
sleep 30
docker-compose -f docker-compose.production.yml exec -T mongo mongosh --username root --password \$(grep MONGO_ROOT_PASSWORD .env.production | cut -d'=' -f2) --authenticationDatabase admin --eval "
use insider_threat_db;
db.users.insertOne({
    username: 'admin',
    password_hash: '$(python3 -c "import hashlib, secrets; salt=secrets.token_hex(16); print(f'{salt}:{hashlib.sha256((\"admin123\" + salt).encode()).hexdigest()}')")',
    role: 'admin',
    created_at: new Date(),
    last_login: null,
    session_token: null
});
print('Admin user created successfully');
"

echo "Deployment completed successfully!"
EOF
    
    # Copy and execute deployment script
    scp -i ~/.ssh/$KEY_NAME.pem deploy_to_instance.sh ubuntu@$PUBLIC_IP:/home/ubuntu/
    ssh -i ~/.ssh/$KEY_NAME.pem ubuntu@$PUBLIC_IP "chmod +x deploy_to_instance.sh && ./deploy_to_instance.sh"
    
    log_success "Application deployed successfully!"
}

# Main function
main() {
    echo "=========================================="
    echo "AWS Deployment for Insider Threat System"
    echo "=========================================="
    echo
    
    # Get user input
    read -p "Enter your domain name: " DOMAIN
    read -p "Enter your email address: " EMAIL
    read -p "Enter your AWS key pair name: " KEY_NAME
    read -p "Enter your subnet ID: " SUBNET_ID
    
    echo
    log_info "Starting AWS deployment..."
    echo
    
    check_aws_cli
    create_security_group
    create_instance
    setup_ssl
    create_load_balancer
    deploy_application
    
    echo
    log_success "AWS deployment completed!"
    echo
    echo "=========================================="
    echo "Deployment Summary:"
    echo "=========================================="
    echo "Instance ID: $INSTANCE_ID"
    echo "Public IP: $PUBLIC_IP"
    echo "Load Balancer DNS: $ALB_DNS"
    echo "Domain: $DOMAIN"
    echo
    echo "Next steps:"
    echo "1. Update DNS records to point to the load balancer"
    echo "2. Validate SSL certificate in AWS Console"
    echo "3. Access application at https://$DOMAIN"
    echo "4. Login with admin/admin123 and change password"
}

main "$@"
