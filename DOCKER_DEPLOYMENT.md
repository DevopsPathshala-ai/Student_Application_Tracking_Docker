# Docker Deployment Guide for EC2

## Prerequisites
- AWS account with EC2 instance running (Amazon Linux 2 or Ubuntu)
- SSH key pair for EC2 access
- Security group with ports 80, 5000, and 22 open

## Step 1: Launch EC2 Instance

1. Go to AWS EC2 Dashboard
2. Click "Launch Instance"
3. Select Amazon Linux 2 or Ubuntu 22.04 LTS
4. Instance type: t3.medium or larger (for better performance)
5. Storage: 30GB minimum
6. Configure security group:
   - SSH (22): Your IP only
   - HTTP (80): 0.0.0.0/0
   - Custom TCP (5000): 0.0.0.0/0

## Step 2: Connect to EC2

```bash
ssh -i /path/to/your-key.pem ec2-user@your-ec2-public-ip
# For Ubuntu:
ssh -i /path/to/your-key.pem ubuntu@your-ec2-public-ip
```

## Step 3: Install Docker and Docker Compose

### For Amazon Linux 2:
```bash
sudo yum update -y
sudo yum install docker -y
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
docker-compose --version
```

### For Ubuntu:
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y docker.io docker-compose
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ubuntu
docker --version
docker-compose --version
```

Log out and back in for group changes to take effect:
```bash
exit
# Then SSH back in
```

## Step 4: Clone Project or Upload Files

### Option A: Clone from Git
```bash
git clone https://your-repo-url.git student-app
cd student-app
```

### Option B: Upload via SCP
From your local machine:
```bash
scp -i /path/to/your-key.pem -r ./project ec2-user@your-ec2-public-ip:~/student-app
ssh -i /path/to/your-key.pem ec2-user@your-ec2-public-ip
cd ~/student-app
```

## Step 5: Configure Environment Variables

```bash
cp .env.example .env
nano .env
```

Update with your database credentials:
```
DB_USER=postgres
DB_PASSWORD=your_strong_password_here
DB_HOST=localhost
DB_PORT=5432
DB_NAME=student_apps
```

Save with Ctrl+X, then Y, then Enter.

## Step 6: Build and Run Containers

### Using docker-compose (Recommended)

```bash
# Build the image
docker-compose build

# Start containers in the background
docker-compose up -d

# Check status
docker-compose ps

# View logs
docker-compose logs -f app
docker-compose logs -f db
```

### Manual Docker Commands (Alternative)

```bash
# Build the image
docker build -t student-app .

# Run PostgreSQL container
docker run -d --name student-db \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=your_password \
  -e POSTGRES_DB=student_apps \
  -v postgres_data:/var/lib/postgresql/data \
  -p 5432:5432 \
  postgres:15-alpine

# Run app container
docker run -d --name student-app \
  -p 5000:5000 \
  -p 80:80 \
  -e DB_USER=postgres \
  -e DB_PASSWORD=your_password \
  -e DB_HOST=student-db \
  -e DB_NAME=student_apps \
  --link student-db \
  student-app
```

## Step 7: Verify Application

Check container status:
```bash
docker-compose ps
# or
docker ps
```

Check logs:
```bash
docker-compose logs app
docker-compose logs db
```

Test API endpoint:
```bash
curl http://localhost:5000/api/applications
```

Access frontend:
- Open browser and go to: `http://your-ec2-public-ip`
- Or: `http://your-ec2-public-ip:5000`

## Step 8: Enable Auto-Restart on System Reboot

Docker containers are configured with `restart: always` in docker-compose.yml, so they will automatically restart if the EC2 instance reboots. To make Docker start on boot (Amazon Linux 2):

```bash
sudo systemctl enable docker
# Already done in Step 3, but verify:
sudo systemctl is-enabled docker
```

## Common Commands

### Start/Stop Containers
```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# Stop but keep volumes (data preserved)
docker-compose down
```

### View Logs
```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f app
docker-compose logs -f db

# Last 100 lines
docker-compose logs --tail=100 app
```

### Execute Commands in Container
```bash
# Shell into app container
docker exec -it student-app /bin/sh

# Shell into database
docker exec -it student-db psql -U postgres -d student_apps
```

### Database Management
```bash
# Connect to database
docker-compose exec db psql -U postgres -d student_apps

# List tables
\dt

# Exit psql
\q
```

### Rebuild and Restart
```bash
# Rebuild after code changes
docker-compose build

# Restart service
docker-compose up -d --no-deps --build app
```

## Troubleshooting

### Containers won't start
```bash
# Check detailed logs
docker-compose logs app
docker-compose logs db

# Try removing containers and rebuilding
docker-compose down -v
docker-compose build --no-cache
docker-compose up -d
```

### Database connection issues
```bash
# Test database connection from app container
docker exec -it student-app wget -O- http://localhost:5000/api/applications

# Check if database is ready
docker-compose exec db pg_isready -U postgres
```

### Port already in use
```bash
# Find process using port 5000
sudo lsof -i :5000
sudo kill -9 <process-id>

# Or change port in docker-compose.yml
# Change "5000:5000" to "5001:5000"
```

### View container resource usage
```bash
docker stats
```

### Cleanup old images/volumes
```bash
# Remove unused images
docker image prune -a

# Remove unused volumes
docker volume prune
```

## Production Optimizations

### Use a Reverse Proxy (Nginx)
Create `nginx.conf`:
```nginx
upstream app {
  server app:5000;
}

server {
  listen 80;
  server_name _;

  client_max_body_size 10M;

  location / {
    proxy_pass http://app;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection 'upgrade';
    proxy_set_header Host $host;
    proxy_cache_bypass $http_upgrade;
  }
}
```

Update docker-compose.yml to include Nginx service and update port mappings.

### Database Backups
```bash
# Backup database
docker-compose exec -T db pg_dump -U postgres student_apps > backup_$(date +%Y%m%d_%H%M%S).sql

# Restore database
docker-compose exec -T db psql -U postgres student_apps < backup.sql
```

### Monitor with Docker Events
```bash
docker events --filter type=container
```

## Scaling Considerations

For production with high traffic:
- Use AWS RDS for managed PostgreSQL instead of containerized DB
- Update docker-compose.yml to connect to RDS endpoint
- Use AWS Application Load Balancer for traffic distribution
- Deploy multiple app instances behind load balancer
- Use Docker Swarm or Kubernetes for orchestration

## Next Steps

1. Set up SSL/TLS with Let's Encrypt and Certbot
2. Configure automated backups for database
3. Set up monitoring with CloudWatch or DataDog
4. Implement CI/CD pipeline with GitHub Actions or GitLab CI
5. Use AWS ECR for private Docker image repository
