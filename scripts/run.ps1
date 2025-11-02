# Public IP Checker Run Script for Windows PowerShell
# This script provides various ways to run the public IP checker application

param(
    [string]$Command = "run",
    [string]$Option = "",
    [string]$Value = ""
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

function Write-Header {
    param([string]$Message)
    Write-Host "[RUN] $Message" -ForegroundColor Cyan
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

# Check if virtual environment exists and is activated
function Test-VirtualEnvironment {
    if (-not (Test-Path ".venv")) {
        Write-Error "Virtual environment not found. Please run setup script first:"
        Write-Host "  .\scripts\setup.ps1"
        exit 1
    }
    
    # Check if we're in a virtual environment
    if (-not $env:VIRTUAL_ENV) {
        Write-Warning "Virtual environment not activated. Activating now..."
        $activateScript = ".venv\Scripts\Activate.ps1"
        if (Test-Path $activateScript) {
            & $activateScript
            Write-Success "Virtual environment activated"
        } else {
            Write-Error "Could not find virtual environment activation script"
            exit 1
        }
    }
}

# Check if .env file exists
function Test-EnvironmentFile {
    if (-not (Test-Path ".env")) {
        Write-Error ".env file not found. Please create it from the template:"
        Write-Host "  Copy-Item .env.example .env"
        Write-Host "  # Edit .env with your actual values"
        exit 1
    }
}

# Load environment variables from .env file
function Import-EnvironmentVariables {
    Write-Info "Loading environment variables..."
    if (Test-Path ".env") {
        Get-Content ".env" | ForEach-Object {
            if ($_ -match "^([^#].*)=(.*)$") {
                $name = $matches[1].Trim()
                $value = $matches[2].Trim()
                Set-Item -Path "env:$name" -Value $value
            }
        }
        Write-Success "Environment variables loaded"
    }
}

# Validate required environment variables
function Test-EnvironmentVariables {
    Write-Info "Validating environment variables..."
    
    $missingVars = @()
    
    if (-not $env:EXPECTED_IP) {
        $missingVars += "EXPECTED_IP"
    }
    
    if (-not $env:PUSHOVER_TOKEN) {
        $missingVars += "PUSHOVER_TOKEN"
    }
    
    if (-not $env:PUSHOVER_USER_KEY) {
        $missingVars += "PUSHOVER_USER_KEY"
    }
    
    if ($missingVars.Count -gt 0) {
        Write-Error "Missing required environment variables:"
        foreach ($var in $missingVars) {
            Write-Host "  - $var"
        }
        Write-Host ""
        Write-Host "Please edit your .env file and set these values."
        exit 1
    }
    
    Write-Success "Environment variables validated"
}

# Run the main application
function Start-Application {
    Write-Header "Starting Public IP Checker..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    Test-EnvironmentFile
    Import-EnvironmentVariables
    Test-EnvironmentVariables
    
    Write-Info "Running IP check..."
    try {
        python src\main.py
        Write-Success "IP check completed successfully"
    } catch {
        Write-Error "IP check failed: $_"
        exit 1
    }
}

# Run tests
function Start-Tests {
    Write-Header "Running tests..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    
    switch ($Option.ToLower()) {
        "coverage" {
            Write-Info "Running tests with coverage..."
            python -m pytest tests\ -v --cov=src --cov-report=html --cov-report=term
            Write-Success "Coverage report generated in htmlcov\"
        }
        "watch" {
            Write-Info "Running tests in watch mode..."
            if (Test-Command "ptw") {
                ptw tests\ -- -v
            } else {
                Write-Warning "pytest-watch not installed. Installing..."
                pip install pytest-watch
                ptw tests\ -- -v
            }
        }
        "specific" {
            if (-not $Value) {
                Write-Error "Please specify a test file or pattern"
                Write-Host "Usage: .\run.ps1 test specific test_check_ip.py"
                exit 1
            }
            Write-Info "Running specific tests: $Value"
            python -m pytest "tests\$Value" -v
        }
        default {
            Write-Info "Running all tests..."
            python -m pytest tests\ -v
        }
    }
}

# Check code quality
function Start-QualityChecks {
    Write-Header "Running code quality checks..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    
    $failed = $false
    
    # Code formatting check
    Write-Info "Checking code formatting with black..."
    try {
        python -m black --check src\ tests\
        Write-Success "Code formatting check passed"
    } catch {
        Write-Warning "Code formatting issues found. Run: python -m black src\ tests\"
        $failed = $true
    }
    
    # Linting check
    Write-Info "Running flake8 linting..."
    try {
        python -m flake8 src\ tests\
        Write-Success "Linting check passed"
    } catch {
        Write-Warning "Linting issues found"
        $failed = $true
    }
    
    # Type checking
    Write-Info "Running mypy type checking..."
    try {
        python -m mypy src\
        Write-Success "Type checking passed"
    } catch {
        Write-Warning "Type checking issues found"
        $failed = $true
    }
    
    if (-not $failed) {
        Write-Success "All quality checks passed!"
    } else {
        Write-Warning "Some quality checks failed. See output above."
        exit 1
    }
}

# Format code
function Format-Code {
    Write-Header "Formatting code..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    
    Write-Info "Formatting with black..."
    python -m black src\ tests\
    Write-Success "Code formatted"
}

# Development mode - run with auto-reload
function Start-Development {
    Write-Header "Running in development mode..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    Test-EnvironmentFile
    Import-EnvironmentVariables
    Test-EnvironmentVariables
    
    if (Test-Command "watchmedo") {
        Write-Info "Starting with file watching (auto-reload)..."
        watchmedo auto-restart --directory=src --pattern=*.py --recursive -- python src\main.py
    } else {
        Write-Warning "watchdog not installed. Installing..."
        pip install watchdog
        Write-Info "Starting with file watching (auto-reload)..."
        watchmedo auto-restart --directory=src --pattern=*.py --recursive -- python src\main.py
    }
}

# Run with debug logging
function Start-Debug {
    Write-Header "Running with debug logging..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    Test-EnvironmentFile
    
    # Set debug logging
    $env:LOG_LEVEL = "DEBUG"
    Import-EnvironmentVariables
    Test-EnvironmentVariables
    
    Write-Info "Running IP check with debug logging..."
    python src\main.py
}

# Dry run - check configuration without running
function Start-DryRun {
    Write-Header "Performing dry run (configuration check)..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    Test-VirtualEnvironment
    Test-EnvironmentFile
    Import-EnvironmentVariables
    Test-EnvironmentVariables
    
    Write-Info "Configuration check completed successfully"
    Write-Info "Expected IP: $env:EXPECTED_IP"
    Write-Info "Pushover Token: $($env:PUSHOVER_TOKEN.Substring(0, [Math]::Min(8, $env:PUSHOVER_TOKEN.Length)))..."
    Write-Info "Pushover User: $($env:PUSHOVER_USER_KEY.Substring(0, [Math]::Min(8, $env:PUSHOVER_USER_KEY.Length)))..."
    Write-Success "Ready to run!"
}

# Show logs
function Show-Logs {
    Write-Header "Showing application logs..."
    
    Set-Location (Split-Path -Parent $PSScriptRoot)
    
    $logFile = "logs\app.log"
    if (-not (Test-Path $logFile)) {
        $logFile = "app.log"
    }
    
    if (Test-Path $logFile) {
        switch ($Option.ToLower()) {
            "tail" {
                Write-Info "Tailing log file..."
                Get-Content $logFile -Wait
            }
            "error" {
                Write-Info "Showing error logs..."
                Get-Content $logFile | Select-String -Pattern "error|fail|exception" -CaseSensitive:$false | Select-Object -Last 20
            }
            default {
                Write-Info "Showing last 50 log entries..."
                Get-Content $logFile | Select-Object -Last 50
            }
        }
    } else {
        Write-Warning "Log file not found. Run the application first to generate logs."
    }
}

# Setup Windows Task Scheduler
function New-ScheduledTask {
    Write-Header "Setting up scheduled task..."
    
    $scriptPath = $PSCommandPath
    $projectPath = Split-Path -Parent $PSScriptRoot
    
    switch ($Option.ToLower()) {
        "hourly" {
            $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Hours 1) -RepetitionDuration ([TimeSpan]::MaxValue)
            $taskName = "PublicIPChecker_Hourly"
        }
        "daily" {
            $trigger = New-ScheduledTaskTrigger -Daily -At "09:00"
            $taskName = "PublicIPChecker_Daily"
        }
        "custom" {
            if (-not $Value) {
                Write-Error "Please specify schedule interval"
                Write-Host "Usage: .\run.ps1 schedule custom '1:00:00'  # Every hour"
                exit 1
            }
            $interval = [TimeSpan]::Parse($Value)
            $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval $interval -RepetitionDuration ([TimeSpan]::MaxValue)
            $taskName = "PublicIPChecker_Custom"
        }
        default {
            Write-Error "Invalid schedule option. Use: hourly, daily, or custom"
            exit 1
        }
    }
    
    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-ExecutionPolicy Bypass -File `"$scriptPath`" run" -WorkingDirectory $projectPath
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    
    Write-Info "Creating scheduled task: $taskName"
    Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Force
    Write-Success "Scheduled task created successfully"
    
    Write-Info "Task details:"
    Get-ScheduledTask -TaskName $taskName | Format-Table -AutoSize
}

# Show help
function Show-Help {
    Write-Host "Public IP Checker Run Script for Windows PowerShell"
    Write-Host ""
    Write-Host "Usage: .\run.ps1 [COMMAND] [OPTION] [VALUE]"
    Write-Host ""
    Write-Host "Commands:"
    Write-Host "  run                        Run the IP checker (default)"
    Write-Host "  test                       Run all tests"
    Write-Host "  test coverage              Run tests with coverage report"
    Write-Host "  test watch                 Run tests in watch mode"
    Write-Host "  test specific FILE         Run specific test file"
    Write-Host "  check                      Run code quality checks"
    Write-Host "  format                     Format code with black"
    Write-Host "  dev                        Run in development mode (auto-reload)"
    Write-Host "  debug                      Run with debug logging"
    Write-Host "  dry                        Dry run (check configuration only)"
    Write-Host "  logs                       Show application logs"
    Write-Host "  logs tail                  Tail log file"
    Write-Host "  logs error                 Show error logs only"
    Write-Host "  schedule hourly            Set up hourly scheduled task"
    Write-Host "  schedule daily             Set up daily scheduled task (9 AM)"
    Write-Host "  schedule custom INTERVAL   Set up custom scheduled task"
    Write-Host "  help                       Show this help message"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\run.ps1                      # Run IP checker"
    Write-Host "  .\run.ps1 test coverage        # Run tests with coverage"
    Write-Host "  .\run.ps1 dev                  # Run with auto-reload"
    Write-Host "  .\run.ps1 debug                # Run with debug logging"
    Write-Host "  .\run.ps1 schedule hourly      # Set up hourly checks"
    Write-Host "  .\run.ps1 logs tail            # Monitor logs in real-time"
    Write-Host ""
}

# Main script logic
switch ($Command.ToLower()) {
    "test" {
        Start-Tests
    }
    "check" {
        Start-QualityChecks
    }
    "format" {
        Format-Code
    }
    "dev" {
        Start-Development
    }
    "debug" {
        Start-Debug
    }
    "dry" {
        Start-DryRun
    }
    "logs" {
        Show-Logs
    }
    "schedule" {
        New-ScheduledTask
    }
    "help" {
        Show-Help
    }
    "run" {
        Start-Application
    }
    default {
        Start-Application
    }
}