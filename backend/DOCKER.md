# Docker Commands Reference

This document provides quick reference for common Docker commands used with AyeTasks.

## Local Development (with local MongoDB)

### Start all services
```bash
docker-compose up -d
```

### Start with Mongo Express UI
```bash
docker-compose --profile dev up -d
```

### View logs
```bash
# All services
docker-compose logs -f

# Backend only
docker-compose logs -f backend

# MongoDB only
docker-compose logs -f mongodb
```

### Stop all services
```bash
docker-compose down
```

### Stop and remove volumes (clean slate)
```bash
docker-compose down -v
```

### Rebuild after code changes
```bash
docker-compose up -d --build
```

## Production (with MongoDB Atlas)

### Start production setup
```bash
docker-compose -f docker-compose.prod.yml up -d
```

### View logs
```bash
docker-compose -f docker-compose.prod.yml logs -f
```

### Stop production
```bash
docker-compose -f docker-compose.prod.yml down
```

## Individual Container Commands

### Backend container
```bash
# Access backend shell
docker exec -it ayetasks-backend bash

# View backend logs
docker logs -f ayetasks-backend

# Restart backend
docker restart ayetasks-backend
```

### MongoDB container
```bash
# Access MongoDB shell
docker exec -it ayetasks-mongodb mongosh

# View MongoDB logs
docker logs -f ayetasks-mongodb

# Backup MongoDB
docker exec ayetasks-mongodb mongodump --out /data/backup
```

## Building and Pushing Images

### Build backend image
```bash
cd backend
docker build -t ayetasks-backend:latest .
```

### Tag for registry
```bash
docker tag ayetasks-backend:latest your-registry/ayetasks-backend:1.0.0
```

### Push to registry
```bash
docker push your-registry/ayetasks-backend:1.0.0
```

## Cleanup

### Remove unused containers
```bash
docker container prune
```

### Remove unused images
```bash
docker image prune -a
```

### Remove unused volumes
```bash
docker volume prune
```

### Remove everything unused
```bash
docker system prune -a --volumes
```

## Health Checks

### Check container health
```bash
docker ps --filter "name=ayetasks"
```

### Inspect container
```bash
docker inspect ayetasks-backend
```

### Check resource usage
```bash
docker stats
```

## Networking

### List networks
```bash
docker network ls
```

### Inspect network
```bash
docker network inspect ayetasks-network
```

## Troubleshooting

### Container won't start
```bash
# Check logs
docker-compose logs backend

# Check if port is already in use
lsof -i :8000
```

### Database connection issues
```bash
# Check if MongoDB is running
docker ps | grep mongodb

# Test MongoDB connection
docker exec -it ayetasks-mongodb mongosh --eval "db.adminCommand('ping')"
```

### Reset everything
```bash
# Stop and remove all containers, networks, and volumes
docker-compose down -v
docker system prune -a --volumes
docker-compose up -d
```
