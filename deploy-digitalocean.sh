#!/bin/bash

# DigitalOcean Deployment Script for Insider Threat Detection System
# This script automates deployment to DigitalOcean Droplet

set -e

# Configuration
DROPLET_SIZE="s-2vcpu-4gb"
DROPLET_IMAGE="ubuntu-20-04-x64"
REGION="nyc3"
DOMAIN=""
EMAIL=""
DO_TOKEN=""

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

# Check doctl CLI
check_doctl() {
    if ! command -v doctl &> /dev/null; then
        log_error "doctl CLI is not installed. Please install it first."
        log_info "Installation: https://docs.digitalocean.com/reference/doctl/how-to/install/"
        exit 1
    fi
    
    if ! doctl auth init -t $DO_TOKEN &> /dev/null; then
        log_error "DigitalOcean API token is invalid. Please check your token."
        exit 1
    fi
    
    log_success "doctl CLI is configured"
}

# Create SSH key
create_ssh_key() {
    log_info "Creating SSH key..."
    
    # Generate SSH key if it doesn't exist
    if [ ! -f ~/.ssh/do_insider_threat ]; then
        ssh-keygen -t rsa -b 4096 -f ~/.ssh/do_insider_threat -N ""
    fi
    
    # Add SSH key to DigitalOcean
    SSH_KEY_ID=$(doctl compute ssh-key import insider-threat-key \
        --public-key-file ~/.ssh/do_insider_threat.pub \
        --format ID --no-header)
    
    log_success "SSH key created: $SSH_KEY_ID"
}

# Create droplet
create_droplet() {
    log_info "Creating DigitalOcean droplet..."
    
    # Get user data script
    USER_DATA=$(cat << 'EOF'
#!/bin/bash
apt-get update
apt-get install -y curl wget git

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
usermod -aG docker root

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Clone repository
cd /root
git clone https://github.com/your-username/insider-threat-server.git
EOF
)
    
    DROPLET_ID=$(doctl compute droplet create insider-threat-server \
        --size $DROPLET_SIZE \
        --image $DROPLET_IMAGE \
        --region $REGION \
        --ssh-keys $SSH_KEY_ID \
        --user-data "$USER_DATA" \
        --format ID --no-header)
    
    log_success "Droplet created: $DROPLET_ID"
    
    # Wait for droplet to be active
    log_info "Waiting for droplet to be active..."
    doctl compute droplet wait $DROPLET_ID --wait-timeout 300
    
    # Get droplet IP
    DROPLET_IP=$(doctl compute droplet get $DROPLET_ID \
        --format PublicIPv4 --no-header)
    
    log_success "Droplet is active at: $DROPLET_IP"
}

# Create load balancer
create_load_balancer() {
    log_info "Creating DigitalOcean Load Balancer..."
    
    # Create load balancer
    LB_ID=$(doctl compute load-balancer create \
        --name insider-threat-lb \
        --forwarding-rules entry_protocol:http,entry_port:80,target_protocol:http,target_port:80,entry_protocol:https,entry_port:443,target_protocol:http,target_port:80 \
        --health-check protocol:http,port:80,path:/health,check_interval_seconds:10,response_timeout_seconds:5,healthy_threshold:3,unhealthy_threshold:3 \
        --droplet-ids $DROPLET_ID \
        --region $REGION \
        --format ID --no-header)
    
    # Get load balancer IP
    LB_IP=$(doctl compute load-balancer get $LB_ID \
        --format IP --no-header)
    
    log_success "Load balancer created: $LB_IP"
}

# Setup SSL certificate
setup_ssl() {
    log_info "Setting up SSL certificate..."
    
    # Create certificate
    CERT_ID=$(doctl compute certificate create \
        --name insider-threat-cert \
        --dns-names $DOMAIN,www.$DOMAIN \
        --format ID --no-header)
    
    log_success "SSL certificate created: $CERT_ID"
    log_warning "Please validate the certificate in DigitalOcean Console"
}

# Deploy application
deploy_application() {
    log_info "Deploying application to droplet..."
    
    # Wait for SSH to be available
    log_info "Waiting for SSH to be available..."
    sleep 60
    
    # Create deployment script
    cat > deploy_to_droplet.sh << EOF
#!/bin/bash
cd /root/insider-threat-server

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
    scp -i ~/.ssh/do_insider_threat deploy_to_droplet.sh root@$DROPLET_IP:/root/
    ssh -i ~/.ssh/do_insider_threat root@$DROPLET_IP "chmod +x deploy_to_droplet.sh && ./deploy_to_droplet.sh"
    
    log_success "Application deployed successfully!"
}

# Setup monitoring
setup_monitoring() {
    log_info "Setting up monitoring..."
    
    # Create monitoring script
    cat > monitor.sh << EOF
#!/bin/bash
echo "=== Insider Threat Detection System Status ==="
echo "Date: \$(date)"
echo

echo "=== Docker Containers ==="
docker-compose -f docker-compose.production.yml ps

echo
echo "=== Application Health ==="
curl -s http://localhost/health | jq . 2>/dev/null || echo "Health check failed"

echo
echo "=== Disk Usage ==="
df -h

echo
echo "=== Memory Usage ==="
free -h
EOF
    
    # Copy monitoring script to droplet
    scp -i ~/.ssh/do_insider_threat monitor.sh root@$DROPLET_IP:/root/
    ssh -i ~/.ssh/do_insider_threat root@$DROPLET_IP "chmod +x monitor.sh"
    
    log_success "Monitoring setup completed"
}

# Main function
main() {
    echo "=========================================="
    echo "DigitalOcean Deployment for Insider Threat System"
    echo "=========================================="
    echo
    
    # Get user input
    read -p "Enter your domain name: " DOMAIN
    read -p "Enter your email address: " EMAIL
    read -p "Enter your DigitalOcean API token: " DO_TOKEN
    
    echo
    log_info "Starting DigitalOcean deployment..."
    echo
    
    check_doctl
    create_ssh_key
    create_droplet
    create_load_balancer
    setup_ssl
    deploy_application
    setup_monitoring
    
    echo
    log_success "DigitalOcean deployment completed!"
    echo
    echo "=========================================="
    echo "Deployment Summary:"
    echo "=========================================="
    echo "Droplet ID: $DROPLET_ID"
    echo "Droplet IP: $DROPLET_IP"
    echo "Load Balancer IP: $LB_IP"
    echo "Domain: $DOMAIN"
    echo
    echo "Next steps:"
    echo "1. Update DNS records to point to the load balancer IP: $LB_IP"
    echo "2. Validate SSL certificate in DigitalOcean Console"
    echo "3. Access application at https://$DOMAIN"
    echo "4. Login with admin/admin123 and change password"
    echo "5. SSH to droplet: ssh -i ~/.ssh/do_insider_threat root@$DROPLET_IP"
    echo "6. Run monitoring: ssh -i ~/.ssh/do_insider_threat root@$DROPLET_IP './monitor.sh'"
}

main "$@"
