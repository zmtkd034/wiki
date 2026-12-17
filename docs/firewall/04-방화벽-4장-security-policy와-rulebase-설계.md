# 방화벽 4장 — 보안 정책(Security Policy) 설계

> 방화벽의 핵심인 "출입 규칙"을 만드는 장이다.

> [!NOTE]
> **한눈에 보기**
> - 위에서부터 처음 맞는 규칙 하나로 결정
> - 구체적인 규칙을 위에
> - 기본 차단은 로그가 없으니 deny-all 규칙을 직접 만든다
> - 바꿨는데 그대로면 기존 세션 때문

## 한눈에 보는 용어

**Security Policy** : 어느 구역에서 어느 구역으로, 누가, 어떤 앱으로 가는 걸 허용/차단할지 정한 규칙

**Rulebase** : 보안 규칙들을 순서대로 모아둔 목록

**First Match** : 위에서부터 보다가 처음 맞는 규칙 하나로 결정하는 방식

**application-default** : 그 앱이 원래 쓰는 표준 포트에서만 허용하는 옵션

**Deny / Drop / Reset** : 차단 방식. Drop은 조용히 버리고, Reset은 끊었다고 알려줌

**Hit Count** : 그 규칙에 몇 번 걸렸는지 세는 숫자

**세션** : 방화벽이 기억해둔 하나의 연결

## 1. 규칙은 언제 검사하나

보안 정책은 새 연결의 첫 패킷이 올 때 검사한다. 한 번 허용되면 세션이 만들어지고, 그 뒤 패킷과 응답은 세션을 보고 통과한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant P as 💻 PC
    participant F as 🛡️ 방화벽
    participant S as 🖥️ 서버
    P->>F: 첫 패킷 (새 연결)
    Note over F: 규칙 검사 → 허용<br/>세션 만들기
    F->>S: 전달
    S-->>F: 응답
    Note over F: 규칙은 다시 안 봄<br/>세션 보고 통과
    F-->>P: 응답 전달
```

그래서 <mark>**규칙을 바꿨는데 결과가 그대로면 기존 세션이 남아 있는 것**</mark>이다. 세션을 지우거나 새로 연결해야 바뀐 규칙이 적용된다.

## 2. 순서가 중요하다

규칙은 위에서부터 보고 처음 맞는 것 하나로 끝난다. 그래서 <mark>**좁고 구체적인 허용 규칙을 넓은 차단 규칙보다 위에 둬야 한다**</mark>. 순서를 거꾸로 두면 허용 규칙까지 가지도 못한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart TB
    A(["📦 패킷"]):::pc --> R1{"규칙 1 맞나?"}:::srv
    R1 -->|"예"| D1(["결정 끝"]):::net
    R1 -->|"아니오"| R2{"규칙 2 맞나?"}:::srv
    R2 -->|"예"| D2(["결정 끝"]):::net
    R2 -->|"아니오"| R3("🚫 deny-all<br/>로그 남기고 차단"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 규칙 조건 항목</summary>

- **From / To Zone**: 출발 구역, 도착 구역
- **Source / Destination Address**: 출발지, 목적지 주소
- **User**: 사용자 (User-ID 쓸 때)
- **Application**: 앱 (web-browsing, ssl, dns 등)
- **Service**: 포트. application-default로 두면 앱의 표준 포트만 허용
- **Action**: Allow, Deny, Drop, Reset

</details>

## 3. 맨 아래 기본 규칙과 명시적 차단

Rulebase 맨 아래에는 기본 규칙 두 개가 숨어 있다. 같은 Zone은 허용, 다른 Zone은 차단. 문제는 이 기본 차단 규칙은 로그를 안 남긴다는 거다. 그래서 맨 아래쪽에 **<mark>**직접 만든 차단 규칙(deny-all)**</mark>** 을 넣어서 로그와 Hit Count가 남게 한다. 그래야 뭐가 막혔는지 알 수 있다.

## 4. 만드는 순서

요구사항 정리 → 어떤 통신이 필요한지 표로 정리 → 주소·서비스 객체 만들기 → 규칙 만들기 → Commit

## 5. 잘 됐는지 확인하는 법

1. 정책 매칭 테스트 명령으로 미리 확인
2. 실제로 통신해보기
3. 세션 테이블에서 양쪽으로 데이터가 오갔는지 보기
4. <mark>**Traffic Log에서 어느 규칙에 걸렸는지 보기**</mark>
5. Hit Count가 올라갔는지 보기

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🧪 매칭 테스트"):::srv --> B("📡 실제 통신"):::pc --> C("📋 세션 테이블"):::srv --> D("📝 Traffic Log"):::fw --> E("🔢 Hit Count"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 안 될 때 보는 순서</summary>

PC 설정(IP, 게이트웨이) → 라우팅 → 정책 매칭 → 세션 → 로그 → 패킷 캡처. 아래쪽(PC)부터 하나씩 올라가며 본다.

</details>

## 정리

- 위에서부터 처음 맞는 규칙 하나로 결정
- 구체적인 규칙을 위에
- 기본 차단은 로그가 없으니 deny-all 규칙을 직접 만든다
- 바꿨는데 그대로면 기존 세션 때문
