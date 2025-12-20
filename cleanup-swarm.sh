#!/bin/bash

# Cleanup script for Docker Swarm stack
# This removes the entire stack and all associated services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if stack exists
if ! docker stack ls | grep -q "boost-socratic"; then
    print_warn "Stack 'boost-socratic' does not exist."
    exit 0
fi

print_info "Removing stack 'boost-socratic'..."
docker stack rm boost-socratic

print_info "Waiting for services to be removed..."
sleep 5

# Wait for all services to be removed
while docker service ls 2>/dev/null | grep -q "boost-socratic"; do
    remaining=$(docker service ls 2>/dev/null | grep "boost-socratic" | wc -l | tr -d ' ')
    print_info "Waiting for $remaining service(s) to be removed..."
    sleep 2
done

print_info "Stack removed successfully!"

# Optional: Remove volumes (uncomment if you want to delete data)
# read -p "Do you want to remove volumes (this will delete all data)? [y/N] " -n 1 -r
# echo
# if [[ $REPLY =~ ^[Yy]$ ]]; then
#     print_warn "Removing volumes..."
#     docker volume rm boost-socratic_postgres_data boost-socratic_chromadb_data 2>/dev/null || true
#     print_info "Volumes removed."
# fi

