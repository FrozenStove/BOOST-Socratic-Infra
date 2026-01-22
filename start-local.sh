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

# Check if user wants to start backend and frontend too
if [ "$1" = "--all" ] || [ "$1" = "-a" ]; then
  echo "🚀 Starting backend and frontend..."
  echo ""
  
  # Start backend in background
  echo "📡 Starting backend..."
  cd ../BOOST-Socratic-Backend
  NODE_CONFIG_ENV=local npm run dev > /tmp/boost-backend.log 2>&1 &
  BACKEND_PID=$!
  echo "   Backend started (PID: $BACKEND_PID, logs: /tmp/boost-backend.log)"
  
  # Wait a bit for backend to start
  sleep 3
  
  # Start frontend in background
  echo "🎨 Starting frontend..."
  cd ../BOOST-Socratic-Frontend
  npm start > /tmp/boost-frontend.log 2>&1 &
  FRONTEND_PID=$!
  echo "   Frontend started (PID: $FRONTEND_PID, logs: /tmp/boost-frontend.log)"
  
  echo ""
  echo "✅ All services are starting!"
  echo ""
  echo "📝 Services:"
  echo "   - Databases: Running in Docker"
  echo "   - Backend: http://localhost:3010 (PID: $BACKEND_PID)"
  echo "   - Frontend: http://localhost:3000 (PID: $FRONTEND_PID)"
  echo ""
  echo "📋 View logs:"
  echo "   - Backend: tail -f /tmp/boost-backend.log"
  echo "   - Frontend: tail -f /tmp/boost-frontend.log"
  echo "   - Databases: npm run local:db:logs"
  echo ""
  echo "🛑 To stop all services:"
  echo "   kill $BACKEND_PID $FRONTEND_PID && npm run local:db:down"
  echo ""
  echo "💡 Tip: Use 'npm run local:start' for a simpler command"
else
  echo "📝 Next steps:"
  echo "   Option 1 - Start everything at once:"
  echo "     ./start-local.sh --all"
  echo ""
  echo "   Option 2 - Start manually in separate terminals:"
  echo "     Terminal 1: npm run local:backend"
  echo "     Terminal 2: npm run local:frontend"
  echo ""
  echo "🛑 To stop databases: npm run local:db:down"
  echo ""
fi
