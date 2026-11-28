#!/usr/bin/env bash
set -Eeuo pipefail

DATA_DIR=${DATA_DIR:-/data}
SERVER_DIR=${SERVER_DIR:-$DATA_DIR/server}
GAME_DIR="$SERVER_DIR/Pal"
EXE="$GAME_DIR/Binaries/Win64/PalServer-Win64-Shipping-Cmd.exe"
LOG_DIR="$GAME_DIR/Saved/Logs"
GAME_PORT=${GAME_PORT:-8211}
QUERY_PORT=${QUERY_PORT:-27016}
REST_API_PORT=${REST_API_PORT:-8212}

log() { printf '%s %s\n' "$(date -Iseconds)" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }

send_log() {
  local level=$1; shift
  [[ -n ${WEBHOOK_URL:-} ]] || return 0
  python3 /opt/palworld/scripts/send-log.py "$level" "$*" || log "WARN: webhook delivery failed"
}

wait_for_udp_listener() {
  local deadline=$((SECONDS + ${1:-600}))
  while (( SECONDS < deadline )); do
    if awk -v port="$(printf '%04X' "$GAME_PORT")" '$2 ~ (":" port "$") { found=1 } END { exit !found }' /proc/net/udp /proc/net/udp6 2>/dev/null; then
      return 0
    fi
    sleep 5
  done
  return 1
}

healthcheck() {
  pgrep -f '[P]alServer-Win64-Shipping-Cmd.exe' >/dev/null || exit 1
  awk -v port="$(printf '%04X' "$GAME_PORT")" '$2 ~ (":" port "$") { found=1 } END { exit !found }' /proc/net/udp /proc/net/udp6 2>/dev/null
}

case "${1:-}" in
  healthcheck) healthcheck ;;
esac
