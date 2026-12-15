#!/usr/bin/env bash
# =============================================================================
# Mestra (مسترا) Backend — Step-by-Step Production VPS Deployment Script
#
# Interactive usage on a fresh Ubuntu / Debian VPS:
#   sudo bash backend/scripts/deploy_vps.sh
#
# Non-interactive usage (pass secrets via environment without saving them in git):
#   API_DOMAIN=api.mestra.ir \
#   KAYA_API_KEY='...' \
#   MELIPAYAMAK_USERNAME='917xxxxxxx' \
#   MELIPAYAMAK_PASSWORD='your-uuid-api-key' \
#   MELIPAYAMAK_BODY_ID=412225 \
#   USE_IRAN_MIRRORS=1 \
#   sudo -E bash backend/scripts/deploy_vps.sh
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

configure_iran_mirrors_if_requested() {
  local use_mirrors="${USE_IRAN_MIRRORS:-}"
  if [[ -z "$use_mirrors" && -t 0 ]]; then
    echo ""
    echo "Is this VPS located inside Iran (needs Docker Hub / Go proxy mirrors)? [y/N]"
    read -r -p "Enable Iran registry mirrors? [y/N]: " ans
    if [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]]; then
      use_mirrors="1"
    else
      use_mirrors="0"
    fi
  fi

  if [[ "$use_mirrors" == "1" ]]; then
    info "Configuring Iran-friendly Docker registry mirrors and Go module proxy..."
    mkdir -p /etc/docker
    if [[ ! -f /etc/docker/daemon.json ]]; then
      cat > /etc/docker/daemon.json <<'EOF'
{
  "registry-mirrors": [
    "https://docker.arvancloud.ir",
    "https://focker.ir",
    "https://docker.iranserver.com"
  ]
}
EOF
      systemctl restart docker >/dev/null 2>&1 || true
    else
      warn "/etc/docker/daemon.json already exists; leaving it untouched."
    fi
    export GOPROXY="${GOPROXY:-https://goproxy.cn,https://proxy.golang.org,direct}"
    ok "Iran mirrors enabled (GOPROXY=$GOPROXY)."
  fi
}

ensure_swap_2gb() {
  if [[ "${SKIP_SWAP:-0}" == "1" ]]; then
    warn "Skipping swap configuration (SKIP_SWAP=1)."
    return 0
  fi

  info "Step 1/7: Checking swap space (recommended 2GB on 2GB RAM VPS)..."
  local total_swap_mb
  total_swap_mb="$(free -m | awk '/^Swap:/ {print $2}')"
  if [[ "${total_swap_mb:-0}" -ge 1536 ]]; then
    ok "Swap already active (${total_swap_mb} MB)."
    return 0
  fi

  local swap_file="/swapfile"
  if [[ ! -f "$swap_file" ]]; then
    if command -v fallocate >/dev/null 2>&1; then
      fallocate -l 2G "$swap_file" || dd if=/dev/zero of="$swap_file" bs=1M count=2048 status=none
    else
      dd if=/dev/zero of="$swap_file" bs=1M count=2048 status=none
    fi
    chmod 600 "$swap_file"
    mkswap "$swap_file" >/dev/null
  fi

  swapon "$swap_file" 2>/dev/null || true
  if ! grep -q "^${swap_file}[[:space:]]" /etc/fstab 2>/dev/null; then
    echo "${swap_file} none swap sw 0 0" >> /etc/fstab
  fi
  sysctl -w vm.swappiness=10 >/dev/null 2>&1 || true
  if [[ -d /etc/sysctl.d ]]; then
    echo "vm.swappiness=10" > /etc/sysctl.d/99-mestra-swap.conf
  fi
  ok "2GB Swap enabled and persisted (vm.swappiness=10)."
}

install_docker_if_needed() {
  if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    ok "Docker & Docker Compose plugin already installed ($(docker --version | head -n1))"
    systemctl enable --now docker >/dev/null 2>&1 || true
    return 0
  fi

  info "Step 2/7: Installing Docker Engine + Docker Compose plugin..."
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq ca-certificates curl gnupg lsb-release openssl tar gzip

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

  info "Step 3/7: Configuring UFW firewall..."
  if ! command -v ufw >/dev/null 2>&1; then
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

  ufw allow "${ssh_port}/tcp" comment "SSH" >/dev/null
  ufw allow 80/tcp comment "HTTP (Caddy ACME)" >/dev/null
  ufw allow 443/tcp comment "HTTPS" >/dev/null
  ufw allow 443/udp comment "HTTP/3 QUIC" >/dev/null
  ufw default deny incoming >/dev/null
  ufw default allow outgoing >/dev/null
  ufw --force enable >/dev/null
  ok "Firewall enabled (SSH:${ssh_port}, 80, 443 open; Postgres 5432 & Go 8080 internal-only)."
}

prepare_env_file() {
  info "Step 4/7: Configuring secure backend/.env (chmod 600)..."
  umask 077
  if [[ ! -f "$ENV_FILE" ]]; then
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    chmod 600 "$ENV_FILE"

    upsert_env_key "ENV" "production"
    upsert_env_key "POSTGRES_PASSWORD" "$(generate_hex 24)"
    upsert_env_key "JWT_SECRET" "$(generate_hex 32)"
    ok "Auto-generated strong random POSTGRES_PASSWORD and JWT_SECRET."
  else
    chmod 600 "$ENV_FILE"
    ok "Existing $ENV_FILE found — preserving database & JWT secrets."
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

  # 1. Domain (defaults to api.mestra.ir)
  local current_domain
  current_domain="$(get_env_val "API_DOMAIN")"
  local desired_domain="${API_DOMAIN:-}"
  if [[ -z "$desired_domain" ]] && [[ -t 0 ]] && [[ -z "$current_domain" || "$current_domain" == "api.yourdomain.com" || "$current_domain" == ":80" ]]; then
    echo ""
    echo "Enter your API domain for automatic Let's Encrypt HTTPS (default: api.mestra.ir)."
    echo "Or type ':80' to test with raw VPS IP before DNS propagation:"
    read -r -p "API_DOMAIN [api.mestra.ir]: " desired_domain
    desired_domain="${desired_domain:-api.mestra.ir}"
  fi
  if [[ -n "$desired_domain" ]]; then
    upsert_env_key "API_DOMAIN" "$desired_domain"
    if [[ "$desired_domain" != ":80" && "$desired_domain" != "localhost" ]]; then
      upsert_env_key "ALLOWED_ORIGINS" "https://${desired_domain},https://mestra.ir"
    fi
  fi

  # 2. Melipayamak Credentials — supports Classic Panel REST (Username + UUID ApiKey) and Console REST (API Key)
  local current_mp_key current_mp_user current_mp_pass
  current_mp_key="$(get_env_val "MELIPAYAMAK_API_KEY")"
  current_mp_user="$(get_env_val "MELIPAYAMAK_USERNAME")"
  current_mp_pass="$(get_env_val "MELIPAYAMAK_PASSWORD")"

  local desired_mp_key="${MELIPAYAMAK_API_KEY:-}"
  local desired_mp_user="${MELIPAYAMAK_USERNAME:-}"
  local desired_mp_pass="${MELIPAYAMAK_PASSWORD:-}"

  if [[ -z "$desired_mp_key" && -z "$desired_mp_user" && -z "$desired_mp_pass" \
        && -z "$current_mp_key" && ( -z "$current_mp_user" || -z "$current_mp_pass" ) \
        && -t 0 ]]; then
    echo ""
    echo "Select Melipayamak SMS authentication mode:"
    echo "  1) Classic Panel REST (Recommended — Panel Username + UUID API Key as password)"
    echo "  2) Console REST API (console.melipayamak.com Console Token only)"
    read -r -p "Choose [1/2] (default 1): " mp_mode
    mp_mode="${mp_mode:-1}"

    if [[ "$mp_mode" == "2" ]]; then
      echo "Enter your Melipayamak Console REST API key (input is hidden):"
      read -r -s -p "MELIPAYAMAK_API_KEY: " desired_mp_key
      echo ""
    else
      read -r -p "MELIPAYAMAK_USERNAME (e.g. 917xxxxxxx): " desired_mp_user
      echo "Enter your Melipayamak UUID API Key (used as MELIPAYAMAK_PASSWORD, input is hidden):"
      read -r -s -p "MELIPAYAMAK_PASSWORD: " desired_mp_pass
      echo ""
    fi
  fi

  if [[ -n "$desired_mp_user" && -n "$desired_mp_pass" ]]; then
    upsert_env_key "MELIPAYAMAK_USERNAME" "$desired_mp_user"
    upsert_env_key "MELIPAYAMAK_PASSWORD" "$desired_mp_pass"
    upsert_env_key "MELIPAYAMAK_API_KEY" ""
    ok "Melipayamak Classic REST credentials saved securely in $ENV_FILE."
  elif [[ -n "$desired_mp_key" ]]; then
    upsert_env_key "MELIPAYAMAK_API_KEY" "$desired_mp_key"
    upsert_env_key "MELIPAYAMAK_USERNAME" ""
    upsert_env_key "MELIPAYAMAK_PASSWORD" ""
    ok "Melipayamak Console API key saved securely in $ENV_FILE."
  elif [[ -z "$current_mp_key" && ( -z "$current_mp_user" || -z "$current_mp_pass" ) ]]; then
    warn "Melipayamak SMS credentials are empty. Phone OTP will stay inactive until you run: sudo bash $SCRIPT_DIR/manage.sh rotate-melipayamak-key"
  fi

  # 3. Melipayamak Pattern Body ID (defaults to 412225)
  local current_mp_body
  current_mp_body="$(get_env_val "MELIPAYAMAK_BODY_ID")"
  local desired_mp_body="${MELIPAYAMAK_BODY_ID:-}"
  if [[ -z "$desired_mp_body" && -z "$current_mp_body" ]]; then
    if [[ -t 0 ]]; then
      read -r -p "MELIPAYAMAK_BODY_ID [412225]: " desired_mp_body
    fi
    desired_mp_body="${desired_mp_body:-412225}"
  fi
  if [[ -n "$desired_mp_body" ]]; then
    upsert_env_key "MELIPAYAMAK_BODY_ID" "$desired_mp_body"
    ok "MELIPAYAMAK_BODY_ID set to ${desired_mp_body}."
  fi

  # 4. Kaya AI API Key (hidden input)
  local current_kaya
  current_kaya="$(get_env_val "KAYA_API_KEY")"
  local desired_kaya="${KAYA_API_KEY:-}"
  if [[ -z "$desired_kaya" && -z "$current_kaya" && -t 0 ]]; then
    echo ""
    echo "Enter your Kaya AI API key for Smart Coach (input is hidden):"
    read -r -s -p "KAYA_API_KEY: " desired_kaya
    echo ""
  fi
  if [[ -n "$desired_kaya" ]]; then
    upsert_env_key "KAYA_API_KEY" "$desired_kaya"
    ok "KAYA_API_KEY saved securely in $ENV_FILE."
  elif [[ -z "$current_kaya" ]]; then
    warn "KAYA_API_KEY is empty. Smart Coach will stay inactive until you run: sudo bash $SCRIPT_DIR/manage.sh rotate-kaya-key"
  fi
}

sync_static_audio_assets() {
  info "Step 5/7: Preparing static audio packs (backend/assets/audio)..."
  mkdir -p "$BACKEND_DIR/assets/audio" "$BACKEND_DIR/backups"
  chmod 755 "$BACKEND_DIR/assets" "$BACKEND_DIR/assets/audio"
  chmod 700 "$BACKEND_DIR/backups"

  if [[ -n "${AUDIO_PACKS_URL:-}" ]]; then
    info "Downloading audio packs archive from AUDIO_PACKS_URL..."
    local tmp_archive
    tmp_archive="$(mktemp /tmp/mestra_audio_XXXXXX.tar.gz)"
    curl -fL --retry 3 --retry-delay 3 -o "$tmp_archive" "$AUDIO_PACKS_URL"
    tar -xzf "$tmp_archive" -C "$BACKEND_DIR/assets/audio"
    rm -f "$tmp_archive"
    chmod -R a+rX "$BACKEND_DIR/assets/audio"
    ok "Audio packs extracted from AUDIO_PACKS_URL."
  elif [[ -d "$REPO_ROOT/public/audio" ]] && [[ -n "$(ls -A "$REPO_ROOT/public/audio" 2>/dev/null || true)" ]]; then
    info "Linking static audio packs from public/audio into backend/assets/audio (zero duplicate SSD usage)..."
    cp -alf "$REPO_ROOT/public/audio/." "$BACKEND_DIR/assets/audio/" 2>/dev/null \
      || cp -a "$REPO_ROOT/public/audio/." "$BACKEND_DIR/assets/audio/"
    chmod -R a+rX "$BACKEND_DIR/assets/audio"
    local pack_count
    pack_count="$(find "$BACKEND_DIR/assets/audio" -type f -name '*.polpack' | wc -l | tr -d ' ')"
    ok "Static audio packs ready (${pack_count} .polpack files)."
  else
    local existing_count
    existing_count="$(find "$BACKEND_DIR/assets/audio" -type f -name '*.polpack' | wc -l | tr -d ' ')"
    if [[ "$existing_count" -gt 0 ]]; then
      ok "Using ${existing_count} existing .polpack files already in backend/assets/audio."
    else
      warn "No audio packs present yet (normal for lightweight GitHub clone)."
      info "After deployment finishes, generate HD (96kbps -> 64kbps) audio directly on this VPS:"
      echo "  sudo bash $SCRIPT_DIR/generate_hd_audio_vps.sh --smoke"
      echo "  sudo bash $SCRIPT_DIR/generate_hd_audio_vps.sh --priority"
    fi
  fi
}

install_daily_backup_cron() {
  if [[ "${SKIP_CRON:-0}" == "1" ]]; then
    return 0
  fi
  info "Step 6/7: Installing daily PostgreSQL backup cron..."
  local cron_file="/etc/cron.d/mestra-postgres-backup"
  cat > "$cron_file" <<EOF
# Daily automated PostgreSQL backup for Mestra backend (03:30 UTC)
30 3 * * * root /bin/bash "$SCRIPT_DIR/manage.sh" backup >/var/log/mestra-backup.log 2>&1
EOF
  chmod 644 "$cron_file"
  ok "Daily 03:30 UTC PostgreSQL backup cron installed ($cron_file)."
}

start_stack_and_verify() {
  info "Step 7/7: Building and starting Docker containers (postgres, poland-api, caddy)..."
  (
    cd "$BACKEND_DIR"
    docker compose up -d --build --remove-orphans
  )

  info "Waiting for Mestra API health check on http://127.0.0.1:8080/health..."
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

  local otp_resp=""
  otp_resp="$(curl -fsS --max-time 3 http://127.0.0.1:8080/api/v1/auth/otp/status 2>/dev/null || echo '{"configured":false}')"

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
  ok " Mestra (مسترا) Backend is LIVE!"
  ok " Public API   : ${public_url}"
  ok " Privacy URL  : ${public_url}/privacy"
  ok " Health JSON  : ${resp}"
  ok " OTP Status   : ${otp_resp}"
  ok "=================================================================="
  echo ""
  echo "Useful daily management commands:"
  echo "  sudo bash $SCRIPT_DIR/manage.sh status"
  echo "  sudo bash $SCRIPT_DIR/manage.sh otp-status"
  echo "  sudo bash $SCRIPT_DIR/manage.sh logs"
  echo "  sudo bash $SCRIPT_DIR/manage.sh backup"
  echo "  sudo bash $SCRIPT_DIR/manage.sh usage-today"
  echo "  sudo bash $SCRIPT_DIR/manage.sh set-tier <phone_or_username> plus 30"
  echo "  sudo bash $SCRIPT_DIR/manage.sh rotate-kaya-key"
  echo "  sudo bash $SCRIPT_DIR/manage.sh rotate-melipayamak-key"
}

main() {
  info "Starting Mestra (مسترا) VPS production deployment in $BACKEND_DIR"
  ensure_swap_2gb
  install_docker_if_needed
  configure_iran_mirrors_if_requested
  configure_firewall
  prepare_env_file
  sync_static_audio_assets
  install_daily_backup_cron
  start_stack_and_verify
}

main "$@"
