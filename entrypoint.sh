#!/bin/bash
set -e
APP_EXE="${APP_EXE:-}"
VNC_PASSWORD="${VNC_PASSWORD:-changeme}"
USE_DOTNET48="${USE_DOTNET48:-1}"

# 가상 화면 + 창 관리자 + VNC/noVNC
rm -f /tmp/.X0-lock
Xvfb :0 -screen 0 1280x800x24 &
sleep 2
fluxbox &
x11vnc -display :0 -forever -shared -passwd "$VNC_PASSWORD" -rfbport 5900 -bg -o /tmp/x11vnc.log
websockify --web=/usr/share/novnc 6080 localhost:5900 &

# NAS 볼륨의 소유자가 root 가 아니면 wine 이 프리픽스 생성을 거부하므로 소유권을 맞춘다.
# (/data 자체와 /data/wine 만 변경하고, 앱 파일(/data/app)은 건드리지 않는다)
mkdir -p /data/wine
chown root:root /data
chown -R root:root /data/wine

# Wine 프리픽스 최초 1회 초기화 (볼륨에 저장되어 재시작 시 생략)
if [ ! -f /data/.wine_ready ]; then
  echo ">>> Wine 프리픽스 초기화 중..."
  wineboot -u
  if [ "$USE_DOTNET48" = "1" ]; then
    echo ">>> .NET Framework 4.8 설치 중 (10~20분 소요될 수 있음)..."
    winetricks -q dotnet48
  fi
  winetricks -q cjkfonts || true
  touch /data/.wine_ready
fi

# 실행 파일 자동 탐색: data/app 바로 아래든 하위 폴더든 KakautoMyServer.exe 를 찾는다.
find_exe() {
  if [ -n "$APP_EXE" ] && [ -f "$APP_EXE" ]; then echo "$APP_EXE"; return; fi
  find /data/app -maxdepth 3 -type f -iname 'KakautoMyServer.exe' 2>/dev/null | head -n 1
}

APP_EXE="$(find_exe)"
while [ -z "$APP_EXE" ]; do
  echo "!!! KakautoMyServer.exe 를 /data/app 아래에서 찾지 못했습니다. 30초마다 다시 확인합니다."
  sleep 30
  APP_EXE="$(find_exe)"
done
echo ">>> 실행 파일: $APP_EXE"

cd "$(dirname "$APP_EXE")"
# 종료되면 5초 후 자동 재실행
while true; do
  wine "$APP_EXE" || true
  echo ">>> 프로그램 종료됨, 5초 후 재실행"
  sleep 5
done
