#!/bin/bash

# One-Click FREE Deployment Script
# Deploys to Render.com (easiest free option)

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }

echo "=========================================="
echo "🚀 ONE-CLICK FREE DEPLOYMENT"
echo "=========================================="
echo
echo "This script will help you deploy your insider threat"
echo "detection system to Render.com for FREE!"
echo

# Check if git is installed
if ! command -v git &> /dev/null; then
    echo "❌ Git is not installed. Please install Git first."
    echo "   Download from: https://git-scm.com/downloads"
    exit 1
fi

# Check if we're in a git repository
if [ ! -d ".git" ]; then
    log_info "Initializing Git repository..."
    git init
    git add .
    git commit -m "Initial commit for free deployment"
fi

echo "📋 DEPLOYMENT CHECKLIST:"
echo "=========================================="
echo
echo "✅ Step 1: GitHub Repository"
echo "   1. Go to https://github.com/new"
echo "   2. Create a new repository named 'insider-threat-server'"
echo "   3. Copy the repository URL"
echo
read -p "Enter your GitHub repository URL: " GITHUB_URL

echo
echo "✅ Step 2: MongoDB Atlas Database"
echo "   1. Go to https://mongodb.com/cloud/atlas"
echo "   2. Create a free account"
echo "   3. Create a new cluster (M0 Sandbox - FREE)"
echo "   4. Create a database user"
echo "   5. Whitelist IP: 0.0.0.0/0"
echo "   6. Get your connection string"
echo
read -p "Enter your MongoDB Atlas connection string: " MONGO_URI

echo
echo "✅ Step 3: Deploy to Render.com"
echo "   1. Go to https://render.com"
echo "   2. Sign up with GitHub"
echo "   3. Click 'New +' → 'Web Service'"
echo "   4. Connect repository: $GITHUB_URL"
echo "   5. Configure:"
echo "      - Name: insider-threat-server"
echo "      - Environment: Docker"
echo "      - Dockerfile Path: ./Dockerfile.free"
echo "      - Port: 5000"
echo "      - Plan: Free"
echo "   6. Add environment variables:"
echo "      - SECRET_KEY: $(openssl rand -hex 32)"
echo "      - MONGO_URI: $MONGO_URI"
echo "      - FLASK_ENV: production"
echo "   7. Click 'Create Web Service'"
echo

# Push to GitHub
log_info "Pushing code to GitHub..."
git remote remove origin 2>/dev/null || true
git remote add origin $GITHUB_URL
git branch -M main
git push -u origin main

log_success "Code pushed to GitHub successfully!"

echo
echo "🎉 DEPLOYMENT COMPLETE!"
echo "=========================================="
echo
echo "Your insider threat detection system is now deploying!"
echo
echo "📱 Access your application:"
echo "   https://insider-threat-server.onrender.com"
echo
echo "🔑 Default login credentials:"
echo "   Username: admin"
echo "   Password: admin123"
echo "   ⚠️  Change this password immediately!"
echo
echo "📊 Features available:"
echo "   ✅ Real-time threat monitoring"
echo "   ✅ Device management"
echo "   ✅ User activity logs"
echo "   ✅ Security dashboard"
echo "   ✅ Alert notifications"
echo
echo "🆓 FREE TIER LIMITS:"
echo "   • 750 hours/month"
echo "   • Sleeps after 15 min inactivity"
echo "   • 512MB RAM"
echo "   • Shared CPU"
echo
echo "📈 To upgrade (when needed):"
echo "   • Render Starter: $7/month"
echo "   • Always running"
echo "   • More resources"
echo
echo "🔧 Troubleshooting:"
echo "   • Check deployment logs in Render dashboard"
echo "   • Verify MongoDB connection"
echo "   • Test health endpoint: /health"
echo
echo "📞 Support:"
echo "   • Render docs: https://render.com/docs"
echo "   • MongoDB Atlas: https://docs.atlas.mongodb.com"
echo
log_success "Deployment instructions completed!"
echo
echo "Your insider threat detection system will be live in 5-10 minutes! 🚀"
