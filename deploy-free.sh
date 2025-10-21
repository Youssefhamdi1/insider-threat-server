#!/bin/bash

# FREE Tier Deployment Script for Insider Threat Detection System
# Optimized for Render.com, Railway.app, Fly.io, and Google Cloud Run

set -e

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

# Configuration
PLATFORM=""
DOMAIN=""
EMAIL=""
GITHUB_REPO=""

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if git is installed
    if ! command -v git &> /dev/null; then
        log_error "Git is not installed. Please install Git first."
        exit 1
    fi
    
    # Check if Docker is installed (optional for some platforms)
    if ! command -v docker &> /dev/null; then
        log_warning "Docker is not installed. Some platforms may require it."
    fi
    
    log_success "Prerequisites check completed"
}

# Create optimized Dockerfile for free tiers
create_optimized_dockerfile() {
    log_info "Creating optimized Dockerfile for free tiers..."
    
    cat > Dockerfile.free << 'EOF'
# Optimized Dockerfile for free tier deployment
FROM python:3.11-slim

# Set environment variables for optimization
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    FLASK_ENV=production \
    PORT=5000 \
    PYTHONHASHSEED=0

# Install minimal system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean

# Create app directory
WORKDIR /app

# Copy requirements first for better caching
COPY requirements.txt .

# Install Python packages with optimizations
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Create non-root user for security
RUN useradd --create-home --shell /bin/bash app && \
    chown -R app:app /app
USER app

# Expose port
EXPOSE 5000

# Lightweight health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=2 \
    CMD curl -f http://localhost:5000/health || exit 1

# Optimized startup command for free tiers
CMD ["python", "app.py"]
EOF
    
    log_success "Optimized Dockerfile created"
}

# Create free tier environment file
create_free_env() {
    log_info "Creating free tier environment configuration..."
    
    cat > .env.free << 'EOF'
# Free Tier Environment Configuration
# Optimized for minimal resource usage

# Security (generate your own secret key)
SECRET_KEY=your-super-secret-key-change-this-in-production
SESSION_COOKIE_SECURE=true
SESSION_COOKIE_HTTPONLY=true
SESSION_COOKIE_SAMESITE=Lax

# Application Settings
FLASK_ENV=production
FLASK_DEBUG=false
PORT=5000
HOST=0.0.0.0
LOG_LEVEL=INFO

# Database (use MongoDB Atlas free tier)
MONGO_URI=mongodb+srv://username:password@cluster.mongodb.net/insider_threat_db?retryWrites=true&w=majority
MONGO_DB=insider_threat_db
MONGO_CONNECT_RETRIES=5
MONGO_RETRY_DELAY=2

# Security Configuration
PASSWORD_MIN_LENGTH=8
NGINX_CLIENT_VERIFY=off

# Rate Limiting (reduced for free tiers)
RATE_LIMIT_ENABLED=true
RATE_LIMIT_MAX_REQUESTS=50
RATE_LIMIT_WINDOW_SECONDS=60

# CORS (restrict for production)
CORS_ORIGINS=https://yourdomain.com
EOF
    
    log_success "Free tier environment file created"
}

# Setup MongoDB Atlas free tier
setup_mongodb_atlas() {
    log_info "Setting up MongoDB Atlas free tier..."
    
    echo "=========================================="
    echo "MongoDB Atlas Setup Instructions:"
    echo "=========================================="
    echo "1. Go to https://mongodb.com/cloud/atlas"
    echo "2. Create a free account"
    echo "3. Create a new cluster (M0 Sandbox - FREE)"
    echo "4. Create a database user"
    echo "5. Whitelist your IP (0.0.0.0/0 for free tier)"
    echo "6. Get your connection string"
    echo "7. Update MONGO_URI in your environment variables"
    echo
    echo "Example connection string:"
    echo "mongodb+srv://username:password@cluster0.xxxxx.mongodb.net/insider_threat_db?retryWrites=true&w=majority"
    echo
    read -p "Press Enter when you have your MongoDB connection string ready..."
}

# Deploy to Render.com
deploy_render() {
    log_info "Deploying to Render.com..."
    
    echo "=========================================="
    echo "Render.com Deployment Steps:"
    echo "=========================================="
    echo "1. Go to https://render.com"
    echo "2. Sign up with GitHub"
    echo "3. Click 'New +' → 'Web Service'"
    echo "4. Connect your GitHub repository: $GITHUB_REPO"
    echo "5. Configure:"
    echo "   - Name: insider-threat-server"
    echo "   - Environment: Docker"
    echo "   - Dockerfile Path: ./Dockerfile.free"
    echo "   - Port: 5000"
    echo "   - Plan: Free"
    echo "6. Add environment variables:"
    echo "   - SECRET_KEY: $(openssl rand -hex 32)"
    echo "   - MONGO_URI: your-mongodb-atlas-uri"
    echo "   - FLASK_ENV: production"
    echo "7. Click 'Create Web Service'"
    echo
    echo "Your app will be available at: https://insider-threat-server.onrender.com"
    echo
    read -p "Press Enter when deployment is complete..."
}

# Deploy to Railway.app
deploy_railway() {
    log_info "Deploying to Railway.app..."
    
    # Check if Railway CLI is installed
    if ! command -v railway &> /dev/null; then
        log_info "Installing Railway CLI..."
        npm install -g @railway/cli
    fi
    
    echo "=========================================="
    echo "Railway.app Deployment Steps:"
    echo "=========================================="
    echo "1. Login to Railway: railway login"
    echo "2. Initialize project: railway init"
    echo "3. Set environment variables:"
    echo "   railway variables set SECRET_KEY=$(openssl rand -hex 32)"
    echo "   railway variables set MONGO_URI=your-mongodb-atlas-uri"
    echo "   railway variables set FLASK_ENV=production"
    echo "4. Deploy: railway up"
    echo
    echo "Your app will be available at: https://your-app-name.railway.app"
    echo
    read -p "Press Enter when deployment is complete..."
}

# Deploy to Fly.io
deploy_flyio() {
    log_info "Deploying to Fly.io..."
    
    # Check if Fly CLI is installed
    if ! command -v fly &> /dev/null; then
        log_info "Installing Fly CLI..."
        curl -L https://fly.io/install.sh | sh
    fi
    
    # Create fly.toml for free tier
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
    
    echo "=========================================="
    echo "Fly.io Deployment Steps:"
    echo "=========================================="
    echo "1. Login to Fly: fly auth login"
    echo "2. Create app: fly launch"
    echo "3. Set secrets:"
    echo "   fly secrets set SECRET_KEY=$(openssl rand -hex 32)"
    echo "   fly secrets set MONGO_URI=your-mongodb-atlas-uri"
    echo "4. Deploy: fly deploy"
    echo
    echo "Your app will be available at: https://insider-threat-server.fly.dev"
    echo
    read -p "Press Enter when deployment is complete..."
}

# Deploy to Google Cloud Run
deploy_cloudrun() {
    log_info "Deploying to Google Cloud Run..."
    
    # Check if gcloud CLI is installed
    if ! command -v gcloud &> /dev/null; then
        log_info "Installing Google Cloud CLI..."
        curl https://sdk.cloud.google.com | bash
    fi
    
    echo "=========================================="
    echo "Google Cloud Run Deployment Steps:"
    echo "=========================================="
    echo "1. Login to Google Cloud: gcloud auth login"
    echo "2. Set project: gcloud config set project YOUR_PROJECT_ID"
    echo "3. Enable APIs: gcloud services enable run.googleapis.com"
    echo "4. Deploy:"
    echo "   gcloud run deploy insider-threat-server \\"
    echo "     --source . \\"
    echo "     --platform managed \\"
    echo "     --region us-central1 \\"
    echo "     --allow-unauthenticated \\"
    echo "     --memory 512Mi \\"
    echo "     --cpu 1 \\"
    echo "     --port 5000 \\"
    echo "     --set-env-vars SECRET_KEY=$(openssl rand -hex 32),MONGO_URI=your-mongodb-atlas-uri"
    echo
    echo "Your app will be available at: https://insider-threat-server-xxxxx-uc.a.run.app"
    echo
    read -p "Press Enter when deployment is complete..."
}

# Create GitHub repository
setup_github() {
    log_info "Setting up GitHub repository..."
    
    if [ -z "$GITHUB_REPO" ]; then
        read -p "Enter your GitHub repository URL (e.g., https://github.com/username/repo): " GITHUB_REPO
    fi
    
    echo "=========================================="
    echo "GitHub Repository Setup:"
    echo "=========================================="
    echo "1. Create a new repository on GitHub"
    echo "2. Copy the repository URL"
    echo "3. Run these commands:"
    echo
    echo "git init"
    echo "git add ."
    echo "git commit -m 'Initial commit'"
    echo "git branch -M main"
    echo "git remote add origin $GITHUB_REPO"
    echo "git push -u origin main"
    echo
    read -p "Press Enter when GitHub repository is ready..."
}

# Initialize database
initialize_database() {
    log_info "Initializing database with admin user..."
    
    echo "=========================================="
    echo "Database Initialization:"
    echo "=========================================="
    echo "1. Access your deployed application"
    echo "2. Go to the admin panel"
    echo "3. Create an admin user with these credentials:"
    echo "   Username: admin"
    echo "   Password: admin123"
    echo "4. Change the password immediately after first login"
    echo
    echo "Or use this Python script to create the admin user:"
    echo
    cat << 'EOF'
import os
from pymongo import MongoClient
import hashlib
import secrets
from datetime import datetime, timezone

# Connect to MongoDB
MONGO_URI = os.environ.get('MONGO_URI', 'your-mongodb-uri')
client = MongoClient(MONGO_URI)
db = client.get_database('insider_threat_db')

# Create admin user
salt = secrets.token_hex(16)
password_hash = hashlib.sha256(('admin123' + salt).encode()).hexdigest()

admin_user = {
    'username': 'admin',
    'password_hash': f'{salt}:{password_hash}',
    'role': 'admin',
    'created_at': datetime.now(timezone.utc),
    'last_login': None,
    'session_token': None
}

db.users.insert_one(admin_user)
print('Admin user created successfully!')
print('Username: admin')
print('Password: admin123')
print('Please change the password after first login!')
EOF
    echo
    read -p "Press Enter when database is initialized..."
}

# Create monitoring script
create_monitoring() {
    log_info "Creating monitoring setup..."
    
    cat > monitor_free.sh << 'EOF'
#!/bin/bash
# Free tier monitoring script

echo "=== Insider Threat Detection System Status ==="
echo "Date: $(date)"
echo

# Check if running locally
if command -v docker &> /dev/null && docker ps &> /dev/null; then
    echo "=== Docker Containers ==="
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    echo
fi

# Check application health (replace with your deployed URL)
echo "=== Application Health ==="
if [ ! -z "$APP_URL" ]; then
    curl -s "$APP_URL/health" | jq . 2>/dev/null || echo "Health check failed"
else
    echo "Set APP_URL environment variable to check health"
fi

echo
echo "=== System Resources ==="
if command -v free &> /dev/null; then
    free -h
fi

if command -v df &> /dev/null; then
    echo
    df -h
fi
EOF
    
    chmod +x monitor_free.sh
    log_success "Monitoring script created"
}

# Main deployment function
main() {
    echo "=========================================="
    echo "FREE Cloud Deployment for Insider Threat System"
    echo "=========================================="
    echo
    
    # Get user input
    echo "Select deployment platform:"
    echo "1) Render.com (Recommended - Easiest)"
    echo "2) Railway.app (Always running)"
    echo "3) Fly.io (Global distribution)"
    echo "4) Google Cloud Run (Serverless)"
    echo "5) All platforms (Show instructions for all)"
    read -p "Enter choice (1-5): " platform_choice
    
    case $platform_choice in
        1) PLATFORM="render" ;;
        2) PLATFORM="railway" ;;
        3) PLATFORM="flyio" ;;
        4) PLATFORM="cloudrun" ;;
        5) PLATFORM="all" ;;
        *) log_error "Invalid choice"; exit 1 ;;
    esac
    
    read -p "Enter your domain name (optional): " DOMAIN
    read -p "Enter your email address: " EMAIL
    
    echo
    log_info "Starting FREE deployment process..."
    echo
    
    # Run deployment steps
    check_prerequisites
    create_optimized_dockerfile
    create_free_env
    setup_mongodb_atlas
    setup_github
    
    # Deploy based on platform choice
    case $PLATFORM in
        "render") deploy_render ;;
        "railway") deploy_railway ;;
        "flyio") deploy_flyio ;;
        "cloudrun") deploy_cloudrun ;;
        "all")
            deploy_render
            deploy_railway
            deploy_flyio
            deploy_cloudrun
            ;;
    esac
    
    initialize_database
    create_monitoring
    
    echo
    log_success "FREE deployment completed!"
    echo
    echo "=========================================="
    echo "Deployment Summary:"
    echo "=========================================="
    echo "Platform: $PLATFORM"
    echo "Domain: $DOMAIN"
    echo "Email: $EMAIL"
    echo
    echo "Next steps:"
    echo "1. Access your application"
    echo "2. Login with admin/admin123"
    echo "3. Change the default password"
    echo "4. Configure your domain (if applicable)"
    echo "5. Set up monitoring"
    echo
    echo "Run './monitor_free.sh' to check system status"
    echo
    echo "🎉 Your insider threat detection system is now running FREE in the cloud!"
}

# Run main function
main "$@"
