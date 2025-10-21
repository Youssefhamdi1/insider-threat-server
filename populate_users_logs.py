#!/usr/bin/env python3
"""
Script to add sample users and logs to the database
"""
import requests
import json
import time
from datetime import datetime, timezone

# Sample users
sample_users = [
    {
        "username": "admin",
        "password": "admin123",
        "role": "admin"
    },
    {
        "username": "john.doe",
        "password": "password123",
        "role": "user"
    },
    {
        "username": "sarah.wilson",
        "password": "password123",
        "role": "user"
    }
]

# Sample logs
sample_logs = [
    {
        "user": "john.doe@company.com",
        "activity": "File Upload",
        "resource": "confidential_report.pdf",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "severity": "high",
        "status": "blocked",
        "device_name": "Workstation-001",
        "ip_address": "192.168.1.100"
    },
    {
        "user": "sarah.wilson@company.com",
        "activity": "USB Copy",
        "resource": "project_backup.zip",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "severity": "medium",
        "status": "allowed",
        "device_name": "Laptop-Admin-02",
        "ip_address": "192.168.1.150"
    },
    {
        "user": "mike.chen@company.com",
        "activity": "Application Launch",
        "resource": "bittorrent.exe",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "severity": "high",
        "status": "blocked",
        "device_name": "Workstation-Dev-03",
        "ip_address": "192.168.1.120"
    },
    {
        "user": "lisa.brown@company.com",
        "activity": "Network Access",
        "resource": "suspicious-site.com",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "severity": "medium",
        "status": "blocked",
        "device_name": "Server-Web-01",
        "ip_address": "192.168.1.200"
    },
    {
        "user": "david.smith@company.com",
        "activity": "File Access",
        "resource": "employee_salaries.xlsx",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "severity": "high",
        "status": "allowed",
        "device_name": "VM-Security-01",
        "ip_address": "192.168.1.250"
    }
]

def add_sample_users():
    """Add sample users to the database"""
    base_url = "http://localhost:5000"
    
    print("Adding sample users to database...")
    
    for user in sample_users:
        try:
            response = requests.post(
                f"{base_url}/api/auth/register",
                headers={"Content-Type": "application/json"},
                json=user
            )
            
            if response.status_code == 201:
                print(f"[SUCCESS] Added user: {user['username']} (role: {user['role']})")
            elif response.status_code == 409:
                print(f"[WARNING] User already exists: {user['username']}")
            else:
                print(f"[ERROR] Failed to add user: {user['username']} - {response.text}")
                
        except Exception as e:
            print(f"[ERROR] Error adding user {user['username']}: {e}")

def add_sample_logs():
    """Add sample logs to the database"""
    base_url = "http://localhost:5000"
    
    print("\nAdding sample logs to database...")
    
    for log in sample_logs:
        try:
            response = requests.post(
                f"{base_url}/api/logs",
                headers={"Content-Type": "application/json"},
                json=log
            )
            
            if response.status_code == 201:
                print(f"[SUCCESS] Added log: {log['activity']} by {log['user']}")
            else:
                print(f"[ERROR] Failed to add log: {log['activity']} - {response.text}")
                
        except Exception as e:
            print(f"[ERROR] Error adding log {log['activity']}: {e}")

if __name__ == "__main__":
    print("Waiting for server to be ready...")
    time.sleep(3)
    add_sample_users()
    add_sample_logs()
    print("\nDatabase population complete!")
