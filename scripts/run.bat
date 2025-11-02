@echo off
REM Public IP Checker Run Script for Windows Command Prompt
REM This script provides basic ways to run the public IP checker application

setlocal enabledelayedexpansion

set "COMMAND=%~1"
set "OPTION=%~2"

if "%COMMAND%"=="" set "COMMAND=run"

echo [INFO] Public IP Checker Run Script
echo.

REM Change to project root directory
cd /d "%~dp0\.."

REM Check if virtual environment exists
if not exist ".venv" (
    echo [ERROR] Virtual environment not found. Please run setup script first:
    echo   scripts\setup.bat
    pause
    exit /b 1
)

REM Activate virtual environment
echo [INFO] Activating virtual environment...
call .venv\Scripts\activate.bat
if errorlevel 1 (
    echo [ERROR] Failed to activate virtual environment
    pause
    exit /b 1
)

REM Check if .env file exists
if not exist ".env" (
    echo [ERROR] .env file not found. Please create it from the template:
    echo   copy .env.example .env
    echo   REM Edit .env with your actual values
    pause
    exit /b 1
)

REM Main command processing
if /i "%COMMAND%"=="run" goto :run_app
if /i "%COMMAND%"=="test" goto :run_tests
if /i "%COMMAND%"=="check" goto :run_quality_checks
if /i "%COMMAND%"=="format" goto :format_code
if /i "%COMMAND%"=="debug" goto :run_debug
if /i "%COMMAND%"=="dry" goto :run_dry
if /i "%COMMAND%"=="logs" goto :show_logs
if /i "%COMMAND%"=="help" goto :show_help

echo [ERROR] Unknown command: %COMMAND%
echo.
goto :show_help

:run_app
echo [INFO] Running Public IP Checker...
python src\main.py
if errorlevel 1 (
    echo [ERROR] IP check failed
    pause
    exit /b 1
) else (
    echo [SUCCESS] IP check completed successfully
)
goto :end

:run_tests
echo [INFO] Running tests...
if /i "%OPTION%"=="coverage" (
    echo [INFO] Running tests with coverage...
    python -m pytest tests\ -v --cov=src --cov-report=html --cov-report=term
    echo [SUCCESS] Coverage report generated in htmlcov\
) else if /i "%OPTION%"=="specific" (
    if "%~3"=="" (
        echo [ERROR] Please specify a test file
        echo Usage: %0 test specific test_check_ip.py
        pause
        exit /b 1
    )
    echo [INFO] Running specific tests: %~3
    python -m pytest "tests\%~3" -v
) else (
    echo [INFO] Running all tests...
    python -m pytest tests\ -v
)
goto :end

:run_quality_checks
echo [INFO] Running code quality checks...

echo [INFO] Checking code formatting with black...
python -m black --check src\ tests\
if errorlevel 1 (
    echo [WARNING] Code formatting issues found. Run: python -m black src\ tests\
    set "failed=1"
) else (
    echo [SUCCESS] Code formatting check passed
)

echo [INFO] Running flake8 linting...
python -m flake8 src\ tests\
if errorlevel 1 (
    echo [WARNING] Linting issues found
    set "failed=1"
) else (
    echo [SUCCESS] Linting check passed
)

if defined failed (
    echo [WARNING] Some quality checks failed. See output above.
    pause
    exit /b 1
) else (
    echo [SUCCESS] All quality checks passed!
)
goto :end

:format_code
echo [INFO] Formatting code...
python -m black src\ tests\
echo [SUCCESS] Code formatted
goto :end

:run_debug
echo [INFO] Running with debug logging...
set "LOG_LEVEL=DEBUG"
python src\main.py
goto :end

:run_dry
echo [INFO] Performing dry run (configuration check)...

REM Check if required environment variables would be set
python -c "
import os
from dotenv import load_dotenv
load_dotenv()

missing = []
if not os.environ.get('EXPECTED_IP'):
    missing.append('EXPECTED_IP')
if not os.environ.get('PUSHOVER_TOKEN'):
    missing.append('PUSHOVER_TOKEN')
if not os.environ.get('PUSHOVER_USER_KEY'):
    missing.append('PUSHOVER_USER_KEY')

if missing:
    print('[ERROR] Missing required environment variables:')
    for var in missing:
        print(f'  - {var}')
    print()
    print('Please edit your .env file and set these values.')
    exit(1)
else:
    print('[SUCCESS] Configuration check completed successfully')
    print(f'[INFO] Expected IP: {os.environ.get(\"EXPECTED_IP\")}')
    token = os.environ.get('PUSHOVER_TOKEN', '')
    user = os.environ.get('PUSHOVER_USER_KEY', '')
    print(f'[INFO] Pushover Token: {token[:8]}...')
    print(f'[INFO] Pushover User: {user[:8]}...')
    print('[SUCCESS] Ready to run!')
"
goto :end

:show_logs
echo [INFO] Showing application logs...

set "log_file=logs\app.log"
if not exist "%log_file%" set "log_file=app.log"

if exist "%log_file%" (
    if /i "%OPTION%"=="tail" (
        echo [INFO] Showing last 20 lines of log file...
        powershell -Command "Get-Content '%log_file%' | Select-Object -Last 20"
    ) else if /i "%OPTION%"=="error" (
        echo [INFO] Showing error logs...
        findstr /i "error fail exception" "%log_file%" | more
    ) else (
        echo [INFO] Showing last 50 log entries...
        powershell -Command "Get-Content '%log_file%' | Select-Object -Last 50"
    )
) else (
    echo [WARNING] Log file not found. Run the application first to generate logs.
)
goto :end

:show_help
echo Public IP Checker Run Script for Windows
echo.
echo Usage: %0 [COMMAND] [OPTION]
echo.
echo Commands:
echo   run                    Run the IP checker (default)
echo   test                   Run all tests
echo   test coverage          Run tests with coverage report
echo   test specific FILE     Run specific test file
echo   check                  Run code quality checks
echo   format                 Format code with black
echo   debug                  Run with debug logging
echo   dry                    Dry run (check configuration only)
echo   logs                   Show application logs
echo   logs tail              Show last 20 log lines
echo   logs error             Show error logs only
echo   help                   Show this help message
echo.
echo Examples:
echo   %0                     # Run IP checker
echo   %0 test coverage       # Run tests with coverage
echo   %0 debug               # Run with debug logging
echo   %0 logs tail           # Show recent logs
echo.
goto :end

:end
echo.
pause