FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=ko_KR.UTF-8 LC_ALL=ko_KR.UTF-8 \
    DISPLAY=:0 \
    WINEARCH=win32 \
    WINEPREFIX=/wine \
    WINEDEBUG=-all

RUN sed -i 's/^Components: main$/Components: main contrib/' /etc/apt/sources.list.d/debian.sources \
 && dpkg --add-architecture i386 \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      wine wine32:i386 winetricks cabextract ca-certificates curl locales \
      xvfb x11vnc novnc websockify fluxbox fonts-nanum \
 && sed -i 's/# ko_KR.UTF-8/ko_KR.UTF-8/' /etc/locale.gen && locale-gen \
 && rm -rf /var/lib/apt/lists/*

# Windows 글꼴 이름(맑은 고딕, Consolas 등) 별칭 글꼴: wine GDI+ 는 이름을 직접 대조하므로 필요
RUN apt-get update \
 && apt-get install -y --no-install-recommends python3-fonttools fonts-wine \
 && rm -rf /var/lib/apt/lists/*
COPY make_font_aliases.py /tmp/make_font_aliases.py
RUN python3 /tmp/make_font_aliases.py && fc-cache -f && rm /tmp/make_font_aliases.py

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
VOLUME /data /wine
ENTRYPOINT ["/entrypoint.sh"]
