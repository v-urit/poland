#!/usr/bin/env bash
# =============================================================================
# Mestra (مسترا) — Free Microsoft Edge Neural HD Audio Builder for VPS
#
# Tuned specifically for 1 vCPU / 2GB RAM / 40GB SSD (Ubuntu 24.04):
#   - Generates 96 kbps @ 24 kHz Neural HD speech -> mastered to crisp 64 kbps
#     @ 24 kHz studio MP3 inside atomic `.polpack` archives + manifest v2.
#   - Completely FREE (zero API key required), fully resumable if interrupted.
#   - Runs at low CPU/IO priority (`nice -n 10`, `--concurrency=4`) so the live
#     Go API + PostgreSQL stay fast for active users.
#   - Hard-links finished packs into `backend/assets/audio/` (ZERO extra SSD
#     space!) so Caddy immediately serves them at `https://api.mestra.ir/audio/`.
#
# Usage on VPS:
#   # 1) 5-second connectivity test across all 9 languages:
#   sudo bash backend/scripts/generate_hd_audio_vps.sh --smoke
#
#   # 2) Build priority audio first (A1-C2 lessons of all 9 langs + EN/DE vocab):
#   sudo bash backend/scripts/generate_hd_audio_vps.sh --priority --background
#
#   # 3) Build ALL 9 languages (A1-C2 lessons + full vocab) in background tmux:
#   sudo bash backend/scripts/generate_hd_audio_vps.sh --all --background
#
#   # 4) Custom language/level run:
#   sudo bash backend/scripts/generate_hd_audio_vps.sh --lang=en,de --levels=a1,a2
#
#   # Monitor background tmux session anytime (even after SSH reconnect):
#   tmux attach -t mestra-audio     (press Ctrl+B then D to detach safely)
# =============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$BACKEND_DIR/.." && pwd)"
PIPELINE_SCRIPT="$REPO_ROOT/scripts/studio_tts_pipeline.mjs"
PUBLIC_AUDIO_DIR="$REPO_ROOT/public/audio"
BACKEND_AUDIO_DIR="$BACKEND_DIR/assets/audio"
EDGE_TOOL_DIR="/tmp/edge_tts_tool"
TMUX_SESSION="mestra-audio"
LOG_FILE="/var/log/mestra-hd-audio.log"

ALL_LANGS=(en es de fr tr ar ru zh hy)

ACTION="priority"
CUSTOM_LANGS=""
CUSTOM_LEVELS="a1,a2,b1,b2,c1,c2"
CONCURRENCY="${AUDIO_CONCURRENCY:-4}"
RUN_BG=0
IN_TMUX_WORKER=0

RAW_ARGS=("$@")
for arg in "$@"; do
  case "$arg" in
    --smoke)       ACTION="smoke" ;;
    --lessons)     ACTION="lessons" ;;
    --priority)    ACTION="priority" ;;
    --all)         ACTION="all" ;;
    --lang=*)      ACTION="custom"; CUSTOM_LANGS="${arg#--lang=}" ;;
    --levels=*)    CUSTOM_LEVELS="${arg#--levels=}" ;;
    --concurrency=*) CONCURRENCY="${arg#--concurrency=}" ;;
    --background|--bg) RUN_BG=1 ;;
    --_worker)     IN_TMUX_WORKER=1 ;;
    -h|--help)
      sed -n '2,31p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg (use --help)" >&2
      exit 1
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
  fail "Please run with sudo: sudo bash $0 $*"
fi

if [[ ! -f "$PIPELINE_SCRIPT" ]]; then
  fail "Missing pipeline script at $PIPELINE_SCRIPT"
fi

ensure_dependencies() {
  info "Checking Node.js 20+, ffmpeg, and tmux..."
  export DEBIAN_FRONTEND=noninteractive

  local need_apt=0
  command -v ffmpeg >/dev/null 2>&1 || need_apt=1
  command -v tmux >/dev/null 2>&1 || need_apt=1
  command -v curl >/dev/null 2>&1 || need_apt=1
  if [[ "$need_apt" -eq 1 ]]; then
    apt-get update -qq
    apt-get install -y -qq ffmpeg tmux curl ca-certificates gnupg
  fi

  local node_major=0
  if command -v node >/dev/null 2>&1; then
    node_major="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
  fi
  if [[ "$node_major" -lt 20 ]]; then
    info "Installing Node.js 22 LTS..."
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null
    apt-get install -y -qq nodejs
  fi
  ok "Node $(node -v), ffmpeg, and tmux ready."

  if [[ ! -d "$EDGE_TOOL_DIR/node_modules/msedge-tts" ]] && [[ ! -d "$REPO_ROOT/node_modules/msedge-tts" ]]; then
    info "Installing free msedge-tts tool into $EDGE_TOOL_DIR..."
    mkdir -p "$EDGE_TOOL_DIR"
    npm install --no-audit --no-fund --prefix "$EDGE_TOOL_DIR" msedge-tts >/dev/null
  fi
  ok "msedge-tts ready."
}

prepare_audio_dirs() {
  mkdir -p "$PUBLIC_AUDIO_DIR" "$BACKEND_AUDIO_DIR"
  for lang in "${ALL_LANGS[@]}"; do
    mkdir -p "$PUBLIC_AUDIO_DIR/$lang/packs"
  done
}

sync_to_backend_audio() {
  mkdir -p "$BACKEND_AUDIO_DIR"
  # Hard-link files on same filesystem so we use ZERO extra SSD space (fallback to cp -a if cross-device)
  cp -alf "$PUBLIC_AUDIO_DIR/." "$BACKEND_AUDIO_DIR/" 2>/dev/null \
    || cp -a "$PUBLIC_AUDIO_DIR/." "$BACKEND_AUDIO_DIR/"
  chmod -R a+rX "$BACKEND_AUDIO_DIR"
  local pack_count total_sz
  pack_count="$(find "$BACKEND_AUDIO_DIR" -type f -name '*.polpack' | wc -l | tr -d ' ')"
  total_sz="$(du -sh "$BACKEND_AUDIO_DIR" 2>/dev/null | awk '{print $1}')"
  ok "Synced to backend/assets/audio (${pack_count} .polpack files, ${total_sz:-0}) — live immediately via Caddy!"
}

run_pipeline() {
  local mode="$1"
  local langs="$2"
  local levels="$3"

  info "Running HD Neural pipeline: mode=${mode} lang=${langs} levels=${levels} concurrency=${CONCURRENCY}"
  nice -n 10 node "$PIPELINE_SCRIPT" \
    --provider=neural \
    --mode="$mode" \
    --lang="$langs" \
    --levels="$levels" \
    --concurrency="$CONCURRENCY" \
    --max-seconds=0
}

launch_in_tmux_if_requested() {
  if [[ "$RUN_BG" -eq 1 && "$IN_TMUX_WORKER" -eq 0 ]]; then
    ensure_dependencies
    if tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
      warn "A background audio build session '$TMUX_SESSION' is already running!"
      echo "  View live progress: tmux attach -t $TMUX_SESSION"
      echo "  Or tail log file  : tail -f $LOG_FILE"
      exit 0
    fi

    local forwarded=()
    for a in "${RAW_ARGS[@]}"; do
      [[ "$a" == "--background" || "$a" == "--bg" ]] && continue
      forwarded+=("$a")
    done
    forwarded+=("--_worker")

    local cmd_str
    cmd_str="$(printf '%q ' bash "$0" "${forwarded[@]}")"
    tmux new-session -d -s "$TMUX_SESSION" "bash -lc '${cmd_str} 2>&1 | tee -a ${LOG_FILE}'"
    ok "HD Audio build started in background tmux session: $TMUX_SESSION"
    echo "  Watch live progress : tmux attach -t $TMUX_SESSION  (detach safely: Ctrl+B then D)"
    echo "  Check log anytime   : tail -f $LOG_FILE"
    echo "  Check pack status   : sudo bash $SCRIPT_DIR/manage.sh audio-status"
    exit 0
  fi
}

main() {
  launch_in_tmux_if_requested
  ensure_dependencies
  prepare_audio_dirs

  case "$ACTION" in
    smoke)
      info "Running 5-second Edge Neural HD connectivity test across all 9 languages..."
      run_pipeline "smoke" "all" "a1"
      ok "Smoke test PASSED! This VPS can reach Microsoft Edge Neural HD cleanly."
      echo "Next step: run priority build in background:"
      echo "  sudo bash $0 --priority --background"
      ;;

    lessons)
      for lang in "${ALL_LANGS[@]}"; do
        run_pipeline "lessons" "$lang" "$CUSTOM_LEVELS"
        sync_to_backend_audio
      done
      ok "All 9 languages' lesson HD audio packs are LIVE!"
      ;;

    priority)
      info "Phase 1/3: Building A1-C2 lesson audio for all 9 languages (fast, ~6,200 clips)..."
      for lang in "${ALL_LANGS[@]}"; do
        run_pipeline "lessons" "$lang" "a1,a2,b1,b2,c1,c2"
        sync_to_backend_audio
      done

      info "Phase 2/3: Building A1 vocabulary HD audio for all 9 languages..."
      for lang in "${ALL_LANGS[@]}"; do
        run_pipeline "vocab" "$lang" "a1"
        sync_to_backend_audio
      done

      info "Phase 3/3: Building remaining A2-C2 vocabulary HD audio for English & German..."
      for lang in en de; do
        run_pipeline "vocab" "$lang" "a2,b1,b2,c1,c2"
        sync_to_backend_audio
      done

      ok "Priority HD audio complete and LIVE!"
      echo "To finish remaining languages' A2-C2 vocabulary in background:"
      echo "  sudo bash $0 --all --background"
      ;;

    all)
      info "Building COMPLETE HD Neural audio for all 9 languages (lessons + full A1-C2 vocabulary)..."
      for lang in "${ALL_LANGS[@]}"; do
        run_pipeline "all" "$lang" "$CUSTOM_LEVELS"
        sync_to_backend_audio
      done
      ok "ALL 9 languages (A1-C2 lessons + vocabulary) HD audio packs are COMPLETE and LIVE!"
      ;;

    custom)
      if [[ -z "$CUSTOM_LANGS" ]]; then
        fail "Specify languages with --lang=en,de"
      fi
      run_pipeline "all" "$CUSTOM_LANGS" "$CUSTOM_LEVELS"
      sync_to_backend_audio
      ok "Custom HD audio build (${CUSTOM_LANGS} / ${CUSTOM_LEVELS}) is COMPLETE and LIVE!"
      ;;
  esac
}

main "$@"
