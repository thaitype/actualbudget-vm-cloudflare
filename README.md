# 🚀 Setup Guide: Actual Budget on a Fresh Ubuntu VM with Nginx + Cloudflare Origin Cert

This guide walks you through deploying [Actual Budget](https://actualbudget.com/) on a fresh Ubuntu VM using Docker and Docker Compose, with Nginx as a reverse proxy secured by a Cloudflare Origin Certificate.

**Prerequisites**: Replace all instances of `actual-budget.mydomain.com` with your actual domain name throughout the configuration files.

## 1. Prepare the VM

1. Deploy a new Ubuntu VM (20.04/22.04 LTS recommended).
2. Log in via SSH:

   ```bash
   ssh root@<VM_PUBLIC_IP>
   ```
3. Update system packages:

   ```bash
   apt update && apt upgrade -y
   ```

---

## 2. Install Docker & Docker Compose

1. Install Docker:

   ```bash
   apt install -y docker.io
   systemctl enable docker
   systemctl start docker
   ```
2. Install Compose plugin:

   ```bash
   apt install -y docker-compose-plugin
   ```
3. Verify:

   ```bash
   docker --version
   docker compose version
   ```

---

## 3. Configure Local Environment

1. Clone or download this repository to your local machine.

2. Configure environment variables:
   ```bash
   cp configs/.env.example configs/.env
   ```

3. Edit `configs/.env` and update the following variables:
   * `ACTUAL_BASE_URL` - Your full HTTPS URL (e.g., `https://actual-budget.yourdomain.com`)
   * `ACTUAL_SERVER_HOSTNAME` - Your domain without protocol (e.g., `actual-budget.yourdomain.com`)
   * `TRUSTED_PROXIES` - Network ranges for reverse proxy (default is fine for most setups)

4. **Important**: Replace all instances of `actual-budget.mydomain.com` with your actual domain name in:
   * `configs/nginx/conf.d/default.conf`
   * `configs/.env`
   * Any certificate file paths

---

## 4. Obtain Cloudflare Origin Certificate

1. In Cloudflare dashboard → **SSL/TLS → Origin Server → Create Certificate**.
2. Choose:

   * Hostname: `actual-budget.mydomain.com`
   * Key type: RSA
   * Validity: default (15 years)
3. Save the two outputs:

   * **Origin Certificate** → put into `origin.crt`
   * **Private Key** → put into `origin.key`
4. Ensure the files look correct:

   * `origin.crt` begins with `-----BEGIN CERTIFICATE-----`
   * `origin.key` begins with `-----BEGIN PRIVATE KEY-----` or `-----BEGIN RSA PRIVATE KEY-----`

---

## 5. Configure Nginx

1. Example `default.conf`:

   ```nginx
   server {
     listen 80;
     server_name actual-budget.mydomain.com;
     return 301 https://$host$request_uri;
   }

   server {
     listen 443 ssl;
     http2 on;
     server_name actual-budget.mydomain.com;

     ssl_certificate     /etc/nginx/certs/actual-budget.mydomain.com/origin.crt;
     ssl_certificate_key /etc/nginx/certs/actual-budget.mydomain.com/origin.key;

     # Optional: Authenticated Origin Pulls
     # ssl_client_certificate /etc/nginx/certs/cloudflare/origin-pull-ca.pem;
     # ssl_verify_client on;

     ssl_protocols TLSv1.2 TLSv1.3;
     ssl_ciphers HIGH:!aNULL:!MD5;

     location / {
       proxy_pass http://actual:5006;
       proxy_set_header Host $host;
       proxy_set_header X-Real-IP $remote_addr;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
       proxy_set_header X-Forwarded-Proto https;

       proxy_set_header Upgrade $http_upgrade;
       proxy_set_header Connection "upgrade";
     }
   }
   ```
2. Double-check file paths match your mounted volumes in Compose.

---

## 6. Deploy Configuration to VM

Use the included deployment script to copy all configuration files to your VM:

### Basic Deployment:
```bash
# Update the script variables or use environment variables
REMOTE_HOST=your.vm.ip.address REMOTE_USER=ubuntu ./deploy-config.sh
```

### Advanced Deployment:
```bash
# With custom SSH key and directory
REMOTE_HOST=203.0.113.10 \
REMOTE_USER=ubuntu \
REMOTE_DIR=/home/ubuntu/actual \
SSH_KEY=~/.ssh/id_ed25519 \
./deploy-config.sh
```

The script will:
- Validate local configuration files
- Copy `docker-compose.yml`, `.env`, and `nginx/` directory to the remote VM
- Set proper permissions on SSL certificate files
- Display next steps for starting services

**Note**: The Docker Compose configuration is in `configs/docker-compose.yml` with environment variables, SSL certificate mounting, and networking properly configured.

---

## 7. Configure DNS in Cloudflare

1. Go to Cloudflare DNS for `mydomain.com`.
2. Add **A record**:

   * Name: `actual-budget` (or your chosen subdomain)
   * Value: `<VM_PUBLIC_IP>`
   * Proxy: **Proxied (orange cloud)**
3. In **SSL/TLS → Overview**, set mode to **Full (strict)**.
4. (Optional) In **SSL/TLS → Origin Server**, enable **Authenticated Origin Pulls**.

---

## 8. Start Services

After running the deployment script, SSH into your VM and start the services:

```bash
# SSH into your VM
ssh ubuntu@your.vm.ip.address

# Navigate to the deployment directory (adjust path as configured in deploy-config.sh)
cd /root  # or /home/ubuntu/actual if you changed REMOTE_DIR

# Start all services
docker compose up -d
```

Verify deployment:

```bash
# Check running containers
docker ps

# View logs
docker logs -f nginx
docker logs -f actual

# Test HTTP redirect
curl -I http://actual-budget.mydomain.com

# Test HTTPS
curl -I https://actual-budget.mydomain.com
```

---

## 9. Test

From your local machine:

```bash
curl -I https://actual-budget.mydomain.com
```

You should see `HTTP/1.1 200 OK`.

Open in browser:
👉 `https://actual-budget.mydomain.com`

You should get the Actual Budget web interface (proxied through Cloudflare with a secure lock 🔒).

---

## 10. Backup Strategy

* Backup `./actual-data` directory regularly (contains all user/budget data).
* Backup your SSL certificates in `nginx/certs/` for convenience (can be regenerated in Cloudflare if lost).
* Consider backing up your `.env` file and custom configuration changes.

---

✅ That’s it — from blank VM to a fully working Actual Budget behind Nginx + Cloudflare Origin Cert (Full Strict).


