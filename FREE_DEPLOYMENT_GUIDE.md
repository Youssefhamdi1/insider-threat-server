# 🚀 FREE CLOUD DEPLOYMENT GUIDE
# Deploy Your Insider Threat Detection System for FREE!

## 🎯 **EASIEST METHOD: Render.com** ⭐ **RECOMMENDED**

### **Step 1: Prepare Your Code**

1. **Create a GitHub Repository:**
   - Go to https://github.com/new
   - Repository name: `insider-threat-server`
   - Make it public (required for free deployment)
   - Click "Create repository"

2. **Upload Your Code:**
   - Download GitHub Desktop or use Git commands
   - Clone your repository locally
   - Copy all your project files to the repository folder
   - Commit and push to GitHub

### **Step 2: Set Up MongoDB Atlas (FREE)**

1. **Create MongoDB Atlas Account:**
   - Go to https://mongodb.com/cloud/atlas
   - Sign up for free account
   - Create a new project

2. **Create Database Cluster:**
   - Click "Build a Database"
   - Choose "M0 Sandbox" (FREE tier)
   - Select a region close to you
   - Click "Create Cluster"

3. **Set Up Database Access:**
   - Go to "Database Access"
   - Click "Add New Database User"
   - Username: `admin`
   - Password: Generate a secure password
   - Database User Privileges: "Read and write to any database"
   - Click "Add User"

4. **Configure Network Access:**
   - Go to "Network Access"
   - Click "Add IP Address"
   - Click "Allow Access from Anywhere" (0.0.0.0/0)
   - Click "Confirm"

5. **Get Connection String:**
   - Go to "Clusters"
   - Click "Connect"
   - Choose "Connect your application"
   - Copy the connection string
   - Replace `<password>` with your database user password

### **Step 3: Deploy to Render.com**

1. **Sign Up for Render:**
   - Go to https://render.com
   - Sign up with your GitHub account
   - Authorize Render to access your repositories

2. **Create Web Service:**
   - Click "New +" → "Web Service"
   - Connect your GitHub repository: `insider-threat-server`
   - Click "Connect"

3. **Configure Service:**
   - **Name:** `insider-threat-server`
   - **Environment:** `Docker`
   - **Dockerfile Path:** `./Dockerfile.free`
   - **Port:** `5000`
   - **Plan:** `Free`

4. **Add Environment Variables:**
   - Click "Add Environment Variable"
   - Add these variables:
     ```
     SECRET_KEY=your-super-secret-key-change-this-in-production
     MONGO_URI=mongodb+srv://admin:yourpassword@cluster.mongodb.net/insider_threat_db?retryWrites=true&w=majority
     FLASK_ENV=production
     ```

5. **Deploy:**
   - Click "Create Web Service"
   - Wait 5-10 minutes for deployment
   - Your app will be available at: `https://insider-threat-server.onrender.com`

### **Step 4: Access Your Application**

1. **Open your app:** `https://insider-threat-server.onrender.com`
2. **Login with default credentials:**
   - Username: `admin`
   - Password: `admin123`
3. **Change the default password immediately!**

---

## 🌟 **ALTERNATIVE FREE OPTIONS**

### **Option 2: Railway.app**
- **Free Tier:** $5 credit/month (usually enough)
- **Always running**
- **512MB RAM**
- **Steps:** Similar to Render, but uses Railway's platform

### **Option 3: Fly.io**
- **Free Tier:** 3 VMs, 256MB RAM each
- **Never sleeps**
- **Global deployment**
- **Steps:** Use Fly CLI for deployment

### **Option 4: Google Cloud Run**
- **Free Tier:** 2M requests/month
- **Pay-per-use after free tier**
- **Serverless**
- **Steps:** Use Google Cloud Console

---

## 📊 **What You Get FREE:**

✅ **Complete insider threat detection system**
✅ **Real-time monitoring dashboard**
✅ **Device management**
✅ **User activity logs**
✅ **Security alerts**
✅ **Admin panel**
✅ **SSL certificates**
✅ **Database hosting**
✅ **Automatic deployments**

---

## 🆓 **FREE TIER LIMITATIONS:**

| Platform | Free Tier | Sleep | RAM | CPU |
|----------|-----------|-------|-----|-----|
| **Render** | 750 hrs/month | 15 min | 512MB | Shared |
| **Railway** | $5 credit/month | Never | 512MB | Shared |
| **Fly.io** | 3 VMs | Never | 256MB each | Shared |
| **Cloud Run** | 2M requests | Pay-per-use | 512MB | 1 vCPU |

---

## 🔧 **Troubleshooting:**

### **Common Issues:**

1. **App won't start:**
   - Check deployment logs in Render dashboard
   - Verify MongoDB connection string
   - Ensure all environment variables are set

2. **Database connection failed:**
   - Verify MongoDB Atlas cluster is running
   - Check network access settings (0.0.0.0/0)
   - Verify username/password in connection string

3. **App sleeps too often:**
   - Use uptime monitoring service (UptimeRobot FREE)
   - Consider upgrading to paid plan
   - Implement health check endpoints

4. **Slow performance:**
   - Free tiers have limited resources
   - Consider upgrading for production use
   - Optimize your application code

### **Health Check:**
- Test: `https://your-app.onrender.com/health`
- Should return: `{"status": "healthy"}`

---

## 📈 **When to Upgrade:**

- **More than 750 hours/month** → Render Starter ($7/month)
- **Need more RAM/CPU** → Upgrade to paid plans
- **Production traffic** → Consider paid tiers
- **Always-on requirement** → Railway or Fly.io paid

---

## 🎉 **Success!**

Your insider threat detection system is now running in the cloud for FREE!

**Access your app:** `https://insider-threat-server.onrender.com`
**Login:** `admin` / `admin123` (change immediately!)

---

## 📞 **Support:**

- **Render docs:** https://render.com/docs
- **MongoDB Atlas:** https://docs.atlas.mongodb.com
- **GitHub:** https://docs.github.com

**Your system will be live in 5-10 minutes!** 🚀
