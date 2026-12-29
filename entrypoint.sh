#!/usr/bin/env bash

set -Eeuo pipefail

APP_USER=app
VNC_PID=
JWM_PID=
JRIVER_PID=
PREVENT_MINIMIZE_PID=

cleanup() {
    local pid
    trap - EXIT INT TERM
    for pid in "$PREVENT_MINIMIZE_PID" "$JRIVER_PID" "$JWM_PID" "$VNC_PID"; do
        if [[ -n "$pid" ]]; then
            kill "$pid" 2>/dev/null || true
        fi
    done
    for pid in "$PREVENT_MINIMIZE_PID" "$JRIVER_PID" "$JWM_PID" "$VNC_PID"; do
        if [[ -n "$pid" ]]; then
            wait "$pid" 2>/dev/null || true
        fi
    done
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p /config "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR"

if getent group "$APP_USER" >/dev/null; then
    groupmod --non-unique --gid "$GROUP_ID" "$APP_USER"
else
    groupadd --non-unique --gid "$GROUP_ID" "$APP_USER"
fi

if getent passwd "$APP_USER" >/dev/null; then
    usermod --non-unique --uid "$USER_ID" --gid "$GROUP_ID" --home-dir /config "$APP_USER"
else
    useradd --non-unique --uid "$USER_ID" --gid "$GROUP_ID" \
        --home-dir /config --no-create-home --shell /usr/sbin/nologin "$APP_USER"
fi

if [[ "${TAKE_CONFIG_OWNERSHIP:-1}" == "1" ]]; then
    chown -R "$USER_ID:$GROUP_ID" /config
fi
chown "$USER_ID:$GROUP_ID" "$XDG_RUNTIME_DIR"
chmod 0700 "$XDG_RUNTIME_DIR"

Xvnc "$DISPLAY" \
    -geometry "${DISPLAY_WIDTH}x${DISPLAY_HEIGHT}" \
    -depth 24 \
    -desktop JRiver \
    -IdleTimeout 0 \
    -MaxDisconnectionTime 0 \
    -MaxConnectionTime 0 \
    -MaxIdleTime 0 \
    -SecurityTypes None \
    -rfbport 5900 \
    -localhost 1 &
VNC_PID=$!

for _ in {1..50}; do
    [[ -S "/tmp/.X11-unix/X${DISPLAY#:}" ]] && break
    kill -0 "$VNC_PID"
    sleep 0.1
done
if [[ ! -S "/tmp/.X11-unix/X${DISPLAY#:}" ]]; then
    echo "TigerVNC failed to create the X display socket." >&2
    exit 1
fi

export HOME=/config
jwm &
JWM_PID=$!

read -r -a mc_options <<< "${MC_STARTUP_OPTIONS:-/MediaServer}"
runuser -u "$APP_USER" -- env \
    HOME=/config \
    DISPLAY="$DISPLAY" \
    XDG_DATA_HOME="$XDG_DATA_HOME" \
    XDG_CONFIG_HOME="$XDG_CONFIG_HOME" \
    XDG_CACHE_HOME="$XDG_CACHE_HOME" \
    XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
    "mediacenter${JRIVER_RELEASE}" "${mc_options[@]}" &
JRIVER_PID=$!

/usr/local/bin/prevent-minimize &
PREVENT_MINIMIZE_PID=$!

status=0
wait "$JRIVER_PID" || status=$?
exit "$status"
