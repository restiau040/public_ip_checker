# Public IP Checker

A Python application that monitors your public IP address and sends notifications when it changes.

## Features

- 🌐 Monitors your public IP address using multiple reliable services
- 📱 Sends push notifications via Pushover when IP changes
- 🔄 Automatic fallback between different IP checking services
- 📋 Comprehensive logging
- 🧪 Full test coverage
- 🐳 Docker support

## Quick Start

### Option 1: Automated Setup (Recommended)

Choose the setup script for your operating system:

**Windows PowerShell:**
```powershell
.\scripts\setup.ps1
```

**Windows Command Prompt:**
```cmd
scripts\setup.bat
```

**Linux/Mac:**
```bash
./scripts/setup.sh
```

### Option 2: Manual Setup

1. **Create virtual environment:**
   ```bash
   python -m venv .venv
   source .venv/bin/activate  # Linux/Mac
   .venv\Scripts\activate     # Windows
   ```

2. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

3. **Set up environment variables:**
   ```bash
   cp .env.example .env
   # Edit .env with your actual values
   ```

## Configuration

Create a `.env` file with the following variables:

```env
# Your expected public IP address
EXPECTED_IP=192.168.1.100

# Pushover notification credentials (get from https://pushover.net/)
PUSHOVER_TOKEN=your_pushover_application_token
PUSHOVER_USER_KEY=your_pushover_user_key

# Optional: Log level
LOG_LEVEL=INFO
```

### Getting Pushover Credentials

1. Sign up at [Pushover.net](https://pushover.net/)
2. Create a new application to get your `PUSHOVER_TOKEN`
3. Your `PUSHOVER_USER_KEY` is available on your dashboard

## Usage

### Quick Run (Recommended)

Use the run scripts for the easiest experience:

**Windows PowerShell:**
```powershell
.\scripts\run.ps1           # Run IP checker
.\scripts\run.ps1 test      # Run tests
.\scripts\run.ps1 dry       # Check configuration
.\scripts\run.ps1 help      # Show all options
```

**Windows Command Prompt:**
```cmd
scripts\run.bat             # Run IP checker
scripts\run.bat test        # Run tests
scripts\run.bat help        # Show all options
```

**Linux/Mac:**
```bash
./scripts/run.sh            # Run IP checker
./scripts/run.sh test       # Run tests
./scripts/run.sh dry        # Check configuration
./scripts/run.sh help       # Show all options
```

### Manual Running

```bash
# Activate virtual environment
source .venv/bin/activate  # Linux/Mac
.venv\Scripts\activate     # Windows

# Run the IP checker
python src/main.py
```

### Running Tests

```bash
# Using run scripts (recommended)
./scripts/run.sh test               # Linux/Mac
.\scripts\run.ps1 test              # Windows PowerShell
scripts\run.bat test                # Windows CMD

# With coverage
./scripts/run.sh test coverage      # Linux/Mac
.\scripts\run.ps1 test coverage     # Windows PowerShell
scripts\run.bat test coverage       # Windows CMD

# Manual
python -m pytest tests/ -v
python -m pytest tests/ --cov=src --cov-report=html

# Open coverage report
open htmlcov/index.html  # Mac
start htmlcov/index.html # Windows
```

### Code Quality

```bash
# Using run scripts (recommended)
./scripts/run.sh check              # Linux/Mac
.\scripts\run.ps1 check             # Windows PowerShell
scripts\run.bat check               # Windows CMD

# Format code
./scripts/run.sh format             # Linux/Mac
.\scripts\run.ps1 format            # Windows PowerShell
scripts\run.bat format              # Windows CMD

# Manual commands
python -m black src/ tests/
python -m flake8 src/ tests/
python -m mypy src/
```

### Development Mode

```bash
# Run with auto-reload on file changes
./scripts/run.sh dev                # Linux/Mac
.\scripts\run.ps1 dev               # Windows PowerShell

# Run with debug logging
./scripts/run.sh debug              # Linux/Mac
.\scripts\run.ps1 debug             # Windows PowerShell

# Check configuration without running
./scripts/run.sh dry                # Linux/Mac
.\scripts\run.ps1 dry               # Windows PowerShell
```

### Viewing Logs

```bash
# Show recent logs
./scripts/run.sh logs               # Linux/Mac
.\scripts\run.ps1 logs              # Windows PowerShell

# Monitor logs in real-time
./scripts/run.sh logs tail          # Linux/Mac
.\scripts\run.ps1 logs tail         # Windows PowerShell

# Show only error logs
./scripts/run.sh logs error         # Linux/Mac
.\scripts\run.ps1 logs error        # Windows PowerShell
```

### Scheduling (Automated Runs)

**Linux/Mac (Cron):**
```bash
# Set up hourly checks
./scripts/run.sh cron hourly

# Set up daily checks (9 AM)
./scripts/run.sh cron daily

# Custom schedule (every 6 hours)
./scripts/run.sh cron custom "0 */6 * * *"
```

**Windows (Task Scheduler):**
```powershell
# Set up hourly checks
.\scripts\run.ps1 schedule hourly

# Set up daily checks (9 AM)
.\scripts\run.ps1 schedule daily

# Custom schedule (every hour)
.\scripts\run.ps1 schedule custom "1:00:00"
```

## Docker Support

### Quick Docker Usage

**Using Docker Hub (Recommended):**
```bash
# Pull and run directly from Docker Hub
docker run --rm --env-file .env restiau/public-ip-checker:latest

# Run with volume mounting for logs
docker run --rm --env-file .env -v $(pwd)/logs:/app/logs restiau/public-ip-checker:latest

# Run scheduled (every hour)
docker run -d --name ip-checker \
  --restart unless-stopped \
  --env-file .env \
  -v $(pwd)/logs:/app/logs \
  restiau/public-ip-checker:latest \
  sh -c "while true; do python src/main.py; sleep 3600; done"
```

**Build locally:**
```bash
# Build the image
docker build -t public-ip-checker:latest .

# Run once
docker run --rm --env-file .env public-ip-checker:latest
```

**Using Docker Compose (Recommended):**
```bash
# Using Docker Hub image (no build required)
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services  
docker-compose down
```

### Docker Hub Repository

**Available at:** [restiau/public-ip-checker](https://hub.docker.com/r/restiau/public-ip-checker)

**Pull commands:**
```bash
# Pull latest version
docker pull restiau/public-ip-checker:latest

# Pull specific version
docker pull restiau/public-ip-checker:v1.0.0
```

### Building the Image

```bash
# Basic build
docker build -t public-ip-checker:latest .

# Build with specific tag
docker build -t public-ip-checker:v1.0.0 .

# Build for multiple platforms
docker buildx build --platform linux/amd64,linux/arm64 -t public-ip-checker:latest .
```

### Running with Docker

**Environment Variables:**
```bash
# Run with environment variables
docker run --rm \
  -e EXPECTED_IP=192.168.1.100 \
  -e PUSHOVER_TOKEN=your_token \
  -e PUSHOVER_USER_KEY=your_key \
  public-ip-checker:latest

# Run with .env file
docker run --rm --env-file .env public-ip-checker:latest

# Run with volume for persistent logs
docker run --rm \
  --env-file .env \
  -v $(pwd)/logs:/app/logs \
  public-ip-checker:latest
```

**Scheduled Execution:**
```bash
# Run every hour using Docker
docker run -d \
  --name ip-checker-hourly \
  --restart unless-stopped \
  --env-file .env \
  -v $(pwd)/logs:/app/logs \
  public-ip-checker:latest \
  sh -c "while true; do python src/main.py; sleep 3600; done"

# Stop scheduled container
docker stop ip-checker-hourly && docker rm ip-checker-hourly
```

### Using Docker Compose

**Development Environment:**
```bash
# Start all services in development mode
docker-compose up

# Start in background
docker-compose up -d

# View logs
docker-compose logs -f public-ip-checker

# Stop services
docker-compose down
```

**Production Environment:**
```bash
# Use production compose file
docker-compose -f docker-compose.prod.yml up -d

# Scale if needed
docker-compose -f docker-compose.prod.yml up -d --scale public-ip-checker=2
```

### Docker Helper Script

Use the provided helper script for common Docker operations:

```bash
# Make script executable (Linux/Mac)
chmod +x scripts/docker.sh

# Build image
./scripts/docker.sh build

# Run container once  
./scripts/docker.sh run

# Start with restart policy
./scripts/docker.sh start

# View logs
./scripts/docker.sh logs-follow

# Stop container
./scripts/docker.sh stop

# Clean up
./scripts/docker.sh clean

# Docker Compose operations
./scripts/docker.sh compose-up
./scripts/docker.sh compose-down
./scripts/docker.sh compose-logs
```

### Container Management

**Health Checks:**
```bash
# Check container health
docker inspect public-ip-checker --format='{{json .State.Health}}'

# View health check logs
docker logs public-ip-checker | grep -i health
```

**Resource Monitoring:**
```bash
# Monitor resource usage
docker stats public-ip-checker

# View container processes
docker exec public-ip-checker ps aux
```

### Publishing to Docker Hub

**Using the helper scripts:**
```bash
# Build and publish new release
.\scripts\docker-hub.ps1 release 1.0.1    # Windows
./scripts/docker-hub.sh release 1.0.1     # Linux/Mac

# Push latest tag only
.\scripts\docker-hub.ps1 latest           # Windows
./scripts/docker-hub.sh latest            # Linux/Mac

# Show repository info
.\scripts\docker-hub.ps1 info             # Windows
./scripts/docker-hub.sh info              # Linux/Mac
```

**Manual publishing:**
```bash
# Login to Docker Hub
docker login

# Tag image
docker tag public-ip-checker:latest restiau/public-ip-checker:latest
docker tag public-ip-checker:latest restiau/public-ip-checker:v1.0.0

# Push to Docker Hub
docker push restiau/public-ip-checker:latest
docker push restiau/public-ip-checker:v1.0.0
```

### Production Deployment

**With Docker Swarm:**
```bash
# Initialize swarm (if not already done)
docker swarm init

# Deploy stack
docker stack deploy -c docker-compose.prod.yml ip-checker

# View services
docker stack services ip-checker

# Remove stack
docker stack rm ip-checker
```

**With Kubernetes:**
```bash
# Create namespace
kubectl create namespace ip-checker

# Create secret for environment variables
kubectl create secret generic ip-checker-env \
  --from-env-file=.env \
  --namespace=ip-checker

# Apply deployment (create deployment.yaml first)
kubectl apply -f k8s/deployment.yaml
```
```

## Project Structure

```
public_ip_checker/
├── src/                    # Source code
│   ├── main.py            # Application entry point
│   ├── check_ip.py        # IP checking logic
│   ├── notifier.py        # Notification handling
│   ├── log.py             # Logging configuration
│   └── constants.py       # Application constants
├── tests/                  # Test suite
│   ├── test_check_ip.py   # IP checker tests
│   └── test_notifier.py   # Notifier tests
├── scripts/               # Setup and utility scripts
│   ├── setup.sh           # Linux/Mac setup script
│   ├── setup.ps1          # Windows PowerShell setup script
│   ├── setup.bat          # Windows batch setup script
│   └── run.sh             # Run script
├── config/                # Configuration files
├── logs/                  # Log files directory
├── Dockerfile             # Docker configuration
├── docker-compose.yml     # Docker Compose configuration
├── requirements.txt       # Python dependencies
├── pyproject.toml         # Project configuration
└── .env.example           # Environment variables template
```

## API Services Used

The application uses multiple IP checking services for reliability:

- [ipify.org](https://api.ipify.org)
- [icanhazip.com](https://icanhazip.com)
- [ipinfo.io](https://ipinfo.io/ip)
- [my-ip.io](https://api.my-ip.io/ip)

## Development

### Setup Development Environment

```bash
# Run setup script with dev dependencies
./scripts/setup.sh dev  # Linux/Mac
.\scripts\setup.ps1 dev # Windows PowerShell
```

### Adding New Features

1. Create feature branch: `git checkout -b feature/new-feature`
2. Write tests first: Add tests in `tests/`
3. Implement feature: Add code in `src/`
4. Run tests: `python -m pytest tests/ -v`
5. Format code: `python -m black src/ tests/`
6. Commit and create pull request

### Debugging

Enable debug logging by setting `LOG_LEVEL=DEBUG` in your `.env` file.

## Troubleshooting

### Common Issues

**"EXPECTED_IP environment variable is not set"**
- Make sure your `.env` file exists and contains `EXPECTED_IP=your_ip`

**"Pushover credentials are not set"**
- Verify `PUSHOVER_TOKEN` and `PUSHOVER_USER_KEY` are set in `.env`

**Network timeout errors**
- Check your internet connection
- Some corporate firewalls may block the IP checking services

**Tests failing**
- Make sure you're in the virtual environment
- Run `pip install -r requirements.txt` to ensure dependencies are installed

### Cleanup

Remove all build artifacts and virtual environment:

```bash
./scripts/setup.sh clean  # Linux/Mac
.\scripts\setup.ps1 clean # Windows PowerShell
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

If you encounter any issues or have questions:

1. Check the troubleshooting section above
2. Look through existing issues on GitHub
3. Create a new issue with detailed information about the problem
