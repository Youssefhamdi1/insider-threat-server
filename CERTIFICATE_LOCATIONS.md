# Certificate Storage Locations

## Quick Answer

**All device certificates are stored in:**
```
C:\Users\mohan\Desktop\insider-threat-server\certs\clients\
```

Each device has its own subdirectory named after the device, containing:
- `client.crt` - Certificate (public key)
- `client.key` - Private key (keep secure!)
- `client.pem` - Bundle (certificate + private key combined)

## Directory Structure

```
insider-threat-server/
└── certs/
    ├── ca.crt                          # Root CA certificate
    ├── ca.key                          # Root CA private key
    ├── server/                         # Server certificates
    │   ├── server.crt
    │   └── server.key
    └── clients/                        # All device certificates here
        ├── device-name-1/
        │   ├── client.crt             # Device 1 certificate
        │   ├── client.key             # Device 1 private key
        │   └── client.pem             # Device 1 bundle
        ├── device-name-2/
        │   ├── client.crt
        │   ├── client.key
        │   └── client.pem
        └── ...
```

## How to Find Your Certificates

### Method 1: Use the Helper Script

Run the certificate finder tool:
```bash
python find_device_cert.py
```

This will show you all registered devices and their certificate locations.

### Method 2: Manual Listing

List all device directories:
```bash
# Windows
dir certs\clients

# Linux/Mac
ls -la certs/clients/
```

View a specific device's certificates:
```bash
# Windows
dir certs\clients\your-device-name

# Linux/Mac
ls -la certs/clients/your-device-name/
```

### Method 3: Use the CLI Tool

List all registered devices:
```bash
python register_device.py list
```

## Certificate File Descriptions

### 1. `client.crt` (Certificate)
- **What it is:** The public certificate for the device
- **Purpose:** Proves the device's identity to the server
- **Security:** Safe to share, contains no secret information
- **Usage:** Used with `-cert` flag in curl/API calls

### 2. `client.key` (Private Key)
- **What it is:** The private key paired with the certificate
- **Purpose:** Signs requests to prove device ownership
- **Security:** ⚠️ KEEP SECURE! Never share this file
- **Permissions:** Set to `0o600` (read/write for owner only)
- **Usage:** Used with `-key` flag in curl/API calls

### 3. `client.pem` (Bundle)
- **What it is:** Combined certificate + private key in one file
- **Purpose:** Convenience file containing both cert and key
- **Security:** ⚠️ KEEP SECURE! Contains private key
- **Usage:** Some applications prefer a single bundle file

## Viewing Certificate Details

### View certificate information:
```bash
openssl x509 -in certs/clients/device-name/client.crt -text -noout
```

### View just the subject and dates:
```bash
openssl x509 -in certs/clients/device-name/client.crt -noout -subject -issuer -dates
```

### Verify certificate is valid:
```bash
openssl verify -CAfile certs/ca.crt certs/clients/device-name/client.crt
```

### Check private key:
```bash
openssl rsa -in certs/clients/device-name/client.key -check
```

## Registering New Devices

### Via Command Line (Terminal):
```bash
# Basic registration
python register_device.py register my-new-device

# With custom validity (2 years)
python register_device.py register my-new-device --validity 730
```

**Certificate location after registration:**
```
certs/clients/my-new-device/
├── client.crt
├── client.key
└── client.pem
```

### Via Web Interface:
1. Start the Flask application:
   ```bash
   python app.py
   ```

2. Navigate to: `http://localhost:5000/admin/devices`

3. Click "Add Device" button

4. Fill in the form:
   - Device Name: `web-device-001`
   - IP Address: `192.168.1.100`
   - OS: `Windows 11`
   - Description: `My device`

5. Click "Add Device"

6. Check browser console (F12) for certificate file paths

**Certificate location after registration:**
```
certs/clients/web-device-001/
├── client.crt
├── client.key
└── client.pem
```

## Using Certificates with Your Device

### Copy certificates to your device:

**Using SCP (Linux/Mac):**
```bash
scp -r certs/clients/device-name user@device-ip:/path/to/certs/
```

**Using WinSCP (Windows):**
1. Open WinSCP
2. Connect to your device
3. Navigate to `certs/clients/device-name/`
4. Copy all three files to the device

### Test connection from device:
```bash
curl -v https://your-server.com/api/logs \
  --cert /path/to/client.crt \
  --key /path/to/client.key \
  --cacert /path/to/ca.crt \
  -H "Content-Type: application/json" \
  -d '{"test": "data"}'
```

### Update agent.py on device:
```python
# In agent.py, update these paths:
CERT_FILE = "/path/to/client.crt"
KEY_FILE = "/path/to/client.key"
CA_FILE = "/path/to/ca.crt"
```

## Troubleshooting

### Problem: "Can't find my device certificates"

**Solution:**
1. Check if device was actually registered:
   ```bash
   python find_device_cert.py
   ```

2. Check if Flask app was running during web registration:
   ```bash
   python app.py
   # Then try registering again
   ```

3. Check Flask logs for errors

### Problem: "Certificate file exists but is empty"

**Solution:**
Registration might have failed. Delete the directory and try again:
```bash
# Windows
rmdir /s certs\clients\device-name

# Linux/Mac
rm -rf certs/clients/device-name

# Then register again
python register_device.py register device-name
```

### Problem: "Permission denied reading certificate"

**Solution:**
Fix file permissions:
```bash
# Linux/Mac
chmod 600 certs/clients/device-name/client.key
chmod 644 certs/clients/device-name/client.crt
chmod 600 certs/clients/device-name/client.pem
```

### Problem: "Certificate verification failed"

**Solution:**
1. Verify certificate is signed by CA:
   ```bash
   openssl verify -CAfile certs/ca.crt certs/clients/device-name/client.crt
   ```

2. Check certificate expiration:
   ```bash
   openssl x509 -in certs/clients/device-name/client.crt -noout -dates
   ```

3. Ensure CA certificate is available on both server and device

## Security Best Practices

### 1. Protect Private Keys
- Never email or share private keys (`client.key`, `client.pem`)
- Use secure transfer methods (SCP, SFTP, encrypted USB)
- Set proper file permissions (600 for keys)
- Delete keys from intermediate systems after transfer

### 2. Certificate Distribution
- Only copy certificates to their designated devices
- Verify file integrity after transfer (checksums)
- Store backup copies in a secure location
- Document which device has which certificate

### 3. Certificate Lifecycle
- Monitor certificate expiration dates
- Implement certificate renewal before expiration
- Revoke compromised certificates immediately
- Maintain audit logs of certificate operations

### 4. CA Certificate Protection
- The `ca.key` file is CRITICAL - protect it carefully
- Consider storing CA key offline or in HSM for production
- Never distribute the CA private key
- Only the CA certificate (`ca.crt`) should be distributed

## Additional Resources

### List all devices:
```bash
python register_device.py list
```

### Find certificate locations:
```bash
python find_device_cert.py
```

### Revoke a certificate (placeholder):
```bash
python register_device.py revoke device-name
```

### Generate new certificate:
```bash
python register_device.py register new-device-name
```

## Quick Reference

| File | Location | Security | Purpose |
|------|----------|----------|---------|
| CA Certificate | `certs/ca.crt` | Public | Sign device certificates |
| CA Private Key | `certs/ca.key` | ⚠️ SECRET | DO NOT SHARE |
| Device Cert | `certs/clients/{name}/client.crt` | Public | Device identity |
| Device Key | `certs/clients/{name}/client.key` | ⚠️ SECRET | Device authentication |
| Device Bundle | `certs/clients/{name}/client.pem` | ⚠️ SECRET | Combined cert+key |

## Summary

Your certificates are stored in `certs/clients/{device-name}/` with three files per device. Use the helper script `python find_device_cert.py` to quickly locate all certificates, or browse the directory manually. Both terminal and web registration create certificates in the same location with the same structure.
