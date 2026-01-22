# Environment Configuration Guide

This project supports local development and Google Cloud Run deployment.

## Local Development 🔧

**Best for:** Debugging with breakpoints, IDE integration, faster iteration

**What runs where:**
- ✅ Backend: Runs locally on your machine
- ✅ Frontend: Runs locally on your machine  
- 🐳 Databases: PostgreSQL & ChromaDB in Docker

**Setup:**

```bash
# 1. Start databases only
cd BOOST-Socratic-Infra
npm run local:db

# 2. In Terminal 1 - Start backend
npm run local:backend

# 3. In Terminal 2 - Start frontend
npm run local:frontend
```

**Configuration:**
- Backend uses: `config/local.yml` (set `NODE_CONFIG_ENV=local`)
- Frontend proxy: `http://localhost:3010` (via setupProxy.js)
- Database URLs: `localhost:5432` and `http://localhost:8000`

**Access:**
- Frontend: http://localhost:3000
- Backend: http://localhost:3010
- PostgreSQL: localhost:5432
- ChromaDB: http://localhost:8000

**Stop:**
```bash
npm run local:db:down
# Then Ctrl+C in backend and frontend terminals
```

---

## Google Cloud Run Deployment 🚀

**Best for:** Production deployment

**What runs where:**
- ☁️ Backend: Deployed to Google Cloud Run
- ☁️ Frontend: Deployed to Google Cloud Run
- ☁️ Databases: Managed services (Cloud SQL for PostgreSQL, ChromaDB on Cloud Run or managed service)

**Deployment:**

The project uses Google Cloud Build to automatically build and deploy to Cloud Run:

1. **Backend Deployment:**
   - Cloud Build config: `BOOST-Socratic-Backend/deploy/cloudbuild.yml`
   - Builds Docker image and deploys to Cloud Run service `boost-socratic-backend`
   - Port: 3010
   - Region: us-central1

2. **Frontend Deployment:**
   - Cloud Build config: `BOOST-Socratic-Frontend/deploy/cloudbuild.yml`
   - Builds Docker image and deploys to Cloud Run service `boost-socratic-frontend`
   - Port: 80
   - Region: us-central1

**Triggering Deployment:**

Deployments are triggered via Google Cloud Build. You can trigger manually:

```bash
# Deploy backend
gcloud builds submit --config=BOOST-Socratic-Backend/deploy/cloudbuild.yml BOOST-Socratic-Backend/

# Deploy frontend
gcloud builds submit --config=BOOST-Socratic-Frontend/deploy/cloudbuild.yml BOOST-Socratic-Frontend/
```

Or set up automatic deployments via Cloud Build triggers connected to your Git repository.

**Configuration:**
- Backend uses: `config/production.yml` (set `NODE_CONFIG_ENV=production`)
- Environment variables are set via Cloud Run service configuration
- Database URLs: Configured via Cloud Run environment variables or Secret Manager

**Environment Variables:**

Set these in Cloud Run service configuration:
- `NODE_ENV=production`
- `DATABASE_URL` - PostgreSQL connection string
- `CHROMA_DB_URL` - ChromaDB connection URL
- `OPENAI_API_KEY` - OpenAI API key (store in Secret Manager for security)

---

## Configuration Files Summary

| Environment | Config File | NODE_CONFIG_ENV | Database Host | ChromaDB Host | Build Type |
|------------|-------------|-----------------|---------------|---------------|------------|
| Local Dev | `config/local.yml` | `local` | `localhost` | `localhost` | N/A (runs locally) |
| Cloud Run | `config/production.yml` | `production` | Cloud SQL or managed service | Cloud Run or managed service | Production |

## Environment Variables

For local development, use a `.env` file in `BOOST-Socratic-Infra/`:

```bash
# Copy the example
cp env.example .env

# Edit with your values
POSTGRES_USER=postgres
POSTGRES_PASSWORD=your_password
POSTGRES_DB=postgres
OPENAI_API_KEY=your_key
```

For Cloud Run, configure environment variables via:
- Cloud Console UI
- `gcloud run services update` command
- Secret Manager (for sensitive values like API keys)

## Quick Reference

### Local Development
```bash
npm run local:db          # Start databases
npm run local:backend     # Start backend locally
npm run local:frontend    # Start frontend locally
npm run local:db:down     # Stop databases
npm run local:db:logs     # View database logs
```

### Cloud Run Deployment
```bash
# Deploy backend
gcloud builds submit --config=BOOST-Socratic-Backend/deploy/cloudbuild.yml BOOST-Socratic-Backend/

# Deploy frontend
gcloud builds submit --config=BOOST-Socratic-Frontend/deploy/cloudbuild.yml BOOST-Socratic-Frontend/

# View Cloud Run services
gcloud run services list

# View logs
gcloud run services logs read boost-socratic-backend
gcloud run services logs read boost-socratic-frontend
```

## Troubleshooting

### Wrong Database Connection

If you see connection errors, check:
1. Which environment you're running (`NODE_CONFIG_ENV`)
2. The config file matches the environment
3. Database URLs match (localhost vs Cloud SQL/managed service)

### Frontend Can't Reach Backend

- **Local Dev**: Check proxy in `setupProxy.js` uses `http://localhost:3010`
- **Cloud Run**: Configure frontend to use backend Cloud Run service URL

### Port Conflicts

If ports are in use:
- Change ports in docker-compose files for local development
- Or stop conflicting services
- Cloud Run automatically handles port configuration
