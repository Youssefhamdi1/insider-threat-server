#!/usr/bin/env python3
"""
Script to populate the database with sample data
"""
import requests
import json
import time

# Sample devices to add
sample_devices = [
    {
        "name": "Workstation-001",
        "ip": "192.168.1.100",
        "os": "Windows 11",
        "description": "Primary development workstation"
    },
    {
        "name": "Server-Web-01",
        "ip": "192.168.1.200",
        "os": "Ubuntu 22.04 LTS",
        "description": "Web server for production"
    },
    {
        "name": "Laptop-Admin-02",
        "ip": "192.168.1.150",
        "os": "macOS Ventura",
        "description": "Administrator laptop"
    },
    {
        "name": "VM-Security-01",
        "ip": "192.168.1.250",
        "os": "Kali Linux",
        "description": "Security testing virtual machine"
    },
    {
        "name": "Workstation-Dev-03",
        "ip": "192.168.1.120",
        "os": "Windows 10",
        "description": "Development workstation for junior developer"
    }
]

def add_sample_devices():
    """Add sample devices to the database"""
    base_url = "http://localhost:5000"
    
    print("Adding sample devices to database...")
    
    for device in sample_devices:
        try:
            response = requests.post(
                f"{base_url}/api/devices/register",
                headers={"Content-Type": "application/json"},
                json=device
            )
            
            if response.status_code == 201:
                print(f"[SUCCESS] Added device: {device['name']} ({device['ip']})")
            elif response.status_code == 409:
                print(f"[WARNING] Device already exists: {device['name']} ({device['ip']})")
            else:
                print(f"[ERROR] Failed to add device: {device['name']} - {response.text}")
                
        except requests.exceptions.ConnectionError:
            print("[ERROR] Could not connect to the server. Make sure the Flask app is running on localhost:5000")
            break
        except Exception as e:
            print(f"[ERROR] Error adding device {device['name']}: {e}")
    
    print("\nSample devices setup complete!")

if __name__ == "__main__":
    # Wait a moment for the server to be ready
    print("Waiting for server to be ready...")
    time.sleep(5)
    add_sample_devices()
