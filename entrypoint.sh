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

# Wine 프리픽스는 Docker 전용 볼륨(/wine)에 둔다. (Synology 공유 폴더 위에서는 wine 이 멈추거나 실패함)
mkdir -p /wine
chown -R root:root /wine

# Wine 프리픽스 최초 1회 초기화 (볼륨에 저장되어 재시작 시 생략)
# winetricks 는 .NET 설치가 실패해도 성공(0)으로 끝나는 경우가 있어, 결과 파일(mscoree.dll)을 직접 확인한다.
# 확인에 실패하면 프리픽스를 비우고 한 번 더 시도하고, 그래도 안 되면 .wine_ready 를 만들지 않고 멈춘다.
dotnet_ok() { [ "$USE_DOTNET48" != "1" ] || [ -f /wine/drive_c/windows/system32/mscoree.dll ]; }

if [ ! -f /wine/.wine_ready ]; then
  ok=0
  for attempt in 1 2; do
    if [ "$attempt" = "2" ]; then
      echo ">>> .NET 설치가 확인되지 않아 프리픽스를 비우고 다시 시도합니다."
      wineserver -k 2>/dev/null || true
      find /wine -mindepth 1 -maxdepth 1 -exec rm -rf {} +
    fi
    echo ">>> Wine 프리픽스 초기화 중... (시도 $attempt/2)"
    wineboot -u || true
    if [ "$USE_DOTNET48" = "1" ]; then
      echo ">>> .NET Framework 4.8 설치 중 (10~20분 소요될 수 있음)..."
      winetricks -q dotnet48 || true
      wineserver -w 2>/dev/null || true
    fi
    if dotnet_ok; then ok=1; break; fi
    echo "!!! .NET 설치 확인 실패: /wine/drive_c/windows/system32/mscoree.dll 이 없습니다."
  done
  if [ "$ok" != "1" ]; then
    echo "!!! .NET 4.8 설치에 두 번 실패했습니다. 프리픽스를 쓰지 않고 대기합니다."
    echo "    USE_DOTNET48=0 으로 바꾸거나 로그를 확인한 뒤 wine 볼륨을 삭제하고 다시 시작하세요."
    tail -f /dev/null
  fi
  winetricks -q cjkfonts || true
  touch /wine/.wine_ready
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

# 카카오토는 '연결된 폴더'(Z: 매핑 등)에서는 업데이트할 수 없다며 실행을 거부한다.
# 그래서 앱을 Wine 의 C: 드라이브(/wine/drive_c/kakauto)로 복사해 거기서 실행한다.
# - 최초 1회만 복사한다. 이후 자동 업데이트는 복사본에 적용된다.
# - 원본(data/app)을 새 버전으로 교체했다면 REFRESH_APP=1 로 한 번 재시작하면 다시 복사한다.
APP_SRC="$(dirname "$APP_EXE")"
APP_NAME="$(basename "$APP_EXE")"
APP_DIR="/wine/drive_c/kakauto"
if [ ! -f "$APP_DIR/$APP_NAME" ] || [ "${REFRESH_APP:-0}" = "1" ]; then
  echo ">>> 앱 복사: $APP_SRC -> $APP_DIR"
  mkdir -p "$APP_DIR"
  cp -R "$APP_SRC"/. "$APP_DIR"/
  chown -R root:root "$APP_DIR"
fi
# 원본(NAS)이 읽기 전용(-r-x)이면 복사본도 읽기 전용이 되어, wine 이 '읽기 전용 파일'로 보고
# 자동 업데이트의 덮어쓰기/삭제를 거부한다. 매 시작 시 쓰기 권한을 보장한다.
chmod -R u+w "$APP_DIR" 2>/dev/null || true
cd "$APP_DIR"
# 종료되면 5초 후 자동 재실행
while true; do
  wine "C:\\kakauto\\$APP_NAME" || true
  echo ">>> 프로그램 종료됨, 5초 후 재실행"
  sleep 5
done
