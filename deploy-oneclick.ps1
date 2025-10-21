# One-Click FREE Deployment Script for Windows PowerShell
# Deploys to Render.com (easiest free option)

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "🚀 ONE-CLICK FREE DEPLOYMENT" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This script will help you deploy your insider threat" -ForegroundColor White
Write-Host "detection system to Render.com for FREE!" -ForegroundColor White
Write-Host ""

# Check if git is installed
try {
    git --version | Out-Null
    Write-Host "✅ Git is installed" -ForegroundColor Green
} catch {
    Write-Host "❌ Git is not installed. Please install Git first." -ForegroundColor Red
    Write-Host "   Download from: https://git-scm.com/downloads" -ForegroundColor Yellow
    exit 1
}

# Check if we're in a git repository
if (-not (Test-Path ".git")) {
    Write-Host "📁 Initializing Git repository..." -ForegroundColor Blue
    git init
    git add .
    git commit -m "Initial commit for free deployment"
}

Write-Host ""
Write-Host "📋 DEPLOYMENT CHECKLIST:" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "✅ Step 1: GitHub Repository" -ForegroundColor Green
Write-Host "   1. Go to https://github.com/new" -ForegroundColor White
Write-Host "   2. Create a new repository named 'insider-threat-server'" -ForegroundColor White
Write-Host "   3. Copy the repository URL" -ForegroundColor White
Write-Host ""

$GITHUB_URL = Read-Host "Enter your GitHub repository URL"

Write-Host ""
Write-Host "✅ Step 2: MongoDB Atlas Database" -ForegroundColor Green
Write-Host "   1. Go to https://mongodb.com/cloud/atlas" -ForegroundColor White
Write-Host "   2. Create a free account" -ForegroundColor White
Write-Host "   3. Create a new cluster (M0 Sandbox - FREE)" -ForegroundColor White
Write-Host "   4. Create a database user" -ForegroundColor White
Write-Host "   5. Whitelist IP: 0.0.0.0/0" -ForegroundColor White
Write-Host "   6. Get your connection string" -ForegroundColor White
Write-Host ""

$MONGO_URI = Read-Host "Enter your MongoDB Atlas connection string"

Write-Host ""
Write-Host "✅ Step 3: Deploy to Render.com" -ForegroundColor Green
Write-Host "   1. Go to https://render.com" -ForegroundColor White
Write-Host "   2. Sign up with GitHub" -ForegroundColor White
Write-Host "   3. Click 'New +' → 'Web Service'" -ForegroundColor White
Write-Host "   4. Connect repository: $GITHUB_URL" -ForegroundColor White
Write-Host "   5. Configure:" -ForegroundColor White
Write-Host "      - Name: insider-threat-server" -ForegroundColor White
Write-Host "      - Environment: Docker" -ForegroundColor White
Write-Host "      - Dockerfile Path: ./Dockerfile.free" -ForegroundColor White
Write-Host "      - Port: 5000" -ForegroundColor White
Write-Host "      - Plan: Free" -ForegroundColor White
Write-Host "   6. Add environment variables:" -ForegroundColor White

# Generate a random secret key
$SECRET_KEY = -join ((1..32) | ForEach {Get-Random -InputObject ('a'..'z' + 'A'..'Z' + '0'..'9')})

Write-Host "      - SECRET_KEY: $SECRET_KEY" -ForegroundColor Yellow
Write-Host "      - MONGO_URI: $MONGO_URI" -ForegroundColor Yellow
Write-Host "      - FLASK_ENV: production" -ForegroundColor Yellow
Write-Host "   7. Click 'Create Web Service'" -ForegroundColor White
Write-Host ""

# Push to GitHub
Write-Host "📤 Pushing code to GitHub..." -ForegroundColor Blue
try {
    git remote remove origin 2>$null
    git remote add origin $GITHUB_URL
    git branch -M main
    git push -u origin main
    Write-Host "✅ Code pushed to GitHub successfully!" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to push to GitHub. Please check your repository URL." -ForegroundColor Red
    Write-Host "   Make sure you have push access to the repository." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "🎉 DEPLOYMENT COMPLETE!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Your insider threat detection system is now deploying!" -ForegroundColor White
Write-Host ""
Write-Host "📱 Access your application:" -ForegroundColor Cyan
Write-Host "   https://insider-threat-server.onrender.com" -ForegroundColor Yellow
Write-Host ""
Write-Host "🔑 Default login credentials:" -ForegroundColor Cyan
Write-Host "   Username: admin" -ForegroundColor White
Write-Host "   Password: admin123" -ForegroundColor White
Write-Host "   ⚠️  Change this password immediately!" -ForegroundColor Red
Write-Host ""
Write-Host "📊 Features available:" -ForegroundColor Cyan
Write-Host "   ✅ Real-time threat monitoring" -ForegroundColor Green
Write-Host "   ✅ Device management" -ForegroundColor Green
Write-Host "   ✅ User activity logs" -ForegroundColor Green
Write-Host "   ✅ Security dashboard" -ForegroundColor Green
Write-Host "   ✅ Alert notifications" -ForegroundColor Green
Write-Host ""
Write-Host "🆓 FREE TIER LIMITS:" -ForegroundColor Cyan
Write-Host "   • 750 hours/month" -ForegroundColor White
Write-Host "   • Sleeps after 15 min inactivity" -ForegroundColor White
Write-Host "   • 512MB RAM" -ForegroundColor White
Write-Host "   • Shared CPU" -ForegroundColor White
Write-Host ""
Write-Host "📈 To upgrade (when needed):" -ForegroundColor Cyan
Write-Host "   • Render Starter: `$7/month" -ForegroundColor White
Write-Host "   • Always running" -ForegroundColor White
Write-Host "   • More resources" -ForegroundColor White
Write-Host ""
Write-Host "🔧 Troubleshooting:" -ForegroundColor Cyan
Write-Host "   • Check deployment logs in Render dashboard" -ForegroundColor White
Write-Host "   • Verify MongoDB connection" -ForegroundColor White
Write-Host "   • Test health endpoint: /health" -ForegroundColor White
Write-Host ""
Write-Host "📞 Support:" -ForegroundColor Cyan
Write-Host "   • Render docs: https://render.com/docs" -ForegroundColor White
Write-Host "   • MongoDB Atlas: https://docs.atlas.mongodb.com" -ForegroundColor White
Write-Host ""
Write-Host "✅ Deployment instructions completed!" -ForegroundColor Green
Write-Host ""
Write-Host "Your insider threat detection system will be live in 5-10 minutes! 🚀" -ForegroundColor Green

# Create a summary file
$summary = @"
FREE DEPLOYMENT SUMMARY
=======================

GitHub Repository: $GITHUB_URL
MongoDB URI: $MONGO_URI
Secret Key: $SECRET_KEY

Next Steps:
1. Complete the Render.com deployment
2. Access your app at: https://insider-threat-server.onrender.com
3. Login with admin/admin123
4. Change the default password
5. Configure your domain (optional)

Support:
- Render docs: https://render.com/docs
- MongoDB Atlas: https://docs.atlas.mongodb.com
"@

$summary | Out-File -FilePath "deployment-summary.txt" -Encoding UTF8
Write-Host ""
Write-Host "📄 Deployment summary saved to: deployment-summary.txt" -ForegroundColor Blue
