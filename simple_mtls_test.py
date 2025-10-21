#!/usr/bin/env python3
"""
Simplified mTLS test for Kali VM
"""

import requests
import urllib3
import os

# Disable SSL warnings
urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

def test_simple_mtls():
    """Simple mTLS test"""
    print("🔐 Simple mTLS Test")
    print("=" * 30)
    
    # Certificate paths
    ca_cert = "/home/kali/Desktop/kaliVMclientcert/ca.crt"
    client_cert = "/home/kali/Desktop/kaliVMclientcert/client.crt"
    client_key = "/home/kali/Desktop/kaliVMclientcert/client.key"
    
    # Check if files exist
    for path in [ca_cert, client_cert, client_key]:
        if os.path.exists(path):
            print(f"✅ {path} exists")
        else:
            print(f"❌ {path} not found")
            return False
    
    try:
        # Create session
        session = requests.Session()
        session.cert = (client_cert, client_key)
        session.verify = ca_cert
        
        print(f"\n🔍 Testing connection to https://192.168.1.8/health")
        
        # Test connection
        response = session.get('https://192.168.1.8/health', timeout=30)
        
        print(f"✅ Success! Status: {response.status_code}")
        print(f"   Response: {response.text}")
        return True
        
    except requests.exceptions.SSLError as e:
        print(f"❌ SSL Error: {e}")
        return False
    except requests.exceptions.ConnectionError as e:
        print(f"❌ Connection Error: {e}")
        return False
    except requests.exceptions.Timeout as e:
        print(f"❌ Timeout Error: {e}")
        return False
    except Exception as e:
        print(f"❌ Unexpected Error: {e}")
        return False

if __name__ == "__main__":
    test_simple_mtls()
