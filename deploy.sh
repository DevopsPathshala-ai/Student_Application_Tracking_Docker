#!/bin/bash

set -e

echo "🐳 Student Application Portal - Docker Deployment Script"
echo "=========================================================="

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if docker-compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

# Check for .env file
if [ ! -f .env ]; then
    echo "⚠️  .env file not found. Creating from .env.example..."
    if [ -f .env.example ]; then
        cp .env.example .env
        echo "✅ .env file created. Please update it with your configuration."
        echo "📝 Edit .env file with: nano .env"
        exit 0
    else
        echo "❌ .env.example not found."
        exit 1
    fi
fi

echo "✅ Configuration file found"

# Ask user for confirmation
read -p "Do you want to build and start the containers? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

# Build images
echo ""
echo "🔨 Building Docker images..."
docker-compose build

# Start containers
echo ""
echo "🚀 Starting containers..."
docker-compose up -d

# Wait for services to be ready
echo ""
echo "⏳ Waiting for services to be ready..."
sleep 10

# Check container status
echo ""
echo "📊 Container Status:"
docker-compose ps

# Test API endpoint
echo ""
echo "🧪 Testing API endpoint..."
if curl -s http://localhost:5000/api/applications > /dev/null 2>&1; then
    echo "✅ API is responding!"
else
    echo "⚠️  API might still be initializing. Try again in a moment."
fi

echo ""
echo "=========================================================="
echo "✨ Deployment Complete!"
echo "=========================================================="
echo ""
echo "Access your application at:"
echo "  Frontend: http://localhost"
echo "  API: http://localhost:5000/api/applications"
echo ""
echo "Useful commands:"
echo "  View logs:     docker-compose logs -f"
echo "  Stop services: docker-compose down"
echo "  Restart:       docker-compose restart"
echo "  Shell access:  docker-compose exec app /bin/sh"
echo ""
echo "For remote EC2 access:"
echo "  Frontend: http://<your-ec2-public-ip>"
echo "  API: http://<your-ec2-public-ip>:5000"
echo ""
