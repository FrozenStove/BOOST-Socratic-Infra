# Docker Swarm Deployment - Quick Reference

## Quick Start

1. **Configure environment**:
   ```bash
   cp env.example .env
   # Edit .env with your settings (especially OPENAI_API_KEY and POSTGRES_PASSWORD)
   ```

2. **Deploy**:
   ```bash
   ./deploy-swarm.sh
   ```

3. **Access**: Frontend will be available on port 80 (or the port specified in `.env`)

## Important Notes

### Database
- **Current Setup**: PostgreSQL (as configured in Prisma schema)
- **To Switch to MySQL**: Update `prisma/schema.prisma` to use `provider = "mysql"` and update the connection string format

### Services
- **PostgreSQL**: Port 5432 (internal only)
- **ChromaDB**: Port 8000 (exposed)
- **Backend**: Port 3010 (internal only)
- **Frontend**: Port 80 (configurable)

### Configuration
The backend uses the `config` library which loads `config/swarm.yml` when `NODE_ENV=swarm`. Database connection is overridden via `NODE_CONFIG_database__url` environment variable.

### Data Persistence
Data is stored in Docker volumes:
- `boost-socratic_postgres_data`
- `boost-socratic_chromadb_data`

**Backup before removing the stack!**

## Common Commands

```bash
# View all services
docker stack services boost-socratic

# View logs
docker service logs boost-socratic_backend -f
docker service logs boost-socratic_frontend -f

# Scale services
docker service scale boost-socratic_backend=3

# Update after code changes
docker-compose build
docker stack deploy -c docker-compose.yml boost-socratic

# Remove stack
docker stack rm boost-socratic
```

For detailed documentation, see [DOCKER_SWARM_DEPLOYMENT.md](./DOCKER_SWARM_DEPLOYMENT.md)

