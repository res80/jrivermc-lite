ARG BASEIMAGE=public.ecr.aws/debian/debian:trixie-slim
FROM ${BASEIMAGE}

ARG JRIVER_RELEASE=35
ARG JRIVER_TAG=latest
ARG APT_REPOSITORY=trixie
ARG DEB_URL=repository

ENV DEBIAN_FRONTEND=noninteractive \
    JRIVER_RELEASE=${JRIVER_RELEASE} \
    DISPLAY=:0 \
    DISPLAY_WIDTH=1280 \
    DISPLAY_HEIGHT=768 \
    USER_ID=1000 \
    GROUP_ID=1000 \
    TAKE_CONFIG_OWNERSHIP=1 \
    HOME=/config \
    XDG_DATA_HOME=/config/xdg/data \
    XDG_CONFIG_HOME=/config/xdg/config \
    XDG_CACHE_HOME=/config/xdg/cache \
    XDG_RUNTIME_DIR=/tmp/run/user/app \
    MC_STARTUP_OPTIONS=/MediaServer

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        ffmpeg \
        fonts-wqy-zenhei \
        gnupg2 \
        inotify-tools \
        jwm \
        libgbm1 \
        libnss3 \
        libwebkit2gtk-4.1-0 \
        openssl \
        passwd \
        procps \
        tigervnc-standalone-server \
        tini \
        tzdata \
        util-linux \
        wget \
        wmctrl \
        x11-utils \
        xdotool; \
    if [ "${DEB_URL}" = "repository" ]; then \
        wget -qO- "https://dist.jriver.com/mediacenter@jriver.com.gpg.key" \
            | gpg --dearmor -o /usr/share/keyrings/jriver-com-archive-keyring.gpg; \
        printf '%s\n' \
            'Types: deb' \
            "URIs: https://dist.jriver.com/${JRIVER_TAG}/mediacenter/" \
            "Suites: ${APT_REPOSITORY}" \
            'Components: main' \
            'Signed-By: /usr/share/keyrings/jriver-com-archive-keyring.gpg' \
            'Trusted: yes' \
            > /etc/apt/sources.list.d/mediacenter.sources; \
        apt-get update; \
        apt-get install -y --no-install-recommends "mediacenter${JRIVER_RELEASE}"; \
    else \
        wget -q -O /tmp/jrivermc.deb "${DEB_URL}"; \
        apt-get install -y --no-install-recommends /tmp/jrivermc.deb; \
    fi; \
    rm -rf /var/lib/apt/lists/* /tmp/jrivermc.deb

COPY rootfs/ /
COPY entrypoint.sh /usr/local/bin/entrypoint
COPY prevent-minimize.sh /usr/local/bin/prevent-minimize
RUN chmod 0755 /usr/local/bin/entrypoint /usr/local/bin/prevent-minimize

VOLUME ["/config"]
EXPOSE 5900 52100 52101 52199 1900/udp

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint"]
