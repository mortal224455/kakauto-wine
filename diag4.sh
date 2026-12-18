#!/bin/sh
# 앱이 요청하는 글꼴 이름을 wine 의 gdiplus 로그에서 찾는다. (앱은 C:\kakauto 복사본을 사용)
# 사용: (Dockhand 에서 kakauto-wine 스택을 먼저 중지)  sudo sh diag4.sh
VOL="${VOL:-$(docker volume ls -q | grep wineprefix | head -n 1)}"
echo "wine volume: $VOL"
docker run --rm -i --network host --shm-size 1g -v "$VOL":/wine --entrypoint bash kakauto-wine:local -s <<'INNER'
echo "== 설치된 글꼴(fc-list 계열 이름)"; fc-list : family | sort -u | head -40
Xvfb :0 -screen 0 1280x800x24 >/dev/null 2>&1 &
sleep 2
echo "== gdiplus 글꼴 요청 (40초간 실행)"
WINEDEBUG=+gdiplus timeout 40 wine 'C:\kakauto\KakautoMyServer.exe' 2>&1 \
  | grep -a -E 'GdipCreateFontFamilyFromName|GdipCreateFont\b|GdipCreateFontFromLogfont' \
  | sed -E 's/^[0-9a-f]+:trace:gdiplus://' | sort | uniq -c | sort -rn | head -20
INNER
