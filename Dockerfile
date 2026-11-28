# syntax=docker/dockerfile:1
FROM --platform=linux/amd64 debian:bookworm-slim

ARG DEPOT_DOWNLOADER_VERSION=3.4.0
ARG WINE_BRANCH=stable

ENV DEBIAN_FRONTEND=noninteractive \
    DOTNET_ROOT=/usr/share/dotnet \
    PATH=/usr/share/dotnet:/opt/depotdownloader:${PATH} \
    HOME=/home/ubuntu \
    WINEARCH=win64 \
    WINEPREFIX=/data/wineprefix \
    # Disable Wine's optional Mono/Gecko GUI installers in a headless container. \
    WINEDLLOVERRIDES=mscoree,mshtml= \
    WINEDEBUG=-all \
    DISPLAY=:99 \
    LANG=C.UTF-8

# WineHQ stable + 32-bit dependencies (required by Winetricks) and runtime tools.
RUN dpkg --add-architecture i386 \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl wget gnupg unzip xz-utils \
      python3 procps iproute2 netcat-openbsd \
      xvfb xauth winbind cabextract \
      lib32z1 lib32ncurses6 lib32stdc++6 \
 && install -d -m 0755 /etc/apt/keyrings \
 && wget -qO /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key \
 && wget -qO /etc/apt/sources.list.d/winehq-bookworm.sources https://dl.winehq.org/wine-builds/debian/dists/bookworm/winehq-bookworm.sources \
 && apt-get update \
 && apt-get install -y --install-recommends winehq-${WINE_BRANCH} \
 && rm -rf /var/lib/apt/lists/*

# .NET runtime and DepotDownloader. SteamCMD is intentionally not installed.
RUN curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh \
 && chmod +x /tmp/dotnet-install.sh \
 && /tmp/dotnet-install.sh --channel 8.0 --runtime dotnet --install-dir /usr/share/dotnet \
 && ln -s /usr/share/dotnet/dotnet /usr/local/bin/dotnet \
 && rm -f /tmp/dotnet-install.sh \
 && curl -fsSL "https://github.com/SteamRE/DepotDownloader/releases/download/DepotDownloader_${DEPOT_DOWNLOADER_VERSION}/DepotDownloader-linux-x64.zip" -o /tmp/depotdownloader.zip \
 && install -d /opt/depotdownloader \
 && unzip -q /tmp/depotdownloader.zip -d /opt/depotdownloader \
 && chmod +x /opt/depotdownloader/DepotDownloader \
 && rm -f /tmp/depotdownloader.zip

# Winetricks upstream script; vcrun2022 is installed during first persistent-prefix init.
RUN curl -fsSL https://raw.githubusercontent.com/Winetricks/winetricks/master/src/winetricks -o /usr/local/bin/winetricks \
 && chmod +x /usr/local/bin/winetricks \
 && groupadd --gid 1000 ubuntu \
 && useradd --uid 1000 --gid 1000 --create-home --shell /bin/bash ubuntu \
 && install -d -o 1000 -g 1000 /data

COPY --chown=1000:1000 scripts/ /opt/palworld/scripts/
RUN chmod 0755 /opt/palworld/scripts/*.sh /opt/palworld/scripts/send-log.py

USER 1000:1000
WORKDIR /data
VOLUME ["/data"]
EXPOSE 8211/udp 27016/udp 27016/tcp 8212/tcp
HEALTHCHECK --interval=30s --timeout=10s --start-period=10m --retries=3 CMD /opt/palworld/scripts/functions.sh healthcheck
ENTRYPOINT ["/opt/palworld/scripts/init.sh"]
