#!/bin/bash
################################################################################
# Quick Test Script - Simplified testing for the agent
################################################################################

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Quick Agent Test${NC}"
echo -e "${BLUE}========================================${NC}\n"

# 1. Check Python
echo -e "${YELLOW}1. Checking Python...${NC}"
if python3 --version; then
    echo -e "${GREEN}✓ Python installed${NC}\n"
else
    echo -e "${RED}✗ Python not found${NC}\n"
    exit 1
fi

# 2. Check certificates
echo -e "${YELLOW}2. Checking certificates...${NC}"
if [ -f "certs/ca.crt" ] && [ -f "certs/clients/KaliVM/client.crt" ]; then
    echo -e "${GREEN}✓ Certificates found${NC}\n"
else
    echo -e "${RED}✗ Certificates missing${NC}\n"
    exit 1
fi

# 3. Test server connection
echo -e "${YELLOW}3. Testing server connection...${NC}"
if curl -k -s --connect-timeout 3 "https://192.168.1.8/health" > /dev/null; then
    echo -e "${GREEN}✓ Server is reachable${NC}\n"
else
    echo -e "${RED}✗ Cannot reach server${NC}"
    echo -e "${YELLOW}Make sure to update SERVER_IP in agent.py${NC}\n"
fi

# 4. Run unit tests
echo -e "${YELLOW}4. Running unit tests...${NC}"
if [ -f "test_agent.py" ]; then
    python3 test_agent.py
else
    echo -e "${YELLOW}⚠ test_agent.py not found, skipping${NC}\n"
fi

# 5. Generate test events
echo -e "${YELLOW}5. Generating test events...${NC}"
logger -t insider-threat-test "Test event generated at $(date)"
echo "cat /etc/passwd" >> ~/.bash_history
echo -e "${GREEN}✓ Test events generated${NC}\n"

# 6. Quick agent run
echo -e "${YELLOW}6. Running agent for 15 seconds...${NC}"
echo -e "${BLUE}Starting agent (use Ctrl+C to stop early)...${NC}\n"
timeout 15s sudo python3 agent.py 2>&1 | head -50

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Quick test complete!${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${BLUE}To run full monitoring:${NC}"
echo -e "  sudo python3 agent.py\n"

echo -e "${BLUE}To check logs on server:${NC}"
echo -e "  Open: http://localhost:5173/logs\n"
