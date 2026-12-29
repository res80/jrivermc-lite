# JRiver Media Center mit TigerVNC

Ein schlanker Container fuer JRiver Media Center mit virtuellem X-Desktop und
TigerVNC. Der Webclient, noVNC, nginx, Websockify und die zugehoerige Web-API
sind nicht enthalten. JWM dient als leichter Fenstermanager fuer JRiver.

## Bauen

Standardmaessig wird JRiver 35 aus dem `latest`-Repository fuer Debian Trixie
installiert:

```sh
podman build -t localhost/jrivermc-lite:latest .
```

Version, Repository-Zweig und Debian-Basisimage lassen sich beim Bauen
anpassen:

```sh
podman build \
  --build-arg JRIVER_RELEASE=35 \
  --build-arg JRIVER_TAG=latest \
  --build-arg APT_REPOSITORY=trixie \
  -t localhost/jrivermc-lite:latest .
```

Alternativ kann mit `DEB_URL` eine JRiver-`.deb`-Datei installiert werden.

## In GHCR veroeffentlichen

Der Container kann manuell ueber GitHub Actions gebaut und nach GHCR gepusht
werden. Unter **Actions** den Workflow **Publish container** auswaehlen, auf
**Run workflow** klicken und den gewuenschten Image-Tag angeben
(standardmaessig `latest`). Das Image wird als
`ghcr.io/res80/jrivermc-lite:<tag>` veroeffentlicht.

## Starten

Podman Quadlet verwaltet den Container ueber systemd. Erstelle zuerst die
Datenverzeichnisse und eine Quadlet-Datei in der Benutzersitzung:

```sh
mkdir -p ~/.config/containers/systemd /srv/jrivermc/config /srv/jrivermc/media

cat > ~/.config/containers/systemd/jrivermc.container <<'EOF'
[Unit]
Description=JRiver Media Center

[Container]
ContainerName=jrivermc
Image=localhost/jrivermc-lite:latest
Network=host
Volume=/srv/jrivermc/config:/config:Z
Volume=/srv/jrivermc/media:/data/media:ro,Z
Environment=USER_ID=1000
Environment=GROUP_ID=1000
Environment=MC_STARTUP_OPTIONS=/MediaServer

[Service]
Restart=always
TimeoutStartSec=900

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now jrivermc.service
```

Passe bei Bedarf die Pfade, `USER_ID`, `GROUP_ID` und
`MC_STARTUP_OPTIONS` vor dem Aktivieren an. Das local gebaute Image muss in
derselben Podman-Benutzersitzung vorhanden sein, die den Quadlet-Service
startet.

Das Container-Image kann alternativ direkt aus GHCR bezogen werden. Dazu in
der Quadlet-Datei `Image=localhost/jrivermc-lite:latest` durch
`Image=ghcr.io/res80/jrivermc-lite:latest` ersetzen.

Der Host-Netzwerkmodus ist fuer DLNA-/UPnP-Erkennung vorgesehen. JRiver-Ports
sind dadurch direkt auf dem Host erreichbar; Podman-`-p`-Portweiterleitungen
werden bei `Network=host` nicht benoetigt.

Status und Logs pruefen:

```sh
systemctl --user status jrivermc.service
journalctl --user -u jrivermc.service
```

Den Container nach Konfigurationsaenderungen neu starten:

```sh
systemctl --user restart jrivermc.service
```

Werden die Dienste auch nach Abmeldung des Benutzers benoetigt, kann Lingering
aktiviert werden:

```sh
loginctl enable-linger "$USER"
```

TigerVNC lauscht nur auf dem Loopback-Interface des Hosts. Vom Client aus den
SSH-Tunnel starten:

```sh
ssh -N -L 5900:127.0.0.1:5900 <USER>@<HOST>
```

Danach im VNC-Client mit `localhost:5900` verbinden. JRiver laeuft
standardmaessig mit der Option `/MediaServer`. Zum Aendern kann
`MC_STARTUP_OPTIONS` gesetzt werden. `USER_ID` und `GROUP_ID` (Standardwert
jeweils `1000`) legen fest, unter welcher numerischen Benutzer- und
Gruppen-ID JRiver laeuft. JRiver wird automatisch im Vollbild gestartet und
bei einer Minimierung wieder aktiviert; eine JWM-Taskleiste wird nicht
angezeigt.

Die JRiver-Einstellungen werden in `/config` gespeichert. Medien koennen an
beliebige Pfade im Container gebunden werden; das Beispiel verwendet
`/data/media`.

## Sicherheit und Netzwerk

TigerVNC verwendet **keine eigene Authentifizierung oder Verschluesselung**;
der Zugriff ist deshalb auf Loopback beschraenkt und sollte ueber den
verschluesselten SSH-Tunnel erfolgen. JRiver laeuft im Host-Netzwerkmodus,
pruefe daher die Firewall-Regeln fuer die JRiver-Ports.

JRiver verwendet die Ports 52100, 52101, 52199 sowie UDP-Port 1900 fuer
Netzwerkerkennung und DLNA-/UPnP-Funktionen.

## Ursprung

Die JRiver-Paketinstallation und die grundlegende Containeridee orientieren
sich an [shiomax/jrivermc-docker](https://gitlab.com/shiomax/jrivermc-docker).
