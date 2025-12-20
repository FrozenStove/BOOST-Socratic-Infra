# BOOST Socratic Infrastructure

This repository contains the Docker Swarm deployment configuration for the BOOST Socratic application. This is a **separate repository** that orchestrates the deployment of the backend and frontend services.

## Why a Separate Infrastructure Repository?

This approach follows the **infrastructure-as-code** pattern for microservices:

- ✅ **Separation of Concerns**: Deployment configs are separate from application code
- ✅ **Independent Versioning**: Infrastructure changes don't require commits to service repos
- ✅ **Easier Collaboration**: DevOps/Infrastructure team can manage this repo independently
- ✅ **Cleaner Structure**: Each service repo focuses on its own code

## Repository Structure

This infrastructure repository should be set up alongside the service repositories:

```
UCSF/ (or your parent directory)
├── BOOST-Socratic-Backend/      (separate git repo)
│   ├── src/
│   ├── Dockerfile
│   └── ...
├── BOOST-Socratic-Frontend/     (separate git repo)
│   ├── src/
│   ├── Dockerfile
│   └── ...
└── BOOST-Socratic-Infra/ (this repo)
    ├── docker-compose.yml
    ├── deploy-swarm.sh
    ├── env.example
    ├── DOCKER_SWARM_DEPLOYMENT.md
    ├── README_SWARM.md
    └── README.md
```

## Setup Instructions

### Option 1: Manual Directory Structure (Recommended for Simplicity)

1. **Clone all three repositories** at the same directory level:
   ```bash
   cd /path/to/your/workspace
   git clone <backend-repo-url> BOOST-Socratic-Backend
   git clone <frontend-repo-url> BOOST-Socratic-Frontend
   git clone <infrastructure-repo-url> BOOST-Socratic-Infra
   ```

2. **Verify structure**:
   ```bash
   ls -d BOOST-Socratic-*
   # Should show:
   # BOOST-Socratic-Backend
   # BOOST-Socratic-Frontend
   # BOOST-Socratic-Infra
   ```

3. **Navigate to infrastructure repo**:
   ```bash
   cd BOOST-Socratic-Infra
   ```

The `docker-compose.yml` uses relative paths (`../BOOST-Socratic-Backend` and `../BOOST-Socratic-Frontend`), so the services must be siblings of this repository.

### Option 2: Using Git Submodules

If you want to track specific versions of the service repos:

1. Clone this repository:
   ```bash
   git clone <infrastructure-repo-url> BOOST-Socratic-Infra
   cd BOOST-Socratic-Infra
   ```

2. Add the service repositories as submodules:
   ```bash
   git submodule add <backend-repo-url> ../BOOST-Socratic-Backend
   git submodule add <frontend-repo-url> ../BOOST-Socratic-Frontend
   ```

3. Initialize and update submodules:
   ```bash
   git submodule update --init --recursive
   ```

**Note**: Submodules can be more complex to manage. Option 1 is recommended unless you need to lock specific versions.

## Quick Start

1. **Configure environment**:
   ```bash
   cp env.example .env
   # Edit .env with your configuration (especially OPENAI_API_KEY)
   ```

2. **Deploy**:
   ```bash
   chmod +x deploy-swarm.sh
   ./deploy-swarm.sh
   ```

3. **Access**: Frontend will be available on port 80 (or the port specified in `.env`)

## Repository Contents

- **`docker-compose.yml`** - Docker Swarm stack definition with all services
- **`deploy-swarm.sh`** - Automated deployment script
- **`env.example`** - Environment variable template
- **`DOCKER_SWARM_DEPLOYMENT.md`** - Complete deployment guide with troubleshooting
- **`README_SWARM.md`** - Quick reference guide
- **`README.md`** - This file

## Updating Services

When you update code in the backend or frontend repositories:

1. **Pull latest changes** in the service repos:
   ```bash
   cd ../BOOST-Socratic-Backend
   git pull
   cd ../BOOST-Socratic-Frontend
   git pull
   ```

2. **Rebuild and redeploy** from the infrastructure repo:
   ```bash
   cd ../BOOST-Socratic-Infra
   docker-compose build
   docker stack deploy -c docker-compose.yml boost-socratic
   ```

## Directory Structure Requirements

The deployment script and docker-compose.yml expect this structure:

```
/path/to/workspace/
├── BOOST-Socratic-Backend/      ← Must exist
├── BOOST-Socratic-Frontend/     ← Must exist
└── BOOST-Socratic-Infra/ ← This repo (run deploy from here)
```

If your structure is different, you'll need to update the `context` paths in `docker-compose.yml`.

## Documentation

- **[DOCKER_SWARM_DEPLOYMENT.md](./DOCKER_SWARM_DEPLOYMENT.md)** - Complete deployment guide
- **[README_SWARM.md](./README_SWARM.md)** - Quick reference and common commands

## Contributing

When making changes to deployment configuration:

1. Test locally before committing
2. Update documentation if configuration changes
3. Ensure `.env` is in `.gitignore` (never commit secrets)
4. Update `env.example` if new variables are added

## Support

For deployment issues, check:
- Service logs: `docker service logs boost-socratic_<service-name> -f`
- Service status: `docker stack services boost-socratic`
- [DOCKER_SWARM_DEPLOYMENT.md](./DOCKER_SWARM_DEPLOYMENT.md) troubleshooting section

