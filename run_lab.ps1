# 13주차 Docker 실습 01~07을 안내 순서대로 실행하고 모든 출력을 lab_log.txt에 남깁니다.
# 사용: project 폴더에서  powershell -ExecutionPolicy Bypass -File .\run_lab.ps1
# 브라우저 확인·캡처가 필요한 곳에서 멈추므로, 안내대로 확인한 뒤 Enter를 누르세요.
$ErrorActionPreference = 'Continue'
Set-Location $PSScriptRoot
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Start-Transcript -Path (Join-Path $PSScriptRoot 'lab_log.txt') -Append | Out-Null

function Step($t) { Write-Host "`n===== $t =====" -ForegroundColor Cyan }
function Run($c)  { Write-Host "PS> $c" -ForegroundColor Yellow; Invoke-Expression $c | Out-Host }
function Wait-User($m) { Read-Host "`n>>> $m`n    (완료 후 Enter)" | Out-Null }
# 새 HTTP 요청 결과(h1 문구 또는 접속 실패)를 텍스트 증거로 남깁니다.
function Check($url) {
  Write-Host "GET $url" -ForegroundColor Yellow
  $html = curl.exe -s -m 3 $url
  if ($LASTEXITCODE -ne 0) { Write-Host "  -> 접속 실패 (curl exit $LASTEXITCODE)" }
  else { Write-Host "  -> $(($html | Select-String '<h1>').Line.Trim())" }
}

$index = Join-Path $PSScriptRoot 'index.html'
$utf8 = New-Object Text.UTF8Encoding($false)

Step '00 준비'
Run 'docker version'
Run 'Get-ChildItem -Force -Name'
Run 'docker ps -a --filter name=wsd13ko-'
if (docker ps -aq --filter name=wsd13ko-) { Write-Host '같은 이름의 컨테이너가 이미 있습니다. 증거를 보관한 뒤 07 정리 명령으로 지우고 다시 실행하세요.' -ForegroundColor Red; Stop-Transcript; exit 1 }
if (-not ([IO.File]::ReadAllText($index) -match 'Release v1 is online\.')) { Write-Host 'index.html이 v1 상태가 아닙니다. h1을 Release v1 is online.으로 되돌린 뒤 실행하세요.' -ForegroundColor Red; Stop-Transcript; exit 1 }

Step '01 이미지 빌드와 컨테이너 A 실행'
Run 'Get-Content Dockerfile'
Run 'docker pull nginx:1.28-alpine'
Run 'docker build -t wsd13ko:v1 .'
Run 'docker image ls wsd13ko'
Run 'docker run -d --name wsd13ko-a -p 127.0.0.1:18381:80 wsd13ko:v1'
Run 'docker ps --filter name=wsd13ko-'
Run 'docker inspect --format "{{.Id}}" wsd13ko-a'
Wait-User '[캡처①] 브라우저에서 http://127.0.0.1:18381 을 열어 "Release v1 is online." 확인 후 캡처'

Step '02 요청 로그와 포트'
Wait-User '브라우저에서 http://127.0.0.1:18381/?visit=1 과 /?visit=2 를 차례로 열고 각각 한 번씩 새로고침'
Run 'docker logs --tail 30 wsd13ko-a'
Run 'docker port wsd13ko-a'
Wait-User '[캡처①] 위 로그(GET /?visit=1, /?visit=2, 상태 코드)와 docker port 출력 캡처'

Step '03 중지와 시작'
Run 'docker inspect --format "{{.Id}}" wsd13ko-a'
Run 'docker ps -a --filter name=wsd13ko-'
Run 'docker stop wsd13ko-a'
Run 'docker ps -a --filter name=wsd13ko-'
Check 'http://127.0.0.1:18381/?step=3'
Wait-User '[캡처②] 브라우저에서 http://127.0.0.1:18381/?step=3 을 새로 요청(접속 실패 확인) 후 캡처'
Run 'docker start wsd13ko-a'
Start-Sleep -Seconds 2
Run 'docker ps -a --filter name=wsd13ko-'
Run 'docker inspect --format "{{.Id}}" wsd13ko-a'
Check 'http://127.0.0.1:18381/?step=3'
Wait-User '[캡처②] 브라우저 새로고침(v1 다시 표시) 후 상태·ID 전후 비교 화면 캡처'

Step '04 같은 이미지로 A와 B'
Run 'docker run -d --name wsd13ko-b -p 127.0.0.1:18382:80 wsd13ko:v1'
Run 'docker inspect --format "{{.Name}} {{.Id}} {{.Image}}" wsd13ko-a wsd13ko-b'
Run 'docker port wsd13ko-b'
Run 'docker exec wsd13ko-a sh -c "echo made-in-A > /tmp/note.txt"'
Run 'docker exec wsd13ko-a cat /tmp/note.txt'
Run 'docker exec wsd13ko-b cat /tmp/note.txt'
Wait-User '[캡처③] 18381·18382 둘 다 v1 확인, A·B의 ID와 파일 읽기 결과(B는 No such file) 캡처'

Step '05 재시작과 재생성'
Run 'docker inspect --format "{{.Id}}" wsd13ko-a'
Run 'docker restart wsd13ko-a'
Run 'docker inspect --format "{{.Id}}" wsd13ko-a'
Run 'docker exec wsd13ko-a cat /tmp/note.txt'
Wait-User '[캡처④] 재시작 전후 ID와 파일 출력 캡처 (다음 단계에서 A를 삭제합니다)'
Run 'docker stop wsd13ko-a'
Run 'docker rm wsd13ko-a'
Run 'docker run -d --name wsd13ko-a -p 127.0.0.1:18381:80 wsd13ko:v1'
Run 'docker inspect --format "{{.Id}}" wsd13ko-a'
Run 'docker exec wsd13ko-a cat /tmp/note.txt'
Run 'docker exec wsd13ko-b cat /tmp/note.txt'
Run 'docker ps -a --filter name=wsd13ko-'
Wait-User '[캡처④] 재생성 후 새 ID와 파일 없음 결과 캡처'

Step '06 v1 -> v2'
[IO.File]::WriteAllText($index, ([IO.File]::ReadAllText($index) -replace 'Release v1 is online\.', 'Release v2 is online.'), $utf8)
Run 'Select-String -Path index.html -Pattern "<h1>"'
Check 'http://127.0.0.1:18381/?step=6'
Wait-User '[캡처⑤] 로컬 index.html만 v2로 바뀐 상태. 빌드 전 http://127.0.0.1:18381/?step=6 이 여전히 v1인지 확인·캡처'
Run 'docker build -t wsd13ko:v2 .'
Run 'docker run -d --name wsd13ko-v2 -p 127.0.0.1:18383:80 wsd13ko:v2'
Run 'docker image ls wsd13ko'
Run 'docker ps --filter name=wsd13ko-'
Run 'docker inspect --format "{{.Id}}" wsd13ko:v1 wsd13ko:v2'
Check 'http://127.0.0.1:18381/?step=6'
Check 'http://127.0.0.1:18383/?step=6'
Wait-User '[캡처⑤] 18381(v1)과 18383(v2) 브라우저 화면, 이미지 목록 캡처. 07에서 실습 자원을 삭제하니 필요한 캡처를 모두 저장했는지 확인'

Step '07 정리'
Run 'docker stop wsd13ko-a wsd13ko-b wsd13ko-v2'
Run 'docker rm wsd13ko-a wsd13ko-b wsd13ko-v2'
Run 'docker image rm wsd13ko:v1 wsd13ko:v2'
Run 'docker ps -a --filter name=wsd13ko-'
Run 'docker image ls wsd13ko'
Run 'docker image ls nginx'
Run 'Get-ChildItem -Force -Name'
Write-Host '[캡처⑥] 위 정리 후 목록을 캡처하세요. 전체 출력은 lab_log.txt에 저장되었습니다.' -ForegroundColor Green
Stop-Transcript | Out-Null
