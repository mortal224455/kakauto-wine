#!/bin/sh
# 실제 컨테이너와 같은 조건(host 네트워크, shm, /wine 볼륨)에서 wine 서버 시작 실패 원인을 찾는다.
# T1: X 없이 / T2: Xvfb+fluxbox+x11vnc 기동 후. wine 에러 출력을 켠 상태로 실행.
# 사용: sudo sh diag2.sh   (끝나면 임시 볼륨 kwdiag 를 삭제함)
docker volume rm kwdiag >/dev/null 2>&1
docker run --rm -i --network host --shm-size 1g --entrypoint bash -v kwdiag:/wine kakauto-wine:local -s <<'INNER'
export WINEDLLOVERRIDES="mscoree,mshtml=d"
echo "== env"; id -u; echo "WINEARCH=$WINEARCH WINEPREFIX=$WINEPREFIX DISPLAY=$DISPLAY"; ls -ld /tmp /wine
run() {
  wineserver -k 2>/dev/null; find /wine -mindepth 1 -delete 2>/dev/null
  WINEDEBUG=err+all,warn+server timeout 150 wineboot -u 2>&1 | tail -12
  echo "$1 exit: ${PIPESTATUS[0]}"; ls -d /tmp/wine-* /tmp/.wine-* 2>&1 | head
}
echo "== T1: no X server"; run T1
echo "== T2: after Xvfb + fluxbox + x11vnc"
rm -f /tmp/.X0-lock
Xvfb :0 -screen 0 1280x800x24 >/dev/null 2>&1 &
sleep 2
fluxbox >/dev/null 2>&1 &
x11vnc -display :0 -forever -shared -passwd test -rfbport 5900 -bg -o /tmp/x11vnc.log >/dev/null 2>&1
run T2
INNER
docker volume rm kwdiag >/dev/null 2>&1
