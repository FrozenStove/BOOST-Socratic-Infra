#!/bin/bash

# Docker Swarm Deployment Script for BOOST Socratic Application
# This script initializes a Docker Swarm and deploys all services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Get the directory where the script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if .env file exists
if [ ! -f .env ]; then
    print_error ".env file not found in: $SCRIPT_DIR"
    print_info "Please copy env.example to .env and configure it:"
    echo "  cd $SCRIPT_DIR"
    echo "  cp env.example .env"
    echo "  # Edit .env with your configuration"
    exit 1
fi

print_info "Using .env file from: $SCRIPT_DIR"

# Check if service directories exist
if [ ! -d "../BOOST-Socratic-Backend" ]; then
    print_error "BOOST-Socratic-Backend directory not found!"
    print_info "Expected location: ../BOOST-Socratic-Backend"
    print_info "Please ensure the backend repository is cloned at the same level as this infrastructure repository"
    exit 1
fi

if [ ! -d "../BOOST-Socratic-Frontend" ]; then
    print_error "BOOST-Socratic-Frontend directory not found!"
    print_info "Expected location: ../BOOST-Socratic-Frontend"
    print_info "Please ensure the frontend repository is cloned at the same level as this infrastructure repository"
    exit 1
fi

# Load environment variables (handle values with spaces and empty lines)
# This method is more robust than export $(cat .env | xargs)
while IFS= read -r line || [ -n "$line" ]; do
    # Skip empty lines and comments
    if [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]]; then
        continue
    fi
    # Export the variable
    export "$line"
done < .env

# Check required environment variables
if [ -z "$OPENAI_API_KEY" ]; then
    print_error "OPENAI_API_KEY is not set in .env file"
    exit 1
fi

if [ -z "$POSTGRES_PASSWORD" ]; then
    print_warn "POSTGRES_PASSWORD is not set, using default 'postgres'"
    export POSTGRES_PASSWORD=postgres
fi

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Swarm is initialized
if ! docker info | grep -q "Swarm: active"; then
    print_info "Initializing Docker Swarm..."
    docker swarm init
else
    print_info "Docker Swarm is already initialized"
fi

# Build images
print_info "Building Docker images..."
docker-compose build

# Deploy stack
print_info "Deploying stack to Docker Swarm..."
docker stack deploy -c docker-compose.yml boost-socratic

# Wait for services to be ready
print_info "Waiting for services to start..."
sleep 10

# Check service status
print_info "Checking service status..."
docker stack services boost-socratic

print_info ""
print_info "Deployment complete!"
print_info ""
print_info "Useful commands:"
echo "  # View service logs:"
echo "    docker service logs boost-socratic_backend -f"
echo "    docker service logs boost-socratic_frontend -f"
echo ""
echo "  # Scale services:"
echo "    docker service scale boost-socratic_backend=3"
echo "    docker service scale boost-socratic_frontend=3"
echo ""
echo "  # View service status:"
echo "    docker stack services boost-socratic"
echo ""
echo "  # Remove stack:"
echo "    docker stack rm boost-socratic"
echo ""
echo "  # Update stack:"
echo "    docker stack deploy -c docker-compose.yml boost-socratic"

