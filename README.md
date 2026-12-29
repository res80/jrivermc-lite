# JRiver Media Center mit TigerVNC

Ein schlanker Container fuer JRiver Media Center mit virtuellem X-Desktop und
TigerVNC. Der Webclient, noVNC, nginx, Websockify und die zugehoerige Web-API
sind nicht enthalten. JWM dient als leichter Fenstermanager fuer JRiver.

## Bauen

Standardmaessig wird JRiver 36 aus dem `latest`-Repository fuer Debian Trixie
installiert:

```sh
docker build -t jrivermc-lite .
```

Version, Repository-Zweig und Debian-Basisimage lassen sich beim Bauen
anpassen:

```sh
docker build \
  --build-arg JRIVER_RELEASE=36 \
  --build-arg JRIVER_TAG=latest \
  --build-arg APT_REPOSITORY=trixie \
  -t jrivermc-lite .
```

Alternativ kann mit `DEB_URL` eine JRiver-`.deb`-Datei installiert werden.

## Starten

```sh
docker run -d \
  --name jrivermc \
  --restart unless-stopped \
  -p 5900:5900 \
  -p 52100:52100 \
  -p 52101:52101 \
  -p 52199:52199 \
  -p 1900:1900/udp \
  -v /path/to/config:/config \
  -v /path/to/media:/data/media:ro \
  jrivermc-lite
```

Mit einem VNC-Client unter `<HOST-IP>:5900` verbinden. JRiver laeuft
standardmaessig mit der Option `/MediaServer`. Zum Aendern kann
`MC_STARTUP_OPTIONS` gesetzt werden. `USER_ID` und `GROUP_ID` (Standardwert
jeweils `1000`) legen fest, unter welcher numerischen Benutzer- und
Gruppen-ID JRiver laeuft.

Die JRiver-Einstellungen werden in `/config` gespeichert. Medien koennen an
beliebige Pfade im Container gebunden werden; das Beispiel verwendet
`/data/media`.

## Sicherheit und Netzwerk

TigerVNC lauscht auf Port 5900 auf allen Container-Interfaces und verwendet
**keine Authentifizierung oder Verschluesselung**. Veroeffentliche diesen Port
nicht im oeffentlichen Internet. Beschraenke den Zugriff auf ein
vertrauenswuerdiges LAN oder schuetze ihn mit einer Firewall bzw. einem VPN.

Die Ports 52100, 52101 und 52199 werden von JRiver verwendet. UDP-Port 1900
wird fuer Netzwerkerkennung benoetigt; je nach Docker-Netzwerk kann dafuer
Host-Netzwerkmodus erforderlich sein.

## Ursprung

Die JRiver-Paketinstallation und die grundlegende Containeridee orientieren
sich an [shiomax/jrivermc-docker](https://gitlab.com/shiomax/jrivermc-docker).
