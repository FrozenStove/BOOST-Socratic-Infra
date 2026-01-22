#!/bin/bash

# Script to start local development environment
# Databases run in Docker, backend and frontend run locally

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "🚀 Starting local development environment..."
echo ""

# Start databases in Docker
echo "📦 Starting databases (PostgreSQL & ChromaDB)..."
docker-compose -f docker-compose.local-db.yml up -d

# Wait for databases to be ready
echo "⏳ Waiting for databases to be ready..."
sleep 5

# Check if databases are healthy
if ! docker-compose -f docker-compose.local-db.yml ps | grep -q "healthy"; then
  echo "⚠️  Databases may not be ready yet. Continuing anyway..."
fi

echo ""
echo "✅ Databases are running!"
echo ""
echo "📝 Next steps:"
echo "   1. Open a new terminal and run: cd BOOST-Socratic-Backend && npm run dev"
echo "   2. Open another terminal and run: cd BOOST-Socratic-Frontend && npm start"
echo ""
echo "   Or use: npm run local:backend (in one terminal)"
echo "   And: npm run local:frontend (in another terminal)"
echo ""
echo "🛑 To stop databases: npm run local:db:down"
echo ""

