# Public IP Checker Dockerfile
# Multi-stage build for optimal image size and security

# Build stage
FROM python:3.13-slim AS builder

# Set environment variables
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

# Install system dependencies for building
RUN apt-get update && apt-get install -y \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root user for building
RUN groupadd -r appuser && useradd -r -g appuser appuser

# Set up Python virtual environment
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Upgrade pip
RUN pip install --upgrade pip

# Copy dependency files
COPY requirements.txt pyproject.toml ./

# Install Python dependencies
RUN pip install -r requirements.txt

# Runtime stage
FROM python:3.13-slim AS runtime

# Set environment variables
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PATH="/opt/venv/bin:$PATH" \
    PYTHONPATH="/app/src"

# Install runtime system dependencies
RUN apt-get update && apt-get install -y \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean

# Create a non-root user
RUN groupadd -r appuser && useradd -r -g appuser -d /app -s /bin/bash appuser

# Copy virtual environment from builder stage
COPY --from=builder /opt/venv /opt/venv

# Set working directory
WORKDIR /app

# Create necessary directories
RUN mkdir -p /app/logs /app/src && \
    chown -R appuser:appuser /app

# Copy application code
COPY --chown=appuser:appuser src/ ./src/

# Copy .env.example for reference
COPY --chown=appuser:appuser .env.example ./

# Switch to non-root user
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import requests; requests.get('https://api.ipify.org', timeout=5)" || exit 1

# Labels for metadata
LABEL maintainer="Public IP Checker" \
      description="Monitor public IP address changes and send notifications" \
      version="0.1.0" \
      org.opencontainers.image.source="https://github.com/your-repo/public-ip-checker" \
      org.opencontainers.image.description="Public IP monitoring with Pushover notifications" \
      org.opencontainers.image.vendor="Your Organization"

# Expose port (if needed for future web interface)
# EXPOSE 8000

# Default command
CMD ["python", "src/main.py"]