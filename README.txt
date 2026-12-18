[DSM 7.4 Container Manager 설치 순서]

1. File Station에서 docker/kakauto-wine 폴더를 만들고 이 폴더의 파일 4개를 모두 넣는다.
2. 같은 위치에 data/app/ 폴더를 만들고, 압축을 푼 '카카오토-마이서버' 폴더를 그대로 넣는다.
   최종 경로 예: docker/kakauto-wine/data/app/KakautoMyServer.exe (하위 폴더에 있어도 자동 탐색)
3. docker-compose.yml 의 VNC_PASSWORD 를 변경한다.
4. Container Manager > 프로젝트 > 생성
   - 프로젝트 이름: kakauto-wine
   - 경로: docker/kakauto-wine
   - 소스: 기존 docker-compose.yml 사용 > 빌드 및 시작
5. 최초 실행 시 이미지 빌드 + .NET 4.8 설치로 20~30분 걸릴 수 있다.
   Container Manager > 컨테이너 > kakauto-wine > 로그에서 진행 상황 확인.
6. 브라우저에서 http://NAS주소:6080/vnc.html 접속 > 비밀번호 입력 > 프로그램 화면 확인.

[참고]
- 자동 업데이트가 data/app 안의 파일을 교체하므로 data 폴더는 삭제하지 말 것.
- 프로그램이 쓰는 포트는 프로그램 설정 화면에서 확인. host 네트워크라 별도 포트 매핑 불필요.
  DSM 방화벽을 쓰면 해당 포트와 6080 허용 필요.
- 6080은 LAN 내부에서만 사용 권장 (외부 공개 시 리버스 프록시 + 인증 필수).
- .NET 설치가 실패하면 USE_DOTNET48=0 으로 바꾸고(wine-mono 사용) wine 볼륨(wineprefix)을 삭제한 뒤 재시작.
  (Dockhand/Container Manager 에서 스택 삭제 시 볼륨 삭제 옵션 선택, 또는 docker volume rm)
