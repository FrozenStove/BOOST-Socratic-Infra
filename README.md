# BOOST Socratic Deployment Guide

This directory contains simplified Docker Compose configurations for deploying the BOOST Socratic application.

## Quick Start

### Prerequisites

- Docker and Docker Compose installed
- OpenAI API key

### Setup

1. **Copy the environment file:**
   ```bash
   cp .env.example .env
   ```

2. **Edit `.env` and set your values:**
   - `OPENAI_API_KEY` - Your OpenAI API key (required)
   - `POSTGRES_PASSWORD` - Database password (change from default)
   - `POSTGRES_USER` - Database user (default: postgres)
   - `POSTGRES_DB` - Database name (default: postgres)
   - `FRONTEND_PORT` - Port for frontend (default: 3000)

## Local Development

For local development with hot module reloading:

```bash
cd BOOST-Socratic-Infra
docker-compose -f docker-compose.dev.yml up
```

This will start:
- **Frontend** on `http://localhost:3000` (React dev server with hot reload)
- **Backend** on `http://localhost:3010` (Node.js with hot reload)
- **PostgreSQL** on `localhost:5432`
- **ChromaDB** on `http://localhost:8000`

The frontend and backend will automatically reload when you make code changes.

**Note**: The frontend React dev server automatically proxies `/api/*` requests to the backend service.

### First Time Setup

On first run, you may need to run database migrations:

```bash
# Run migrations
docker-compose -f docker-compose.dev.yml exec backend npm run db:push
```

## Production Deployment

For production deployment:

```bash
cd BOOST-Socratic-Infra
docker-compose -f docker-compose.prod.yml up -d
```

This will start:
- **Frontend** on `http://localhost:3000` (Nginx serving built React app)
- **Backend** on internal network (accessible via frontend proxy)
- **PostgreSQL** and **ChromaDB** on internal network

The frontend will automatically proxy `/api/*` requests to the backend.

### Production First Time Setup

```bash
# Run migrations
docker-compose -f docker-compose.prod.yml exec backend npm run db:migrate:deploy
```

## Stopping Services

```bash
# Development
docker-compose -f docker-compose.dev.yml down

# Production
docker-compose -f docker-compose.prod.yml down
```

To also remove volumes (⚠️ this deletes all data):

```bash
docker-compose -f docker-compose.dev.yml down -v
docker-compose -f docker-compose.prod.yml down -v
```

## Architecture

- **Frontend**: React app served by Nginx (production) or React dev server (development)
- **Backend**: Node.js/Express server handling API requests
- **PostgreSQL**: SQL database for Prisma (user data, articles, chats)
- **ChromaDB**: Vector database for document embeddings

All services communicate through a Docker bridge network.

## Troubleshooting

### Port Already in Use

If port 3000, 3010, 5432, or 8000 are already in use, either:
1. Stop the conflicting service
2. Change the port in `.env` (for frontend) or docker-compose files

### Database Connection Issues

Ensure PostgreSQL is healthy before the backend starts:
```bash
docker-compose -f docker-compose.dev.yml ps
```

### Hot Reload Not Working

In development, ensure volumes are properly mounted. Check with:
```bash
docker-compose -f docker-compose.dev.yml exec frontend ls -la /usr/src/app/src
docker-compose -f docker-compose.dev.yml exec backend ls -la /app/src
```

### View Logs

```bash
# All services
docker-compose -f docker-compose.dev.yml logs -f

# Specific service
docker-compose -f docker-compose.dev.yml logs -f backend
docker-compose -f docker-compose.dev.yml logs -f frontend
```
