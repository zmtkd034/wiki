# 클라우드 인프라 10~12장 — Docker, ECR, ECS

> 서버에 직접 설치하던 앱을 컨테이너로 만들고(Docker), 저장소에 올리고(ECR), AWS에서 돌리는(ECS) 흐름이다.

> [!NOTE]
> **한눈에 보기**
> - 컨테이너 = 격리된 프로세스, 커널은 공유
> - rm해도 레이어에 비밀값이 남는다
> - ECR 태그 불변성
> - 실행 역할과 Task 역할을 나눈다
> - 헬스체크는 가볍게, 회로 차단기로 자동 롤백
> - 실습 끝나면 Service → 클러스터 → ALB → ECR 순으로 정리

| 장 | 한 줄 |
|---|---|
| 10장 | 컨테이너는 가벼운 VM이 아니라 격리된 프로세스 |
| 11장 | ECR 태그는 덮어쓰지 못하게, ECS 역할은 둘로 나눈다 |
| 12장 | 롤링 배포와 회로 차단기로 안전하게 교체 |

---

## 10장. Docker

### 한눈에 보는 용어

**컨테이너** : 앱과 필요한 라이브러리를 묶어서 격리된 환경에서 실행하는 것

**이미지** : 컨테이너를 만드는 틀. 여러 층(레이어)으로 쌓여 있음

**Dockerfile** : 이미지를 어떻게 만들지 적은 설명서

**레지스트리** : 이미지를 저장하고 내려받는 곳 (Docker Hub, ECR)

**Docker Compose** : 여러 컨테이너를 한 파일로 같이 띄우는 도구

### VM과 뭐가 다른가

VM은 OS를 통째로 하나 더 띄운다. 컨테이너는 <mark>**호스트 OS 커널을 같이 쓰면서 프로세스만 격리**</mark>한다. 그래서 가볍고 빨리 뜬다. 컨테이너 안에서 ps를 치면 자기 프로세스만 보인다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph VMS["🖥️ VM"]
        direction TB
        a1("🧩 앱"):::pc --> o1("💿 게스트 OS 통째로"):::fw --> h1("🧱 하이퍼바이저"):::srv
    end
    subgraph CTS["📦 컨테이너"]
        direction TB
        a2("🧩 앱"):::pc --> k2("🐧 호스트 커널 공유"):::net
    end
    VMS ~~~ CTS
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 컨테이너 격리 기술</summary>

- **namespace**: 보이는 범위를 나눔 (프로세스, 네트워크, 파일 경로)
- **cgroup**: 쓸 수 있는 자원을 제한 (CPU, 메모리)
- 커널을 공유하니까, 커널 취약점이 있으면 컨테이너 밖으로 나갈 수도 있다. 그래서 보안 설정이 중요하다

</details>

### Dockerfile 좋은 습관

- 작은 베이스 이미지 사용
- <mark>**자주 바뀌는 코드는 뒤에, 잘 안 바뀌는 패키지 설치는 앞에**</mark> → 레이어 캐시를 재사용해서 빌드가 빨라짐
- <mark>**root가 아닌 사용자로 실행**</mark>

### 컨테이너 보안

실행할 때 이런 옵션을 붙인다: 일반 사용자로 실행, 읽기 전용 파일시스템(--read-only), 권한 전부 빼기(--cap-drop ALL), 권한 상승 금지(no-new-privileges), CPU·메모리 상한.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    C("📦 컨테이너"):::pc --- O1("👤 일반 사용자"):::net
    C --- O2("📖 --read-only"):::net
    C --- O3("✂️ --cap-drop ALL"):::net
    C --- O4("🚫 no-new-privileges"):::net
    C --- O5("📏 CPU·메모리 상한"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 이미지에 남는 비밀값</summary>

Dockerfile에서 비밀 파일을 복사했다가 다음 줄에서 rm으로 지워도, 복사한 레이어에 그대로 남아 있다. 이미지를 받은 사람은 그 레이어를 열어서 볼 수 있다. <mark>**비밀값은 이미지에 넣지 말고 실행할 때 환경 변수나 비밀 관리 서비스로 넣는다**</mark>.

</details>

---

## 11장. ECR과 ECS

### 한눈에 보는 용어

**ECR** : AWS의 컨테이너 이미지 저장소

**태그 불변성** : 같은 태그(v1)로 다른 이미지를 덮어쓰지 못하게 막는 설정

**ECS** : AWS의 컨테이너 실행 관리 서비스

**Task Definition** : 어떤 이미지로, CPU·메모리 얼마로, 어떤 역할로 실행할지 적은 설정

**Task / Service** : 실행 중인 컨테이너 묶음 하나 / Task를 원하는 개수만큼 유지해주는 것

**Fargate** : 서버 관리 없이 컨테이너만 돌리는 실행 방식

### ECR 보안 설정

- 푸시할 때 취약점 스캔
- <mark>**태그 불변성**</mark>: 공격자가 푸시 권한을 얻어 v1 태그에 악성 이미지를 덮어쓰면, 다음에 Task가 재시작될 때 악성 이미지가 뜬다. 덮어쓰기를 막아둔다

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    D("👩‍💻 개발자"):::pc -->|"push v1"| E("🗄️ ECR<br/>스캔 · 태그 불변"):::fw
    ATT("😈 공격자"):::bad -.->|"v1 덮어쓰기 거부"| E
    E -->|"pull"| ECS("🚀 ECS Task"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

### ECS 역할은 두 가지

| 역할 | 누가 쓰나 | 무엇을 |
|---|---|---|
| 실행 역할 | ECS 플랫폼 | 이미지 받기, 로그 쓰기, 비밀값 가져오기 |
| Task 역할 | 앱 코드 | 앱이 S3, DB 등에 접근 |

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    PLAT("⚙️ ECS 플랫폼"):::srv -->|"실행 역할"| ECR("🗄️ ECR·로그·비밀값"):::fw
    APP("🧩 앱 코드"):::pc -->|"Task 역할"| S3("🪣 S3·DB"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

둘을 섞지 말고 나눈다. <mark>**Task 역할은 앱에 꼭 필요한 권한만 준다**</mark>. SSRF가 뚫리면 Task 역할 권한이 털린다.

<details>
<summary>📝 보충 설명 — Task가 안 뜰 때</summary>

이미지 받기 실패(ECR 권한, 네트워크 경로) → 비밀값 가져오기 실패(실행 역할 권한) → 컨테이너 시작 후 바로 종료(앱 오류, 로그 확인) → 헬스체크 실패. 어느 단계에서 멈췄는지 이벤트 메시지를 본다.

</details>

---

## 12장. ALB 연결과 배포

### 한눈에 보는 용어

**롤링 배포** : 새 버전을 조금씩 띄우고 옛 버전을 조금씩 끄는 방식

**회로 차단기** : 새 버전이 계속 실패하면 자동으로 이전 버전으로 되돌리는 기능

**Service Auto Scaling** : Task 수를 자동으로 늘리고 줄이는 것

**grace period** : 막 뜬 Task에 헬스체크를 바로 하지 않고 기다려주는 시간

### 헬스체크 경로는 가볍게

헬스체크에서 DB까지 조회하면, DB가 잠깐 느려질 때 모든 Task가 실패로 판정돼 한꺼번에 교체된다(연쇄 장애). 헬스체크는 <mark>**가볍고 정확하게**</mark> 만든다.

### 롤링 배포와 회로 차단기

최소 100%, 최대 200%로 두면 새 버전을 다 띄운 뒤 옛 버전을 끈다. <mark>**배포 중에는 두 버전이 같이 돌기 때문에 서로 호환되게 만들어야 한다**</mark>. 새 버전이 계속 실패하면 회로 차단기가 자동으로 되돌린다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    V1("📦 v1"):::pc --> MIX("🔀 v1 + v2 같이 돎"):::srv --> Q{"v2 정상?"}:::fw
    Q -->|"예"| V2("✅ v2로 교체 완료"):::net
    Q -->|"계속 실패"| RB("↩️ 회로 차단기<br/>v1로 롤백"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — EC2 Auto Scaling, ECS, EKS 비교</summary>

용어는 달라도 구조는 같다.
- 원하는 상태를 선언하면 컨트롤러가 맞춘다 (Desired count)
- 새 버전을 조금씩 교체한다
- 로드밸런서 헬스체크로 정상인 것만 트래픽을 받는다
- EKS(쿠버네티스)는 가장 유연하지만 가장 복잡하다

</details>

## 정리

- 컨테이너 = 격리된 프로세스, 커널은 공유
- rm해도 레이어에 비밀값이 남는다
- ECR 태그 불변성
- 실행 역할과 Task 역할을 나눈다
- 헬스체크는 가볍게, 회로 차단기로 자동 롤백
- 실습 끝나면 Service → 클러스터 → ALB → ECR 순으로 정리
