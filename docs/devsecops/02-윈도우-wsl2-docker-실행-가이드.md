# Windows에서 WSL2 + Docker로 점검 스크립트 돌리기

## 순서

1. 작업 관리자에서 CPU 가상화가 "사용"인지 확인 (아니면 BIOS에서 켜기)
2. PowerShell(관리자): `wsl --install -d Ubuntu-24.04` → 재부팅
3. `wsl -l -v`로 VERSION 2 확인
4. Docker Desktop 설치 → WSL2 엔진 사용 + Ubuntu integration 켜기
5. `docker run hello-world`로 확인
6. 메모리 부족하면 `.wslconfig`에 `memory=8GB` 넣고 `wsl --shutdown`
7. 작업은 WSL 홈 폴더(`~/scan`)에서

## 막혔던 것

| 증상 | 원인 | 해결 |
|---|---|---|
| `bad interpreter` | <mark>Windows 줄바꿈(CRLF)</mark> | `sed -i 's/\r$//' scan.sh` |
| `docker` 명령이 없음 | Docker Desktop 안 켬 / integration 꺼짐 | 켜기 |
| 느림 | `/mnt/c`에서 작업 | WSL 홈으로 옮기기 |

- 결과 파일은 탐색기에서 `\\wsl$\Ubuntu-24.04\home\사용자\scan\reports`
