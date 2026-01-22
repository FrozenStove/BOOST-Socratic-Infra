# BOOST Socratic Deployment Guide

This directory contains infrastructure configurations for the BOOST Socratic application.

## 🎯 Development and Deployment Modes

This project supports:

1. **Local Development** - Backend/Frontend run locally, databases in Docker
   - Best for: Debugging with breakpoints, IDE integration
   - Uses `docker-compose.local-db.yml` for databases only
   
2. **Google Cloud Run Deployment** - Production deployment on Google Cloud
   - Best for: Production deployment
   - Uses Cloud Build to build and deploy Docker images to Cloud Run

📖 **See [ENVIRONMENTS.md](./ENVIRONMENTS.md) for detailed guide.**

## Quick Start

### Prerequisites

- Docker and Docker Compose installed (for local development)
- Node.js and npm installed (for local development)
- Google Cloud SDK installed (for Cloud Run deployment)
- OpenAI API key

### Local Development Setup

1. **Copy the environment file:**
   ```bash
   cp env.example .env
   ```

2. **Edit `.env` and set your values:**
   - `OPENAI_API_KEY` - Your OpenAI API key (required)
   - `POSTGRES_PASSWORD` - Database password (change from default)
   - `POSTGRES_USER` - Database user (default: postgres)
   - `POSTGRES_DB` - Database name (default: postgres)

3. **Start databases:**
   ```bash
   npm run local:db
   ```

4. **Start backend (in separate terminal):**
   ```bash
   npm run local:backend
   ```

5. **Start frontend (in another terminal):**
   ```bash
   npm run local:frontend
   ```

This will start:
- **Frontend** on `http://localhost:3000`
- **Backend** on `http://localhost:3010`
- **PostgreSQL** on `localhost:5432`
- **ChromaDB** on `http://localhost:8000`

### First Time Setup

On first run, you may need to run database migrations:

```bash
# From BOOST-Socratic-Backend directory
cd ../BOOST-Socratic-Backend
NODE_CONFIG_ENV=local npm run db:push
```

### Available Local Development Scripts

- `npm run local:db` - Start databases in Docker
- `npm run local:db:stop` - Stop databases (keeps containers)
- `npm run local:db:down` - Stop and remove database containers
- `npm run local:db:logs` - View database logs
- `npm run local:backend` - Start backend locally
- `npm run local:frontend` - Start frontend locally

## Google Cloud Run Deployment

The project is configured to deploy to Google Cloud Run using Cloud Build.

### Deployment Configuration

- **Backend**: `BOOST-Socratic-Backend/deploy/cloudbuild.yml`
  - Service name: `boost-socratic-backend`
  - Port: 3010
  - Region: us-central1

- **Frontend**: `BOOST-Socratic-Frontend/deploy/cloudbuild.yml`
  - Service name: `boost-socratic-frontend`
  - Port: 80
  - Region: us-central1

### Manual Deployment

```bash
# Deploy backend
gcloud builds submit --config=BOOST-Socratic-Backend/deploy/cloudbuild.yml BOOST-Socratic-Backend/

# Deploy frontend
gcloud builds submit --config=BOOST-Socratic-Frontend/deploy/cloudbuild.yml BOOST-Socratic-Frontend/
```

### Automatic Deployment

Set up Cloud Build triggers in Google Cloud Console to automatically deploy on:
- Push to main branch
- Pull request merge
- Manual trigger

### Environment Variables for Cloud Run

Configure these in Cloud Run service settings:

**Backend:**
- `NODE_ENV=production`
- `DATABASE_URL` - PostgreSQL connection string (use Secret Manager for sensitive values)
- `CHROMA_DB_URL` - ChromaDB connection URL
- `OPENAI_API_KEY` - Store in Secret Manager and reference via environment variable

**Frontend:**
- `NODE_ENV=production`
- `REACT_APP_SERVER_URL` - Backend Cloud Run service URL

### Viewing Cloud Run Services

```bash
# List services
gcloud run services list

# View service details
gcloud run services describe boost-socratic-backend --region=us-central1
gcloud run services describe boost-socratic-frontend --region=us-central1

# View logs
gcloud run services logs read boost-socratic-backend --region=us-central1
gcloud run services logs read boost-socratic-frontend --region=us-central1
```

## Stopping Local Services

```bash
# Stop databases
npm run local:db:down
```

To also remove volumes (⚠️ this deletes all data):

```bash
docker-compose -f docker-compose.local-db.yml down -v
```

## Architecture

- **Frontend**: React app (runs locally in dev, served by Nginx in Cloud Run)
- **Backend**: Node.js/Express server handling API requests
- **PostgreSQL**: SQL database for Prisma (user data, articles, chats)
- **ChromaDB**: Vector database for document embeddings

## Troubleshooting

### Port Already in Use

If port 3000, 3010, 5432, or 8000 are already in use:
1. Stop the conflicting service
2. Change the port in docker-compose files or config files

### Database Connection Issues

Ensure PostgreSQL is healthy before the backend starts:
```bash
docker-compose -f docker-compose.local-db.yml ps
```

### View Logs

```bash
# Database logs
npm run local:db:logs

# Cloud Run logs
gcloud run services logs read boost-socratic-backend --region=us-central1
gcloud run services logs read boost-socratic-frontend --region=us-central1
```
