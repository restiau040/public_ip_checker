#!/bin/bash

# Docker Build and Run Helper Script for Public IP Checker

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Configuration
IMAGE_NAME="public-ip-checker"
CONTAINER_NAME="public-ip-checker"
DOCKERFILE="Dockerfile"

show_help() {
    echo "Docker Helper Script for Public IP Checker"
    echo ""
    echo "Usage: $0 [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  build               Build Docker image"
    echo "  run                 Run container once"
    echo "  start               Start container with restart policy"
    echo "  stop                Stop running container"
    echo "  logs                Show container logs"
    echo "  logs-follow         Follow container logs"
    echo "  shell               Open shell in container"
    echo "  clean               Remove container and image"
    echo "  compose-up          Start with docker-compose"
    echo "  compose-down        Stop docker-compose services"
    echo "  compose-logs        Show docker-compose logs"
    echo "  health              Check container health"
    echo "  push                Push image to registry"
    echo "  help                Show this help"
    echo ""
    echo "Examples:"
    echo "  $0 build            # Build the Docker image"
    echo "  $0 run              # Run container once"
    echo "  $0 logs-follow      # Monitor container logs"
    echo ""
}

check_env() {
    if [ ! -f ".env" ]; then
        print_warning ".env file not found. Creating from template..."
        if [ -f ".env.example" ]; then
            cp .env.example .env
            print_warning "Please edit .env file with your actual values"
        else
            print_error ".env.example not found. Please create .env file manually"
            exit 1
        fi
    fi
}

build_image() {
    print_info "Building Docker image: $IMAGE_NAME"
    
    if docker build -t "$IMAGE_NAME:latest" -f "$DOCKERFILE" .; then
        print_success "Docker image built successfully"
        
        # Show image info
        print_info "Image details:"
        docker images "$IMAGE_NAME:latest" --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}"
    else
        print_error "Failed to build Docker image"
        exit 1
    fi
}

run_container() {
    print_info "Running container: $CONTAINER_NAME"
    check_env
    
    # Remove existing container if it exists
    if docker ps -a --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        print_warning "Removing existing container..."
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1
    fi
    
    # Run container
    docker run \
        --name "$CONTAINER_NAME" \
        --env-file .env \
        --volume "$(pwd)/logs:/app/logs" \
        --rm \
        "$IMAGE_NAME:latest"
}

start_container() {
    print_info "Starting container with restart policy: $CONTAINER_NAME"
    check_env
    
    # Remove existing container if it exists
    if docker ps -a --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        print_warning "Removing existing container..."
        docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1
    fi
    
    # Start container with restart policy
    docker run \
        --name "$CONTAINER_NAME" \
        --env-file .env \
        --volume "$(pwd)/logs:/app/logs" \
        --restart unless-stopped \
        --detach \
        "$IMAGE_NAME:latest" \
        sh -c "
            while true; do
                echo '[$(date)] Running scheduled IP check'
                python src/main.py
                echo '[$(date)] Next check in 1 hour'
                sleep 3600
            done
        "
    
    print_success "Container started successfully"
    print_info "Container ID: $(docker ps --filter name="$CONTAINER_NAME" --format '{{.ID}}')"
}

stop_container() {
    print_info "Stopping container: $CONTAINER_NAME"
    
    if docker ps --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        docker stop "$CONTAINER_NAME"
        print_success "Container stopped"
    else
        print_warning "Container is not running"
    fi
}

show_logs() {
    if docker ps -a --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        docker logs "$CONTAINER_NAME"
    else
        print_error "Container not found"
        exit 1
    fi
}

follow_logs() {
    if docker ps -a --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        print_info "Following logs for container: $CONTAINER_NAME (Ctrl+C to exit)"
        docker logs -f "$CONTAINER_NAME"
    else
        print_error "Container not found"
        exit 1
    fi
}

open_shell() {
    if docker ps --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        print_info "Opening shell in container: $CONTAINER_NAME"
        docker exec -it "$CONTAINER_NAME" /bin/bash
    else
        print_error "Container is not running"
        exit 1
    fi
}

clean_docker() {
    print_info "Cleaning up Docker resources..."
    
    # Stop and remove container
    if docker ps -a --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        print_info "Removing container: $CONTAINER_NAME"
        docker rm -f "$CONTAINER_NAME"
    fi
    
    # Remove image
    if docker images --format '{{.Repository}}:{{.Tag}}' | grep -Eq "^${IMAGE_NAME}:latest$"; then
        print_info "Removing image: $IMAGE_NAME:latest"
        docker rmi "$IMAGE_NAME:latest"
    fi
    
    print_success "Cleanup completed"
}

compose_up() {
    print_info "Starting services with docker-compose..."
    check_env
    
    if docker-compose up -d; then
        print_success "Services started successfully"
        docker-compose ps
    else
        print_error "Failed to start services"
        exit 1
    fi
}

compose_down() {
    print_info "Stopping docker-compose services..."
    
    if docker-compose down; then
        print_success "Services stopped successfully"
    else
        print_error "Failed to stop services"
        exit 1
    fi
}

compose_logs() {
    print_info "Showing docker-compose logs..."
    docker-compose logs -f
}

check_health() {
    if docker ps --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}$"; then
        print_info "Checking container health..."
        docker inspect "$CONTAINER_NAME" --format='{{json .State.Health}}'
    else
        print_error "Container is not running"
        exit 1
    fi
}

push_image() {
    if [ -z "$DOCKER_REGISTRY" ]; then
        print_error "DOCKER_REGISTRY environment variable not set"
        exit 1
    fi
    
    print_info "Pushing image to registry: $DOCKER_REGISTRY"
    
    # Tag image for registry
    docker tag "$IMAGE_NAME:latest" "$DOCKER_REGISTRY/$IMAGE_NAME:latest"
    docker tag "$IMAGE_NAME:latest" "$DOCKER_REGISTRY/$IMAGE_NAME:$(date +%Y%m%d-%H%M%S)"
    
    # Push images
    docker push "$DOCKER_REGISTRY/$IMAGE_NAME:latest"
    docker push "$DOCKER_REGISTRY/$IMAGE_NAME:$(date +%Y%m%d-%H%M%S)"
    
    print_success "Image pushed successfully"
}

# Main command processing
case "$1" in
    "build")
        build_image
        ;;
    "run")
        run_container
        ;;
    "start")
        start_container
        ;;
    "stop")
        stop_container
        ;;
    "logs")
        show_logs
        ;;
    "logs-follow")
        follow_logs
        ;;
    "shell")
        open_shell
        ;;
    "clean")
        clean_docker
        ;;
    "compose-up")
        compose_up
        ;;
    "compose-down")
        compose_down
        ;;
    "compose-logs")
        compose_logs
        ;;
    "health")
        check_health
        ;;
    "push")
        push_image
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    "")
        show_help
        ;;
    *)
        print_error "Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac