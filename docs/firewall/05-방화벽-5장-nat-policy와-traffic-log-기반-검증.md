# 방화벽 5장 — NAT 정책과 로그로 확인하기

> [!NOTE]
> **이 장 한눈에 보기**
> - NAT 정책(주소를 어떻게 바꿀지)과 보안 정책(허용할지)은 **따로**다. 둘 다 있어야 통신된다.
> - 내부 사용자 인터넷은 **DIPP**(= Cisco의 PAT)
> - 목적지 NAT의 보안 규칙: **주소는 바꾸기 전, 구역은 바꾼 뒤**
> - 확인은 **보안 규칙의 Traffic Log**에서

네트워크 보안 10장에서 Cisco 장비로 했던 NAT를 Palo Alto 방화벽에서 다시 하는 장이다.

## 한눈에 보는 용어

**NAT** : 패킷의 주소(필요하면 포트까지)를 바꿔주는 기능

**SNAT (출발지 NAT)** : 보내는 쪽 주소를 바꿈. 내부 PC가 인터넷 나갈 때

**DNAT (목적지 NAT)** : 받는 쪽 주소를 바꿈. 바깥에서 회사 서버로 들어올 때

**DIPP** : 여러 PC가 공인 주소 하나를 같이 쓰고 포트로 구분하는 방식 (Cisco의 PAT와 같음)

**Static NAT** : 내부 주소 하나와 공인 주소 하나를 1:1로 고정

**No-NAT** : 이 트래픽은 주소를 바꾸지 말라는 예외 규칙

**Traffic Log** : 보안 규칙이 처리한 통신 기록. NAT로 바뀐 주소도 여기 나옴

---

## 1. 왜 NAT를 배우나

회사 안의 PC들은 192.168.x.x 같은 사설 주소를 쓴다. 이 주소로는 인터넷에 나갈 수 없어서, 방화벽이 나가는 길목에서 주소를 바꿔준다. 반대로 바깥 사람이 회사 웹서버에 들어올 때도 공개된 주소를 내부 서버 주소로 바꿔줘야 한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph IN["🏢 회사 안"]
        direction TB
        PC("💻 내부 PC<br/>192.168.10.10"):::pc
        WEB("🖥️ DMZ 웹서버<br/>192.168.20.10"):::srv
    end
    FW("🛡️ 방화벽<br/>10.0.0.2"):::fw
    NET(("🌐 인터넷")):::net
    USER("🙋 외부 사용자"):::pc
    PC -->|"① 나갈 때 SNAT<br/>출발지 → 10.0.0.2"| FW
    FW -->|"②"| NET
    USER -->|"③ 10.0.0.100 으로 접속"| FW
    FW -->|"④ 들어올 때 DNAT<br/>목적지 → 192.168.20.10"| WEB
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 사설 IP, 공인 IP, NAT</summary>

- **사설 IP**: 회사나 집 안에서만 쓰는 주소. 10.x.x.x, 172.16~31.x.x, 192.168.x.x 세 범위. 인터넷에서는 이 주소로 찾아올 수 없다.
- **공인 IP**: 인터넷 어디서든 통하는 주소. 개수가 부족해서 돈 주고 할당받는다.
- **NAT**: 집 공유기가 하는 일이 바로 이거다. 공유기 하나에 공인 IP 하나를 두고, 집 안의 폰·노트북이 그걸 같이 써서 인터넷에 나간다.

</details>

## 2. 제일 중요한 것: NAT를 했다고 통과되는 게 아니다

Palo Alto는 패킷 하나가 지나갈 때 두 가지를 따로 따진다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A(["📦 패킷 도착"]):::pc --> B("🧭 경로 찾기<br/>어느 Zone?"):::srv
    B --> C("🔄 NAT 정책<br/>어떻게 바꿀까"):::srv
    C --> D{"🛡️ 보안 정책<br/>허용?"}:::fw
    D -->|"허용 ✅"| E(["🚀 바꿔서 전달"]):::net
    D -->|"없음·차단 ❌"| F(["🗑️ 버림"]):::bad

    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

> [!IMPORTANT]
> <mark>**NAT 정책만 만들고 보안 정책을 안 만들면 통신이 안 된다.**</mark>
> 처음엔 NAT를 설정하면 알아서 열리는 줄 알았는데, 둘은 완전히 별개다. NAT는 주소만 바꿀 뿐 내용을 암호화하지도 않는다.

<details>
<summary>📝 보충 설명 — 보안 정책(Security Policy)이란</summary>

- 방화벽의 "출입 명단". 어느 구역(Zone)에서 어느 구역으로, 누가, 어떤 서비스로 가는 걸 허용/차단할지 적은 규칙 목록이다.
- 위에서부터 차례로 보고, 처음 맞는 규칙 하나로 결정한다. (4장)
- 다른 구역끼리는 기본이 차단이라, 허용 규칙을 따로 만들어야 한다.

</details>

## 3. NAT 종류

| 종류 | 바꾸는 것 | 언제 쓰나 |
|---|---|---|
| 출발지 NAT (SNAT) | 보내는 쪽 주소 | 내부 PC가 인터넷에 나갈 때 |
| 목적지 NAT (DNAT) | 받는 쪽 주소 | 바깥에서 회사 웹서버로 들어올 때 |

실무에서 내부 사용자들이 인터넷 나갈 때는 거의 **DIPP**를 쓴다. 여러 PC가 공인 주소 하나를 같이 쓰고, 누가 누군지는 포트 번호로 구분한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("💻 PC-A<br/>192.168.10.10:51000"):::pc --> FW("🛡️ 방화벽<br/>DIPP"):::fw
    B("💻 PC-B<br/>192.168.10.11:51000"):::pc --> FW
    FW --> X1("📤 10.0.0.2:32001<br/>PC-A 몫"):::srv
    FW --> X2("📤 10.0.0.2:32002<br/>PC-B 몫"):::srv
    X1 --> NET(("🌐 인터넷")):::net
    X2 --> NET
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

응답이 오면 방화벽이 포트 번호(32001, 32002)를 보고 원래 PC에 돌려준다.

<details>
<summary>📝 보충 설명 — DIPP, PAT, 포트포워딩</summary>

- **DIPP (Dynamic IP and Port)**: Palo Alto에서 부르는 이름. Cisco에서는 **PAT** 또는 **overload**라고 한다.
- **Static NAT**: 내부 주소 하나와 공인 주소 하나를 1:1로 고정. 서버처럼 항상 같은 주소가 필요할 때.
- **포트포워딩**: 목적지 NAT를 하면서 포트까지 바꾸는 것. 예) 바깥에서 8080으로 오면 내부 서버 80으로.

</details>

## 4. 제일 헷갈리는 부분: 목적지 NAT 규칙 쓰는 법

바깥 사람이 공개 주소 10.0.0.100으로 접속하면, 방화벽이 DMZ의 실제 웹서버 192.168.20.10으로 바꿔주는 상황이다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant U as 🙋 외부 사용자
    participant F as 🛡️ 방화벽
    participant W as 🖥️ DMZ 웹서버
    U->>F: 목적지 10.0.0.100 (공개 주소)
    Note over F: 원래 목적지로 경로 찾기 → Untrust<br/>NAT 규칙: 10.0.0.100 → 192.168.20.10<br/>보안 규칙: 주소 10.0.0.100 · 구역 DMZ로 검사
    F->>W: 목적지 192.168.20.10 (실제 주소)
    W-->>F: 응답 (게이트웨이 = 방화벽)
    F-->>U: 출발지를 다시 10.0.0.100으로
```

규칙에는 이렇게 적는다.

| 항목 | NAT 규칙 | 보안 규칙 |
|---|---|---|
| 출발 구역 | Untrust | Untrust |
| 도착 구역 | **Untrust** | **DMZ** |
| 목적지 주소 | 10.0.0.100 (공개 주소) | 10.0.0.100 (공개 주소) |

정리하면 보안 규칙은 <mark>**주소는 바꾸기 전 것(공개 주소), 구역은 바꾼 뒤 것(실제 서버가 있는 DMZ)**</mark>을 적는다. 영어로 "Pre-NAT IP, Post-NAT Zone".

방화벽은 패킷이 들어오자마자 원래 목적지(10.0.0.100)로 경로를 찾는다. 이 주소는 바깥쪽에 있으니 NAT 규칙의 도착 구역은 Untrust다. NAT로 주소를 바꾸고 나면 실제로 가는 곳은 DMZ다. 보안 규칙은 "실제로 어디로 가느냐"로 구역을 판단한다.

> [!WARNING]
> **자주 하는 실수 두 가지**
> - <mark>**보안 규칙 목적지에 실제 서버 주소(192.168.20.10)를 적음**</mark> → 규칙에 안 걸려서 기본 차단됨
> - NAT 규칙 도착 구역을 DMZ로 적음 → NAT 자체가 안 걸림

<details>
<summary>📝 보충 설명 — Zone(구역)이란, 왜 Untrust/DMZ로 나누나</summary>

- **Zone**: 방화벽 인터페이스를 묶어서 붙인 이름표. 같은 신뢰 수준끼리 묶는다.
  - **Trust**: 내부 사용자 PC들
  - **Untrust**: 인터넷(바깥)
  - **DMZ**: 바깥에 공개해야 하는 서버를 따로 둔 구역. 여기가 뚫려도 내부까지는 바로 못 가게 중간 지대로 둔다.
- 공식 문서에도 "보안 규칙의 주소는 변환 전 주소, 도착 구역은 변환 후 주소로 경로를 찾은 구역"이라고 나와 있다. → [Palo Alto 공식 문서: Destination NAT 예시](https://docs.paloaltonetworks.com/ngfw/networking/nat/destination-nat-exampleone-to-one-mapping)

</details>

## 5. 잘 됐는지 확인하는 법

<mark>**NAT 규칙은 그 자체로 로그를 남기지 않는다**</mark>. 그래서 확인은 **보안 규칙의 Traffic Log**에서 한다. 로그에 "NAT 출발지 IP / NAT 목적지 IP" 칸이 있어서 주소가 실제로 바뀌었는지 볼 수 있다.

> [!TIP]
> - 설정 전에 미리 시험: `test nat-policy-match`, `test security-policy-match`로 "이 패킷이면 어느 규칙에 걸리나" 확인
> - 규칙을 고쳤는데 결과가 그대로면 **예전 연결(세션)이 남아 있는 것** → 세션 지우고 다시
> - <mark>**목적지 NAT 대상 서버는 기본 게이트웨이가 방화벽이어야 한다**</mark>. 아니면 응답이 다른 길로 나가서 연결이 깨진다

<details>
<summary>📝 보충 설명 — 세션, 비대칭 라우팅</summary>

- **세션**: 한 번 허용된 연결을 방화벽이 기억해둔 것. 응답 패킷은 규칙을 다시 안 보고 세션을 보고 통과시킨다. 그래서 규칙을 바꿔도 이미 열린 세션은 예전대로 동작한다.
- **비대칭 라우팅**: 갈 때와 올 때 다른 길로 다니는 것. 응답이 다른 길로 오면 방화벽은 "모르는 패킷"이라 버리거나, 아예 방화벽을 안 지나가서 NAT가 되돌려지지 않는다.

</details>

---

## 정리

| 기억할 것 | 내용 |
|---|---|
| 정책 두 개 | NAT 정책 + 보안 정책, 둘 다 있어야 통신 |
| 사용자 인터넷 | DIPP (= PAT) |
| 목적지 NAT 보안 규칙 | 주소는 공개 주소, 구역은 실제 서버 구역 |
| 확인 | 보안 규칙의 Traffic Log |
