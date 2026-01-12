# EC2 Docker Deployment - Quick Start Guide

## TL;DR (5 Minute Setup)

```bash
# 1. SSH into EC2
ssh -i your-key.pem ec2-user@your-ec2-ip

# 2. Install Docker (Amazon Linux 2)
sudo yum update -y && sudo yum install docker -y
sudo systemctl start docker && sudo systemctl enable docker
sudo usermod -aG docker ec2-user
exit && ssh -i your-key.pem ec2-user@your-ec2-ip

# 3. Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# 4. Clone/Upload Project
git clone your-repo student-app && cd student-app
# OR
scp -r project ec2-user@your-ec2-ip:~/student-app && ssh -i your-key.pem ec2-user@your-ec2-ip

# 5. Configure and Deploy
cd student-app
cp .env.example .env
nano .env  # Update database password
docker-compose up -d

# 6. Access Application
# Open browser: http://your-ec2-public-ip
```

## Pre-Deployment Checklist

- [ ] EC2 instance running (t3.medium or larger)
- [ ] Security groups configured:
  - [ ] Port 22 (SSH) - Your IP only
  - [ ] Port 80 (HTTP) - 0.0.0.0/0
  - [ ] Port 5000 (API) - 0.0.0.0/0
- [ ] SSH key pair available locally
- [ ] Project uploaded or Git URL ready

## Step-by-Step Installation

### 1. Connect to EC2
```bash
ssh -i /path/to/your-key.pem ec2-user@your-ec2-public-ip
```

### 2. Install Docker

**For Amazon Linux 2:**
```bash
sudo yum update -y
sudo yum install docker -y
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ec2-user

# Log out and back in
exit
ssh -i /path/to/your-key.pem ec2-user@your-ec2-public-ip
```

**For Ubuntu:**
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y docker.io
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -aG docker ubuntu

# Log out and back in
exit
ssh -i /path/to/your-key.pem ubuntu@your-ec2-public-ip
```

### 3. Install Docker Compose
```bash
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
docker-compose --version
```

### 4. Upload Project

**Option A: Git Clone**
```bash
git clone https://your-github-repo.git student-app
cd student-app
```

**Option B: SCP Upload**
```bash
# From your local machine
scp -i /path/to/your-key.pem -r ./project ec2-user@your-ec2-ip:~/student-app

# Then SSH in
ssh -i /path/to/your-key.pem ec2-user@your-ec2-ip
cd ~/student-app
```

### 5. Configure Environment

```bash
cp .env.example .env
nano .env
```

Update with a strong password:
```
DB_USER=postgres
DB_PASSWORD=YourStrongPassword123!
DB_HOST=localhost
DB_PORT=5432
DB_NAME=student_apps
```

Save: `Ctrl+X` → `Y` → `Enter`

### 6. Deploy Application

**Automated (Recommended):**
```bash
chmod +x deploy.sh
./deploy.sh
```

**Manual:**
```bash
# Build and start
docker-compose build
docker-compose up -d

# Verify
docker-compose ps
docker-compose logs -f app
```

### 7. Test Application

```bash
# API Test
curl http://localhost:5000/api/applications

# Or open in browser
# Frontend: http://your-ec2-public-ip
# API: http://your-ec2-public-ip:5000/api/applications
```

## Docker Commands Reference

### Container Management
```bash
# Start all containers
docker-compose up -d

# Stop all containers
docker-compose down

# Restart containers
docker-compose restart

# View running containers
docker-compose ps

# View all containers (including stopped)
docker ps -a
```

### Logs & Debugging
```bash
# View all logs
docker-compose logs

# Follow logs (live)
docker-compose logs -f

# View specific service logs
docker-compose logs -f app
docker-compose logs -f db

# Last 100 lines
docker-compose logs --tail=100 app
```

### Container Access
```bash
# Shell into app container
docker-compose exec app /bin/sh

# Shell into database
docker-compose exec db psql -U postgres -d student_apps

# Run command in container
docker-compose exec app ls -la
```

### Database Operations
```bash
# List tables
docker-compose exec db psql -U postgres -d student_apps -c "\dt"

# Backup database
docker-compose exec -T db pg_dump -U postgres student_apps > backup.sql

# Restore database
docker-compose exec -T db psql -U postgres student_apps < backup.sql
```

### Maintenance
```bash
# Rebuild after code changes
docker-compose build
docker-compose up -d

# View resource usage
docker stats

# Clean up unused images/volumes
docker image prune -a
docker volume prune

# Stop and remove everything
docker-compose down -v
```

## Troubleshooting

### Issue: Cannot connect to Docker daemon
**Solution:**
```bash
sudo usermod -aG docker ec2-user
# Log out and back in
exit
ssh -i your-key.pem ec2-user@your-ec2-ip
```

### Issue: Containers exit immediately
**Solution:**
```bash
docker-compose logs app
# Check for errors in the output and fix configuration
```

### Issue: Database connection refused
**Solution:**
```bash
# Check if database is running
docker-compose ps db

# Verify .env credentials match docker-compose.yml
cat .env
nano docker-compose.yml

# Restart database
docker-compose restart db
```

### Issue: Port 5000 already in use
**Solution:**
```bash
# Find and kill process
sudo lsof -i :5000
sudo kill -9 <process-id>

# Or change port in docker-compose.yml
nano docker-compose.yml
# Change "5000:5000" to "5001:5000"
```

### Issue: Out of disk space
**Solution:**
```bash
# Check disk usage
df -h

# Clean up Docker
docker system prune -a
docker volume prune

# Check sizes
du -sh *
```

## File Structure

```
student-app/
├── Dockerfile              # Container configuration
├── docker-compose.yml      # Multi-container orchestration
├── .dockerignore          # Files to exclude from Docker build
├── .env                   # Environment variables (DO NOT commit)
├── .env.example           # Template for .env
├── deploy.sh              # Automated deployment script
├── server.js              # Express backend
├── src/                   # React frontend source
├── dist/                  # Built frontend (generated)
└── package.json           # Dependencies
```

## Security Best Practices

1. **Use strong passwords** in .env
2. **Don't commit .env** to Git (use .gitignore)
3. **Restrict security groups** to necessary ports only
4. **Use HTTPS** in production (get SSL certificate)
5. **Keep Docker updated**: `docker-compose pull && docker-compose up -d`
6. **Regular backups**: `docker-compose exec -T db pg_dump -U postgres student_apps > backup.sql`
7. **Monitor logs**: `docker-compose logs -f`

## Production Improvements

### Use AWS RDS for Database
Instead of containerized PostgreSQL, use managed RDS:
1. Create RDS PostgreSQL instance
2. Update .env with RDS endpoint
3. Run migrations manually
4. Remove `db` service from docker-compose.yml

### SSL/TLS Certificate
```bash
# Install Certbot
sudo yum install certbot -y

# Get certificate
sudo certbot certonly --standalone -d your-domain.com

# Update port mappings in docker-compose.yml
# Add HTTPS (443:443) port
```

### Automated Backups
```bash
# Create backup script
cat > backup.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/home/ec2-user/backups"
mkdir -p $BACKUP_DIR
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
docker-compose exec -T db pg_dump -U postgres student_apps > $BACKUP_DIR/backup_$TIMESTAMP.sql
echo "Backup created: $BACKUP_DIR/backup_$TIMESTAMP.sql"
EOF

chmod +x backup.sh

# Schedule daily backups with cron
(crontab -l 2>/dev/null; echo "0 2 * * * /home/ec2-user/backup.sh") | crontab -
```

## Useful Links

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [PostgreSQL Docker Image](https://hub.docker.com/_/postgres)
- [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)

## Support

For detailed information, see `DOCKER_DEPLOYMENT.md`
