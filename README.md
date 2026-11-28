# Palworld Windows Dedicated Server on WineHQ Stable

This Compose project runs the Windows Palworld dedicated-server app (`2394010`) under WineHQ Stable on Linux AMD64. It intentionally uses DepotDownloader and does **not** install SteamCMD.

## Layout

All mutable files live below `./data/` and are owned by host `ubuntu` (`1000:1000`):

- `data/server/` — Windows Palworld files, configuration and save games
- `data/wineprefix/` — persistent 64-bit Wine prefix with `vcrun2022`
- `data/depotdownloader/` — DepotDownloader state
- `data/logs/` — Xvfb and server console logs
- `data/backups/` — reserved backup location

## Start

```bash
cp .env.example .env
# Set ADMIN_PASSWORD to a strong non-default value.
mkdir -p data && chown 1000:1000 data
docker compose build --pull
docker compose up -d
docker compose logs -f
```

Stop: `docker compose down`. Update on the next start: leave `UPDATE_ON_START=true` then run `docker compose up -d`.

## Networking

- `8211/udp`: Palworld gameplay
- `27016/udp` and `27016/tcp`: query port (this project avoids host `27015`, already used by SCUM)
- `8212/tcp`: optional Palworld REST API

Set router/NAT rules to forward UDP `8211` and `27016` to this host. If the host is behind carrier-grade NAT, public reachability cannot be enabled locally.

## Health criteria

A healthy container requires the Wine game process and the game-owned UDP socket on port 8211. Docker's published port alone is not sufficient proof. The health check has a 10-minute start grace period for the initial game download and Wine/Unreal startup.

## Notes

- First startup downloads several GB and initializes Wine, so it takes longer than restarts.
- Anonymous DepotDownloader access is attempted by default. If Steam denies it, set `STEAM_USERNAME` and `STEAM_PASSWORD` in private `.env`; it is gitignored.
- Direct edits to `data/server/Pal/Saved/Config/WindowsServer/PalWorldSettings.ini` are regenerated at each container start from `.env`.
- `REST_API_ENABLED=true` exposes an administrative API. Restrict TCP 8212 at firewall/router if it is only needed privately.
- WINEDLLOVERRIDES='dwmapi=n,b;d3d9=n,b'