#!/bin/bash

# Script to check PostgreSQL connection and configuration

echo "🔍 Checking PostgreSQL configuration..."

# Get the container name
CONTAINER_NAME=$(docker-compose -f docker-compose.local-db.yml ps -q postgres)

if [ -z "$CONTAINER_NAME" ]; then
    echo "❌ PostgreSQL container is not running."
    echo "   Start it with: npm run local:db"
    exit 1
fi

echo "✅ PostgreSQL container is running: $CONTAINER_NAME"
echo ""

# Check environment variables in container
echo "📋 Container environment variables:"
docker exec "$CONTAINER_NAME" env | grep POSTGRES || echo "   No POSTGRES_* variables found"
echo ""

# Check if we can connect from inside the container (trust auth)
echo "🔌 Testing connection from inside container..."
if docker exec "$CONTAINER_NAME" psql -U postgres -d postgres -c "SELECT version();" > /dev/null 2>&1; then
    echo "✅ Can connect from inside container"
    
    # Try to get current user info
    echo ""
    echo "📊 Current PostgreSQL users:"
    docker exec "$CONTAINER_NAME" psql -U postgres -d postgres -c "\du" 2>/dev/null || echo "   Could not list users"
else
    echo "❌ Cannot connect from inside container"
fi

echo ""
echo "🔗 Testing external connection (what your app uses)..."
echo "   Connection string: postgresql://postgres:postgres@localhost:5432/postgres"

# Try to connect from outside (this is what your app does)
if command -v psql > /dev/null 2>&1; then
    if PGPASSWORD=postgres psql -h localhost -U postgres -d postgres -c "SELECT 1;" > /dev/null 2>&1; then
        echo "✅ External connection works!"
    else
        echo "❌ External connection failed - password mismatch"
        echo ""
        echo "💡 Solution: Run 'npm run local:db:reset-password' to fix the password"
    fi
else
    echo "   (psql not installed, skipping external test)"
fi

echo ""
echo "💡 If connection fails, try:"
echo "   1. npm run local:db:reset-password  (to reset password)"
echo "   2. npm run local:db:reset            (to recreate database)"
