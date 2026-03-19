#!/bin/bash

# Script to reset PostgreSQL password in Docker container
# This fixes authentication issues when the password doesn't match

set -e

# Load environment variables from .env file if it exists
if [ -f .env ]; then
    echo "📄 Loading environment variables from .env file..."
    export $(grep -v '^#' .env | xargs)
fi

echo "🔧 Resetting PostgreSQL password..."

# Get the container name
CONTAINER_NAME=$(docker-compose -f docker-compose.local-db.yml ps -q postgres)

if [ -z "$CONTAINER_NAME" ]; then
    echo "❌ PostgreSQL container is not running. Please start it first:"
    echo "   npm run local:db"
    exit 1
fi

# Get password from environment or use default
POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-postgres}
POSTGRES_USER=${POSTGRES_USER:-postgres}

echo "📝 Attempting to reset password for user '$POSTGRES_USER'..."
echo "   Target password: $POSTGRES_PASSWORD"
echo ""

# Try to connect without password first (using trust authentication from inside container)
# Inside the container, we can connect as the postgres user without password
echo "Attempting to connect to PostgreSQL container..."

# Use docker exec to run psql inside the container
# Inside the container, local connections might use trust authentication
if docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -d postgres -c "ALTER USER $POSTGRES_USER WITH PASSWORD '$POSTGRES_PASSWORD';" 2>/dev/null; then
    echo "✅ Password reset successfully!"
    echo ""
    echo "Connection string: postgresql://$POSTGRES_USER:$POSTGRES_PASSWORD@localhost:5432/postgres"
    echo ""
    echo "You can now restart your backend service."
    exit 0
fi

# If that didn't work, try using the postgres superuser (might work with trust auth)
echo "Trying alternative method..."
if docker exec "$CONTAINER_NAME" psql -U postgres -d postgres -c "ALTER USER $POSTGRES_USER WITH PASSWORD '$POSTGRES_PASSWORD';" 2>/dev/null; then
    echo "✅ Password reset successfully!"
    echo ""
    echo "Connection string: postgresql://$POSTGRES_USER:$POSTGRES_PASSWORD@localhost:5432/postgres"
    echo ""
    echo "You can now restart your backend service."
    exit 0
fi

# If both methods failed, the container likely needs to be recreated
echo "❌ Failed to reset password. The container was likely initialized with different credentials."
echo ""
echo "The PostgreSQL volume needs to be recreated. This will delete all existing data."
echo ""
read -p "Do you want to recreate the database? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo ""
    echo "🛑 Stopping PostgreSQL container..."
    docker-compose -f docker-compose.local-db.yml stop postgres
    
    echo "🗑️  Removing PostgreSQL volume..."
    docker volume rm boost-socratic-infra_postgres_local_data 2>/dev/null || echo "Volume already removed or doesn't exist"
    
    echo "🚀 Starting PostgreSQL with fresh data..."
    docker-compose -f docker-compose.local-db.yml up -d postgres
    
    echo "⏳ Waiting for PostgreSQL to be ready..."
    sleep 5
    
    # Wait for PostgreSQL to be ready
    for i in {1..30}; do
        if docker-compose -f docker-compose.local-db.yml exec -T postgres pg_isready -U postgres > /dev/null 2>&1; then
            echo "✅ PostgreSQL is ready with password: $POSTGRES_PASSWORD"
            break
        fi
        echo "   Waiting... ($i/30)"
        sleep 1
    done
    
    echo ""
    echo "✅ Database recreated successfully!"
    echo ""
    echo "Connection string: postgresql://$POSTGRES_USER:$POSTGRES_PASSWORD@localhost:5432/postgres"
    echo ""
    echo "Next steps:"
    echo "1. Run Prisma migrations: cd ../BOOST-Socratic-Backend && npx prisma migrate dev"
    echo "2. Start your backend service"
else
    echo ""
    echo "Cancelled. To manually recreate the database later, run:"
    echo "   npm run local:db:reset"
    exit 1
fi
