# AI 캠퍼스 M3 — 바이브 코딩

> AI와 대화하면서 코드를 만드는 방식(바이브 코딩)을 책임 있게 하는 법을 배운다.

> [!NOTE]
> **한눈에 보기**
> - 목표·범위·승인·책임은 사람
> - 결정은 문서에, 범위 밖은 backlog
> - 비밀값은 .gitignore
> - 테스트를 지워서 통과시키지 않는다

## 한눈에 보는 용어

**바이브 코딩** : AI에게 말로 설명해서 코드를 만들게 하는 개발 방식

**Cursor** : AI가 들어간 코드 편집기

**에이전트 모드** : AI가 여러 파일을 스스로 읽고 고치는 모드

**PRD** : 무엇을 왜 만드는지 적은 제품 요구 문서

**인수 조건** : "이렇게 되면 완성"이라고 정한 기준

**diff** : 코드가 무엇이 바뀌었는지 보여주는 비교

**회귀 오류** : 새로 고친 것 때문에 원래 되던 기능이 망가지는 것

**롤백** : 문제가 생겼을 때 이전 버전으로 되돌리는 것

## 1. 책임은 사람에게

바이브 코딩이라도 <mark>**목표, 범위, 권한, 승인, 책임은 사람이 정한다.**</mark> AI는 초안, 설명, 반복 작업을 맡는다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    H("🙋 사람<br/>목표·범위·승인"):::fw --> AI("🤖 AI<br/>초안·설명·반복"):::pc --> R("🔍 사람 검토<br/>diff·테스트"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

- **탐색용**: 아이디어 확인용 시제품. 버릴 거라 실제 데이터는 쓰지 않음
- **제대로 만드는 개발**: diff 확인, 테스트, Git, 승인을 거침

에이전트 모드는 여러 파일을 마음대로 바꿀 수 있어서, <mark>**먼저 계획을 보여달라고 하고 권한을 확인한다**</mark>.

## 2. 결정은 문서에

대화창에서 정한 건 금방 잊힌다. <mark>**결정은 대화가 아니라 문서(PRD)에 남긴다.**</mark> 목표, 범위와 범위 밖, 사용자 이야기, 인수 조건을 적는다. 중간에 범위 밖 요청이 나오면 바로 만들지 말고 나중에 할 목록(backlog)으로 보낸다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    IDEA("💡 아이디어"):::pc --> PRD("📄 PRD<br/>목표·범위·인수 조건"):::srv --> DEV("👩‍💻 개발"):::fw
    NEW("➕ 범위 밖 요청"):::bad -.-> BL("📋 backlog"):::srv
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — Git 기본 흐름</summary>

- 작업 폴더에서 고침 → `git add`로 staging에 올림 → `git commit`으로 기록
- `.env`처럼 비밀값이 든 파일은 `.gitignore`에 넣어서 올라가지 않게
- <mark>**AI 도구의 체크포인트(되돌리기)는 Git 커밋이 아니다. 중요한 단계마다 커밋한다**</mark>

</details>

## 3. 디버깅과 테스트

- 증상(화면이 안 뜸), 오류 메시지(500 에러), 원인(DB 연결 실패)을 구분한다
- <mark>**한 번에 한 조건만 바꿔본다**</mark>
- 테스트가 실패하는 이유는 네 가지다: 제품 문제, 테스트 문제, 환경 문제, 불안정(가끔만 실패)
- <mark>**테스트를 통과시키려고 기대값을 바꾸거나 테스트를 지우면 안 된다**</mark>

<details>
<summary>📝 보충 설명 — AAA 테스트 패턴</summary>

- **Arrange**: 준비 (테스트 데이터 만들기)
- **Act**: 실행 (기능 호출)
- **Assert**: 확인 (결과가 기대와 같은지)

</details>

## 4. 배포 전 확인

CI(자동 테스트), 환경 변수, HTTPS, 백업과 복구, 헬스체크, 롤백 방법. 그리고 최종 판단은 사람이 한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🤖 CI"):::pc --> B("🔐 환경 변수"):::srv --> C("🔒 HTTPS"):::srv --> D("💾 백업·복구"):::srv --> E("💓 헬스체크"):::srv --> F("↩️ 롤백"):::fw --> G("🙋 사람 판단"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 정리

- 목표·범위·승인·책임은 사람
- 결정은 문서에, 범위 밖은 backlog
- 비밀값은 .gitignore
- 테스트를 지워서 통과시키지 않는다
