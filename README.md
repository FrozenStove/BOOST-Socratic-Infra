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
npm run dev
```

Or run in detached mode (background):
```bash
npm run dev:detached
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

### Available Development Scripts

- `npm run dev` - Start all services in foreground (with logs)
- `npm run dev:detached` - Start all services in background
- `npm run dev:build` - Rebuild and start services
- `npm run dev:stop` - Stop services (keeps containers)
- `npm run dev:down` - Stop and remove containers
- `npm run dev:clean` - Stop, remove containers and volumes (⚠️ deletes data)
- `npm run dev:restart` - Restart all services
- `npm run dev:logs` - View logs from all services
- `npm run logs:backend` - View backend logs only
- `npm run logs:frontend` - View frontend logs only
- `npm run logs:postgres` - View PostgreSQL logs only
- `npm run logs:chromadb` - View ChromaDB logs only
- `npm run ps` - Show status of all containers

## Production Deployment

For production deployment:

```bash
cd BOOST-Socratic-Infra
npm run prod
```

Or rebuild and start:
```bash
npm run prod:build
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

### Available Production Scripts

- `npm run prod` - Start production services
- `npm run prod:build` - Rebuild and start production services
- `npm run prod:stop` - Stop production services
- `npm run prod:down` - Stop and remove production containers
- `npm run prod:clean` - Stop, remove containers and volumes (⚠️ deletes data)
- `npm run prod:restart` - Restart production services
- `npm run prod:logs` - View production logs
- `npm run ps:prod` - Show status of production containers

## Stopping Services

```bash
# Development
npm run dev:down

# Production
npm run prod:down
```

To also remove volumes (⚠️ this deletes all data):

```bash
npm run dev:clean
npm run prod:clean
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
npm run ps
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
npm run dev:logs

# Specific service
npm run logs:backend
npm run logs:frontend
npm run logs:postgres
npm run logs:chromadb
```
