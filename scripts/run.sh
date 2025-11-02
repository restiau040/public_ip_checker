#!/bin/bash

# Public IP Checker Run Script
# This script provides various ways to run the public IP checker application

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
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

print_header() {
    echo -e "${CYAN}[RUN]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if virtual environment exists and is activated
check_venv() {
    if [ ! -d ".venv" ]; then
        print_error "Virtual environment not found. Please run setup script first:"
        echo "  ./scripts/setup.sh"
        exit 1
    fi
    
    # Check if we're in a virtual environment
    if [ -z "$VIRTUAL_ENV" ]; then
        print_warning "Virtual environment not activated. Activating now..."
        if [ -f ".venv/bin/activate" ]; then
            source .venv/bin/activate
        elif [ -f ".venv/Scripts/activate" ]; then
            source .venv/Scripts/activate
        else
            print_error "Could not find virtual environment activation script"
            exit 1
        fi
        print_success "Virtual environment activated"
    fi
}

# Check if .env file exists
check_env_file() {
    if [ ! -f ".env" ]; then
        print_error ".env file not found. Please create it from the template:"
        echo "  cp .env.example .env"
        echo "  # Edit .env with your actual values"
        exit 1
    fi
}

# Load environment variables
load_env() {
    print_status "Loading environment variables..."
    if [ -f ".env" ]; then
        # Export variables from .env file
        set -a
        source .env
        set +a
        print_success "Environment variables loaded"
    fi
}

# Validate required environment variables
validate_env() {
    print_status "Validating environment variables..."
    
    local missing_vars=()
    
    if [ -z "$EXPECTED_IP" ]; then
        missing_vars+=("EXPECTED_IP")
    fi
    
    if [ -z "$PUSHOVER_TOKEN" ]; then
        missing_vars+=("PUSHOVER_TOKEN")
    fi
    
    if [ -z "$PUSHOVER_USER_KEY" ]; then
        missing_vars+=("PUSHOVER_USER_KEY")
    fi
    
    if [ ${#missing_vars[@]} -gt 0 ]; then
        print_error "Missing required environment variables:"
        for var in "${missing_vars[@]}"; do
            echo "  - $var"
        done
        echo ""
        echo "Please edit your .env file and set these values."
        exit 1
    fi
    
    print_success "Environment variables validated"
}

# Run the main application
run_app() {
    print_header "Starting Public IP Checker..."
    
    cd "$(dirname "$0")/.."
    check_venv
    check_env_file
    load_env
    validate_env
    
    print_status "Running IP check..."
    python src/main.py
    
    local exit_code=$?
    if [ $exit_code -eq 0 ]; then
        print_success "IP check completed successfully"
    else
        print_error "IP check failed with exit code $exit_code"
        exit $exit_code
    fi
}

# Run tests
run_tests() {
    print_header "Running tests..."
    
    cd "$(dirname "$0")/.."
    check_venv
    
    case "$1" in
        "coverage")
            print_status "Running tests with coverage..."
            python -m pytest tests/ -v --cov=src --cov-report=html --cov-report=term
            print_success "Coverage report generated in htmlcov/"
            ;;
        "watch")
            print_status "Running tests in watch mode..."
            if command_exists pytest-watch; then
                ptw tests/ -- -v
            else
                print_warning "pytest-watch not installed. Installing..."
                pip install pytest-watch
                ptw tests/ -- -v
            fi
            ;;
        "specific")
            if [ -z "$2" ]; then
                print_error "Please specify a test file or pattern"
                echo "Usage: $0 test specific test_check_ip.py"
                exit 1
            fi
            print_status "Running specific tests: $2"
            python -m pytest "tests/$2" -v
            ;;
        *)
            print_status "Running all tests..."
            python -m pytest tests/ -v
            ;;
    esac
}

# Check code quality
run_quality_checks() {
    print_header "Running code quality checks..."
    
    cd "$(dirname "$0")/.."
    check_venv
    
    local failed=0
    
    # Code formatting check
    print_status "Checking code formatting with black..."
    if python -m black --check src/ tests/; then
        print_success "Code formatting check passed"
    else
        print_warning "Code formatting issues found. Run: python -m black src/ tests/"
        failed=1
    fi
    
    # Linting check
    print_status "Running flake8 linting..."
    if python -m flake8 src/ tests/; then
        print_success "Linting check passed"
    else
        print_warning "Linting issues found"
        failed=1
    fi
    
    # Type checking
    print_status "Running mypy type checking..."
    if python -m mypy src/; then
        print_success "Type checking passed"
    else
        print_warning "Type checking issues found"
        failed=1
    fi
    
    if [ $failed -eq 0 ]; then
        print_success "All quality checks passed!"
    else
        print_warning "Some quality checks failed. See output above."
        exit 1
    fi
}

# Format code
format_code() {
    print_header "Formatting code..."
    
    cd "$(dirname "$0")/.."
    check_venv
    
    print_status "Formatting with black..."
    python -m black src/ tests/
    print_success "Code formatted"
}

# Development mode - run with auto-reload
run_dev() {
    print_header "Running in development mode..."
    
    cd "$(dirname "$0")/.."
    check_venv
    check_env_file
    load_env
    validate_env
    
    if command_exists watchdog; then
        print_status "Starting with file watching (auto-reload)..."
        watchmedo auto-restart --directory=src --pattern=*.py --recursive -- python src/main.py
    else
        print_warning "watchdog not installed. Installing..."
        pip install watchdog
        print_status "Starting with file watching (auto-reload)..."
        watchmedo auto-restart --directory=src --pattern=*.py --recursive -- python src/main.py
    fi
}

# Run with debug logging
run_debug() {
    print_header "Running with debug logging..."
    
    cd "$(dirname "$0")/.."
    check_venv
    check_env_file
    
    # Set debug logging
    export LOG_LEVEL=DEBUG
    load_env
    validate_env
    
    print_status "Running IP check with debug logging..."
    python src/main.py
}

# Dry run - check configuration without running
run_dry() {
    print_header "Performing dry run (configuration check)..."
    
    cd "$(dirname "$0")/.."
    check_venv
    check_env_file
    load_env
    validate_env
    
    print_status "Configuration check completed successfully"
    print_status "Expected IP: $EXPECTED_IP"
    print_status "Pushover Token: ${PUSHOVER_TOKEN:0:8}..."
    print_status "Pushover User: ${PUSHOVER_USER_KEY:0:8}..."
    print_success "Ready to run!"
}

# Show logs
show_logs() {
    print_header "Showing application logs..."
    
    cd "$(dirname "$0")/.."
    
    local log_file="logs/app.log"
    if [ ! -f "$log_file" ]; then
        log_file="app.log"
    fi
    
    if [ -f "$log_file" ]; then
        case "$1" in
            "tail")
                print_status "Tailing log file..."
                tail -f "$log_file"
                ;;
            "error")
                print_status "Showing error logs..."
                grep -i "error\|fail\|exception" "$log_file" | tail -20
                ;;
            *)
                print_status "Showing last 50 log entries..."
                tail -50 "$log_file"
                ;;
        esac
    else
        print_warning "Log file not found. Run the application first to generate logs."
    fi
}

# Schedule with cron
setup_cron() {
    print_header "Setting up cron job..."
    
    local script_path="$(cd "$(dirname "$0")" && pwd)/run.sh"
    local project_path="$(cd "$(dirname "$0")/.." && pwd)"
    
    case "$1" in
        "hourly")
            local cron_line="0 * * * * cd $project_path && $script_path run"
            ;;
        "daily")
            local cron_line="0 9 * * * cd $project_path && $script_path run"
            ;;
        "custom")
            if [ -z "$2" ]; then
                print_error "Please specify cron schedule"
                echo "Usage: $0 cron custom '0 */6 * * *'  # Every 6 hours"
                exit 1
            fi
            local cron_line="$2 cd $project_path && $script_path run"
            ;;
        *)
            print_error "Invalid cron option. Use: hourly, daily, or custom"
            exit 1
            ;;
    esac
    
    print_status "Adding cron job: $cron_line"
    (crontab -l 2>/dev/null; echo "$cron_line") | crontab -
    print_success "Cron job added successfully"
    print_status "Current crontab:"
    crontab -l
}

# Show help
show_help() {
    echo "Public IP Checker Run Script"
    echo ""
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo ""
    echo "Commands:"
    echo "  run                    Run the IP checker (default)"
    echo "  test                   Run all tests"
    echo "  test coverage          Run tests with coverage report"
    echo "  test watch             Run tests in watch mode"
    echo "  test specific FILE     Run specific test file"
    echo "  check                  Run code quality checks"
    echo "  format                 Format code with black"
    echo "  dev                    Run in development mode (auto-reload)"
    echo "  debug                  Run with debug logging"
    echo "  dry                    Dry run (check configuration only)"
    echo "  logs                   Show application logs"
    echo "  logs tail              Tail log file"
    echo "  logs error             Show error logs only"
    echo "  cron hourly            Set up hourly cron job"
    echo "  cron daily             Set up daily cron job (9 AM)"
    echo "  cron custom 'SCHEDULE' Set up custom cron job"
    echo "  help                   Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                     # Run IP checker"
    echo "  $0 test coverage       # Run tests with coverage"
    echo "  $0 dev                 # Run with auto-reload"
    echo "  $0 debug               # Run with debug logging"
    echo "  $0 cron hourly         # Set up hourly checks"
    echo "  $0 logs tail           # Monitor logs in real-time"
    echo ""
}

# Main script logic
case "$1" in
    "test")
        run_tests "$2" "$3"
        ;;
    "check")
        run_quality_checks
        ;;
    "format")
        format_code
        ;;
    "dev")
        run_dev
        ;;
    "debug")
        run_debug
        ;;
    "dry")
        run_dry
        ;;
    "logs")
        show_logs "$2"
        ;;
    "cron")
        setup_cron "$2" "$3"
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    "run"|"")
        run_app
        ;;
    *)
        print_error "Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac
