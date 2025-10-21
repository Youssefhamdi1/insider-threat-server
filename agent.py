#!/usr/bin/env python3
"""
Insider Threat Monitoring Agent with mTLS Authentication
This agent runs on company devices and sends security logs to the monitoring server.
Only devices with valid certificates can authenticate and send data.

Enhanced with real-time log monitoring and analysis for Kali Linux system logs.
"""

import requests
import json
import time
import logging
import os
import platform
import psutil
import socket
from datetime import datetime, timezone
from pathlib import Path
import ssl
import urllib3
import re
import threading
import subprocess
from collections import defaultdict
from typing import Dict, List, Optional, Tuple

# Disable SSL warnings for self-signed certificates
urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)

# Configuration
SERVER_URL = "https://192.168.1.8"  # Your Windows host machine IP
CA_CERT_PATH = "certs/ca.crt"
CLIENT_CERT_PATH = "certs/clients/kaliVM/client.crt"
CLIENT_KEY_PATH = "certs/clients/kaliVM/client.key"

# Logging setup
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('agent.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger("insider-threat-agent")

# Log files to monitor on Kali Linux
LOG_FILES = {
    'auth': '/var/log/auth.log',
    'audit': '/var/log/audit/audit.log',
    'syslog': '/var/log/syslog',
    'bash_history': os.path.expanduser('~/.bash_history'),
    'ufw': '/var/log/ufw.log'
}

class LogSeverityClassifier:
    """Classifies log entries by severity based on content analysis"""

    # HIGH severity patterns
    HIGH_PATTERNS = [
        # Authentication failures
        r'failed password|authentication failure|failed login|invalid user',
        r'failed su|incorrect password',
        # Privilege escalation
        r'sudo.*incorrect password|sudo.*not in sudoers',
        r'unauthorized.*root|escalation attempt',
        # Root activity
        r'session opened for user root|root login',
        # Multiple failures
        r'repeated login failures|multiple authentication failures',
        # Security tampering
        r'firewall.*disabled|antivirus.*stopped|security.*disabled',
        r'audit.*disabled|logging.*stopped',
        # Suspicious commands
        r'rm -rf|mkfs|dd if=.*of=/dev',
    ]

    # MEDIUM severity patterns
    MEDIUM_PATTERNS = [
        # Software installation
        r'apt-get install|dpkg -i|yum install|rpm -i',
        r'package.*installed|software.*added',
        # Script execution
        r'\.sh|\.py|\.pl|powershell|bash.*-c',
        # File access outside home
        r'/etc/passwd|/etc/shadow|/root/|/var/log',
        # Network/USB connections
        r'new usb device|usb.*connected',
        r'new network interface|connection.*established',
        # User management
        r'useradd|usermod|groupadd',
    ]

    # LOW severity patterns (everything else)
    LOW_PATTERNS = [
        r'session opened|session closed',
        r'successful login|accepted password',
        r'info|debug|notice',
        r'systemd.*started|service.*running',
    ]

    @classmethod
    def classify(cls, log_line: str, log_type: str) -> Tuple[str, str]:
        """
        Classify a log entry and return (severity, reason)

        Args:
            log_line: The log line to classify
            log_type: Type of log file (auth, audit, syslog, etc.)

        Returns:
            Tuple of (severity_level, classification_reason)
        """
        log_lower = log_line.lower()

        # Check HIGH severity patterns
        for pattern in cls.HIGH_PATTERNS:
            if re.search(pattern, log_lower, re.IGNORECASE):
                return ('high', f'Matched high-severity pattern: {pattern[:50]}')

        # Check MEDIUM severity patterns
        for pattern in cls.MEDIUM_PATTERNS:
            if re.search(pattern, log_lower, re.IGNORECASE):
                return ('medium', f'Matched medium-severity pattern: {pattern[:50]}')

        # Default to LOW severity
        for pattern in cls.LOW_PATTERNS:
            if re.search(pattern, log_lower, re.IGNORECASE):
                return ('low', f'Normal system event: {pattern[:50]}')

        # If no pattern matches, classify based on keywords
        if any(keyword in log_lower for keyword in ['error', 'fail', 'denied', 'blocked']):
            return ('medium', 'Contains error/failure keywords')

        return ('low', 'Standard log entry')

class InsiderThreatAgent:
    def __init__(self, device_name="kaliVM"):
        self.device_name = device_name
        self.session = requests.Session()
        self.setup_mtls_session()
        self.file_positions = {}  # Track file read positions to avoid duplicates
        self.monitoring_threads = []
        self.stop_monitoring = threading.Event()
        self.log_queue = []  # Queue for batching logs
        self.queue_lock = threading.Lock()
        
    def setup_mtls_session(self):
        """Configure the requests session for mTLS authentication"""
        try:
            # Verify that certificate files exist
            if not os.path.exists(CA_CERT_PATH):
                raise FileNotFoundError(f"CA certificate not found: {CA_CERT_PATH}")
            if not os.path.exists(CLIENT_CERT_PATH):
                raise FileNotFoundError(f"Client certificate not found: {CLIENT_CERT_PATH}")
            if not os.path.exists(CLIENT_KEY_PATH):
                raise FileNotFoundError(f"Client key not found: {CLIENT_KEY_PATH}")
            
            # Configure SSL context for mTLS
            self.session.cert = (CLIENT_CERT_PATH, CLIENT_KEY_PATH)
            self.session.verify = CA_CERT_PATH
            
            logger.info(f"mTLS session configured - Device: {self.device_name}")
            logger.info(f"CA Cert: {CA_CERT_PATH}")
            logger.info(f"Client Cert: {CLIENT_CERT_PATH}")
            logger.info(f"Client Key: {CLIENT_KEY_PATH}")
            
        except Exception as e:
            logger.error(f"Failed to setup mTLS session: {e}")
            raise
    
    def parse_auth_log(self, line: str) -> Optional[Dict]:
        """Parse /var/log/auth.log entries"""
        # Example: Jan 21 10:30:45 hostname sshd[1234]: Failed password for user from 192.168.1.1
        match = re.match(r'(\w+\s+\d+\s+\d+:\d+:\d+)\s+(\S+)\s+(\S+?)(?:\[\d+\])?: (.*)', line)
        if match:
            timestamp_str, hostname, service, message = match.groups()
            return {
                'timestamp': timestamp_str,
                'hostname': hostname,
                'service': service,
                'message': message,
                'raw_line': line
            }
        return None

    def parse_audit_log(self, line: str) -> Optional[Dict]:
        """Parse /var/log/audit/audit.log entries"""
        # Example: type=SYSCALL msg=audit(1234567890.123:456): ...
        match = re.match(r'type=(\S+)\s+msg=audit\(([\d.]+):(\d+)\):\s*(.*)', line)
        if match:
            audit_type, timestamp, serial, message = match.groups()
            return {
                'audit_type': audit_type,
                'timestamp': timestamp,
                'serial': serial,
                'message': message,
                'raw_line': line
            }
        return None

    def parse_syslog(self, line: str) -> Optional[Dict]:
        """Parse /var/log/syslog entries"""
        # Example: Jan 21 10:30:45 hostname kernel: [12345.678] message
        match = re.match(r'(\w+\s+\d+\s+\d+:\d+:\d+)\s+(\S+)\s+(\S+?)(?:\[\d+\])?: (.*)', line)
        if match:
            timestamp_str, hostname, process, message = match.groups()
            return {
                'timestamp': timestamp_str,
                'hostname': hostname,
                'process': process,
                'message': message,
                'raw_line': line
            }
        return None

    def parse_bash_history(self, line: str) -> Optional[Dict]:
        """Parse bash history entries"""
        # Bash history is just command lines
        if line.strip():
            return {
                'command': line.strip(),
                'timestamp': datetime.now(timezone.utc).isoformat(),
                'raw_line': line
            }
        return None

    def parse_ufw_log(self, line: str) -> Optional[Dict]:
        """Parse /var/log/ufw.log entries"""
        # Example: Jan 21 10:30:45 hostname kernel: [UFW BLOCK] IN=eth0 OUT= ...
        match = re.match(r'(\w+\s+\d+\s+\d+:\d+:\d+)\s+(\S+)\s+.*\[UFW\s+(\w+)\]\s*(.*)', line)
        if match:
            timestamp_str, hostname, action, details = match.groups()
            return {
                'timestamp': timestamp_str,
                'hostname': hostname,
                'action': action,
                'details': details,
                'raw_line': line
            }
        return None

    def parse_log_line(self, line: str, log_type: str) -> Optional[Dict]:
        """Parse a log line based on its type"""
        parsers = {
            'auth': self.parse_auth_log,
            'audit': self.parse_audit_log,
            'syslog': self.parse_syslog,
            'bash_history': self.parse_bash_history,
            'ufw': self.parse_ufw_log
        }

        parser = parsers.get(log_type)
        if parser:
            try:
                return parser(line)
            except Exception as e:
                logger.debug(f"Failed to parse {log_type} line: {e}")
                return None
        return None

    def create_log_entry(self, parsed_data: Dict, log_type: str, severity: str, classification_reason: str) -> Dict:
        """Create a log entry in the format expected by the server"""
        # Extract meaningful details based on log type
        if log_type == 'auth':
            event_type = 'authentication'
            details = f"{parsed_data.get('service', 'auth')}: {parsed_data.get('message', '')}"
        elif log_type == 'audit':
            event_type = 'audit_event'
            details = f"{parsed_data.get('audit_type', 'AUDIT')}: {parsed_data.get('message', '')}"
        elif log_type == 'syslog':
            event_type = 'system_event'
            details = f"{parsed_data.get('process', 'system')}: {parsed_data.get('message', '')}"
        elif log_type == 'bash_history':
            event_type = 'command_execution'
            details = f"Command: {parsed_data.get('command', '')}"
        elif log_type == 'ufw':
            event_type = 'firewall_event'
            details = f"UFW {parsed_data.get('action', 'EVENT')}: {parsed_data.get('details', '')}"
        else:
            event_type = 'unknown'
            details = str(parsed_data)

        return {
            "username": os.getenv('USER', 'unknown'),
            "event_type": event_type,
            "details": details,
            "severity": severity,
            "agent": f"insider-threat-agent-v1.0",
            "raw": {
                "timestamp": datetime.now(timezone.utc).isoformat(),
                "device_name": self.device_name,
                "process_id": os.getpid(),
                "working_directory": os.getcwd(),
                "log_type": log_type,
                "classification_reason": classification_reason,
                "parsed_data": parsed_data
            }
        }

    def monitor_log_file(self, log_type: str, file_path: str):
        """Monitor a log file for new entries using tail -F"""
        logger.info(f"Starting monitoring thread for {log_type}: {file_path}")

        # Check if file exists and is readable
        if not os.path.exists(file_path):
            logger.warning(f"Log file does not exist: {file_path}")
            return

        if not os.access(file_path, os.R_OK):
            logger.warning(f"No read permission for: {file_path}")
            return

        try:
            # Use tail -F to follow the file (handles rotation)
            process = subprocess.Popen(
                ['tail', '-F', '-n', '0', file_path],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                universal_newlines=True,
                bufsize=1
            )

            while not self.stop_monitoring.is_set():
                line = process.stdout.readline()
                if not line:
                    if process.poll() is not None:
                        # Process died, restart it
                        logger.warning(f"tail process died for {file_path}, restarting...")
                        break
                    time.sleep(0.1)
                    continue

                line = line.strip()
                if not line:
                    continue

                # Parse the log line
                parsed_data = self.parse_log_line(line, log_type)
                if not parsed_data:
                    continue

                # Classify severity
                severity, reason = LogSeverityClassifier.classify(line, log_type)

                # Create log entry
                log_entry = self.create_log_entry(parsed_data, log_type, severity, reason)

                # Add to queue
                with self.queue_lock:
                    self.log_queue.append(log_entry)
                    logger.debug(f"Queued {severity} severity {log_type} log: {line[:100]}")

            # Clean up
            process.terminate()
            process.wait(timeout=5)

        except FileNotFoundError:
            logger.error(f"tail command not found - cannot monitor {file_path}")
        except Exception as e:
            logger.error(f"Error monitoring {log_type} ({file_path}): {e}")

    def start_log_monitoring(self):
        """Start monitoring all configured log files"""
        logger.info("Starting log file monitoring...")

        for log_type, file_path in LOG_FILES.items():
            thread = threading.Thread(
                target=self.monitor_log_file,
                args=(log_type, file_path),
                daemon=True,
                name=f"Monitor-{log_type}"
            )
            thread.start()
            self.monitoring_threads.append(thread)

        logger.info(f"Started {len(self.monitoring_threads)} monitoring threads")

    def send_queued_logs(self):
        """Send all queued logs to the server"""
        with self.queue_lock:
            if not self.log_queue:
                return 0

            logs_to_send = self.log_queue.copy()
            self.log_queue.clear()

        success_count = 0
        for log_entry in logs_to_send:
            if self.send_log(log_entry):
                success_count += 1
            else:
                # If sending fails, put it back in the queue
                with self.queue_lock:
                    self.log_queue.append(log_entry)

        if success_count > 0:
            logger.info(f"Sent {success_count}/{len(logs_to_send)} queued logs")

        return success_count

    def get_system_info(self):
        """Collect system information for compliance monitoring"""
        try:
            return {
                "hostname": socket.gethostname(),
                "platform": platform.system(),
                "platform_version": platform.version(),
                "architecture": platform.machine(),
                "cpu_count": psutil.cpu_count(),
                "memory_total": psutil.virtual_memory().total,
                "disk_usage": psutil.disk_usage('/').percent if os.name != 'nt' else psutil.disk_usage('C:').percent,
                "boot_time": datetime.fromtimestamp(psutil.boot_time(), tz=timezone.utc).isoformat(),
                "agent_version": "1.0.0",
                "device_name": self.device_name
            }
        except Exception as e:
            logger.error(f"Failed to collect system info: {e}")
            return {"error": str(e)}
    
    def generate_security_event(self, event_type="system_event", details=""):
        """Generate a security event log entry"""
        return {
            "username": os.getenv('USER', 'unknown'),
            "event_type": event_type,
            "details": details,
            "agent": f"insider-threat-agent-v1.0",
            "raw": {
                "timestamp": datetime.now(timezone.utc).isoformat(),
                "device_name": self.device_name,
                "process_id": os.getpid(),
                "working_directory": os.getcwd()
            }
        }
    
    def send_log(self, log_data):
        """Send a log entry to the monitoring server"""
        try:
            url = f"{SERVER_URL}/api/logs"
            headers = {
                'Content-Type': 'application/json',
                'User-Agent': f'insider-threat-agent/{self.device_name}'
            }
            
            logger.info(f"Sending log to {url}")
            logger.debug(f"Log data: {json.dumps(log_data, indent=2)}")
            
            response = self.session.post(
                url, 
                json=log_data, 
                headers=headers,
                timeout=30
            )
            
            if response.status_code == 201:
                logger.info(f"Log sent successfully - Status: {response.status_code}")
                return True
            else:
                logger.error(f"Failed to send log - Status: {response.status_code}, Response: {response.text}")
                return False
                
        except requests.exceptions.SSLError as e:
            logger.error(f"SSL/TLS error: {e}")
            return False
        except requests.exceptions.ConnectionError as e:
            logger.error(f"Connection error: {e}")
            return False
        except requests.exceptions.Timeout as e:
            logger.error(f"Timeout error: {e}")
            return False
        except Exception as e:
            logger.error(f"Unexpected error sending log: {e}")
            return False
    
    def send_compliance_data(self, compliance_data):
        """Send compliance data to the monitoring server"""
        try:
            url = f"{SERVER_URL}/api/compliance"
            headers = {
                'Content-Type': 'application/json',
                'User-Agent': f'insider-threat-agent/{self.device_name}'
            }
            
            logger.info(f"Sending compliance data to {url}")
            logger.debug(f"Compliance data: {json.dumps(compliance_data, indent=2)}")
            
            response = self.session.post(
                url, 
                json=compliance_data, 
                headers=headers,
                timeout=30
            )
            
            if response.status_code == 201:
                logger.info(f"Compliance data sent successfully - Status: {response.status_code}")
                return True
            else:
                logger.error(f"Failed to send compliance data - Status: {response.status_code}, Response: {response.text}")
                return False
                
        except Exception as e:
            logger.error(f"Error sending compliance data: {e}")
            return False
    
    def test_connection(self):
        """Test the mTLS connection to the server"""
        try:
            url = f"{SERVER_URL}/health"
            logger.info(f"Testing connection to {url}")
            
            response = self.session.get(url, timeout=10)
            
            if response.status_code == 200:
                logger.info(f"Connection test successful - Status: {response.status_code}")
                logger.info(f"Server response: {response.json()}")
                return True
            else:
                logger.error(f"Connection test failed - Status: {response.status_code}")
                return False
                
        except Exception as e:
            logger.error(f"Connection test error: {e}")
            return False
    
    def run_monitoring_cycle(self):
        """Run a complete monitoring cycle"""
        logger.info("Starting monitoring cycle...")
        
        # Test connection first
        if not self.test_connection():
            logger.error("Connection test failed, aborting monitoring cycle")
            return False
        
        # Send system information as compliance data
        system_info = self.get_system_info()
        compliance_data = {
            "hostname": system_info.get("hostname"),
            "firewall": "enabled",  # Mock data
            "antivirus": "active",   # Mock data
            "encryption": "enabled", # Mock data
            "patch_age_days": 5,    # Mock data
            "system_info": system_info
        }
        
        if not self.send_compliance_data(compliance_data):
            logger.error("Failed to send compliance data")
            return False
        
        # Send some sample security events
        events = [
            self.generate_security_event("login", "User logged in successfully"),
            self.generate_security_event("file_access", "Sensitive file accessed"),
            self.generate_security_event("network_activity", "Outbound connection established"),
            self.generate_security_event("system_event", "System health check completed")
        ]
        
        success_count = 0
        for event in events:
            if self.send_log(event):
                success_count += 1
            time.sleep(1)  # Small delay between events
        
        logger.info(f"Monitoring cycle completed - {success_count}/{len(events)} events sent successfully")
        return success_count == len(events)

def main():
    """Main function to run the agent"""
    logger.info("=" * 60)
    logger.info("Starting Insider Threat Monitoring Agent (Enhanced)")
    logger.info("Real-time log monitoring and analysis for Kali Linux")
    logger.info("=" * 60)

    # Initialize agent
    try:
        agent = InsiderThreatAgent()
    except Exception as e:
        logger.error(f"Failed to initialize agent: {e}")
        return 1

    # Test connection first
    if not agent.test_connection():
        logger.error("Cannot connect to server. Please check network and certificates.")
        return 1

    # Start real-time log monitoring
    try:
        logger.info("\nStarting real-time log monitoring...")
        agent.start_log_monitoring()

        # Send initial compliance data
        system_info = agent.get_system_info()
        compliance_data = {
            "hostname": system_info.get("hostname"),
            "firewall": "enabled",
            "antivirus": "active",
            "encryption": "enabled",
            "patch_age_days": 5,
            "system_info": system_info
        }
        agent.send_compliance_data(compliance_data)

        logger.info("\n" + "=" * 60)
        logger.info("Agent is now monitoring system logs in real-time")
        logger.info("Press Ctrl+C to stop")
        logger.info("=" * 60 + "\n")

        # Main loop - periodically send queued logs
        while True:
            time.sleep(5)  # Send queued logs every 5 seconds
            agent.send_queued_logs()

    except KeyboardInterrupt:
        logger.info("\n" + "=" * 60)
        logger.info("Stopping agent...")
        logger.info("=" * 60)
        agent.stop_monitoring.set()

        # Wait for monitoring threads to finish
        for thread in agent.monitoring_threads:
            thread.join(timeout=2)

        # Send any remaining logs
        logger.info("Sending remaining queued logs...")
        agent.send_queued_logs()

        logger.info("Agent stopped gracefully")
        return 0

    except Exception as e:
        logger.error(f"Agent failed with unexpected error: {e}")
        agent.stop_monitoring.set()
        return 1

if __name__ == "__main__":
    exit(main())
