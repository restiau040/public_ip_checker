@echo off
REM Public IP Checker Setup Script for Windows Command Prompt
REM This script sets up the development environment for the public IP checker project

setlocal enabledelayedexpansion

echo [INFO] Starting Public IP Checker setup...
echo.

REM Change to project root directory
cd /d "%~dp0\.."

REM Check if Python is installed
echo [INFO] Checking Python installation...
python --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Python is not installed or not in PATH. Please install Python 3.8 or higher.
    pause
    exit /b 1
)

for /f "tokens=2" %%i in ('python --version 2^>^&1') do set PYTHON_VERSION=%%i
echo [SUCCESS] Python !PYTHON_VERSION! found

REM Create virtual environment
echo [INFO] Creating virtual environment...
if exist ".venv" (
    echo [WARNING] Virtual environment already exists. Removing old one...
    rmdir /s /q ".venv"
)

python -m venv .venv
if errorlevel 1 (
    echo [ERROR] Failed to create virtual environment
    pause
    exit /b 1
)
echo [SUCCESS] Virtual environment created

REM Activate virtual environment
echo [INFO] Activating virtual environment...
call .venv\Scripts\activate.bat
if errorlevel 1 (
    echo [ERROR] Failed to activate virtual environment
    pause
    exit /b 1
)
echo [SUCCESS] Virtual environment activated

REM Upgrade pip
echo [INFO] Upgrading pip...
python -m pip install --upgrade pip
echo [SUCCESS] Pip upgraded

REM Install dependencies
echo [INFO] Installing project dependencies...
if exist "requirements.txt" (
    pip install -r requirements.txt
    echo [SUCCESS] Dependencies installed from requirements.txt
) else if exist "pyproject.toml" (
    pip install -e .
    echo [SUCCESS] Dependencies installed from pyproject.toml
) else (
    echo [WARNING] No requirements.txt or pyproject.toml found. Installing basic dependencies...
    pip install requests python-dotenv pytest
    echo [SUCCESS] Basic dependencies installed
)

REM Install development dependencies
echo [INFO] Installing development dependencies...
pip install pytest pytest-cov black flake8 mypy
echo [SUCCESS] Development dependencies installed

REM Create .env file
echo [INFO] Setting up environment file...
if not exist ".env" (
    if exist ".env.example" (
        copy ".env.example" ".env" >nul
        echo [SUCCESS] Created .env file from .env.example
    ) else (
        echo # Public IP Checker Environment Variables > .env
        echo EXPECTED_IP=your_expected_ip_here >> .env
        echo PUSHOVER_TOKEN=your_pushover_token_here >> .env
        echo PUSHOVER_USER_KEY=your_pushover_user_key_here >> .env
        echo [SUCCESS] Created .env file with template variables
    )
    echo [WARNING] Please edit .env file and set your actual values:
    echo [WARNING]   - EXPECTED_IP: Your expected public IP address
    echo [WARNING]   - PUSHOVER_TOKEN: Your Pushover application token
    echo [WARNING]   - PUSHOVER_USER_KEY: Your Pushover user key
) else (
    echo [WARNING] .env file already exists. Skipping creation.
)

REM Create logs directory
echo [INFO] Creating logs directory...
if not exist "logs" mkdir logs
if not exist "logs\.gitkeep" echo. > logs\.gitkeep
echo [SUCCESS] Logs directory created

REM Run tests
echo [INFO] Running initial tests...
python -m pytest tests/ -v
if errorlevel 1 (
    echo [WARNING] Some tests failed. Check the output above.
) else (
    echo [SUCCESS] All tests passed!
)

echo.
echo [SUCCESS] Setup completed successfully!
echo.
echo Setup complete! Here's how to use the project:
echo.
echo 1. Activate the virtual environment:
echo    .venv\Scripts\activate.bat
echo.
echo 2. Edit the .env file with your actual values
echo.
echo 3. Run the IP checker:
echo    python src\main.py
echo.
echo 4. Run tests:
echo    python -m pytest tests\ -v
echo.
echo 5. Run with coverage:
echo    python -m pytest tests\ --cov=src --cov-report=html
echo.
echo 6. Format code:
echo    python -m black src\ tests\
echo.

pause