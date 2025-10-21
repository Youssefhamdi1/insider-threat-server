# Quick Start Guide - New Features

## 🚀 Getting Started with Improvements

This guide will help you quickly start using all the new improvements made to the Insider Threat Monitoring System.

---

## Prerequisites

- Docker & Docker Compose
- Python 3.11+
- Node.js 18+ (for frontend)
- Git

---

## 1. Initial Setup (5 minutes)

### Step 1: Clone and Setup Environment

```bash
# Navigate to project directory
cd insider-threat-server

# Create environment file from template
cp .env.example .env

# Edit .env with your configuration
# IMPORTANT: Change these values!
# - SECRET_KEY (generate with: python -c 'import secrets; print(secrets.token_hex(32))')
# - MONGO_ROOT_PASSWORD
# - Other production settings
```

### Step 2: Generate Certificates (if using mTLS)

```bash
# On Linux/Mac
chmod +x generate_certs.sh
./generate_certs.sh

# On Windows
python generate_certs_python.py
```

### Step 3: Start Services

```bash
# Build and start all services
docker-compose up --build

# Or run in detached mode
docker-compose up -d --build
```

### Step 4: Verify Installation

```bash
# Check service health
curl http://localhost:5000/health

# Expected response:
# {
#   "api": "ok",
#   "mongo": "ok",
#   "mongodb_version": "7.0.x",
#   "database": "insider_threat_db",
#   "collections": 6,
#   "data_size_mb": 0.0,
#   "storage_size_mb": 0.0,
#   "ping_ms": 2.5
# }
```

---

## 2. Using New Validation Features

### Strong Password Validation

```python
from validators import Validator, ValidationError

# Valid password (meets all requirements)
try:
    password = Validator.validate_password("MySecure123!")
    print("✅ Password valid")
except ValidationError as e:
    print(f"❌ {e}")

# Requirements:
# - Minimum 8 characters
# - At least 3 of: uppercase, lowercase, digits, special chars
```

### Email Validation

```python
# Validate and normalize email
try:
    email = Validator.validate_email("User@Example.COM")
    print(f"✅ Email valid: {email}")  # Output: user@example.com
except ValidationError as e:
    print(f"❌ {e}")
```

### IP Address Validation

```python
# Supports IPv4 and IPv6
try:
    ip_v4 = Validator.validate_ip_address("192.168.1.100")
    ip_v6 = Validator.validate_ip_address("::1")
    print("✅ IP addresses valid")
except ValidationError as e:
    print(f"❌ {e}")
```

---

## 3. Using Rate Limiting

### Apply Rate Limiting to Endpoints

```python
from middleware import rate_limit

# Limit to 10 requests per minute
@app.route("/api/sensitive-data")
@rate_limit(max_requests=10, window_seconds=60)
def sensitive_endpoint():
    return jsonify({"data": "sensitive"})

# Limit to 100 requests per hour
@app.route("/api/bulk-query")
@rate_limit(max_requests=100, window_seconds=3600)
def bulk_query():
    return jsonify({"results": []})
```

### Test Rate Limiting

```bash
# Send multiple requests to trigger rate limit
for i in {1..15}; do
  curl http://localhost:5000/api/logs
  sleep 0.1
done

# After 10-11 requests, you'll see:
# {
#   "error": "rate_limit_exceeded",
#   "message": "Too many requests. Maximum 10 requests per 60 seconds."
# }
```

---

## 4. Using Enhanced Configuration

### Environment-Based Configuration

```python
from config import get_config

# Get configuration
config = get_config()

# Access configuration values
print(f"Environment: {config.FLASK_ENV}")
print(f"Debug mode: {config.FLASK_DEBUG}")
print(f"Database: {config.MONGO_DB}")
print(f"Rate limiting: {config.RATE_LIMIT_ENABLED}")

# Check environment
if config.is_production():
    print("Running in PRODUCTION mode")
    # Extra security checks here
elif config.is_development():
    print("Running in DEVELOPMENT mode")
    # Development-specific features
```

### Production Deployment Checklist

Before deploying to production, ensure:

```bash
# Validate configuration
python -c "from config import get_config; config = get_config(); config.validate()"

# ✅ If validation passes, you're good to deploy
# ❌ If validation fails, fix the reported issues
```

---

## 5. Using Enhanced Database Features

### Database Health Monitoring

```python
from database import get_db_manager

db_manager = get_db_manager()

# Get comprehensive health check
health = db_manager.health_check()
print(health)
# Output:
# {
#   "status": "connected",
#   "connected": True,
#   "ping_ms": 2.5,
#   "mongodb_version": "7.0.0",
#   "database": "insider_threat_db",
#   "collections": 6,
#   "data_size_mb": 15.23,
#   "storage_size_mb": 20.45
# }

# Get collection statistics
stats = db_manager.get_collection_stats()
print(stats)
# Output:
# {
#   "logs": {"count": 1234, "size_mb": 5.67, "avg_obj_size": 512},
#   "users": {"count": 45, "size_mb": 0.12, "avg_obj_size": 256},
#   "devices": {"count": 89, "size_mb": 0.25, "avg_obj_size": 128}
# }
```

### Automatic Index Management

Indexes are automatically created on application startup. No manual intervention required!

```python
# Indexes are created for:
# - logs: timestamp, event_type, username, severity, mtls_client_cn, full-text search
# - users: username (unique), session_token, last_login
# - devices: name (unique), ip, last_seen, status
# - events: device_id, timestamp, severity, status
# - compliance: timestamp, hostname, mtls_client_cn
# - scans: start_time, security_score
```

---

## 6. Using Enhanced Logging

### Security Event Logging

```python
from logging_config import log_security_event

# Log authentication failure
log_security_event(
    event_type="authentication_failure",
    details={
        "username": "john.doe",
        "ip": "192.168.1.100",
        "reason": "invalid_password"
    },
    severity="WARNING"
)

# Log unauthorized access attempt
log_security_event(
    event_type="unauthorized_access",
    details={
        "user": "jane.smith",
        "resource": "/admin/users",
        "action": "DELETE"
    },
    severity="ERROR"
)

# Security events are automatically logged to:
# - logs/security.log (JSON format for parsing)
# - Includes timestamp, event type, and all details
```

### View Logs

```bash
# Application logs
tail -f logs/app.log

# Error logs only
tail -f logs/error.log

# Security events
tail -f logs/security.log | jq .
```

---

## 7. Running Tests

### Run All Tests

```bash
# Install test dependencies
pip install pytest pytest-cov pytest-flask

# Run all tests with coverage
pytest tests/ -v --cov=. --cov-report=term --cov-report=html

# View coverage report
open htmlcov/index.html  # On Mac
start htmlcov/index.html  # On Windows
```

### Run Specific Tests

```bash
# Test validators only
pytest tests/test_validators.py -v

# Test configuration only
pytest tests/test_config.py -v

# Test with verbose output
pytest -vv
```

---

## 8. Docker Best Practices

### Development Mode

```bash
# Use docker-compose with hot reload
# Uncomment the volume mount in docker-compose.yml:
# - .:/app

docker-compose up
```

### Production Mode

```bash
# Build optimized production image
docker-compose -f docker-compose.yml up --build -d

# Check service health
docker-compose ps

# View logs
docker-compose logs -f flask_app

# Scale application
docker-compose up -d --scale flask_app=3
```

### Health Checks

```bash
# Check container health
docker ps

# HEALTHCHECK status shown in STATUS column:
# Up 2 minutes (healthy)       ✅ Good
# Up 2 minutes (health: starting) ⏳ Starting
# Up 2 minutes (unhealthy)     ❌ Problem
```

---

## 9. CI/CD Pipeline

### GitHub Actions

The CI/CD pipeline runs automatically on:
- Every push to `main` or `develop` branches
- Every pull request
- Manual workflow dispatch

### Pipeline Stages:

1. **Backend Tests** - Python linting, type checking, unit tests
2. **Frontend Build** - TypeScript compilation, React build
3. **Security Scan** - Dependency vulnerabilities, code security
4. **Docker Build** - Multi-platform image build
5. **Integration Tests** - Full stack testing

### Viewing Results:

```
GitHub → Actions tab → Select workflow run
```

### Local CI Testing:

```bash
# Run linting locally
black --check .
flake8 .

# Run tests locally
pytest tests/ -v

# Build Docker image locally
docker build -t insider-threat-server:test .
```

---

## 10. Production Deployment

### Pre-Deployment Checklist

```bash
# 1. Validate configuration
python -c "from config import get_config; config = get_config(); config.validate()"

# 2. Run tests
pytest tests/ -v

# 3. Security scan
docker run --rm -v $(pwd):/app aquasec/trivy fs /app

# 4. Build production image
docker-compose build

# 5. Start services
docker-compose up -d

# 6. Verify health
curl http://localhost:5000/health
```

### Monitoring

```bash
# View real-time logs
docker-compose logs -f --tail=100

# Check resource usage
docker stats

# Database status
docker-compose exec mongo mongosh --eval "db.serverStatus()"
```

---

## 11. Common Tasks

### Register a New User

```bash
curl -X POST http://localhost:5000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "newuser",
    "password": "SecurePass123!",
    "role": "user"
  }'
```

### Login

```bash
curl -X POST http://localhost:5000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "newuser",
    "password": "SecurePass123!"
  }'

# Save the session_id from response for authenticated requests
```

### Send Logs with mTLS

```bash
curl -X POST https://localhost/api/logs \
  --cert certs/clients/example_device/client.crt \
  --key certs/clients/example_device/client.key \
  --cacert certs/ca.crt \
  -H "Content-Type: application/json" \
  -d '{
    "username": "john.doe",
    "event_type": "file_access",
    "details": "Accessed confidential document",
    "severity": "high"
  }'
```

### Register a Device

```bash
curl -X POST http://localhost:5000/api/devices/register \
  -H "Content-Type: application/json" \
  -d '{
    "name": "workstation-001",
    "ip": "192.168.1.100",
    "os": "Windows 11",
    "description": "Developer workstation"
  }'
```

---

## 12. Troubleshooting

### Service Won't Start

```bash
# Check logs
docker-compose logs

# Check specific service
docker-compose logs flask_app
docker-compose logs mongo

# Restart services
docker-compose restart

# Rebuild from scratch
docker-compose down -v
docker-compose up --build
```

### Database Connection Issues

```bash
# Test MongoDB connection
docker-compose exec mongo mongosh --eval "db.adminCommand('ping')"

# Check MongoDB logs
docker-compose logs mongo

# Verify credentials in .env file
cat .env | grep MONGO
```

### Rate Limit Issues

```bash
# Temporarily disable rate limiting (development only!)
# Edit .env:
RATE_LIMIT_ENABLED=false

# Restart services
docker-compose restart flask_app
```

---

## 📚 Additional Resources

- **Full Documentation**: See `IMPROVEMENTS.md` for detailed information
- **Environment Variables**: See `.env.example` for all configuration options
- **API Documentation**: See `README.md` for API endpoint details
- **Security Guide**: See `README.md` for mTLS setup and security features

---

## 🎯 Next Steps

1. ✅ Complete the initial setup
2. ✅ Run tests to verify installation
3. ✅ Review security settings in `.env`
4. ✅ Set up monitoring and alerting
5. ✅ Configure backup strategy
6. ✅ Review and customize rate limits
7. ✅ Set up CI/CD pipeline with your repository
8. ✅ Deploy to production environment

---

**Happy Coding! 🚀**

For questions or issues, please create a GitHub issue or refer to the comprehensive documentation.
