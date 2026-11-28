#!/usr/bin/env bash
set -Eeuo pipefail
source /opt/palworld/scripts/functions.sh

umask 027
mkdir -p "$DATA_DIR" "$SERVER_DIR" "$DATA_DIR/depotdownloader" "$DATA_DIR/logs" "$DATA_DIR/backups" "$DATA_DIR/wineprefix"
: > "$DATA_DIR/.write-test" && rm -f "$DATA_DIR/.write-test" || die "Cannot write $DATA_DIR; host data/ must be owned by 1000:1000"
export HOME=/data/home
export WINEPREFIX=${WINEPREFIX:-/data/wineprefix}
export WINEDLLOVERRIDES=${WINEDLLOVERRIDES:-mscoree,mshtml=}
mkdir -p "$HOME" "$WINEPREFIX"

# Xvfb prevents Wine GUI initialization from blocking a headless dedicated server.
rm -f /tmp/.X99-lock
Xvfb :99 -screen 0 1280x720x24 -nolisten tcp -ac >/data/logs/xvfb.log 2>&1 &
export DISPLAY=:99

if [[ ! -f "$WINEPREFIX/.palworld-wine-initialized" ]]; then
  log "Initializing persistent WineHQ ${WINEARCH} prefix"
  wineboot -u
  # Microsoft VC++ runtime is required by current Unreal Windows server builds.
  winetricks -q vcrun2022
  touch "$WINEPREFIX/.palworld-wine-initialized"
fi

exec /opt/palworld/scripts/start.sh
