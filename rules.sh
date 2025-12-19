#!/bin/bash
#
# Network rules for cache-layer-app
# 
# Architecture (2 VMs):
#   VM1 (Ubuntu 192.168.56.102): Backend API + PostgreSQL
#   VM2 (CentOS 192.168.56.101): Proxy API + Redis
#
# Run on each VM with appropriate argument:
#   ./rules.sh vm1   # On Ubuntu (Backend + PostgreSQL)
#   ./rules.sh vm2   # On CentOS (Proxy + Redis)

set -e

# Configuration
VM1_IP="192.168.56.102"  # Ubuntu: Backend + PostgreSQL
VM2_IP="192.168.56.101"  # CentOS: Proxy + Redis

BACKEND_PORT="8080"
POSTGRES_PORT="5432"
PROXY_PORT="5000"
REDIS_PORT="6379"
SSH_PORT="22"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root"
   exit 1
fi

# Function to configure VM1 (Ubuntu - Backend + PostgreSQL)
configure_vm1() {
    log_info "Configuring firewall for VM1 (Ubuntu - Backend + PostgreSQL)"
    
    # Flush existing rules
    iptables -F
    iptables -X
    
    # Default policies
    iptables -P INPUT DROP
    iptables -P FORWARD DROP
    iptables -P OUTPUT ACCEPT
    
    # Allow loopback
    iptables -A INPUT -i lo -j ACCEPT
    iptables -A OUTPUT -o lo -j ACCEPT
    
    # Allow established connections
    iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
    
    # Allow SSH from anywhere (for management)
    iptables -A INPUT -p tcp --dport $SSH_PORT -m state --state NEW -j ACCEPT
    log_info "SSH: allowed from anywhere"
    
    # Backend API (8080): ONLY from Proxy VM (VM2) - NEW connections only
    iptables -A INPUT -p tcp --dport $BACKEND_PORT -s $VM2_IP -m state --state NEW -j ACCEPT
    iptables -A INPUT -p tcp --dport $BACKEND_PORT -j DROP
    log_info "Backend API ($BACKEND_PORT): allowed ONLY from $VM2_IP (Proxy)"
    
    # PostgreSQL (5432): ONLY from localhost
    iptables -A INPUT -p tcp --dport $POSTGRES_PORT ! -s 127.0.0.1 -j DROP
    iptables -A INPUT -p tcp --dport $POSTGRES_PORT -j ACCEPT
    log_info "PostgreSQL ($POSTGRES_PORT): allowed ONLY from localhost"
    
    # Allow ICMP (ping) for debugging
    iptables -A INPUT -p icmp --icmp-type echo-request -j ACCEPT
    
    # Log dropped packets (optional, for debugging)
    # iptables -A INPUT -j LOG --log-prefix "IPTables-Dropped: "
    
    log_info "VM1 firewall configured successfully"
}

# Function to configure VM2 (CentOS - Proxy + Redis)
configure_vm2() {
    log_info "Configuring firewall for VM2 (CentOS - Proxy + Redis)"
    
    # Flush existing rules
    iptables -F
    iptables -X
    
    # Default policies
    iptables -P INPUT DROP
    iptables -P FORWARD DROP
    iptables -P OUTPUT ACCEPT
    
    # Allow loopback
    iptables -A INPUT -i lo -j ACCEPT
    iptables -A OUTPUT -o lo -j ACCEPT
    
    # Allow established connections
    iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
    
    # Allow SSH from anywhere (for management)
    iptables -A INPUT -p tcp --dport $SSH_PORT -m state --state NEW -j ACCEPT
    log_info "SSH: allowed from anywhere"
    
    # Proxy API (5000): from ANYWHERE (external users)
    iptables -A INPUT -p tcp --dport $PROXY_PORT -m state --state NEW -j ACCEPT
    log_info "Proxy API ($PROXY_PORT): allowed from anywhere"
    
    # Redis (6379): ONLY from localhost (Proxy uses it locally)
    iptables -A INPUT -p tcp --dport $REDIS_PORT ! -s 127.0.0.1 -j DROP
    iptables -A INPUT -p tcp --dport $REDIS_PORT -j ACCEPT
    log_info "Redis ($REDIS_PORT): allowed ONLY from localhost"
    
    # Allow ICMP (ping) for debugging
    iptables -A INPUT -p icmp --icmp-type echo-request -j ACCEPT
    
    # Log dropped packets (optional, for debugging)
    # iptables -A INPUT -j LOG --log-prefix "IPTables-Dropped: "
    
    log_info "VM2 firewall configured successfully"
}

# Function to save rules (persistent across reboots)
save_rules() {
    log_info "Saving iptables rules..."
    
    if command -v netfilter-persistent &> /dev/null; then
        # Ubuntu/Debian
        netfilter-persistent save
    elif command -v iptables-save &> /dev/null; then
        # CentOS/RHEL
        if [ -d /etc/sysconfig ]; then
            iptables-save > /etc/sysconfig/iptables
        else
            iptables-save > /etc/iptables.rules
        fi
    fi
    
    log_info "Rules saved"
}

# Function to show current rules
show_rules() {
    log_info "Current iptables rules:"
    iptables -L -n -v --line-numbers
}

# Function to reset rules (allow all)
reset_rules() {
    log_warn "Resetting firewall rules to ACCEPT all..."
    iptables -F
    iptables -X
    iptables -P INPUT ACCEPT
    iptables -P FORWARD ACCEPT
    iptables -P OUTPUT ACCEPT
    log_info "Firewall reset complete"
}

# Main
case "${1:-}" in
    vm1)
        configure_vm1
        save_rules
        show_rules
        ;;
    vm2)
        configure_vm2
        save_rules
        show_rules
        ;;
    show)
        show_rules
        ;;
    reset)
        reset_rules
        ;;
    *)
        echo "Usage: $0 {vm1|vm2|show|reset}"
        echo ""
        echo "  vm1   - Configure firewall for Ubuntu VM (Backend + PostgreSQL)"
        echo "  vm2   - Configure firewall for CentOS VM (Proxy + Redis)"
        echo "  show  - Show current iptables rules"
        echo "  reset - Reset firewall to allow all traffic"
        exit 1
        ;;
esac


