# Windows(WSL2 + Docker)에서 점검 스크립트 실행

| 항목 | 내용 |
|---|---|
| 날짜 | 2026-10-20 |
| 분류 | DevSecOps / 로컬 환경 |
| 사용 기술 | Windows, WSL2, Ubuntu 24.04, Docker Desktop |
| 한 줄 요약 | 이미 쓰는 Windows에서 WSL2와 Docker를 설치해 scan.sh 를 돌린다 |

## 1. 목적

Windows PC에서 비용 없이 점검 스크립트(projects/2026-10-20-pentagi-코드-점검/scan.sh)를 실행한다.

## 2. 사전 조건

Windows 10 22H2 이상 또는 Windows 11. 작업 관리자 > 성능 > CPU 에서 가상화가 사용으로 표시되어야 한다. 사용 안 함이면 BIOS 에서 Intel VT-x 또는 AMD-V(SVM)를 켜야 한다. 명령과 메뉴는 작성 시점 기준이라 화면이 다르면 공식 문서를 확인한다.

## 3. 절차

| 단계 | 작업 |
|---|---|
| 1 | PowerShell 관리자 권한에서 wsl --install -d Ubuntu-24.04 실행, 재부팅 후 Ubuntu 사용자 이름과 비밀번호 설정 |
| 2 | wsl -l -v 로 VERSION 이 2 인지 확인 |
| 3 | docker.com 에서 Docker Desktop 설치(개인 학습용 무료로 알고 있으나 라이선스 확인 필요) |
| 4 | Docker Desktop 설정에서 Use the WSL 2 based engine 켜기, Resources > WSL integration 에서 Ubuntu-24.04 켜기 |
| 5 | Ubuntu 에서 docker --version, docker run hello-world 로 확인 |
| 6 | C:\Users\이름\.wslconfig 에 [wsl2] memory=8GB processors=4 작성 후 PowerShell 에서 wsl --shutdown |
| 7 | Ubuntu 홈 폴더에 mkdir -p ~/scan, cd ~/scan (작업 폴더는 /mnt/c 가 아니라 WSL 홈) |
| 8 | GitHub 에서 scan.sh 의 Raw 내용을 복사해 nano scan.sh 에 붙여넣고 저장(Ctrl+O, Enter, Ctrl+X) |
| 9 | sed -i 's/\r$//' scan.sh, chmod +x scan.sh, ./scan.sh 실행 |
| 10 | cat reports/날짜시간/summary.md 로 요약 확인, 원본은 탐색기 주소창에 \\wsl$\Ubuntu-24.04\home\사용자명\scan\reports |

## 4. 검증 방법

wsl -l -v 에서 VERSION 2, docker run hello-world 정상 출력, scan.sh 실행 후 reports 폴더에 summary.md 가 생기는지 확인한다. (아직 실행 전)

## 5. 트러블슈팅

| 증상 | 원인 | 해결 |
|---|---|---|
| wsl --install 이 안 됨 | Windows 버전이 낮거나 가상화 보류 | Windows 업데이트 후 재시도, BIOS 가상화 확인 |
| docker 를 찾을 수 없음 | Docker Desktop 실행 안 함 또는 WSL integration 꺼짐 | Docker Desktop 실행, Ubuntu integration 켜기 |
| bad interpreter 오류 | Windows 줄바꿈(CRLF) | sed -i 's/\r$//' scan.sh |
| 메모리 부족이나 느림 | 기본 할당량 부족 | .wslconfig 값 조정 후 wsl --shutdown |

## 6. 배운 점 / 개선할 점

Windows 에서 리눅스 도구를 쓰는 가장 간단한 방법이 WSL2 이고, 파일 작업은 WSL 홈 폴더에서 해야 빠르다. 실제 실행 후 막히는 지점으로 이 문서를 갱신한다.

## 7. 경력기술서용 메모

| 항목 | 내용 |
|---|---|
| 내 역할 | Windows 로컬 개발 환경(WSL2, Docker) 구축 및 점검 스크립트 실행 |
| 결과 | 비용 없이 재현 가능한 로컬 점검 환경 확보 |
| 수치 | 실제 실행 후 소요 시간과 발견 건수로 보완 |

## 8. 진행 상황

| 날짜 | 단계 | 상태 | 메모 |
|---|---|---|---|
| 2026-10-20 | 1. wsl --install -d Ubuntu-24.04 | 완료 | 사용자 보고로 기록. 재부팅과 Ubuntu 계정 설정까지 했는지는 다음에 확인 |
| | 2. wsl -l -v 로 VERSION 2 확인 | 대기 | |
| | 3 ~ 5. Docker Desktop 설치와 WSL integration, hello-world 확인 | 대기 | |
| | 6. .wslconfig 메모리 지정 | 대기 | |
| | 7 ~ 10. scan.sh 받아 실행하고 summary.md 확인 | 대기 | |
