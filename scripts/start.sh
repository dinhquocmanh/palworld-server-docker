#!/usr/bin/env bash
set -Eeuo pipefail
source /opt/palworld/scripts/functions.sh

export HOME=/data/home
export WINEPREFIX=${WINEPREFIX:-/data/wineprefix}
export WINEARCH=win64
export WINEDLLOVERRIDES=${WINEDLLOVERRIDES:-mscoree,mshtml=}
export WINEDEBUG=${WINEDEBUG:--all}
export DISPLAY=${DISPLAY:-:99}
mkdir -p "$HOME" "$SERVER_DIR" "$DATA_DIR/depotdownloader" "$DATA_DIR/logs"

update_game() {
  local args=( -app 2394010 -dir "$SERVER_DIR" -os windows )
  if [[ -n ${STEAM_USERNAME:-} ]]; then
    args+=( -username "$STEAM_USERNAME" )
    [[ -n ${STEAM_PASSWORD:-} ]] && args+=( -password "$STEAM_PASSWORD" )
  fi
  [[ ${VALIDATE_ON_UPDATE:-false} == true ]] && args+=( -validate )
  log "Downloading/updating Palworld Windows dedicated server with DepotDownloader"
  send_log INFO "Palworld: DepotDownloader update started"
  (cd "$DATA_DIR/depotdownloader" && DepotDownloader "${args[@]}")
}

if [[ ${UPDATE_ON_START:-true} == true || ! -x "$EXE" ]]; then
  update_game
fi
[[ -f "$EXE" ]] || die "Palworld executable missing after DepotDownloader: $EXE"

CONFIG="$GAME_DIR/Saved/Config/WindowsServer/PalWorldSettings.ini"
mkdir -p "$(dirname "$CONFIG")"
SERVER_NAME_ESCAPED=${SERVER_NAME:-Palworld Wine Docker}
SERVER_DESCRIPTION_ESCAPED=${SERVER_DESCRIPTION:-Palworld Windows dedicated server}
printf '%s\n' '[/Script/Pal.PalGameWorldSettings]' > "$CONFIG"
printf 'OptionSettings=(ServerPlayerMaxNum=%s,ServerName="%s",ServerDescription="%s",AdminPassword="%s",ServerPassword="%s",PublicIP="%s",PublicPort=%s,bIsMultiplay=true,bIsPvP=false,bUseAuth=%s,bEnableInvaderEnemy=true,bEnableFastTravel=true,bEnableRestAPI=%s,RESTAPIPort=%s)\n' \
  "${MAX_PLAYERS:-32}" "$SERVER_NAME_ESCAPED" "$SERVER_DESCRIPTION_ESCAPED" "${ADMIN_PASSWORD:-}" "${SERVER_PASSWORD:-}" "${PUBLIC_IP:-}" "${PUBLIC_PORT:-$GAME_PORT}" "${USE_AUTH:-true}" "${REST_API_ENABLED:-true}" "$REST_API_PORT" >> "$CONFIG"

args=("$EXE" "-port=$GAME_PORT" "-queryport=$QUERY_PORT" -log -useperfthreads -NoAsyncLoadingThread -UseMultithreadForDS)
[[ ${COMMUNITY_SERVER:-true} == true ]] && args+=(-publiclobby)
log "Starting Palworld Windows server via Wine: game UDP=$GAME_PORT query=$QUERY_PORT REST TCP=$REST_API_PORT"
send_log INFO "Palworld: server starting"
set +e
wine "${args[@]}" 2>&1 | tee -a "$DATA_DIR/logs/palworld-console.log"
status=${PIPESTATUS[0]}
set -e
send_log ERROR "Palworld: Wine process exited with status $status"
exit "$status"
