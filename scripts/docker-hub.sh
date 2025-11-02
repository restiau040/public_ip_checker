#!/bin/bash

# Docker Hub Publishing Script for Public IP Checker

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
DOCKER_HUB_USERNAME="restiau"
IMAGE_NAME="public-ip-checker"
DOCKER_HUB_REPO="$DOCKER_HUB_USERNAME/$IMAGE_NAME"

# Get version from pyproject.toml or use default
get_version() {
    if [ -f "pyproject.toml" ]; then
        grep '^version = ' pyproject.toml | sed 's/version = "\(.*\)"/\1/'
    else
        echo "1.0.0"
    fi
}

show_help() {
    echo "Docker Hub Publishing Script"
    echo ""
    echo "Usage: $0 [COMMAND] [VERSION]"
    echo ""
    echo "Commands:"
    echo "  build [VERSION]     Build and tag image with version"
    echo "  push [VERSION]      Push specific version to Docker Hub"
    echo "  release [VERSION]   Build and push version (also updates latest)"
    echo "  latest              Push current image as latest"
    echo "  login               Login to Docker Hub"
    echo "  info                Show repository information"
    echo "  clean               Remove local tagged images"
    echo "  help                Show this help"
    echo ""
    echo "Examples:"
    echo "  $0 build 1.0.1      # Build and tag version 1.0.1"
    echo "  $0 release 1.0.1     # Build and push version 1.0.1 + latest"
    echo "  $0 latest            # Push current image as latest"
    echo ""
}

docker_login() {
    print_info "Logging into Docker Hub..."
    
    if docker login; then
        print_success "Successfully logged into Docker Hub"
    else
        print_error "Failed to login to Docker Hub"
        exit 1
    fi
}

build_image() {
    local version=${1:-$(get_version)}
    
    print_info "Building Docker image version: $version"
    
    # Build the image
    if docker build -t "$IMAGE_NAME:latest" -t "$IMAGE_NAME:$version" .; then
        print_success "Image built successfully"
    else
        print_error "Failed to build image"
        exit 1
    fi
    
    # Tag for Docker Hub
    docker tag "$IMAGE_NAME:latest" "$DOCKER_HUB_REPO:latest"
    docker tag "$IMAGE_NAME:$version" "$DOCKER_HUB_REPO:$version"
    
    print_success "Images tagged for Docker Hub:"
    echo "  - $DOCKER_HUB_REPO:latest"
    echo "  - $DOCKER_HUB_REPO:$version"
}

push_version() {
    local version=${1:-$(get_version)}
    
    print_info "Pushing version $version to Docker Hub..."
    
    # Check if image exists locally
    if ! docker images --format "{{.Repository}}:{{.Tag}}" | grep -q "$DOCKER_HUB_REPO:$version"; then
        print_warning "Image $DOCKER_HUB_REPO:$version not found locally. Building first..."
        build_image "$version"
    fi
    
    # Push version
    if docker push "$DOCKER_HUB_REPO:$version"; then
        print_success "Successfully pushed $DOCKER_HUB_REPO:$version"
    else
        print_error "Failed to push $DOCKER_HUB_REPO:$version"
        exit 1
    fi
}

push_latest() {
    print_info "Pushing latest tag to Docker Hub..."
    
    # Check if latest image exists locally
    if ! docker images --format "{{.Repository}}:{{.Tag}}" | grep -q "$DOCKER_HUB_REPO:latest"; then
        print_warning "Latest image not found locally. Building first..."
        build_image
    fi
    
    # Push latest
    if docker push "$DOCKER_HUB_REPO:latest"; then
        print_success "Successfully pushed $DOCKER_HUB_REPO:latest"
    else
        print_error "Failed to push $DOCKER_HUB_REPO:latest"
        exit 1
    fi
}

release_version() {
    local version=${1:-$(get_version)}
    
    print_info "Creating release for version: $version"
    
    # Build image
    build_image "$version"
    
    # Push version
    push_version "$version"
    
    # Push latest
    push_latest
    
    print_success "Release $version completed successfully!"
    print_info "Images available at:"
    echo "  - https://hub.docker.com/r/$DOCKER_HUB_REPO"
    echo "  - docker pull $DOCKER_HUB_REPO:$version"
    echo "  - docker pull $DOCKER_HUB_REPO:latest"
}

show_info() {
    print_info "Docker Hub Repository Information:"
    echo ""
    echo "Repository: https://hub.docker.com/r/$DOCKER_HUB_REPO"
    echo "Registry: docker.io/$DOCKER_HUB_REPO"
    echo ""
    
    print_info "Available tags:"
    if command -v curl >/dev/null 2>&1; then
        curl -s "https://registry.hub.docker.com/v2/repositories/$DOCKER_HUB_REPO/tags/" | \
        python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    for tag in data.get('results', []):
        print(f\"  - {tag['name']} (pushed: {tag['last_updated'][:10]})\")
except:
    print('  Unable to fetch tags from API')
"
    else
        echo "  Install curl to see available tags"
    fi
    
    echo ""
    print_info "Local images:"
    docker images "$DOCKER_HUB_REPO" --format "table {{.Repository}}:{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}"
}

clean_images() {
    print_info "Cleaning local Docker Hub tagged images..."
    
    # Remove Docker Hub tagged images
    docker images "$DOCKER_HUB_REPO" --format "{{.Repository}}:{{.Tag}}" | \
    while read image; do
        print_info "Removing $image"
        docker rmi "$image" 2>/dev/null || true
    done
    
    print_success "Cleanup completed"
}

# Main command processing
case "$1" in
    "build")
        build_image "$2"
        ;;
    "push")
        push_version "$2"
        ;;
    "release")
        release_version "$2"
        ;;
    "latest")
        push_latest
        ;;
    "login")
        docker_login
        ;;
    "info")
        show_info
        ;;
    "clean")
        clean_images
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