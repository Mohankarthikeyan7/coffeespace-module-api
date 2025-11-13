#!/bin/bash

# simple-start-all-docker.sh - Simplified version
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1"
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

# Clean up any existing containers
log "Stopping any existing containers..."
cd /home/ubuntu/monitoring && docker-compose down --remove-orphans 2>/dev/null || true
cd /home/ubuntu/app && docker-compose down --remove-orphans 2>/dev/null || true

# Start application stack
log "Starting application stack..."
cd /home/ubuntu/app
AWS_ACCOUNT_ID=${AWS_ACCOUNT_ID} AWS_REGION=${AWS_REGION} docker-compose up -d

# Wait for containers to start (30 seconds should be enough)
log "Waiting for application containers to start..."
sleep 30

# Check if main services are running
log "Checking application services..."
if docker ps | grep -q "coffeespace-nginx.*Up" && docker ps | grep -q "mysql.*Up"; then
    log "Core application services are running"
else
    error "Some core services may not be running properly"
    docker ps | grep -E "(mysql|nginx|backend|frontend)"
fi

# Start monitoring stack
log "Starting monitoring stack..."
cd /home/ubuntu/monitoring
docker-compose up -d

# Wait for monitoring to start
log "Waiting for monitoring services to start..."
sleep 15

log "Startup complete! Checking final status..."
echo ""
echo "=== Application Services ==="
cd /home/ubuntu/app && docker-compose ps

echo ""
echo "=== Monitoring Services ==="
cd /home/ubuntu/monitoring && docker-compose ps

echo ""
echo "=== All Running Containers ==="
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

log "All services started successfully!"
