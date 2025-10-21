# Real-Time Monitoring Fix

## Problem
The agent was stopping after 4 cycles instead of running continuously in real-time.

## Root Cause
The `main()` function in `agent.py` was calling the old `run_monitoring_cycle()` method which only sends 4 test events and then exits, instead of using the new `start_log_monitoring()` method for continuous monitoring.

## Solution Applied
Updated the `main()` function to:
1. Start real-time log monitoring with `start_log_monitoring()`
2. Run an infinite loop that sends queued logs every 5 seconds
3. Only exit when user presses Ctrl+C

## How to Verify the Fix

### Step 1: Stop Any Running Agents
```bash
sudo pkill -f agent.py
```

### Step 2: Verify Agent Has the Fix
```bash
chmod +x verify_agent.sh
./verify_agent.sh
```

Expected output:
```
✓ Agent has enhanced real-time monitoring code
✓ Agent calls start_log_monitoring()
✓ Agent has infinite monitoring loop
```

### Step 3: Restart Agent with New Code
```bash
chmod +x restart_agent.sh
./restart_agent.sh
```

Choose option 1 (Foreground) to see output directly, or option 2 (Background) to run as daemon.

## What You Should See Now

### OLD Behavior (WRONG):
```
Starting Insider Threat Monitoring Agent
Testing connection to https://192.168.1.8/health
Connection test successful
Log sent successfully
Log sent successfully
Log sent successfully
Log sent successfully
Monitoring cycle completed - 4/4 events sent successfully
Agent completed successfully
[EXITS AFTER 4 EVENTS]
```

### NEW Behavior (CORRECT):
```
============================================================
Starting Insider Threat Monitoring Agent (Enhanced)
Real-time log monitoring and analysis for Kali Linux
============================================================

mTLS session configured - Device: kaliVM
Testing connection to https://192.168.1.8/health
Connection test successful - Status: 200

Starting real-time log monitoring...
Starting monitoring thread for auth: /var/log/auth.log
Starting monitoring thread for audit: /var/log/audit/audit.log
Starting monitoring thread for syslog: /var/log/syslog
Starting monitoring thread for bash_history: /home/user/.bash_history
Starting monitoring thread for ufw: /var/log/ufw.log
Started 5 monitoring threads

============================================================
Agent is now monitoring system logs in real-time
Press Ctrl+C to stop
============================================================

[RUNS CONTINUOUSLY, DETECTING NEW LOGS AS THEY ARE CREATED]
Queued high severity auth log: Failed password for invalid user...
Sent 1/1 queued logs
Queued medium severity bash_history log: cat /etc/passwd
Sent 1/1 queued logs
...
[CONTINUES UNTIL YOU PRESS CTRL+C]
```

## Testing Real-Time Monitoring

### Terminal 1 - Run Agent:
```bash
sudo python3 agent.py
```

You should see it start and say "Agent is now monitoring system logs in real-time"

### Terminal 2 - Generate Events:
```bash
# Make script executable
chmod +x generate_test_events.sh

# Run event generator
sudo ./generate_test_events.sh
```

Choose option 1 to generate all events.

### What Should Happen:
1. **Agent Terminal**: Should show "Queued X severity Y log: ..." messages in real-time as events are generated
2. **Agent Terminal**: Should show "Sent X/Y queued logs" every 5 seconds
3. **Web Dashboard** (http://localhost:5173/logs): Should show new logs appearing in real-time
4. **Agent keeps running**: Does NOT exit after 4 events - runs until you press Ctrl+C

## Quick Test Sequence

```bash
# 1. Stop old agent
sudo pkill -f agent.py

# 2. Start new agent in background
sudo nohup python3 agent.py > agent_output.log 2>&1 &

# 3. Wait a moment for startup
sleep 3

# 4. Verify it's running continuously
./verify_agent.sh

# 5. Generate a test event
logger -t test "Real-time monitoring test"
echo "cat /etc/passwd" >> ~/.bash_history

# 6. Check if agent detected it (wait 2 seconds)
sleep 2
tail -5 agent.log | grep -i "queued"

# 7. Generate lots of events
sudo ./generate_test_events.sh

# 8. Watch real-time monitoring
tail -f agent.log
```

## Key Differences

| Feature | Old Behavior | New Behavior |
|---------|-------------|--------------|
| **Execution Mode** | Runs once, sends 4 test events, exits | Runs continuously until stopped |
| **Log Monitoring** | None | Monitors 5 log files in real-time |
| **Threads** | 1 (main only) | 6 (1 main + 5 monitoring) |
| **Event Detection** | Generates fake events | Detects actual system events |
| **Severity Classification** | Mock data | Real classification (High/Medium/Low) |
| **Stop Method** | Exits automatically | Must press Ctrl+C or kill |
| **Use Case** | One-time test | Production monitoring |

## Troubleshooting

### Agent Still Exits After 4 Events

**Check if you have the updated code:**
```bash
grep "start_log_monitoring" agent.py
```

Should return a match. If not, the file wasn't updated.

**Check the main() function:**
```bash
grep -A 5 "def main():" agent.py | grep "Real-time"
```

Should show "Real-time log monitoring and analysis for Kali Linux"

### Agent Not Detecting Events

**Check if monitoring threads started:**
```bash
tail -20 agent.log | grep "Started.*monitoring threads"
```

Should show "Started 5 monitoring threads"

**Check if threads are running:**
```bash
ps -Lp $(pgrep -f agent.py) | wc -l
```

Should show 7 (6 threads + header line)

### No Logs Being Sent

**Check queue status in agent.log:**
```bash
tail -50 agent.log | grep -i "queued\|sent"
```

Should show "Queued X severity..." and "Sent X/Y queued logs"

**Generate a test event:**
```bash
logger -t test-manual "Manual test event $(date)"
sleep 3
tail -10 agent.log
```

## Files Updated

- `agent.py` - Main agent with real-time monitoring
- `verify_agent.sh` - Script to verify agent is configured correctly
- `restart_agent.sh` - Script to properly restart agent
- `generate_test_events.sh` - Generate test security events
- `REAL_TIME_FIX.md` - This file

## Scripts Available

```bash
# Make all scripts executable
chmod +x *.sh

# Restart agent
./restart_agent.sh

# Verify agent is running correctly
./verify_agent.sh

# Generate test events
./generate_test_events.sh

# Quick test
./quick_test.sh

# Full setup and test
./setup_and_test_agent.sh
```

## Expected Workflow

```
1. Start Agent (Terminal 1)
   └─> sudo python3 agent.py
       └─> Starts 5 monitoring threads
       └─> Enters infinite loop
       └─> Waits for log events

2. Generate Events (Terminal 2)
   └─> ./generate_test_events.sh
       └─> Creates system events
       └─> Events written to log files

3. Agent Detects Events
   └─> tail -F sees new lines
   └─> Parses log entries
   └─> Classifies severity
   └─> Queues for sending

4. Agent Sends Events (Every 5s)
   └─> Checks queue
   └─> Sends via mTLS
   └─> Server receives
   └─> Appears in dashboard

5. Continuous Loop
   └─> Steps 2-4 repeat forever
   └─> Until Ctrl+C
```

## Success Indicators

✅ Agent shows "Agent is now monitoring system logs in real-time"
✅ Agent log shows "Started 5 monitoring threads"
✅ `ps aux | grep agent.py` shows process running
✅ `ps -Lp $(pgrep -f agent.py)` shows 6+ threads
✅ Agent doesn't exit after 4 events
✅ When you generate events, agent shows "Queued X severity..."
✅ Every 5 seconds, agent shows "Sent X/Y queued logs"
✅ Dashboard shows new events in real-time
✅ Agent only stops when you press Ctrl+C

## Contact

If agent still exits after 4 events:
1. Run `./verify_agent.sh` and share output
2. Check `agent.log` for the startup message
3. Ensure you're running the updated `agent.py` file
4. Try `./restart_agent.sh` to restart with correct code
