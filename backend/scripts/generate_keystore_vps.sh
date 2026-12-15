#!/usr/bin/env bash
# =============================================================================
# Mestra (مسترا) — One-Time Permanent Android Release Keystore Generator (VPS)
#
# Runs safely on Ubuntu 24.04 (even 1 vCPU / 2GB RAM) so you NEVER need a PC
# to generate your permanent Android signing key for Myket & direct APK release.
#
# Usage on VPS:
#   sudo bash backend/scripts/generate_keystore_vps.sh
#
# Outputs:
#   - /root/mestra-signing/mestra-release.jks           (chmod 600 — BACK THIS UP!)
#   - /root/mestra-signing/GITHUB_SECRETS_BACKUP.txt    (chmod 600 — exact 4 GitHub Secrets)
#
# Safety:
#   - Refuses to overwrite an existing keystore unless `--force` is passed.
#   - NEVER touches git-tracked files or commits secrets to the repository.
# =============================================================================

set -euo pipefail

OUT_DIR="${KEYSTORE_OUT_DIR:-/root/mestra-signing}"
KEYSTORE_PATH="$OUT_DIR/mestra-release.jks"
SECRETS_FILE="$OUT_DIR/GITHUB_SECRETS_BACKUP.txt"
KEY_ALIAS="${ANDROID_KEY_ALIAS:-mestra}"
DNAME="${KEYSTORE_DNAME:-CN=Mestra, OU=Mobile, O=Mestra, L=Tehran, C=IR}"
VALIDITY_DAYS="${KEYSTORE_VALIDITY_DAYS:-10000}"
FORCE=0

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    -h|--help)
      echo "Usage: sudo bash $0 [--force]"
      exit 0
      ;;
  esac
done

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
  fail "Please run with sudo: sudo bash $0"
fi

if [[ -f "$KEYSTORE_PATH" && "$FORCE" -ne 1 ]]; then
  warn "Permanent keystore ALREADY exists at: $KEYSTORE_PATH"
  warn "Overwriting it would prevent updating your app on Myket!"
  if [[ -f "$SECRETS_FILE" ]]; then
    echo ""
    info "To view your saved GitHub Secrets again, run:"
    echo "  sudo cat $SECRETS_FILE"
  fi
  echo ""
  info "If you truly want to replace it before publishing, pass --force."
  exit 0
fi

install_keytool_if_needed() {
  if command -v keytool >/dev/null 2>&1 && command -v openssl >/dev/null 2>&1; then
    ok "keytool & openssl already installed."
    return 0
  fi
  info "Installing lightweight OpenJDK headless JRE (keytool) + openssl..."
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq openjdk-21-jre-headless openssl ca-certificates
  ok "keytool installed ($(keytool -version 2>&1 | head -n1 || echo 'ready'))."
}

main() {
  install_keytool_if_needed

  umask 077
  mkdir -p "$OUT_DIR"
  chmod 700 "$OUT_DIR"

  if [[ -f "$KEYSTORE_PATH" && "$FORCE" -eq 1 ]]; then
    local backup_old="$OUT_DIR/mestra-release.old.$(date -u +%Y%m%d_%H%M%S).jks"
    mv "$KEYSTORE_PATH" "$backup_old"
    chmod 600 "$backup_old"
    warn "Moved previous keystore to $backup_old"
  fi

  local store_pass key_pass
  store_pass="$(openssl rand -hex 20)"
  key_pass="$(openssl rand -hex 20)"

  info "Generating permanent RSA-4096 PKCS12 Android keystore (valid ${VALIDITY_DAYS} days)..."
  keytool -genkeypair \
    -v \
    -keystore "$KEYSTORE_PATH" \
    -storetype PKCS12 \
    -keyalg RSA \
    -keysize 4096 \
    -validity "$VALIDITY_DAYS" \
    -alias "$KEY_ALIAS" \
    -storepass "$store_pass" \
    -keypass "$key_pass" \
    -dname "$DNAME" >/dev/null 2>&1

  chmod 600 "$KEYSTORE_PATH"

  local b64 sha1 sha256
  b64="$(base64 -w 0 "$KEYSTORE_PATH")"
  sha1="$(keytool -list -v -keystore "$KEYSTORE_PATH" -storepass "$store_pass" -alias "$KEY_ALIAS" 2>/dev/null | awk -F'SHA1: ' '/SHA1:/{print $2; exit}')"
  sha256="$(keytool -list -v -keystore "$KEYSTORE_PATH" -storepass "$store_pass" -alias "$KEY_ALIAS" 2>/dev/null | awk -F'SHA256: ' '/SHA256:/{print $2; exit}')"

  cat > "$SECRETS_FILE" <<EOF
# =============================================================================
# Mestra (ir.mestra.app) — PERMANENT Android Signing Secrets for GitHub Actions
# Created (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)
# Keystore File: $KEYSTORE_PATH
#
# Add these exact 4 Secrets in GitHub:
#   Repository -> Settings -> Secrets and variables -> Actions -> New repository secret
#
# NEVER commit this file to GitHub or share it publicly!
# =============================================================================

ANDROID_KEY_ALIAS=${KEY_ALIAS}

ANDROID_KEYSTORE_PASSWORD=${store_pass}

ANDROID_KEY_PASSWORD=${key_pass}

ANDROID_KEYSTORE_BASE64=${b64}

# -----------------------------------------------------------------------------
# Certificate Fingerprints (for Myket / App Verification)
# -----------------------------------------------------------------------------
SHA1=${sha1}
SHA256=${sha256}
EOF
  chmod 600 "$SECRETS_FILE"

  echo ""
  ok "=================================================================="
  ok " Permanent Mestra Android Keystore created successfully!"
  ok " Keystore file : $KEYSTORE_PATH (chmod 600)"
  ok " Secrets file  : $SECRETS_FILE (chmod 600)"
  ok " SHA-1         : ${sha1}"
  ok " SHA-256       : ${sha256}"
  ok "=================================================================="
  echo ""
  echo "Add these 4 Repository Secrets in GitHub (Settings -> Secrets and variables -> Actions):"
  echo "  1) ANDROID_KEY_ALIAS         = ${KEY_ALIAS}"
  echo "  2) ANDROID_KEYSTORE_PASSWORD = ${store_pass}"
  echo "  3) ANDROID_KEY_PASSWORD      = ${key_pass}"
  echo "  4) ANDROID_KEYSTORE_BASE64   = (printed below — copy the single full line)"
  echo ""
  echo "----- BEGIN ANDROID_KEYSTORE_BASE64 -----"
  echo "${b64}"
  echo "----- END ANDROID_KEYSTORE_BASE64 -----"
  echo ""
  warn "IMPORTANT: Save a private copy of $KEYSTORE_PATH and $SECRETS_FILE offline too."
  echo "Once these 4 Secrets are saved in GitHub, EVERY future APK build will automatically"
  echo "sign with this exact same key so Myket updates work smoothly forever."
}

main "$@"
