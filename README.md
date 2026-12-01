# 웹서비스설계 13주차 · Docker 이미지와 컨테이너 실습

`nginx:1.28-alpine` 기반 이미지에 정적 `index.html` 하나를 넣어 실행하고,
컨테이너의 실행·격리·생명주기와 v1 → v2 이미지 변경을 비교한 실습 저장소입니다.

## 파일 구성

| 파일 | 역할 |
|---|---|
| `Dockerfile` | `FROM nginx:1.28-alpine` 기본 이미지 + `COPY index.html` 로 웹 파일을 이미지에 포함 |
| `.dockerignore` | `Dockerfile`, `index.html` 외의 파일은 빌드 컨텍스트에서 제외 |
| `index.html` | 서비스되는 페이지. 실습 6에서 v1 → v2 문구 수정 |
| `run_lab.ps1` | 실습 01~07 명령을 순서대로 실행하고 출력을 `lab_log.txt`에 기록하는 보조 스크립트 (Windows PowerShell) |

## 실행 환경

- Docker Desktop(Windows는 WSL 2 기반 Linux 컨테이너) 또는 Docker Engine
- `docker version`에 Client와 Server가 모두 보여야 합니다.

## 실행 방법

이 폴더(`Dockerfile`이 있는 위치)에서 실행합니다.

```powershell
docker build -t wsd13ko:v1 .
docker run -d --name wsd13ko-a -p 127.0.0.1:18381:80 wsd13ko:v1
```

브라우저에서 <http://127.0.0.1:18381> 접속 → `Release v1 is online.`

| 컨테이너 | 이름 | 이미지 | 호스트 포트 → 컨테이너 포트 |
|---|---|---|---|
| A | `wsd13ko-a` | `wsd13ko:v1` | 18381 → 80 |
| B | `wsd13ko-b` | `wsd13ko:v1` | 18382 → 80 |
| v2 | `wsd13ko-v2` | `wsd13ko:v2` | 18383 → 80 |

실습 전체를 순서대로 진행하려면(브라우저 확인·캡처 지점에서 멈춥니다):

```powershell
powershell -ExecutionPolicy Bypass -File .\run_lab.ps1
```

스크립트는 시작할 때 `index.html`이 v1인지, 같은 이름의 컨테이너가 없는지 확인하고,
실습 06에서 `index.html`의 h1을 v2로 바꾼 뒤 `wsd13ko:v2`를 빌드합니다.
볼륨·바인드 마운트는 사용하지 않습니다.

## v1 → v2 변경 내용

```diff
- <h1>Release v1 is online.</h1>
+ <h1>Release v2 is online.</h1>
```

- 로컬 파일만 수정해도 실행 중인 A(18381)는 계속 v1을 보여줍니다. `COPY`는 빌드 시점에 파일을 이미지에 복사할 뿐, 로컬 파일과 계속 연결하지 않기 때문입니다.
- `docker build -t wsd13ko:v2 .`로 새 이미지를 만들고, `docker run ... -p 127.0.0.1:18383:80 wsd13ko:v2`로 새 컨테이너를 실행해야 18383에서 v2가 보입니다.
- 커밋 이력: v1 시작 코드 커밋 → v2 문구 수정 커밋.

## 정리

```powershell
docker stop wsd13ko-a wsd13ko-b wsd13ko-v2
docker rm wsd13ko-a wsd13ko-b wsd13ko-v2
docker image rm wsd13ko:v1 wsd13ko:v2
docker ps -a --filter name=wsd13ko-
docker image ls wsd13ko
```

로컬 파일과 기본 `nginx:1.28-alpine` 이미지는 지우지 않습니다.
