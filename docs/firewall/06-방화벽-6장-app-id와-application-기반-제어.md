# 방화벽 6장 — App-ID로 앱 단위로 막기

> 포트 번호가 아니라 "무슨 앱인지"로 허용·차단하는 장이다.

> [!NOTE]
> **한눈에 보기**
> - 포트와 앱은 다르다
> - 첫 패킷엔 앱 정보가 없다, 확인되면 정책 재검사
> - application-default가 any보다 안전
> - 새 규칙을 위에 넣고 확인 후 기존 규칙 끄기

## 한눈에 보는 용어

**App-ID** : 트래픽이 어떤 앱인지 알아내는 Palo Alto 기능

**시그니처** : 특정 앱이나 공격을 알아보는 패턴 (지문 같은 것)

**Application Shift** : 처음엔 다른 앱으로 보였다가 데이터가 오가면서 진짜 앱으로 바뀌어 판정되는 것

**Dependency(의존 앱)** : 어떤 앱이 동작하려면 같이 허용해야 하는 앱 (예: 웹 앱은 ssl이 먼저 필요)

**any vs application-default** : any는 모든 포트 허용, application-default는 그 앱의 표준 포트만 허용

**incomplete** : 연결이 덜 돼서 앱을 판정 못 한 상태

**unknown-tcp** : 연결은 됐는데 아는 앱이 아닌 것

## 1. 왜 포트로는 부족한가

예전엔 "80번이면 웹, 443번이면 보안 웹"으로 판단했다. 그런데 지금은 메신저, 클라우드 저장소, 원격제어 프로그램, 심지어 악성코드까지 443으로 다닌다. 포트만 보면 업무용 웹과 이런 것들을 구분할 수 없다. 그래서 내용을 보고 앱을 알아내는 App-ID가 필요하다.

## 2. App-ID는 언제 앱을 알아내나

중요한 건 <mark>**연결 첫 패킷에는 앱 정보가 없다**</mark>는 점이다. 연결을 여는 첫 패킷(SYN)은 그냥 "연결하자"는 신호뿐이라서, 데이터가 몇 번 오가야 무슨 앱인지 알 수 있다. 방화벽은 앱이 확인되면 그 앱 기준으로 정책을 다시 검사한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant P as 💻 PC
    participant F as 🛡️ 방화벽
    P->>F: SYN (앱 정보 없음)
    Note over F: 일단 포트 기준으로 판단
    P->>F: 데이터가 몇 번 오감
    Note over F: 앱 확인 (예: youtube)<br/>정책 다시 검사
```

그래서 어떤 앱을 허용했는데도 막힌다면, <mark>**그 앱이 먼저 쓰는 다른 앱(의존 앱)을 안 열어줘서일 수 있다**</mark>.

<details>
<summary>📝 보충 설명 — App-ID가 앱을 알아내는 방법</summary>

- 시그니처(알려진 패턴) 비교
- 프로토콜 구조 분석
- 앞뒤 문맥 (어떤 서버에 접속하는지 등)
- 휴리스틱(경험적 추정)
- AI가 아니라 이런 규칙 기반 방식이다.

</details>

## 3. any와 application-default

규칙에서 서비스(포트)를 **any**로 두면 그 앱을 아무 포트에서나 허용한다. **application-default**로 두면 그 앱의 표준 포트에서만 허용한다. <mark>**보안상 application-default가 낫다**</mark>. 예를 들어 웹을 8080 같은 이상한 포트로 쓰면 application-default에서는 막힌다.

## 4. 헷갈리는 판정 결과

- <mark>**HTTPS는 복호화하지 않으면 안을 못 봐서 그냥 ssl로 보일 때가 많다**</mark>
- **incomplete**는 앱 문제가 아니라 연결 자체가 안 된 것 → 네트워크부터 확인
- 위험도(Risk)가 높게 표시된 앱이라고 다 악성인 건 아니다

## 5. 기존 포트 규칙에서 App-ID로 바꾸는 순서

<mark>**새 App-ID 규칙을 기존 포트 규칙보다 위에 넣고, 잘 되는지 확인한 뒤 기존 규칙을 끈다.**</mark> 한 번에 다 바꾸면 업무가 멈출 수 있다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("👀 어떤 앱이 있나 보기"):::pc --> B("➕ App-ID 규칙을 위에"):::srv --> C("✅ 잘 되나 확인"):::net --> D("🔕 기존 포트 규칙 끄기"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 정리

- 포트와 앱은 다르다
- 첫 패킷엔 앱 정보가 없다, 확인되면 정책 재검사
- application-default가 any보다 안전
- 새 규칙을 위에 넣고 확인 후 기존 규칙 끄기
