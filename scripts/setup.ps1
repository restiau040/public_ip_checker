# Public IP Checker Setup Script for Windows PowerShell
# This script sets up the development environment for the public IP checker project

param(
    [string]$Action = "setup"
)

# Error handling
$ErrorActionPreference = "Stop"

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

# Function to check if command exists
function Test-Command {
    param([string]$Command)
    try {
        Get-Command $Command -ErrorAction Stop | Out-Null
        return $true
    } catch {
        return $false
    }
}

# Check if Python 3 is installed
function Test-Python {
    Write-Info "Checking Python installation..."
    
    $pythonCmd = $null
    if (Test-Command "python") {
        $pythonCmd = "python"
    } elseif (Test-Command "python3") {
        $pythonCmd = "python3"
    } elseif (Test-Command "py") {
        $pythonCmd = "py"
    } else {
        Write-Error "Python 3 is not installed. Please install Python 3.8 or higher."
        exit 1
    }
    
    # Check Python version
    $pythonVersion = & $pythonCmd --version 2>&1
    if ($pythonVersion -match "Python (\d+)\.(\d+)\.(\d+)") {
        $major = [int]$matches[1]
        $minor = [int]$matches[2]
        
        if ($major -lt 3 -or ($major -eq 3 -and $minor -lt 8)) {
            Write-Error "Python 3.8 or higher is required. Found: $pythonVersion"
            exit 1
        }
        
        Write-Success "Python $pythonVersion found"
        return $pythonCmd
    } else {
        Write-Error "Could not determine Python version"
        exit 1
    }
}

# Create virtual environment
function New-VirtualEnvironment {
    param([string]$PythonCmd)
    Write-Info "Creating virtual environment..."
    
    if (Test-Path ".venv") {
        Write-Warning "Virtual environment already exists. Removing old one..."
        Remove-Item -Recurse -Force ".venv"
    }
    
    & $PythonCmd -m venv .venv
    Write-Success "Virtual environment created"
}

# Activate virtual environment
function Enable-VirtualEnvironment {
    Write-Info "Activating virtual environment..."
    
    $activateScript = ".venv\Scripts\Activate.ps1"
    if (Test-Path $activateScript) {
        & $activateScript
        Write-Success "Virtual environment activated"
    } else {
        Write-Error "Could not find virtual environment activation script"
        exit 1
    }
}

# Upgrade pip
function Update-Pip {
    Write-Info "Upgrading pip..."
    python -m pip install --upgrade pip
    Write-Success "Pip upgraded"
}

# Install dependencies
function Install-Dependencies {
    Write-Info "Installing project dependencies..."
    
    if (Test-Path "requirements.txt") {
        pip install -r requirements.txt
        Write-Success "Dependencies installed from requirements.txt"
    } elseif (Test-Path "pyproject.toml") {
        pip install -e .
        Write-Success "Dependencies installed from pyproject.toml"
    } else {
        Write-Warning "No requirements.txt or pyproject.toml found. Installing basic dependencies..."
        pip install requests python-dotenv pytest
        Write-Success "Basic dependencies installed"
    }
}

# Install development dependencies
function Install-DevDependencies {
    Write-Info "Installing development dependencies..."
    pip install pytest pytest-cov black flake8 mypy
    Write-Success "Development dependencies installed"
}

# Create .env file from example
function New-EnvironmentFile {
    Write-Info "Setting up environment file..."
    
    if (-not (Test-Path ".env")) {
        if (Test-Path ".env.example") {
            Copy-Item ".env.example" ".env"
            Write-Success "Created .env file from .env.example"
        } else {
            $envContent = @"
# Public IP Checker Environment Variables
EXPECTED_IP=your_expected_ip_here
PUSHOVER_TOKEN=your_pushover_token_here
PUSHOVER_USER_KEY=your_pushover_user_key_here
"@
            $envContent | Out-File -FilePath ".env" -Encoding UTF8
            Write-Success "Created .env file with template variables"
        }
        
        Write-Warning "Please edit .env file and set your actual values:"
        Write-Warning "  - EXPECTED_IP: Your expected public IP address"
        Write-Warning "  - PUSHOVER_TOKEN: Your Pushover application token"
        Write-Warning "  - PUSHOVER_USER_KEY: Your Pushover user key"
    } else {
        Write-Warning ".env file already exists. Skipping creation."
    }
}

# Create logs directory
function New-LogsDirectory {
    Write-Info "Creating logs directory..."
    if (-not (Test-Path "logs")) {
        New-Item -ItemType Directory -Path "logs" | Out-Null
        New-Item -ItemType File -Path "logs\.gitkeep" | Out-Null
    }
    Write-Success "Logs directory created"
}

# Run initial tests
function Invoke-Tests {
    Write-Info "Running initial tests..."
    
    try {
        python -m pytest tests/ -v
        Write-Success "All tests passed!"
    } catch {
        Write-Warning "Some tests failed. Check the output above."
    }
}

# Clean up function
function Remove-BuildArtifacts {
    Write-Info "Cleaning up..."
    
    $itemsToRemove = @(
        ".venv",
        "__pycache__",
        "src\__pycache__",
        "tests\__pycache__",
        ".pytest_cache",
        "htmlcov",
        "*.egg-info"
    )
    
    foreach ($item in $itemsToRemove) {
        if (Test-Path $item) {
            Remove-Item -Recurse -Force $item
        }
    }
    
    Write-Success "Cleanup complete"
}

# Display usage information
function Show-Usage {
    Write-Info "Setup complete! Here's how to use the project:"
    Write-Host ""
    Write-Host "1. Activate the virtual environment:"
    Write-Host "   .venv\Scripts\Activate.ps1"
    Write-Host ""
    Write-Host "2. Edit the .env file with your actual values"
    Write-Host ""
    Write-Host "3. Run the IP checker:"
    Write-Host "   python src\main.py"
    Write-Host ""
    Write-Host "4. Run tests:"
    Write-Host "   python -m pytest tests\ -v"
    Write-Host ""
    Write-Host "5. Run with coverage:"
    Write-Host "   python -m pytest tests\ --cov=src --cov-report=html"
    Write-Host ""
    Write-Host "6. Format code:"
    Write-Host "   python -m black src\ tests\"
    Write-Host ""
    Write-Host "7. Check code style:"
    Write-Host "   python -m flake8 src\ tests\"
    Write-Host ""
}

# Main setup function
function Start-Setup {
    Write-Info "Starting Public IP Checker setup..."
    Write-Host ""
    
    # Change to script directory
    Set-Location (Split-Path -Parent $PSScriptRoot)
    
    $pythonCmd = Test-Python
    New-VirtualEnvironment -PythonCmd $pythonCmd
    Enable-VirtualEnvironment
    Update-Pip
    Install-Dependencies
    Install-DevDependencies
    New-EnvironmentFile
    New-LogsDirectory
    Invoke-Tests
    
    Write-Host ""
    Write-Success "Setup completed successfully!"
    Write-Host ""
    Show-Usage
}

# Main script logic
switch ($Action.ToLower()) {
    "clean" {
        Remove-BuildArtifacts
    }
    "test" {
        Enable-VirtualEnvironment
        Invoke-Tests
    }
    "dev" {
        Write-Info "Installing development dependencies only..."
        Enable-VirtualEnvironment
        Install-DevDependencies
    }
    default {
        Start-Setup
    }
}