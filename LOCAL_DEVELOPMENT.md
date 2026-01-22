# Local Development Guide (Uncontainerized)

This guide explains how to run the backend and frontend locally (outside Docker) for debugging, while keeping databases in Docker containers.

## Prerequisites

- Node.js 22+ installed
- Docker and Docker Compose installed
- PostgreSQL client tools (optional, for direct DB access)
- OpenAI API key

## Quick Start

### 1. Start Databases Only

Start PostgreSQL and ChromaDB in Docker:

```bash
cd BOOST-Socratic-Infra
npm run local:db
```

Or manually:
```bash
docker-compose -f docker-compose.local-db.yml up -d
```

This will start:
- **PostgreSQL** on `localhost:5432`
- **ChromaDB** on `http://localhost:8000`

### 2. Set Up Backend

```bash
cd BOOST-Socratic-Backend

# Install dependencies (if not already done)
npm install

# Set environment variable for local development
export NODE_CONFIG_ENV=local

# Or create a .env file with:
# NODE_CONFIG_ENV=local
# OPENAI_API_KEY=your_key_here

# Start backend
npm run dev
```

The backend will run on `http://localhost:3010`

### 3. Set Up Frontend

In a **new terminal**:

```bash
cd BOOST-Socratic-Frontend

# Install dependencies (if not already done)
npm install

# Start frontend
npm start
```

The frontend will run on `http://localhost:3000` and automatically proxy API requests to the backend.

## Using npm Scripts

From the `BOOST-Socratic-Infra` directory:

```bash
# Start databases
npm run local:db

# Start backend (in one terminal)
npm run local:backend

# Start frontend (in another terminal)
npm run local:frontend

# Stop databases
npm run local:db:down

# View database logs
npm run local:db:logs
```

## Configuration

### Backend Configuration

The backend uses the `local.yml` config file when `NODE_CONFIG_ENV=local` is set. This config uses `localhost` instead of Docker service names.

To use local config:
```bash
export NODE_CONFIG_ENV=local
```

Or create a `.env` file in `BOOST-Socratic-Backend/`:
```
NODE_CONFIG_ENV=local
OPENAI_API_KEY=your_key_here
```

### Frontend Configuration

The frontend `package.json` has a proxy setting that points to `http://localhost:3010`, so API requests from the React dev server will automatically be proxied to your local backend.

## Debugging

### VS Code Debugging

Create `.vscode/launch.json` in the backend directory:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "type": "node",
      "request": "launch",
      "name": "Debug Backend",
      "runtimeExecutable": "npm",
      "runtimeArgs": ["run", "dev"],
      "console": "integratedTerminal",
      "env": {
        "NODE_CONFIG_ENV": "local"
      },
      "skipFiles": ["<node_internals>/**"]
    }
  ]
}
```

### Setting Breakpoints

1. Set breakpoints in your TypeScript files
2. Start the backend with the debugger attached
3. Make requests from the frontend - breakpoints will hit!

## Database Access

### PostgreSQL

Connect using any PostgreSQL client:
- Host: `localhost`
- Port: `5432`
- User: `postgres` (or value from `.env`)
- Password: `postgres` (or value from `.env`)
- Database: `postgres` (or value from `.env`)

### ChromaDB

Access ChromaDB API at: `http://localhost:8000`

## Troubleshooting

### Port Already in Use

If ports 3000, 3010, 5432, or 8000 are in use:

1. Stop the conflicting service
2. Or change ports in:
   - Backend: `config/local.yml` (port 3010)
   - Frontend: `package.json` scripts (port 3000)
   - Databases: `docker-compose.local-db.yml`

### Backend Can't Connect to Database

1. Ensure databases are running: `npm run local:db` or `docker-compose -f docker-compose.local-db.yml ps`
2. Check connection string in `config/local.yml` matches your `.env` values
3. Verify `NODE_CONFIG_ENV=local` is set

### Frontend Can't Connect to Backend

1. Ensure backend is running on `localhost:3010`
2. Check browser console for errors
3. Verify proxy setting in `package.json` is `http://localhost:3010`

### Hot Reload Not Working

- Backend: Uses `ts-node-dev` which should auto-reload on file changes
- Frontend: React dev server should auto-reload - check if `CHOKIDAR_USEPOLLING=true` is needed

## Stopping Services

```bash
# Stop databases
npm run local:db:down

# Stop backend: Ctrl+C in the terminal running it
# Stop frontend: Ctrl+C in the terminal running it
```

## Differences from Docker Setup

- **Backend/Frontend**: Run directly on your machine (not in containers)
- **Databases**: Still run in Docker for consistency
- **Config**: Uses `local.yml` instead of `development.yml`
- **Networking**: Uses `localhost` instead of Docker service names
- **Debugging**: Full debugging support with breakpoints

