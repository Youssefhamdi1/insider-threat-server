#!/bin/bash

# Cloud Deployment Script for Insider Threat Detection System
# This script helps deploy the application to various cloud providers

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
PROJECT_NAME="insider-threat-server"
DOMAIN=""
EMAIL=""
PROVIDER=""

# Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
check_root() {
    if [[ $EUID -eq 0 ]]; then
        log_error "This script should not be run as root for security reasons"
        exit 1
    fi
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if Docker is installed
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    
    # Check if Docker Compose is installed
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose is not installed. Please install Docker Compose first."
        exit 1
    fi
    
    # Check if git is installed
    if ! command -v git &> /dev/null; then
        log_error "Git is not installed. Please install Git first."
        exit 1
    fi
    
    log_success "All prerequisites are installed"
}

# Generate secure secrets
generate_secrets() {
    log_info "Generating secure secrets..."
    
    # Generate SECRET_KEY
    SECRET_KEY=$(openssl rand -hex 32)
    
    # Generate MongoDB password
    MONGO_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    
    # Create production environment file
    cat > .env.production << EOF
# Production Environment Configuration
# Generated on $(date)

# Security Settings
SECRET_KEY=${SECRET_KEY}
MONGO_ROOT_PASSWORD=${MONGO_PASSWORD}
SESSION_COOKIE_SECURE=true
NGINX_CLIENT_VERIFY=on

# Database Configuration
MONGO_URI=mongodb://root:${MONGO_PASSWORD}@mongo:27017/insider_threat_db?authSource=admin
MONGO_DB=insider_threat_db
MONGO_ROOT_USER=root
MONGO_CONNECT_RETRIES=10
MONGO_RETRY_DELAY=3

# Application Settings
FLASK_ENV=production
FLASK_DEBUG=false
PORT=5000
HOST=0.0.0.0
LOG_LEVEL=INFO

# Network Ports
API_PORT=5000
HTTP_PORT=80
HTTPS_PORT=443
MONGO_PORT=27017

# Security Configuration
PASSWORD_MIN_LENGTH=8
SESSION_COOKIE_HTTPONLY=true
SESSION_COOKIE_SAMESITE=Lax

# Rate Limiting
RATE_LIMIT_ENABLED=true
RATE_LIMIT_MAX_REQUESTS=100
RATE_LIMIT_WINDOW_SECONDS=60

# CORS Settings
CORS_ORIGINS=https://${DOMAIN},https://www.${DOMAIN}
EOF
    
    log_success "Production environment file created"
    log_warning "IMPORTANT: Keep the .env.production file secure and never commit it to version control!"
}

# Setup SSL certificates
setup_ssl() {
    log_info "Setting up SSL certificates..."
    
    if [[ "$PROVIDER" == "aws" ]]; then
        log_info "For AWS, use AWS Certificate Manager (ACM) for SSL certificates"
        log_info "Update nginx.production.conf to use ACM certificates"
    elif [[ "$PROVIDER" == "gcp" ]]; then
        log_info "For GCP, use Google Cloud Load Balancer SSL certificates"
        log_info "Update nginx.production.conf to use GCP certificates"
    elif [[ "$PROVIDER" == "azure" ]]; then
        log_info "For Azure, use Azure Application Gateway SSL certificates"
        log_info "Update nginx.production.conf to use Azure certificates"
    else
        log_info "Setting up self-signed certificates for testing..."
        mkdir -p certs/server
        openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
            -keyout certs/server/server.key \
            -out certs/server/server.crt \
            -subj "/C=US/ST=State/L=City/O=Organization/CN=${DOMAIN}"
        log_success "Self-signed certificates created"
    fi
}

# Deploy application
deploy_application() {
    log_info "Deploying application..."
    
    # Stop any running containers
    docker-compose -f docker-compose.production.yml down 2>/dev/null || true
    
    # Build and start services
    docker-compose -f docker-compose.production.yml --env-file .env.production up -d --build
    
    # Wait for services to be healthy
    log_info "Waiting for services to be healthy..."
    sleep 30
    
    # Check if services are running
    if docker-compose -f docker-compose.production.yml ps | grep -q "Up"; then
        log_success "Application deployed successfully!"
    else
        log_error "Application deployment failed. Check logs with: docker-compose -f docker-compose.production.yml logs"
        exit 1
    fi
}

# Initialize database
initialize_database() {
    log_info "Initializing database..."
    
    # Wait for MongoDB to be ready
    sleep 10
    
    # Run database initialization
    docker-compose -f docker-compose.production.yml exec -T mongo mongosh --username root --password ${MONGO_PASSWORD} --authenticationDatabase admin --eval "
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
    
    log_success "Database initialized with admin user"
    log_warning "Default admin credentials: admin / admin123"
    log_warning "Please change the admin password after first login!"
}

# Setup monitoring
setup_monitoring() {
    log_info "Setting up basic monitoring..."
    
    # Create monitoring script
    cat > monitor.sh << 'EOF'
#!/bin/bash
# Basic monitoring script

echo "=== Insider Threat Detection System Status ==="
echo "Date: $(date)"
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

echo
echo "=== Docker System Info ==="
docker system df
EOF
    
    chmod +x monitor.sh
    log_success "Monitoring script created (run ./monitor.sh to check status)"
}

# Main deployment function
main() {
    echo "=========================================="
    echo "Insider Threat Detection System Deployment"
    echo "=========================================="
    echo
    
    # Get user input
    read -p "Enter your domain name (e.g., example.com): " DOMAIN
    read -p "Enter your email address: " EMAIL
    echo "Select cloud provider:"
    echo "1) AWS"
    echo "2) Google Cloud Platform"
    echo "3) Azure"
    echo "4) DigitalOcean"
    echo "5) Vultr"
    echo "6) Other/Generic"
    read -p "Enter choice (1-6): " provider_choice
    
    case $provider_choice in
        1) PROVIDER="aws" ;;
        2) PROVIDER="gcp" ;;
        3) PROVIDER="azure" ;;
        4) PROVIDER="digitalocean" ;;
        5) PROVIDER="vultr" ;;
        *) PROVIDER="generic" ;;
    esac
    
    echo
    log_info "Starting deployment for domain: ${DOMAIN}"
    log_info "Cloud provider: ${PROVIDER}"
    echo
    
    # Run deployment steps
    check_root
    check_prerequisites
    generate_secrets
    setup_ssl
    deploy_application
    initialize_database
    setup_monitoring
    
    echo
    log_success "Deployment completed successfully!"
    echo
    echo "=========================================="
    echo "Access Information:"
    echo "=========================================="
    echo "Frontend URL: https://${DOMAIN}"
    echo "Admin Login: admin / admin123"
    echo "API Health: https://${DOMAIN}/health"
    echo
    echo "=========================================="
    echo "Next Steps:"
    echo "=========================================="
    echo "1. Update DNS records to point to this server"
    echo "2. Configure SSL certificates for your domain"
    echo "3. Change the default admin password"
    echo "4. Configure firewall rules (ports 80, 443)"
    echo "5. Set up regular backups"
    echo "6. Configure monitoring and alerting"
    echo
    echo "Run './monitor.sh' to check system status"
    echo "Run 'docker-compose -f docker-compose.production.yml logs' to view logs"
}

# Run main function
main "$@"
