#!/usr/bin/env bash
set -euo pipefail

# ========= USER CONFIG (แก้ค่านี้ให้ตรงเครื่องปลายทาง) =========
REMOTE_USER="${REMOTE_USER:-ubuntu}"                 # เช่น ubuntu
REMOTE_HOST="${REMOTE_HOST:-1.2.3.4}"                # IP หรือ hostname
REMOTE_DIR="${REMOTE_DIR:-/root}"      # โฟลเดอร์ปลายทางบนเครื่อง remote
SSH_PORT="${SSH_PORT:-22}"                            # เปลี่ยนพอร์ต SSH ได้
SSH_KEY="${SSH_KEY:-}"                                # ถ้ามี private key เฉพาะ: /path/to/id_rsa

# ========= PATHS (ตามโครงสร้างที่ให้มา) =========
LOCAL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_CONFIGS="${LOCAL_ROOT}/configs"
LOCAL_COMPOSE="${LOCAL_CONFIGS}/docker-compose.yml"
LOCAL_ENV_FILE="${LOCAL_CONFIGS}/.env"
LOCAL_NGINX_DIR="${LOCAL_CONFIGS}/nginx"
LOCAL_CERT_DIR="${LOCAL_NGINX_DIR}/certs/actual-budget.mydomain.com"
LOCAL_CERT_CRT="${LOCAL_CERT_DIR}/origin.crt"
LOCAL_CERT_KEY="${LOCAL_CERT_DIR}/origin.key"  # ควรมีไฟล์นี้จาก Cloudflare Origin Cert
LOCAL_CF_CA="${LOCAL_NGINX_DIR}/certs/cloudflare/origin-pull-ca.pem"

# ========= SSH/SCP OPTIONS =========
SSH_OPTS=(-p "${SSH_PORT}")
SCP_OPTS=(-P "${SSH_PORT}" -r)
if [[ -n "${SSH_KEY}" ]]; then
  SSH_OPTS+=(-i "${SSH_KEY}")
  SCP_OPTS+=(-i "${SSH_KEY}")
fi

# ========= VALIDATION =========
echo ">> Checking local files..."
[[ -f "${LOCAL_COMPOSE}" ]] || { echo "ERR: Missing ${LOCAL_COMPOSE}"; exit 1; }
[[ -d "${LOCAL_NGINX_DIR}" ]] || { echo "ERR: Missing ${LOCAL_NGINX_DIR}"; exit 1; }
[[ -f "${LOCAL_ENV_FILE}" ]] || { echo "WARN: ${LOCAL_ENV_FILE} not found (will skip)"; }

if [[ ! -f "${LOCAL_CERT_CRT}" ]]; then
  echo "WARN: ${LOCAL_CERT_CRT} not found (Cloudflare Origin cert)."
fi
if [[ ! -f "${LOCAL_CERT_KEY}" ]]; then
  echo "WARN: ${LOCAL_CERT_KEY} not found (Cloudflare Origin private key)."
  echo "      Put your origin.key in ${LOCAL_CERT_DIR} before deploying."
fi
if [[ ! -f "${LOCAL_CF_CA}" ]]; then
  echo "WARN: ${LOCAL_CF_CA} not found (Authenticated Origin Pulls CA)."
fi

# ========= EXEC =========
echo ">> Creating remote directory: ${REMOTE_DIR}"
ssh "${SSH_OPTS[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "mkdir -p '${REMOTE_DIR}'"

echo ">> Copying docker-compose.yml -> ${REMOTE_DIR}/"
scp "${SCP_OPTS[@]}" "${LOCAL_COMPOSE}" "${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_DIR}/"

if [[ -f "${LOCAL_ENV_FILE}" ]]; then
  echo ">> Copying .env -> ${REMOTE_DIR}/"
  scp "${SCP_OPTS[@]}" "${LOCAL_ENV_FILE}" "${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_DIR}/"
fi

echo ">> Copying nginx/ -> ${REMOTE_DIR}/"
scp "${SCP_OPTS[@]}" "${LOCAL_NGINX_DIR}" "${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_DIR}/"

# ตั้ง permission ให้ private key บนปลายทาง (ถ้ามี)
if [[ -f "${LOCAL_CERT_KEY}" ]]; then
  echo ">> Setting permissions on origin.key at remote"
  ssh "${SSH_OPTS[@]}" "${REMOTE_USER}@${REMOTE_HOST}" "chmod 600 '${REMOTE_DIR}/nginx/certs/actual-budget.mydomain.com/origin.key' || true"
fi

echo ">> Done. Files copied to ${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_DIR}"
echo
echo "Next steps on remote:"
echo "  cd ${REMOTE_DIR} && docker compose up -d"
echo
echo "Tips:"
echo "  - Override via env vars: REMOTE_USER, REMOTE_HOST, REMOTE_DIR, SSH_PORT, SSH_KEY"
echo "    Example:"
echo "      REMOTE_HOST=203.0.113.10 SSH_KEY=~/.ssh/id_ed25519 ./deploy-config.sh"