# kakauto-wine

Synology NAS(DSM 7.4)에서 **카카오토 마이서버(KakautoMyServer.exe)** 를 Docker + Wine 으로 실행하고,
브라우저(noVNC)로 화면을 보는 구성입니다.

> 이 저장소에는 설정 파일만 있습니다. 카카오토 프로그램 파일(exe/dll)은 올리지 않습니다(`.gitignore` 로 제외).

## 구성

| 파일 | 역할 |
|---|---|
| `Dockerfile` | Debian bookworm + Wine(32bit) + winetricks + Xvfb/x11vnc/noVNC + 글꼴 |
| `entrypoint.sh` | 가상 화면/VNC 기동 → Wine 프리픽스 초기화(.NET 4.8) → 앱을 `C:\kakauto` 로 복사 후 실행(종료 시 5초 뒤 재실행) |
| `make_font_aliases.py` | 나눔 글꼴을 복사해 이름만 바꾼 별칭 글꼴 생성 (맑은 고딕, Tahoma, Consolas 등) |
| `docker-compose.yml` | 컨테이너 정의 (`host` 네트워크, `./data:/data`, Wine 설정은 Docker 볼륨 `wineprefix`) |
| `diag*.sh` | 문제 진단용 스크립트 (아래 "문제 해결" 참고) |

## 설치 (Dockhand 기준, SSH 필요)

Dockhand 의 스택 편집기는 `build: .` 를 쓸 수 없어서 **이미지를 먼저 빌드**하고 스택에서는 이미지만 씁니다.

1. NAS 에 `/volume1/docker/kakauto-wine/` 를 만들고 이 저장소 파일을 넣습니다.
   ```bash
   cd /volume1/docker/kakauto-wine
   git clone https://github.com/mortal224455/kakauto-wine.git .   # git 이 없으면 파일을 직접 복사
   ```
2. 카카오토 압축을 풀어 `data/app/` 에 둡니다. (`data/app/KakautoMyServer.exe` 처럼 바로 아래든 하위 폴더든 자동 탐색)
3. 이미지를 빌드합니다. (Dockerfile/스크립트를 바꿀 때마다 다시)
   ```bash
   sudo docker build -t kakauto-wine:local .
   ```
4. Dockhand 에서 스택을 만들고 아래 compose 를 붙여넣습니다. `VNC_PASSWORD` 는 반드시 바꾸세요.
   ```yaml
   services:
     kakauto:
       image: kakauto-wine:local
       container_name: kakauto-wine
       restart: unless-stopped
       network_mode: host
       environment:
         - TZ=Asia/Seoul
         - VNC_PASSWORD=여기에_긴_비밀번호
         - USE_DOTNET48=1
       volumes:
         - /volume1/docker/kakauto-wine/data:/data
         - wineprefix:/wine
       shm_size: "1gb"

   volumes:
     wineprefix:
   ```
5. 최초 실행은 .NET 4.8 설치로 **10~30분** 걸립니다(로그가 멈춘 듯 보여도 정상).
6. `http://NAS주소:6080/vnc.html` 접속 → 비밀번호 입력 → 프로그램 화면 확인.

## 참고

- 프로그램이 쓰는 포트는 프로그램 설정에서 확인합니다. `host` 네트워크라 포트 매핑은 필요 없습니다. DSM 방화벽을 쓰면 해당 포트와 6080 을 허용하세요.
- 6080 은 LAN 내부 전용을 권장합니다. 외부에 열려면 리버스 프록시 + 인증이 필요합니다. `VNC_PASSWORD` 를 저장소에 올리지 마세요.
- 앱은 **`C:\kakauto`(Wine 볼륨 안)** 에서 실행됩니다. 자동 업데이트와 프로그램 데이터(`data/myserver.db` 등)도 거기에 쌓입니다.
  - `wineprefix` 볼륨을 지우면 앱 복사본과 데이터도 함께 사라집니다. 백업하세요.
  - `data/app` 을 새 버전으로 바꿨다면 `REFRESH_APP=1` 환경변수로 한 번 재시작(복사본 덮어쓰기)한 뒤 다시 지웁니다.
- .NET 설치가 실패하면 `USE_DOTNET48=0` 으로 바꾸고 `wineprefix` 볼륨을 삭제한 뒤 재시작합니다.

## 문제 해결 기록 (겪었던 증상 → 원인 → 조치)

| 증상 | 원인 | 조치 |
|---|---|---|
| `failed to read dockerfile` | Dockhand 스택 폴더에는 compose 파일만 있어 `build: .` 불가 | 이미지를 SSH 로 먼저 빌드, compose 는 `image:` 사용 |
| `Package 'winetricks' has no installation candidate` | winetricks 는 Debian `contrib` 저장소 | Dockerfile 에서 `contrib` 활성화 |
| `wine: '/data' is not owned by you` | NAS 공유 폴더 소유자가 root 가 아님 | Wine 설정을 Docker 볼륨(`/wine`)으로 이동 |
| `카카오토 마이서버 실행 오류: 연결된 폴더에는 업데이트할 수 없습니다.` | 앱이 `Z:` 매핑 폴더(`/data/app`)에서 실행되는 것을 거부 | `data/app` 을 `C:\kakauto` 로 복사해 실행 |
| `Font '?' cannot be found.` | 앱이 `맑은 고딕`, 기본 글꼴(`MS Shell Dlg`→`Tahoma`→`Microsoft Sans Serif`)을 요청하는데 컨테이너에 없음 (Wine GDI+ 는 이름을 직접 대조) | `fonts-wine` 설치 + 나눔 글꼴 기반 별칭 글꼴 생성 |
| 앱 실행 즉시 종료, 로그에 `mscoree.dll not found` / `IL-only binary ... cannot be loaded` | .NET 4.8 설치가 실패했는데 winetricks 가 성공(0)으로 끝나 `.wine_ready` 가 만들어짐 | 초기화 때 `mscoree.dll` 존재를 확인하고, 없으면 프리픽스를 비워 1회 재시도. 그래도 실패하면 `.wine_ready` 없이 대기 |
| 앱 자동 업데이트(파일 교체) 실패 | 원본이 읽기 전용(`-r-x`)이라 복사본도 읽기 전용 → wine 이 덮어쓰기 거부 (**추정**) | 시작 시 `chmod -R u+w C:\kakauto` |
| `SQL logic error: no such table: SERVER_CONFIG` | 글꼴 오류로 앱이 초기화 도중 멈추며 빈 `myserver.db` 가 남은 것으로 **추정** | 빈 DB(4096바이트)를 지우고 재시작 |

### 진단 스크립트

스택을 먼저 중지한 뒤 실행합니다. 캐시 때문에 `main` 주소가 옛 버전일 수 있으니 필요하면 커밋 번호로 고정한 주소를 쓰세요.

```bash
sudo sh -c "$(curl -fsSL https://raw.githubusercontent.com/mortal224455/kakauto-wine/main/diag4.sh)"
```

- `diag4.sh` : 앱이 요청하는 글꼴 이름을 Wine `gdiplus` 로그에서 찾는다.
- `diag5.sh` : Wine 안에서 .NET(GDI+)이 글꼴을 실제로 찾는지 확인한다.
- `diag.sh`, `diag2.sh`, `diag3.sh` : Wine 프리픽스/서버 시작 문제 분리용 (참고용).
- 로그가 너무 커지면 `WINEDEBUG` 를 `-all` 로 되돌리세요.
