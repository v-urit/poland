#!/usr/bin/env bash
# =============================================================================
# Mestra / Poland Backend — VPS Operations & Subscription Management CLI
#
# Commands:
#   status                             Show container health & /health JSON
#   logs [service]                     Tail Docker logs (default: poland-api)
#   update                             Rebuild & restart backend containers
#   restart                            Restart all containers
#   stop                               Stop all containers (keeps DB volumes safe)
#   backup                             Create compressed PostgreSQL backup (keeps 14 days)
#   restore <file.sql.gz>              Restore PostgreSQL backup safely
#   set-tier <user> <free|plus|pro> [days]  Set user subscription tier (by username/email/id)
#   usage-today                        Show today's Kaya AI messages & token usage summary
#   rotate-kaya-key                    Securely update KAYA_API_KEY & recreate API container
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="$BACKEND_DIR/.env"
BACKUP_DIR="$BACKEND_DIR/backups"

dc() {
  (cd "$BACKEND_DIR" && docker compose "$@")
}

load_pg_env() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: $ENV_FILE not found. Run deploy_vps.sh first." >&2
    exit 1
  fi
  PG_USER="$(awk -F= '$1=="POSTGRES_USER"{sub(/^[^=]*=/,""); print; exit}' "$ENV_FILE")"
  PG_DB="$(awk -F= '$1=="POSTGRES_DB"{sub(/^[^=]*=/,""); print; exit}' "$ENV_FILE")"
  PG_USER="${PG_USER:-poland}"
  PG_DB="${PG_DB:-poland}"
}

cmd_status() {
  echo "=== Containers ==="
  dc ps
  echo ""
  echo "=== API Health ==="
  curl -fsS --max-time 4 http://127.0.0.1:8080/health || echo "Health check unreachable"
  echo ""
  echo ""
  echo "=== Disk, RAM & Swap ==="
  df -h / | tail -n 1
  free -h
}

cmd_logs() {
  local svc="${1:-poland-api}"
  dc logs -f --tail=120 "$svc"
}

cmd_update() {
  echo "Rebuilding and restarting Mestra backend..."
  dc up -d --build --remove-orphans
  sleep 3
  curl -fsS --max-time 5 http://127.0.0.1:8080/health && echo ""
}

cmd_restart() {
  dc restart
  dc ps
}

cmd_stop() {
  dc down
}

cmd_backup() {
  load_pg_env
  mkdir -p "$BACKUP_DIR"
  chmod 700 "$BACKUP_DIR"

  local stamp
  stamp="$(date -u +%Y%m%d_%H%M%S)"
  local out_file="$BACKUP_DIR/mestra_${stamp}.sql.gz"

  echo "Creating PostgreSQL backup -> $out_file"
  dc exec -T postgres pg_dump -U "$PG_USER" -d "$PG_DB" --clean --if-exists | gzip -9 > "$out_file"
  chmod 600 "$out_file"

  # Prune backups older than 14 days
  find "$BACKUP_DIR" -type f -name 'mestra_*.sql.gz' -mtime +14 -delete 2>/dev/null || true
  echo "Backup complete ($(du -h "$out_file" | awk '{print $1}'))."
}

cmd_restore() {
  local file="${1:-}"
  if [[ -z "$file" || ! -f "$file" ]]; then
    echo "Usage: $0 restore <path/to/backup.sql.gz>" >&2
    exit 1
  fi
  load_pg_env
  echo "WARNING: This will overwrite database '$PG_DB' with $file."
  read -r -p "Type YES to confirm: " confirm
  if [[ "$confirm" != "YES" ]]; then
    echo "Cancelled."
    exit 0
  fi
  gunzip -c "$file" | dc exec -T postgres psql -v ON_ERROR_STOP=1 -U "$PG_USER" -d "$PG_DB"
  echo "Restore complete."
}

cmd_set_tier() {
  local target_user="${1:-}"
  local tier="${2:-}"
  local days="${3:-30}"

  if [[ -z "$target_user" || ! "$tier" =~ ^(free|plus|pro)$ ]]; then
    echo "Usage: $0 set-tier <email_or_username_or_id> <free|plus|pro> [days=30]" >&2
    exit 1
  fi
  if [[ ! "$days" =~ ^[0-9]+$ ]] || [[ "$days" -le 0 ]]; then
    echo "ERROR: days must be a positive integer." >&2
    exit 1
  fi

  load_pg_env

  if [[ "$tier" == "free" ]]; then
    dc exec -T postgres psql -v ON_ERROR_STOP=1 -U "$PG_USER" -d "$PG_DB" \
      -v target_user="$target_user" \
      -c "UPDATE users SET subscription_tier = 'free', subscription_expires_at = NULL WHERE id = :'target_user' OR lower(username) = lower(:'target_user') OR lower(email) = lower(:'target_user') RETURNING id, username, email, subscription_tier, subscription_expires_at;"
  else
    dc exec -T postgres psql -v ON_ERROR_STOP=1 -U "$PG_USER" -d "$PG_DB" \
      -v target_user="$target_user" \
      -v target_tier="$tier" \
      -v target_days="$days" \
      -c "UPDATE users SET subscription_tier = :'target_tier', subscription_expires_at = NOW() + (:'target_days' || ' days')::interval WHERE id = :'target_user' OR lower(username) = lower(:'target_user') OR lower(email) = lower(:'target_user') RETURNING id, username, email, subscription_tier, subscription_expires_at;"
  fi
}

cmd_usage_today() {
  load_pg_env
  local today
  today="$(date -u +%Y-%m-%d)"
  echo "=== AI Coach Usage for UTC Day: $today ==="
  dc exec -T postgres psql -U "$PG_USER" -d "$PG_DB" \
    -v today="$today" \
    -c "SELECT tier, COUNT(*) AS messages, SUM(CASE WHEN thinking_enabled THEN 1 ELSE 0 END) AS thinking_msgs, COALESCE(SUM(prompt_tokens),0) AS input_tokens, COALESCE(SUM(completion_tokens),0) AS output_tokens, COALESCE(SUM(cached_tokens),0) AS cached_tokens, COALESCE(SUM(total_tokens),0) AS total_tokens FROM coach_usage_events WHERE day_key = :'today' GROUP BY tier ORDER BY tier;"
}

cmd_rotate_kaya_key() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: $ENV_FILE not found. Run deploy_vps.sh first." >&2
    exit 1
  fi
  local new_key=""
  read -r -s -p "Enter new KAYA_API_KEY (hidden): " new_key
  echo ""
  if [[ -z "$new_key" ]]; then
    echo "Empty key; aborted." >&2
    exit 1
  fi

  local tmp_file
  tmp_file="$(mktemp)"
  chmod 600 "$tmp_file"
  local found=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "KAYA_API_KEY="* ]]; then
      printf 'KAYA_API_KEY=%s\n' "$new_key" >> "$tmp_file"
      found=1
    else
      printf '%s\n' "$line" >> "$tmp_file"
    fi
  done < "$ENV_FILE"
  if [[ "$found" -eq 0 ]]; then
    printf 'KAYA_API_KEY=%s\n' "$new_key" >> "$tmp_file"
  fi
  mv "$tmp_file" "$ENV_FILE"
  chmod 600 "$ENV_FILE"

  echo "Recreating poland-api with updated KAYA_API_KEY..."
  dc up -d --force-recreate poland-api
  sleep 3
  curl -fsS --max-time 5 http://127.0.0.1:8080/health && echo ""
}

cmd_otp_status() {
  echo "=== Melipayamak SMS OTP Status ==="
  curl -fsS --max-time 4 http://127.0.0.1:8080/api/v1/auth/otp/status || echo "OTP status endpoint unreachable"
  echo ""
}

cmd_audio_status() {
  local audio_dir="$BACKEND_DIR/assets/audio"
  echo "=== Static HD Audio Packs ($audio_dir) ==="
  if [[ ! -d "$audio_dir" ]]; then
    echo "No audio directory yet. Run: sudo bash $SCRIPT_DIR/generate_hd_audio_vps.sh --priority"
    return 0
  fi
  local total_packs
  total_packs="$(find "$audio_dir" -type f -name '*.polpack' | wc -l | tr -d ' ')"
  echo "Total .polpack files: ${total_packs}"
  du -sh "$audio_dir" 2>/dev/null || true
  for lang in en es de fr tr ar ru zh hy; do
    if [[ -d "$audio_dir/$lang/packs" ]]; then
      local cnt sz
      cnt="$(find "$audio_dir/$lang/packs" -type f -name '*.polpack' | wc -l | tr -d ' ')"
      sz="$(du -sh "$audio_dir/$lang" 2>/dev/null | awk '{print $1}')"
      printf "  %-4s : %3s packs (%s)\n" "$lang" "$cnt" "${sz:-0}"
    fi
  done
}

upsert_env_manage() {
  local key="$1"
  local val="$2"
  local tmp_file
  tmp_file="$(mktemp)"
  chmod 600 "$tmp_file"
  local found=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "${key}="* ]]; then
      printf '%s=%s\n' "$key" "$val" >> "$tmp_file"
      found=1
    else
      printf '%s\n' "$line" >> "$tmp_file"
    fi
  done < "$ENV_FILE"
  if [[ "$found" -eq 0 ]]; then
    printf '%s=%s\n' "$key" "$val" >> "$tmp_file"
  fi
  mv "$tmp_file" "$ENV_FILE"
  chmod 600 "$ENV_FILE"
}

cmd_rotate_melipayamak_key() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: $ENV_FILE not found. Run deploy_vps.sh first." >&2
    exit 1
  fi
  echo "Select Melipayamak authentication mode:"
  echo "  1) Classic Panel REST (Username + UUID API Key as password)"
  echo "  2) Console REST API (Console Token)"
  read -r -p "Choose [1/2] (default 1): " mp_mode
  mp_mode="${mp_mode:-1}"

  if [[ "$mp_mode" == "2" ]]; then
    local new_key=""
    read -r -s -p "Enter new MELIPAYAMAK_API_KEY (hidden): " new_key
    echo ""
    if [[ -z "$new_key" ]]; then
      echo "Empty key; aborted." >&2
      exit 1
    fi
    upsert_env_manage "MELIPAYAMAK_API_KEY" "$new_key"
    upsert_env_manage "MELIPAYAMAK_USERNAME" ""
    upsert_env_manage "MELIPAYAMAK_PASSWORD" ""
  else
    local new_user="" new_pass=""
    read -r -p "Enter MELIPAYAMAK_USERNAME (e.g. 917xxxxxxx): " new_user
    read -r -s -p "Enter Melipayamak UUID API Key (MELIPAYAMAK_PASSWORD, hidden): " new_pass
    echo ""
    if [[ -z "$new_user" || -z "$new_pass" ]]; then
      echo "Username and password/API key are both required; aborted." >&2
      exit 1
    fi
    upsert_env_manage "MELIPAYAMAK_USERNAME" "$new_user"
    upsert_env_manage "MELIPAYAMAK_PASSWORD" "$new_pass"
    upsert_env_manage "MELIPAYAMAK_API_KEY" ""
  fi

  local new_body_id=""
  read -r -p "Enter MELIPAYAMAK_BODY_ID (press Enter to keep current / default 412225): " new_body_id
  if [[ -n "$new_body_id" ]]; then
    upsert_env_manage "MELIPAYAMAK_BODY_ID" "$new_body_id"
  fi

  echo "Recreating poland-api with updated Melipayamak credentials..."
  dc up -d --force-recreate poland-api
  sleep 3
  curl -fsS --max-time 5 http://127.0.0.1:8080/api/v1/auth/otp/status && echo ""
}

usage() {
  cat <<'EOF'
Mestra (مسترا) Backend VPS Management CLI

Usage: bash backend/scripts/manage.sh <command> [args]

Commands:
  status                                    Show container status, health, disk, RAM & swap
  otp-status                                Check Melipayamak SMS OTP readiness
  audio-status                              Show generated HD audio packs count & disk size
  logs [poland-api|postgres|caddy]          Stream container logs
  update                                    Rebuild Go backend & restart cleanly
  restart                                   Restart all containers
  stop                                      Stop containers (preserves database volume)
  backup                                    Create compressed PostgreSQL backup (14-day retention)
  restore <backup.sql.gz>                   Restore PostgreSQL backup
  set-tier <user> <free|plus|pro> [days]    Upgrade/downgrade a user's subscription tier
  usage-today                               Show today's Kaya AI message & token totals
  rotate-kaya-key                           Update KAYA_API_KEY safely & reload API
  rotate-melipayamak-key                    Update Melipayamak Classic/Console credentials & reload API
EOF
}

cmd="${1:-help}"
shift || true

case "$cmd" in
  status)                 cmd_status "$@" ;;
  otp-status)             cmd_otp_status "$@" ;;
  audio-status)           cmd_audio_status "$@" ;;
  logs)                   cmd_logs "$@" ;;
  update)                 cmd_update "$@" ;;
  restart)                cmd_restart "$@" ;;
  stop)                   cmd_stop "$@" ;;
  backup)                 cmd_backup "$@" ;;
  restore)                cmd_restore "$@" ;;
  set-tier)               cmd_set_tier "$@" ;;
  usage-today)            cmd_usage_today "$@" ;;
  rotate-kaya-key)        cmd_rotate_kaya_key "$@" ;;
  rotate-melipayamak-key) cmd_rotate_melipayamak_key "$@" ;;
  *)                      usage ;;
esac
