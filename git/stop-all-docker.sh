#!/bin/bash

# stop-all-docker.sh
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR:${NC} $1"
}

# Stop monitoring stack first
stop_monitoring() {
    log "Stopping monitoring stack..."
    cd /home/ubuntu/monitoring
    docker-compose down --remove-orphans 2>/dev/null || error "Failed to stop monitoring stack"
}

# Stop application stack
stop_app() {
    log "Stopping application stack..."
    cd /home/ubuntu/app
    docker-compose down --remove-orphans 2>/dev/null || error "Failed to stop application stack"
}

# Main execution
main() {
    log "Stopping all Docker services..."
    
    # Stop in reverse order (monitoring first, then app)
    stop_monitoring
    sleep 5
    stop_app
    
    log "All services stopped successfully"
}

# Execute main function
main "$@"
