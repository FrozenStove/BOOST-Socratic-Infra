# Docker Swarm Deployment Guide

This guide explains how to deploy the BOOST Socratic application using Docker Swarm, replacing the previous Kubernetes deployment.

## Architecture

The Docker Swarm deployment consists of the following services:

- **PostgreSQL**: Database server for application data
- **ChromaDB**: Vector database for embeddings and semantic search
- **Backend**: Node.js/Express API server
- **Frontend**: React application served via Nginx

## Prerequisites

1. **Docker Engine** (version 20.10 or later)
2. **Docker Compose** (version 1.29 or later)
3. **OpenAI API Key** (required for the application)

## Quick Start

### 1. Configure Environment Variables

Copy the example environment file and configure it:

```bash
cp env.example .env
```

Edit `.env` and set the following required variables:

```bash
# Required
OPENAI_API_KEY=your_openai_api_key_here
POSTGRES_PASSWORD=your_secure_password_here

# Optional (defaults provided)
POSTGRES_USER=postgres
POSTGRES_DB=postgres
BACKEND_REPLICAS=2
FRONTEND_REPLICAS=2
FRONTEND_PORT=80
```

### 2. Initialize Docker Swarm

If Docker Swarm is not already initialized:

```bash
docker swarm init
```

If you have multiple nodes, add them as workers:

```bash
# On worker nodes, run the command provided by 'docker swarm init'
docker swarm join --token <token> <manager-ip>:2377
```

### 3. Deploy the Stack

Use the deployment script:

```bash
chmod +x deploy-swarm.sh
./deploy-swarm.sh
```

Or manually:

```bash
# Build images
docker-compose build

# Deploy stack
docker stack deploy -c docker-compose.yml boost-socratic
```

### 4. Verify Deployment

Check service status:

```bash
docker stack services boost-socratic
```

View logs:

```bash
# Backend logs
docker service logs boost-socratic_backend -f

# Frontend logs
docker service logs boost-socratic_frontend -f

# Database logs
docker service logs boost-socratic_postgres -f
```

## Service Details

### PostgreSQL

- **Image**: `postgres:16-alpine`
- **Port**: Internal only (5432)
- **Volume**: `postgres_data` (persistent storage)
- **Health Check**: Automatic via `pg_isready`

### ChromaDB

- **Image**: `chromadb/chroma:latest`
- **Port**: 8000 (exposed for direct access if needed)
- **Volume**: `chromadb_data` (persistent storage)
- **Health Check**: HTTP heartbeat check

### Backend

- **Port**: 3010 (internal)
- **Dependencies**: PostgreSQL, ChromaDB
- **Health Check**: HTTP endpoint `/health`
- **Migrations**: Automatically runs Prisma migrations on startup

### Frontend

- **Port**: 80 (configurable via `FRONTEND_PORT`)
- **Dependencies**: Backend
- **Health Check**: HTTP endpoint `/health`
- **Proxy**: Routes `/api/*` requests to backend

## Configuration

### Using Custom Configuration

The backend uses the `config` library which loads configuration files based on `NODE_ENV`. For Docker Swarm, you can:

1. **Use environment variables** (recommended): Set environment variables in `.env` file
2. **Use swarm.yml config**: Set `NODE_ENV=swarm` to use `config/swarm.yml`

### Database Connection

The database connection string is automatically constructed from environment variables:

```
postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}
```

### ChromaDB Connection

ChromaDB URL is set via environment variable:

```
CHROMA_DB_URL=http://chromadb:8000
```

## Scaling Services

Scale services horizontally:

```bash
# Scale backend to 3 replicas
docker service scale boost-socratic_backend=3

# Scale frontend to 3 replicas
docker service scale boost-socratic_frontend=3
```

## Updating Services

To update services after code changes:

```bash
# Rebuild images
docker-compose build

# Update the stack
docker stack deploy -c docker-compose.yml boost-socratic

# Force update (if needed)
docker service update --force boost-socratic_backend
docker service update --force boost-socratic_frontend
```

## Data Persistence

Data is persisted in Docker volumes:

- `postgres_data`: PostgreSQL database files
- `chromadb_data`: ChromaDB data files

To backup data:

```bash
# Backup PostgreSQL
docker run --rm -v boost-socratic_postgres_data:/data -v $(pwd):/backup \
  alpine tar czf /backup/postgres-backup.tar.gz -C /data .

# Backup ChromaDB
docker run --rm -v boost-socratic_chromadb_data:/data -v $(pwd):/backup \
  alpine tar czf /backup/chromadb-backup.tar.gz -C /data .
```

To restore data:

```bash
# Restore PostgreSQL
docker run --rm -v boost-socratic_postgres_data:/data -v $(pwd):/backup \
  alpine tar xzf /backup/postgres-backup.tar.gz -C /data

# Restore ChromaDB
docker run --rm -v boost-socratic_chromadb_data:/data -v $(pwd):/backup \
  alpine tar xzf /backup/chromadb-backup.tar.gz -C /data
```

## Troubleshooting

### Services Not Starting

1. Check service logs:
   ```bash
   docker service logs boost-socratic_backend
   ```

2. Check service status:
   ```bash
   docker service ps boost-socratic_backend
   ```

3. Verify environment variables are set correctly

### Database Connection Issues

1. Ensure PostgreSQL is healthy:
   ```bash
   docker service ps boost-socratic_postgres
   ```

2. Check database logs:
   ```bash
   docker service logs boost-socratic_postgres
   ```

3. Verify connection string in backend logs

### Frontend Can't Reach Backend

1. Verify both services are on the same network:
   ```bash
   docker network ls
   docker network inspect boost-socratic_boost-network
   ```

2. Check backend health:
   ```bash
   curl http://localhost:3010/health
   ```

### Prisma Migration Issues

If migrations fail, you can run them manually:

```bash
# Get a backend container
docker ps | grep backend

# Execute migration
docker exec -it <container-id> npm run db:migrate:deploy
```

## Removing the Stack

To completely remove the stack:

```bash
# Remove stack (keeps volumes)
docker stack rm boost-socratic

# Remove volumes (WARNING: This deletes all data)
docker volume rm boost-socratic_postgres_data boost-socratic_chromadb_data
```

## Multi-Node Deployment

For production deployments across multiple nodes:

1. **Initialize Swarm on Manager Node**:
   ```bash
   docker swarm init --advertise-addr <manager-ip>
   ```

2. **Add Worker Nodes**:
   ```bash
   # On each worker node
   docker swarm join --token <worker-token> <manager-ip>:2377
   ```

3. **Deploy Stack** (on manager node):
   ```bash
   docker stack deploy -c docker-compose.yml boost-socratic
   ```

4. **Configure Placement Constraints** (if needed):
   Edit `docker-compose.yml` to add placement constraints for specific services.

## Security Considerations

1. **Change Default Passwords**: Always change `POSTGRES_PASSWORD` from default
2. **Use Docker Secrets**: For production, consider using Docker secrets for sensitive data:
   ```bash
   echo "your-password" | docker secret create postgres_password -
   ```
3. **Network Security**: Consider using overlay networks with encryption
4. **API Keys**: Never commit `.env` files to version control

## Monitoring

Monitor your services:

```bash
# Service status
docker stack services boost-socratic

# Resource usage
docker stats

# Service events
docker service ps boost-socratic_backend --no-trunc
```

## Migration from Kubernetes

Key differences from Kubernetes:

1. **Service Discovery**: Uses Docker service names instead of Kubernetes DNS
2. **ConfigMaps/Secrets**: Use environment variables or Docker secrets
3. **Ingress**: Use Docker Swarm routing mesh or external load balancer
4. **Volumes**: Use Docker volumes instead of PersistentVolumes
5. **Deployments**: Use `docker stack deploy` instead of `kubectl apply`

## Support

For issues or questions, check:
- Service logs: `docker service logs <service-name>`
- Docker Swarm documentation: https://docs.docker.com/engine/swarm/
- Application logs in service containers

