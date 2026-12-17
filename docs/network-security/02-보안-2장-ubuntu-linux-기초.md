# 네트워크 보안 2장 — Ubuntu 리눅스 기초

> 보안 실습은 거의 다 리눅스에서 한다. 파일, 권한, 프로세스, 로그를 다룰 줄 알아야 한다.

> [!NOTE]
> **한눈에 보기**
> - 경로: / 루트, ~ 홈, . 현재, .. 위
> - 권한 rwx, 개인키는 600
> - sudo는 필요할 때만
> - 문제 생기면 status → 로그

## 한눈에 보는 용어

**터미널 / 셸** : 명령어를 입력하는 창 / 그 명령을 해석해서 실행하는 프로그램 (bash)

**절대경로** : / 부터 시작하는 전체 경로 (예: /home/user/a.txt)

**상대경로** : 지금 위치 기준 경로 (예: ./a.txt, ../b)

**root** : 리눅스의 관리자 계정. 뭐든지 할 수 있음

**sudo** : 일반 사용자가 잠깐 관리자 권한으로 명령을 실행하는 것

**권한(rwx)** : 읽기(r), 쓰기(w), 실행(x) 권한

**apt** : Ubuntu에서 프로그램을 설치·업데이트하는 도구

**systemctl** : 서비스를 켜고 끄고 상태를 보는 명령

## 1. 꼭 알아야 할 명령

| 하고 싶은 것 | 명령 |
|---|---|
| 목록 보기 / 이동 | `ls`, `cd` |
| 복사 / 이동·이름 변경 / 삭제 | `cp`, `mv`, `rm` <mark>**(휴지통 없음, 주의)**</mark> |
| 내용 보기 | `cat`, `less`, `tail -f`(로그 실시간) |
| 찾기 | `grep 단어 파일` |

<details>
<summary>📝 보충 설명 — 리다이렉션과 파이프</summary>

- `>` : 결과를 파일에 저장 (덮어씀)
- `>>` : 파일 끝에 이어 붙임
- `|` (파이프) : 앞 명령 결과를 뒤 명령에 넘김. 예) `cat auth.log | grep Failed` → 로그인 실패만 보기

</details>

## 2. 권한이 곧 접근 통제

리눅스 파일은 소유자 / 그룹 / 기타 사용자별로 rwx 권한이 있다. 예를 들어 `rw-r-----`는 소유자는 읽기·쓰기, 그룹은 읽기만, 나머지는 아무것도 못 한다는 뜻이다. 이게 바로 접근 통제다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    F("📄 key.pem<br/>rw- --- ---"):::srv
    F --- O("👤 소유자<br/>읽기·쓰기 ✅"):::net
    F --- G("👥 그룹<br/>없음 ❌"):::bad
    F --- X("🌍 기타<br/>없음 ❌"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 숫자 권한 읽는 법</summary>

- r = 4, w = 2, x = 1을 더한다
- 7 = rwx, 6 = rw-, 5 = r-x, 4 = r--, 0 = ---
- <mark>**`chmod 600 key.pem` = 소유자만 읽기·쓰기**</mark>, 나머지는 아무것도 못 함 → 개인키는 꼭 600
- `chmod 755 script.sh` = 소유자는 다, 나머지는 읽기·실행
- 소유자 변경은 `chown`

</details>

## 3. sudo는 필요할 때만

sudo를 습관처럼 쓰면 root 소유 파일이 섞여서 나중에 일반 사용자로 못 고치는 일이 생긴다. <mark>**필요할 때만 쓰는 게 최소 권한 원칙**</mark>이다.

## 4. 서비스가 안 될 때

`systemctl status 서비스명`으로 상태를 보고, 그 다음 로그를 본다(`journalctl -u 서비스명`). <mark>**상태 → 로그 순서로**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🔎 systemctl status"):::srv --> B("📜 journalctl -u 로그"):::pc --> C("🔧 고치고 restart"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 정리

- 경로: / 루트, ~ 홈, . 현재, .. 위
- 권한 rwx, 개인키는 600
- sudo는 필요할 때만
- 문제 생기면 status → 로그
