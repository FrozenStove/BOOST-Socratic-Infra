#!/bin/bash

# Script to completely reset PostgreSQL database
# ⚠️  WARNING: This will delete all data in the database!

set -e

# Load environment variables from .env file if it exists
if [ -f .env ]; then
    echo "📄 Loading environment variables from .env file..."
    export $(grep -v '^#' .env | xargs)
fi

# Get password from environment or use default
POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-postgres}
POSTGRES_USER=${POSTGRES_USER:-postgres}
POSTGRES_DB=${POSTGRES_DB:-postgres}

echo "⚠️  WARNING: This will delete all PostgreSQL data!"
echo "   User: $POSTGRES_USER"
echo "   Database: $POSTGRES_DB"
echo "   Password: $POSTGRES_PASSWORD"
echo ""
echo "Press Ctrl+C to cancel, or wait 5 seconds to continue..."
sleep 5

echo "🛑 Stopping PostgreSQL container..."
docker-compose -f docker-compose.local-db.yml down

echo "🗑️  Removing PostgreSQL volume..."
docker volume rm boost-socratic-infra_postgres_local_data 2>/dev/null || echo "Volume already removed or doesn't exist"

echo "🚀 Starting PostgreSQL with fresh data..."
# Export the variables so docker-compose can use them
export POSTGRES_USER
export POSTGRES_PASSWORD
export POSTGRES_DB
docker-compose -f docker-compose.local-db.yml up -d postgres

echo "⏳ Waiting for PostgreSQL to be ready..."
sleep 5

# Wait for PostgreSQL to be ready
for i in {1..30}; do
    if docker-compose -f docker-compose.local-db.yml exec -T postgres pg_isready -U "$POSTGRES_USER" > /dev/null 2>&1; then
        echo "✅ PostgreSQL is ready!"
        break
    fi
    echo "   Waiting... ($i/30)"
    sleep 1
done

echo ""
echo "✅ Database reset complete!"
echo ""
echo "Connection string: postgresql://$POSTGRES_USER:$POSTGRES_PASSWORD@localhost:5432/$POSTGRES_DB"
echo ""
echo "Next steps:"
echo "1. Run Prisma migrations: cd ../BOOST-Socratic-Backend && npx prisma migrate dev"
echo "2. Start your backend service"
