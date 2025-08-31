# 🚀 Setup Guide: Actual Budget on a Fresh Ubuntu VM with Nginx + Cloudflare Origin Cert

This guide walks you through deploying [Actual Budget](https://actualbudget.com/) on a fresh Ubuntu VM using Docker and Docker Compose, with Nginx as a reverse proxy secured by a Cloudflare Origin Certificate.

to use this template, replace all instances of `actual-budget.mydomain.com` with your actual domain name.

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

## 3. Setup Project Directory

1. Create a working directory:

   ```bash
   mkdir -p /home/ubuntu/actual && cd /home/ubuntu/actual
   ```
2. On your local machine, prepare:

   * `configs/docker-compose.yml`
   * `configs/nginx/conf.d/default.conf`
   * `configs/nginx/certs/actual-budget.mydomain.com/origin.crt`
   * `configs/nginx/certs/actual-budget.mydomain.com/origin.key`
   * (optional) `configs/nginx/certs/cloudflare/origin-pull-ca.pem` if using Authenticated Origin Pulls
   * `.env` file for environment variables
3. Use `scp` or the deploy script to copy everything to `/home/ubuntu/actual` on the VM.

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

## 6. Docker Compose File

`docker-compose.yml` (placed in `/home/ubuntu/actual`):

```yaml
version: "3.8"

services:
  actual:
    image: actualbudget/actual-server:latest
    container_name: actual
    restart: unless-stopped
    environment:
      ACTUAL_PORT: 5006
      ACTUAL_BASE_URL: https://actual-budget.mydomain.com
    volumes:
      - ./actual-data:/data
    expose:
      - "5006"

  nginx:
    image: nginx:1.27-alpine
    container_name: nginx
    restart: unless-stopped
    depends_on:
      - actual
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/conf.d:/etc/nginx/conf.d:ro
      - ./nginx/certs:/etc/nginx/certs:ro

networks:
  default:
    name: actual-net
```

---

## 7. Configure DNS in Cloudflare

1. Go to Cloudflare DNS for `mydomain.com`.
2. Add **A record**:

   * Name: `fi`
   * Value: `<VM_PUBLIC_IP>`
   * Proxy: **Proxied (orange cloud)**
3. In **SSL/TLS → Overview**, set mode to **Full (strict)**.
4. (Optional) In **SSL/TLS → Origin Server**, enable **Authenticated Origin Pulls**.

---

## 8. Start Services

On the VM:

```bash
cd /home/ubuntu/actual
docker compose up -d
```

Verify:

```bash
docker ps
docker logs -f nginx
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

* Backup `./actual-data` regularly (that’s where all user/budget data lives).
* Backup your `nginx/certs` only for convenience (you can always regenerate Origin Certificates in Cloudflare if lost).

---

✅ That’s it — from blank VM to a fully working Actual Budget behind Nginx + Cloudflare Origin Cert (Full Strict).


