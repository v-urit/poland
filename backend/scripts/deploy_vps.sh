#!/usr/bin/env bash
# =============================================================================
# Mestra / Poland Backend — One-Command Production VPS Deployment Script
#
# Usage on a fresh Ubuntu / Debian VPS:
#   sudo bash backend/scripts/deploy_vps.sh
#
# Optional non-interactive environment overrides:
#   API_DOMAIN=api.yourdomain.com KAYA_API_KEY=... SKIP_FIREWALL=1 sudo -E bash backend/scripts/deploy_vps.sh
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$BACKEND_DIR/.." && pwd)"
ENV_FILE="$BACKEND_DIR/.env"
ENV_EXAMPLE="$BACKEND_DIR/.env.example"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info()  { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
fail()  { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  fail "Please run this script with sudo: sudo bash $0"
fi

generate_hex() {
  local bytes="${1:-32}"
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex "$bytes"
  else
    head -c "$bytes" /dev/urandom | od -An -tx1 | tr -d ' \n'
  fi
}

# Safely sets or updates KEY=VALUE in $ENV_FILE without regex/sed delimiter issues.
upsert_env_key() {
  local key="$1"
  local val="$2"
  local tmp_file
  tmp_file="$(mktemp)"
  chmod 600 "$tmp_file"

  local found=0
  if [[ -f "$ENV_FILE" ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
      if [[ "$line" == "${key}="* ]]; then
        printf '%s=%s\n' "$key" "$val" >> "$tmp_file"
        found=1
      else
        printf '%s\n' "$line" >> "$tmp_file"
      fi
    done < "$ENV_FILE"
  fi
  if [[ "$found" -eq 0 ]]; then
    printf '%s=%s\n' "$key" "$val" >> "$tmp_file"
  fi
  mv "$tmp_file" "$ENV_FILE"
  chmod 600 "$ENV_FILE"
}

get_env_val() {
  local key="$1"
  if [[ ! -f "$ENV_FILE" ]]; then
    return 0
  fi
  awk -F= -v k="$key" '$1 == k { sub(/^[^=]*=/, ""); print; exit }' "$ENV_FILE"
}

install_docker_if_needed() {
  if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    ok "Docker & Docker Compose plugin already installed ($(docker --version | head -n1))"
    systemctl enable --now docker >/dev/null 2>&1 || true
    return 0
  fi

  info "Installing Docker Engine + Docker Compose plugin..."
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq ca-certificates curl gnupg lsb-release openssl

  if ! command -v docker >/dev/null 2>&1; then
    curl -fsSL https://get.docker.com | sh
  fi

  if ! docker compose version >/dev/null 2>&1; then
    apt-get update -qq
    apt-get install -y -qq docker-compose-plugin
  fi

  systemctl enable --now docker
  ok "Docker installed and running."
}

configure_firewall() {
  if [[ "${SKIP_FIREWALL:-0}" == "1" ]]; then
    warn "Skipping UFW firewall setup (SKIP_FIREWALL=1)."
    return 0
  fi

  if ! command -v ufw >/dev/null 2>&1; then
    info "Installing UFW firewall..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq && apt-get install -y -qq ufw
  fi

  # Detect active SSH port so we NEVER lock the administrator out
  local ssh_port="22"
  if [[ -f /etc/ssh/sshd_config ]]; then
    local parsed_port
    parsed_port="$(awk '/^[[:space:]]*Port[[:space:]]+[0-9]+/ {print $2; exit}' /etc/ssh/sshd_config || true)"
    if [[ -n "$parsed_port" ]]; then
      ssh_port="$parsed_port"
    fi
  fi

  info "Configuring UFW firewall (allowing SSH:${ssh_port}, HTTP:80, HTTPS:443/tcp+udp)..."
  ufw allow "${ssh_port}/tcp" comment "SSH" >/dev/null
  ufw allow 80/tcp comment "HTTP (Caddy ACME)" >/dev/null
  ufw allow 443/tcp comment "HTTPS" >/dev/null
  ufw allow 443/udp comment "HTTP/3 QUIC" >/dev/null
  ufw default deny incoming >/dev/null
  ufw default allow outgoing >/dev/null
  ufw --force enable >/dev/null
  ok "Firewall enabled. PostgreSQL (5432) and Go API (8080) are blocked from public internet."
}

prepare_env_file() {
  umask 077
  if [[ ! -f "$ENV_FILE" ]]; then
    info "Creating secure $ENV_FILE from template..."
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    chmod 600 "$ENV_FILE"

    local pg_pass
    pg_pass="$(generate_hex 24)"
    local jwt_sec
    jwt_sec="$(generate_hex 32)"

    upsert_env_key "ENV" "production"
    upsert_env_key "POSTGRES_PASSWORD" "$pg_pass"
    upsert_env_key "JWT_SECRET" "$jwt_sec"
    ok "Auto-generated strong random POSTGRES_PASSWORD and JWT_SECRET."
  else
    chmod 600 "$ENV_FILE"
    ok "Existing $ENV_FILE found — preserving existing database & JWT secrets."
    # Still replace placeholder values if user manually copied .env.example without editing them
    local cur_pg
    cur_pg="$(get_env_val "POSTGRES_PASSWORD")"
    if [[ -z "$cur_pg" || "$cur_pg" == "replace_with_strong_password" || "$cur_pg" == "change_me_strong_password" ]]; then
      upsert_env_key "POSTGRES_PASSWORD" "$(generate_hex 24)"
      ok "Replaced placeholder POSTGRES_PASSWORD with strong random secret."
    fi
    local cur_jwt
    cur_jwt="$(get_env_val "JWT_SECRET")"
    if [[ -z "$cur_jwt" || "$cur_jwt" == "replace_with_64_hex_chars" ]]; then
      upsert_env_key "JWT_SECRET" "$(generate_hex 32)"
      ok "Replaced placeholder JWT_SECRET with strong random secret."
    fi
  fi

  # Configure API_DOMAIN
  local current_domain
  current_domain="$(get_env_val "API_DOMAIN")"
  local desired_domain="${API_DOMAIN:-}"
  if [[ -z "$desired_domain" ]] && [[ -t 0 ]] && [[ -z "$current_domain" || "$current_domain" == "api.yourdomain.com" || "$current_domain" == ":80" ]]; then
    echo ""
    echo "Enter your API domain (e.g. api.yourdomain.com) for automatic HTTPS."
    echo "Or press Enter to use ':80' (HTTP via VPS IP for testing before DNS is ready):"
    read -r -p "API_DOMAIN [:80]: " desired_domain
    desired_domain="${desired_domain:-:80}"
  fi
  if [[ -n "$desired_domain" ]]; then
    upsert_env_key "API_DOMAIN" "$desired_domain"
    if [[ "$desired_domain" != ":80" && "$desired_domain" != "localhost" ]]; then
      upsert_env_key "ALLOWED_ORIGINS" "https://${desired_domain}"
    fi
  fi

  # Configure KAYA_API_KEY (silent prompt so key is never echoed to screen)
  local current_kaya
  current_kaya="$(get_env_val "KAYA_API_KEY")"
  local desired_kaya="${KAYA_API_KEY:-}"
  if [[ -z "$desired_kaya" && -z "$current_kaya" && -t 0 ]]; then
    echo ""
    echo "Enter your Kaya AI API key (input is hidden; press Enter to skip and set later via manage.sh):"
    read -r -s -p "KAYA_API_KEY: " desired_kaya
    echo ""
  fi
  if [[ -n "$desired_kaya" ]]; then
    upsert_env_key "KAYA_API_KEY" "$desired_kaya"
    ok "KAYA_API_KEY saved securely in $ENV_FILE (permissions 600)."
  elif [[ -z "$current_kaya" ]]; then
    warn "KAYA_API_KEY is empty. Smart Coach will stay disabled until you run: sudo bash $SCRIPT_DIR/manage.sh rotate-kaya-key"
  fi

  # Optional Google Sign-In Web Client ID
  local current_google
  current_google="$(get_env_val "GOOGLE_WEB_CLIENT_ID")"
  local desired_google="${GOOGLE_WEB_CLIENT_ID:-}"
  if [[ -z "$desired_google" && -z "$current_google" && -t 0 ]]; then
    read -r -p "Optional GOOGLE_WEB_CLIENT_ID (press Enter to skip): " desired_google
  fi
  if [[ -n "$desired_google" ]]; then
    upsert_env_key "GOOGLE_WEB_CLIENT_ID" "$desired_google"
  fi
}

sync_static_audio_assets() {
  mkdir -p "$BACKEND_DIR/assets/audio" "$BACKEND_DIR/backups"
  chmod 755 "$BACKEND_DIR/assets" "$BACKEND_DIR/assets/audio"
  chmod 700 "$BACKEND_DIR/backups"

  if [[ -d "$REPO_ROOT/public/audio" ]] && [[ -n "$(ls -A "$REPO_ROOT/public/audio" 2>/dev/null || true)" ]]; then
    info "Syncing pre-generated static audio packs into backend/assets/audio..."
    cp -a "$REPO_ROOT/public/audio/." "$BACKEND_DIR/assets/audio/"
    chmod -R a+rX "$BACKEND_DIR/assets/audio"
    ok "Static audio packs ready."
  else
    warn "No public/audio directory found next to backend/; skipping static audio sync."
  fi
}

install_daily_backup_cron() {
  if [[ "${SKIP_CRON:-0}" == "1" ]]; then
    return 0
  fi
  local cron_file="/etc/cron.d/mestra-postgres-backup"
  cat > "$cron_file" <<EOF
# Daily automated PostgreSQL backup for Mestra backend (03:30 UTC)
30 3 * * * root /bin/bash "$SCRIPT_DIR/manage.sh" backup >/var/log/mestra-backup.log 2>&1
EOF
  chmod 644 "$cron_file"
  ok "Daily 03:30 UTC PostgreSQL backup cron installed ($cron_file)."
}

start_stack_and_verify() {
  info "Building and starting Docker containers (postgres, poland-api, caddy)..."
  (
    cd "$BACKEND_DIR"
    docker compose up -d --build --remove-orphans
  )

  info "Waiting for poland-api health check on http://127.0.0.1:8080/health..."
  local healthy=0
  local resp=""
  for i in $(seq 1 30); do
    if resp="$(curl -fsS --max-time 3 http://127.0.0.1:8080/health 2>/dev/null)"; then
      healthy=1
      break
    fi
    sleep 2
  done

  if [[ "$healthy" -ne 1 ]]; then
    warn "Health endpoint did not respond in 60s. Recent API logs:"
    (cd "$BACKEND_DIR" && docker compose logs --tail=50 poland-api)
    fail "Deployment finished with unhealthy API container. Check logs above."
  fi

  local active_domain
  active_domain="$(get_env_val "API_DOMAIN")"
  local public_url
  if [[ -z "$active_domain" || "$active_domain" == ":80" ]]; then
    local vps_ip
    vps_ip="$(curl -fsS --max-time 4 https://api.ipify.org 2>/dev/null || hostname -I | awk '{print $1}')"
    public_url="http://${vps_ip}"
  else
    public_url="https://${active_domain}"
  fi

  echo ""
  ok "=================================================================="
  ok " Mestra Backend is LIVE!"
  ok " Public URL : ${public_url}"
  ok " Health JSON: ${resp}"
  ok "=================================================================="
  echo ""
  echo "Useful daily management commands:"
  echo "  sudo bash $SCRIPT_DIR/manage.sh status"
  echo "  sudo bash $SCRIPT_DIR/manage.sh logs"
  echo "  sudo bash $SCRIPT_DIR/manage.sh backup"
  echo "  sudo bash $SCRIPT_DIR/manage.sh usage-today"
  echo "  sudo bash $SCRIPT_DIR/manage.sh set-tier <user@email.com> plus 30"
  echo "  sudo bash $SCRIPT_DIR/manage.sh rotate-kaya-key"
}

main() {
  info "Starting Mestra VPS production deployment in $BACKEND_DIR"
  install_docker_if_needed
  configure_firewall
  prepare_env_file
  sync_static_audio_assets
  install_daily_backup_cron
  start_stack_and_verify
}

main "$@"
