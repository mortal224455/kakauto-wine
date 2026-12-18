#!/bin/sh
# Wine 프리픽스 생성 진단: 컨테이너 내부 디스크(A) vs /data 볼륨(B) 비교
# 사용: sudo sh diag.sh   (이미지 kakauto-wine:local 필요, /data/app 은 건드리지 않음)
DATA_DIR="${DATA_DIR:-/volume1/docker/kakauto-wine/data}"
docker run --rm -i --entrypoint bash -v "$DATA_DIR":/data kakauto-wine:local -s <<'INNER'
export WINEDLLOVERRIDES="mscoree,mshtml=d"
echo "== tmp / disk"; ls -ld /tmp; df /tmp /data | cat
echo "== A: container disk prefix"
WINEPREFIX=/root/wtest timeout 150 wineboot -u 2>&1 | tail -5; echo "A exit: ${PIPESTATUS[0]}"
echo "== B: /data volume prefix"
chown root:root /data; mkdir -p /data/wtest
WINEPREFIX=/data/wtest timeout 150 wineboot -u 2>&1 | tail -5; echo "B exit: ${PIPESTATUS[0]}"
rm -rf /data/wtest
INNER
