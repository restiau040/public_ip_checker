# Docker Hub Publishing Script for Windows PowerShell

param(
    [string]$Command = "help",
    [string]$Version = ""
)

# Configuration
$DOCKER_HUB_USERNAME = "restiau"
$IMAGE_NAME = "public-ip-checker"
$DOCKER_HUB_REPO = "$DOCKER_HUB_USERNAME/$IMAGE_NAME"

# Colors for output
function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Blue
}

function Write-Success {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

function Get-ProjectVersion {
    if (Test-Path "pyproject.toml") {
        $content = Get-Content "pyproject.toml" -Raw
        if ($content -match 'version = "([^"]+)"') {
            return $matches[1]
        }
    }
    return "1.0.0"
}

function Show-Help {
    Write-Host "Docker Hub Publishing Script for Windows PowerShell"
    Write-Host ""
    Write-Host "Usage: .\docker-hub.ps1 [COMMAND] [VERSION]"
    Write-Host ""
    Write-Host "Commands:"
    Write-Host "  build [VERSION]     Build and tag image with version"
    Write-Host "  push [VERSION]      Push specific version to Docker Hub"
    Write-Host "  release [VERSION]   Build and push version (also updates latest)"
    Write-Host "  latest              Push current image as latest"
    Write-Host "  login               Login to Docker Hub"
    Write-Host "  info                Show repository information"
    Write-Host "  clean               Remove local tagged images"
    Write-Host "  help                Show this help"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\docker-hub.ps1 build 1.0.1      # Build and tag version 1.0.1"
    Write-Host "  .\docker-hub.ps1 release 1.0.1     # Build and push version 1.0.1 + latest"
    Write-Host "  .\docker-hub.ps1 latest            # Push current image as latest"
    Write-Host ""
}

function Start-DockerLogin {
    Write-Info "Logging into Docker Hub..."
    
    try {
        docker login
        Write-Success "Successfully logged into Docker Hub"
    } catch {
        Write-Error "Failed to login to Docker Hub: $_"
        exit 1
    }
}

function Build-Image {
    param([string]$ImageVersion)
    
    if (-not $ImageVersion) {
        $ImageVersion = Get-ProjectVersion
    }
    
    Write-Info "Building Docker image version: $ImageVersion"
    
    try {
        # Build the image
        docker build -t "${IMAGE_NAME}:latest" -t "${IMAGE_NAME}:$ImageVersion" .
        Write-Success "Image built successfully"
        
        # Tag for Docker Hub
        docker tag "${IMAGE_NAME}:latest" "${DOCKER_HUB_REPO}:latest"
        docker tag "${IMAGE_NAME}:$ImageVersion" "${DOCKER_HUB_REPO}:$ImageVersion"
        
        Write-Success "Images tagged for Docker Hub:"
        Write-Host "  - ${DOCKER_HUB_REPO}:latest"
        Write-Host "  - ${DOCKER_HUB_REPO}:$ImageVersion"
    } catch {
        Write-Error "Failed to build image: $_"
        exit 1
    }
}

function Push-Version {
    param([string]$ImageVersion)
    
    if (-not $ImageVersion) {
        $ImageVersion = Get-ProjectVersion
    }
    
    Write-Info "Pushing version $ImageVersion to Docker Hub..."
    
    # Check if image exists locally
    $localImages = docker images --format "{{.Repository}}:{{.Tag}}" | Where-Object { $_ -eq "${DOCKER_HUB_REPO}:$ImageVersion" }
    if (-not $localImages) {
        Write-Warning "Image ${DOCKER_HUB_REPO}:$ImageVersion not found locally. Building first..."
        Build-Image -ImageVersion $ImageVersion
    }
    
    try {
        docker push "${DOCKER_HUB_REPO}:$ImageVersion"
        Write-Success "Successfully pushed ${DOCKER_HUB_REPO}:$ImageVersion"
    } catch {
        Write-Error "Failed to push ${DOCKER_HUB_REPO}:$ImageVersion : $_"
        exit 1
    }
}

function Push-Latest {
    Write-Info "Pushing latest tag to Docker Hub..."
    
    # Check if latest image exists locally
    $localImages = docker images --format "{{.Repository}}:{{.Tag}}" | Where-Object { $_ -eq "${DOCKER_HUB_REPO}:latest" }
    if (-not $localImages) {
        Write-Warning "Latest image not found locally. Building first..."
        Build-Image
    }
    
    try {
        docker push "${DOCKER_HUB_REPO}:latest"
        Write-Success "Successfully pushed ${DOCKER_HUB_REPO}:latest"
    } catch {
        Write-Error "Failed to push ${DOCKER_HUB_REPO}:latest : $_"
        exit 1
    }
}

function New-Release {
    param([string]$ImageVersion)
    
    if (-not $ImageVersion) {
        $ImageVersion = Get-ProjectVersion
    }
    
    Write-Info "Creating release for version: $ImageVersion"
    
    # Build image
    Build-Image -ImageVersion $ImageVersion
    
    # Push version
    Push-Version -ImageVersion $ImageVersion
    
    # Push latest
    Push-Latest
    
    Write-Success "Release $ImageVersion completed successfully!"
    Write-Info "Images available at:"
    Write-Host "  - https://hub.docker.com/r/$DOCKER_HUB_REPO"
    Write-Host "  - docker pull ${DOCKER_HUB_REPO}:$ImageVersion"
    Write-Host "  - docker pull ${DOCKER_HUB_REPO}:latest"
}

function Show-Info {
    Write-Info "Docker Hub Repository Information:"
    Write-Host ""
    Write-Host "Repository: https://hub.docker.com/r/$DOCKER_HUB_REPO"
    Write-Host "Registry: docker.io/$DOCKER_HUB_REPO"
    Write-Host ""
    
    Write-Info "Local images:"
    docker images $DOCKER_HUB_REPO --format "table {{.Repository}}:{{.Tag}}`t{{.Size}}`t{{.CreatedAt}}"
}

function Remove-Images {
    Write-Info "Cleaning local Docker Hub tagged images..."
    
    $images = docker images $DOCKER_HUB_REPO --format "{{.Repository}}:{{.Tag}}"
    foreach ($image in $images) {
        Write-Info "Removing $image"
        docker rmi $image 2>$null
    }
    
    Write-Success "Cleanup completed"
}

# Main command processing
switch ($Command.ToLower()) {
    "build" {
        Build-Image -ImageVersion $Version
    }
    "push" {
        Push-Version -ImageVersion $Version
    }
    "release" {
        New-Release -ImageVersion $Version
    }
    "latest" {
        Push-Latest
    }
    "login" {
        Start-DockerLogin
    }
    "info" {
        Show-Info
    }
    "clean" {
        Remove-Images
    }
    "help" {
        Show-Help
    }
    default {
        Show-Help
    }
}