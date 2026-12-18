#!/bin/sh
# 실제 entrypoint.sh 를 그대로 실행해 /data 마운트 유무에 따른 차이를 비교한다.
# USE_DOTNET48=0 으로 .NET 설치는 건너뛰고, 각 실행은 90초 뒤 강제 종료한다.
# 사용: (Dockhand 에서 kakauto-wine 스택을 먼저 중지)  sudo sh diag3.sh
DATA_DIR="${DATA_DIR:-/volume1/docker/kakauto-wine/data}"
FILTER='Failed to read|Setting default value|xmessage'
run() {
  echo "=== $1 ==="
  docker volume rm kwdiag >/dev/null 2>&1
  timeout 90 docker run --rm --network host --shm-size 1g \
    -e TZ=Asia/Seoul -e VNC_PASSWORD=diagtest -e USE_DOTNET48=0 \
    -v kwdiag:/wine $2 kakauto-wine:local 2>&1 | grep -Ev "$FILTER" | head -30
  docker rm -f $(docker ps -q --filter ancestor=kakauto-wine:local) >/dev/null 2>&1
  docker volume rm kwdiag >/dev/null 2>&1
}
run "R1: /data 마운트 없음" ""
run "R2: /data 마운트 있음" "-v $DATA_DIR:/data"
