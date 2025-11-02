#!/bin/bash

# Public IP Checker Setup Script
# This script sets up the development environment for the public IP checker project

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if Python 3 is installed
check_python() {
    print_status "Checking Python installation..."
    
    if command_exists python3; then
        PYTHON_CMD="python3"
    elif command_exists python; then
        PYTHON_CMD="python"
    else
        print_error "Python 3 is not installed. Please install Python 3.8 or higher."
        exit 1
    fi
    
    # Check Python version
    PYTHON_VERSION=$($PYTHON_CMD --version 2>&1 | cut -d' ' -f2)
    PYTHON_MAJOR=$(echo $PYTHON_VERSION | cut -d'.' -f1)
    PYTHON_MINOR=$(echo $PYTHON_VERSION | cut -d'.' -f2)
    
    if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 8 ]); then
        print_error "Python 3.8 or higher is required. Found: $PYTHON_VERSION"
        exit 1
    fi
    
    print_success "Python $PYTHON_VERSION found"
}

# Create virtual environment
create_venv() {
    print_status "Creating virtual environment..."
    
    if [ -d ".venv" ]; then
        print_warning "Virtual environment already exists. Removing old one..."
        rm -rf .venv
    fi
    
    $PYTHON_CMD -m venv .venv
    print_success "Virtual environment created"
}

# Activate virtual environment
activate_venv() {
    print_status "Activating virtual environment..."
    
    if [ -f ".venv/bin/activate" ]; then
        source .venv/bin/activate
    elif [ -f ".venv/Scripts/activate" ]; then
        source .venv/Scripts/activate
    else
        print_error "Could not find virtual environment activation script"
        exit 1
    fi
    
    print_success "Virtual environment activated"
}

# Upgrade pip
upgrade_pip() {
    print_status "Upgrading pip..."
    pip install --upgrade pip
    print_success "Pip upgraded"
}

# Install dependencies
install_dependencies() {
    print_status "Installing project dependencies..."
    
    if [ -f "requirements.txt" ]; then
        pip install -r requirements.txt
        print_success "Dependencies installed from requirements.txt"
    elif [ -f "pyproject.toml" ]; then
        pip install -e .
        print_success "Dependencies installed from pyproject.toml"
    else
        print_warning "No requirements.txt or pyproject.toml found. Installing basic dependencies..."
        pip install requests python-dotenv pytest
        print_success "Basic dependencies installed"
    fi
}

# Install development dependencies
install_dev_dependencies() {
    print_status "Installing development dependencies..."
    pip install pytest pytest-cov black flake8 mypy
    print_success "Development dependencies installed"
}

# Create .env file from example
create_env_file() {
    print_status "Setting up environment file..."
    
    if [ ! -f ".env" ]; then
        if [ -f ".env.example" ]; then
            cp .env.example .env
            print_success "Created .env file from .env.example"
        else
            cat > .env << EOF
# Public IP Checker Environment Variables
EXPECTED_IP=your_expected_ip_here
PUSHOVER_TOKEN=your_pushover_token_here
PUSHOVER_USER_KEY=your_pushover_user_key_here
EOF
            print_success "Created .env file with template variables"
        fi
        
        print_warning "Please edit .env file and set your actual values:"
        print_warning "  - EXPECTED_IP: Your expected public IP address"
        print_warning "  - PUSHOVER_TOKEN: Your Pushover application token"
        print_warning "  - PUSHOVER_USER_KEY: Your Pushover user key"
    else
        print_warning ".env file already exists. Skipping creation."
    fi
}

# Create logs directory
create_logs_dir() {
    print_status "Creating logs directory..."
    mkdir -p logs
    touch logs/.gitkeep
    print_success "Logs directory created"
}

# Set up git hooks (optional)
setup_git_hooks() {
    if [ -d ".git" ]; then
        print_status "Setting up git pre-commit hook..."
        
        mkdir -p .git/hooks
        
        cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash
# Pre-commit hook to run tests and linting

echo "Running tests..."
python -m pytest tests/ -v

if [ $? -ne 0 ]; then
    echo "Tests failed. Commit aborted."
    exit 1
fi

echo "Running code formatting check..."
python -m black --check src/ tests/

if [ $? -ne 0 ]; then
    echo "Code formatting issues found. Run 'black src/ tests/' to fix."
    exit 1
fi

echo "All checks passed!"
EOF
        
        chmod +x .git/hooks/pre-commit
        print_success "Git pre-commit hook installed"
    else
        print_warning "Not a git repository. Skipping git hooks setup."
    fi
}

# Run initial tests
run_tests() {
    print_status "Running initial tests..."
    
    if python -m pytest tests/ -v; then
        print_success "All tests passed!"
    else
        print_warning "Some tests failed. Check the output above."
    fi
}

# Display usage information
show_usage() {
    print_status "Setup complete! Here's how to use the project:"
    echo ""
    echo "1. Activate the virtual environment:"
    echo "   source .venv/bin/activate  # On Linux/Mac"
    echo "   .venv\\Scripts\\activate     # On Windows"
    echo ""
    echo "2. Edit the .env file with your actual values"
    echo ""
    echo "3. Run the IP checker:"
    echo "   python src/main.py"
    echo ""
    echo "4. Run tests:"
    echo "   python -m pytest tests/ -v"
    echo ""
    echo "5. Run with coverage:"
    echo "   python -m pytest tests/ --cov=src --cov-report=html"
    echo ""
    echo "6. Format code:"
    echo "   python -m black src/ tests/"
    echo ""
    echo "7. Check code style:"
    echo "   python -m flake8 src/ tests/"
    echo ""
}

# Main setup function
main() {
    print_status "Starting Public IP Checker setup..."
    echo ""
    
    # Change to script directory
    cd "$(dirname "$0")/.."
    
    check_python
    create_venv
    activate_venv
    upgrade_pip
    install_dependencies
    install_dev_dependencies
    create_env_file
    create_logs_dir
    setup_git_hooks
    run_tests
    
    echo ""
    print_success "Setup completed successfully!"
    echo ""
    show_usage
}

# Handle command line arguments
case "$1" in
    "clean")
        print_status "Cleaning up..."
        rm -rf .venv
        rm -rf __pycache__
        rm -rf src/__pycache__
        rm -rf tests/__pycache__
        rm -rf .pytest_cache
        rm -rf htmlcov
        rm -rf *.egg-info
        print_success "Cleanup complete"
        ;;
    "test")
        activate_venv
        run_tests
        ;;
    "dev")
        print_status "Installing development dependencies only..."
        activate_venv
        install_dev_dependencies
        ;;
    *)
        main
        ;;
esac
