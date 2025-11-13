#!/bin/bash

# robust-start-all-docker.sh
set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1"
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING:${NC} $1"
}

# Wait for Docker
log "Waiting for Docker to be ready..."
while ! docker info >/dev/null 2>&1; do
    sleep 2
done
log "Docker is ready"

# Set environment variables
export AWS_ACCOUNT_ID=${AWS_ACCOUNT_ID:-312471576153}
export AWS_REGION=${AWS_REGION:-ap-south-1}
log "Using AWS_ACCOUNT_ID: ${AWS_ACCOUNT_ID}"
log "Using AWS_REGION: ${AWS_REGION}"

# Clean up existing containers
log "Stopping any existing containers..."
cd /home/ubuntu/monitoring && docker-compose down --remove-orphans 2>/dev/null || warn "No monitoring containers to stop"
cd /home/ubuntu/app && docker-compose down --remove-orphans 2>/dev/null || warn "No app containers to stop"

# Start application stack
log "Starting application stack..."
cd /home/ubuntu/app
AWS_ACCOUNT_ID=${AWS_ACCOUNT_ID} AWS_REGION=${AWS_REGION} docker-compose up -d

# Wait and check application services
log "Waiting 45 seconds for application services to stabilize..."
sleep 45

log "Checking application services status..."
if docker ps | grep -q "mysql.*Up.*healthy" && docker ps | grep -q "coffeespace-backend.*Up" && docker ps | grep -q "coffeespace-frontend.*Up"; then
    log "✓ Core application services are running"
    
    # Test if nginx can access backend (but don't fail if it can't yet)
    if docker exec coffeespace-nginx nc -z coffeespace-backend 8080 2>/dev/null; then
        log "✓ Nginx can reach backend"
    else
        warn "Nginx cannot reach backend yet, but continuing..."
    fi
    
    if docker exec coffeespace-nginx nc -z coffeespace-frontend 80 2>/dev/null; then
        log "✓ Nginx can reach frontend"
    else
        warn "Nginx cannot reach frontend yet, but continuing..."
    fi
else
    error "Some core application services are not running properly"
    log "Current container status:"
    docker ps --format "table {{.Names}}\t{{.Status}}"
    
    # Continue anyway, as monitoring might help debug issues
fi

# Start monitoring stack (but don't fail if it can't connect to app network)
log "Starting monitoring stack..."
cd /home/ubuntu/monitoring
if docker-compose up -d; then
    log "✓ Monitoring stack started"
else
    error "Failed to start monitoring stack - this might be due to network connectivity"
    warn "Application stack should still be accessible"
fi

# Final status check
log "=== FINAL STATUS CHECK ==="
echo ""
echo "Application Services:"
cd /home/ubuntu/app && docker-compose ps

echo ""
echo "Monitoring Services:"
cd /home/ubuntu/monitoring && docker-compose ps 2>/dev/null || echo "Monitoring services not running"

echo ""
echo "All Running Containers:"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "Network Status:"
docker network ls | grep app

# Test connectivity
log "=== CONNECTIVITY TESTS ==="
echo "Testing application access:"

# Test HTTP access
if curl -s -o /dev/null -w "%{http_code}" http://localhost:80 | grep -q "200\|301\|302"; then
    log "✓ HTTP port 80 is responding"
else
    warn "HTTP port 80 is not responding properly"
fi

# Test HTTPS access  
if curl -k -s -o /dev/null -w "%{http_code}" https://localhost:9443 | grep -q "200\|301\|302"; then
    log "✓ HTTPS port 9443 is responding"
else
    warn "HTTPS port 9443 is not responding properly"
fi

log "Startup complete! Check the status above for any issues."
log "You can access the application at:"
log "  - HTTP:  http://$(curl -s ifconfig.me):80"
log "  - HTTPS: https://$(curl -s ifconfig.me):9443"
log "  - Grafana: http://$(curl -s ifconfig.me):3000 (admin/honeymoon)"
