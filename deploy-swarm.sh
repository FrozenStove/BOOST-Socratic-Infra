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

# Build images with tags
print_info "Building Docker images..."
docker-compose build

# Get the actual image names that docker-compose created
print_info "Tagging images for Docker Swarm..."
BACKEND_IMAGE=$(docker-compose images -q backend 2>/dev/null || echo "")
FRONTEND_IMAGE=$(docker-compose images -q frontend 2>/dev/null || echo "")

if [ -z "$BACKEND_IMAGE" ]; then
    # Fallback: try to find by name pattern
    BACKEND_IMAGE=$(docker images --format "{{.ID}}" boost-socratic-infra-backend:latest 2>/dev/null | head -1)
    if [ -z "$BACKEND_IMAGE" ]; then
        print_error "Could not find backend image. Build may have failed."
        exit 1
    fi
fi

if [ -z "$FRONTEND_IMAGE" ]; then
    # Fallback: try to find by name pattern
    FRONTEND_IMAGE=$(docker images --format "{{.ID}}" boost-socratic-infra-frontend:latest 2>/dev/null | head -1)
    if [ -z "$FRONTEND_IMAGE" ]; then
        print_error "Could not find frontend image. Build may have failed."
        exit 1
    fi
fi

# Tag images with simple names for Swarm
docker tag "$BACKEND_IMAGE" boost-socratic-backend:latest
docker tag "$FRONTEND_IMAGE" boost-socratic-frontend:latest
print_info "Tagged backend image: boost-socratic-backend:latest"
print_info "Tagged frontend image: boost-socratic-frontend:latest"

# Set default port if not in .env
if [ -z "$FRONTEND_PORT" ]; then
    FRONTEND_PORT=3000
fi

# Create a temporary compose file with image names instead of build contexts
print_info "Creating Swarm-compatible compose file..."
print_info "Frontend will be accessible on port: $FRONTEND_PORT"
cat > docker-compose.swarm.yml <<EOF
version: '3.8'

services:
  # PostgreSQL Database
  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_USER: \${POSTGRES_USER:-postgres}
      POSTGRES_PASSWORD: \${POSTGRES_PASSWORD:-postgres}
      POSTGRES_DB: \${POSTGRES_DB:-postgres}
      PGDATA: /var/lib/postgresql/data/pgdata
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - boost-network
    deploy:
      replicas: 1
      placement:
        constraints:
          - node.role == manager
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U \${POSTGRES_USER:-postgres}"]
      interval: 10s
      timeout: 5s
      retries: 5

  # ChromaDB Vector Database
  chromadb:
    image: chromadb/chroma:latest
    environment:
      - IS_PERSISTENT=TRUE
      - ANONYMIZED_TELEMETRY=FALSE
      - CHROMA_SERVER_AUTHN_PROVIDER=\${CHROMA_AUTHN_PROVIDER:-chromadb.auth.token_authn.TokenAuthenticationServerProvider}
      - CHROMA_SERVER_AUTHN_CREDENTIALS=\${CHROMA_SERVER_AUTHN_CREDENTIALS:-token}
      - CHROMA_SERVER_AUTHN_TOKEN_TRANSPORT_HEADER=\${CHROMA_SERVER_AUTHN_TOKEN_TRANSPORT_HEADER:-X-Chroma-Token}
    volumes:
      - chromadb_data:/chroma/chroma
    ports:
      - "8000:8000"
    networks:
      - boost-network
    deploy:
      replicas: 1
      placement:
        constraints:
          - node.role == manager
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8000/api/v1/heartbeat"]
      interval: 10s
      timeout: 5s
      retries: 5

  # Backend Service
  backend:
    image: boost-socratic-backend:latest
    environment:
      - NODE_ENV=swarm
      - NODE_CONFIG_ENV=swarm
      - NODE_CONFIG_database__url=postgresql://\${POSTGRES_USER:-postgres}:\${POSTGRES_PASSWORD:-postgres}@postgres:5432/\${POSTGRES_DB:-postgres}
      - NODE_CONFIG_chromaDbUrl=http://chromadb:8000
      - OPENAI_API_KEY=\${OPENAI_API_KEY}
      - POSTGRES_USER=\${POSTGRES_USER:-postgres}
      - POSTGRES_PASSWORD=\${POSTGRES_PASSWORD:-postgres}
      - POSTGRES_DB=\${POSTGRES_DB:-postgres}
    networks:
      - boost-network
    deploy:
      replicas: 1
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
      update_config:
        parallelism: 1
        delay: 10s
        order: start-first
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:3010/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

  # Frontend Service
  frontend:
    image: boost-socratic-frontend:latest
    environment:
      - REACT_APP_SERVER_URL=http://backend:3010
    networks:
      - boost-network
    ports:
      - "$FRONTEND_PORT:80"
    deploy:
      replicas: 1
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
      update_config:
        parallelism: 1
        delay: 10s
        order: start-first
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:80/health"]
      interval: 30s
      timeout: 10s
      retries: 3

volumes:
  postgres_data:
    driver: local
  chromadb_data:
    driver: local

networks:
  boost-network:
    driver: overlay
    attachable: true
EOF

# Check if stack already exists and remove it
if docker stack ls | grep -q "boost-socratic"; then
    print_warn "Stack 'boost-socratic' already exists. Removing it..."
    docker stack rm boost-socratic
    print_info "Waiting for stack removal to complete..."
    sleep 5
    # Wait for services to be fully removed
    while docker service ls 2>/dev/null | grep -q "boost-socratic"; do
        sleep 2
    done
fi

# Deploy stack using the Swarm-compatible compose file
print_info "Deploying stack to Docker Swarm..."
docker stack deploy -c docker-compose.swarm.yml boost-socratic

# Clean up temporary file
rm -f docker-compose.swarm.yml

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
echo "  # View service status:"
echo "    docker stack services boost-socratic"
echo ""
echo "  # Remove stack:"
echo "    docker stack rm boost-socratic"
echo ""
echo "  # Update stack:"
echo "    docker stack deploy -c docker-compose.yml boost-socratic"

