# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This repository contains deployment configuration for [Actual Budget](https://actualbudget.com/) on Ubuntu VMs using Docker Compose with Nginx as a reverse proxy and Cloudflare Origin Certificate for SSL termination.

## Architecture

- **Actual Budget**: Personal finance application running in Docker container on port 5006
- **Nginx**: Reverse proxy handling HTTPS termination with Cloudflare Origin Certificate
- **Docker Compose**: Container orchestration for both services
- **Cloudflare**: CDN/proxy with SSL termination (Full Strict mode) and optional Authenticated Origin Pulls

## Key Files Structure

- `configs/docker-compose.yml` - Main container orchestration file
- `configs/nginx/conf.d/default.conf` - Nginx configuration with HTTPS redirect and reverse proxy
- `configs/nginx/conf.d/00-websocket-map.conf` - WebSocket upgrade mapping for Nginx
- `configs/.env.example` - Environment variables template
- `deploy-config.sh` - Deployment script to copy configs to remote VM

## Deployment Commands

Deploy to remote VM:
```bash
# Basic deployment
./deploy-config.sh

# With custom parameters
REMOTE_HOST=your.vm.ip REMOTE_USER=ubuntu SSH_KEY=~/.ssh/id_rsa ./deploy-config.sh
```

Start services on remote VM:
```bash
cd /path/to/configs && docker compose up -d
```

Stop services:
```bash
docker compose down
```

View logs:
```bash
docker logs -f nginx
docker logs -f actual
```

## Environment Configuration

1. Copy `configs/.env.example` to `configs/.env`
2. Update `ACTUAL_BASE_URL` with your domain
3. Set `TRUSTED_PROXIES` for your network setup
4. Replace `actual-budget.mydomain.com` in all config files with your actual domain

## SSL Certificate Setup

Certificates must be placed in `configs/nginx/certs/`:
- `actual-budget.mydomain.com/origin.crt` - Cloudflare Origin Certificate
- `actual-budget.mydomain.com/origin.key` - Private key
- `cloudflare/origin-pull-ca.pem` - (Optional) For Authenticated Origin Pulls

## Domain Configuration Requirements

Throughout the configuration files, replace all instances of `actual-budget.mydomain.com` with your actual domain name. This affects:
- Nginx server_name directives
- SSL certificate paths
- Environment variables
- Cloudflare DNS A record configuration

## Network Security

- Nginx listens on ports 80 (HTTP redirect) and 443 (HTTPS)
- Actual Budget container only exposes port 5006 internally
- WebSocket support configured for real-time features
- Security headers configured in Nginx
- Optional Authenticated Origin Pulls for additional security

## Data Persistence

- Actual Budget data stored in `./actual-data` volume
- Regular backups of this directory recommended
- SSL certificates should be backed up for convenience (can be regenerated in Cloudflare)