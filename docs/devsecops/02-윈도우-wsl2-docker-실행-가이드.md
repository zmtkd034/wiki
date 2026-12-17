# Windows에서 WSL2 + Docker로 점검 스크립트 돌리기

## 한눈에 보는 용어

**WSL2** : Windows 안에서 진짜 리눅스 커널을 돌리는 기능

**Docker Desktop** : Windows/Mac에서 Docker를 쓰게 해주는 프로그램

**가상화 (VT-x / AMD-V)** : CPU가 가상 머신을 돌릴 수 있게 하는 기능. BIOS에서 켬

**CRLF / LF** : 줄바꿈 문자. Windows는 CRLF, 리눅스는 LF

**.wslconfig** : WSL2가 쓸 메모리와 CPU를 정하는 설정 파일

## 1. 순서

1. 작업 관리자 → 성능 → CPU에서 가상화가 "사용"인지 확인 (아니면 BIOS에서 켜기)
2. PowerShell(관리자)에서 `wsl --install -d Ubuntu-24.04` → 재부팅 후 Ubuntu 계정 만들기
3. `wsl -l -v`로 VERSION이 2인지 확인
4. Docker Desktop 설치 → WSL2 엔진 사용, Ubuntu 연동 켜기
5. Ubuntu에서 `docker run hello-world`로 확인
6. <mark>**작업은 WSL 홈 폴더(`~/scan`)에서**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🧩 가상화 켜짐 확인"):::pc --> B("🐧 wsl --install"):::srv --> C("✅ VERSION 2"):::srv --> D("🐳 Docker Desktop"):::fw --> E("👋 hello-world"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 2. 막혔던 것

| 증상 | 원인 | 해결 |
|---|---|---|
| bad interpreter | Windows 줄바꿈(CRLF) | `sed -i 's/\r$//' scan.sh` |
| docker 명령이 없음 | Docker Desktop 안 켬, 연동 꺼짐 | 켜기 |
| 느림 | `/mnt/c`에서 작업 | WSL 홈으로 옮기기 |
| 메모리 부족 | 기본 할당이 적음 | `.wslconfig` 수정 후 `wsl --shutdown` |

<details>
<summary>📝 보충 설명 — bad interpreter가 왜 나나</summary>

Windows 메모장 등에서 만든 스크립트는 줄 끝에 보이지 않는 \r 문자가 붙는다. 리눅스는 첫 줄 `#!/bin/bash\r`을 "bash\r"라는 프로그램으로 읽어서 못 찾는다. sed로 \r을 지우면 해결된다. VS Code에서는 오른쪽 아래 CRLF를 눌러 LF로 바꿀 수 있다.

</details>

결과 파일은 탐색기 주소창에 `\\wsl$\Ubuntu-24.04\home\사용자\scan\reports`를 넣으면 열 수 있다.
