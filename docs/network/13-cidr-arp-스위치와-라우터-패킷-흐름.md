# CIDR, ARP, 스위치와 라우터의 패킷 흐름

> PC A가 다른 네트워크의 서버로 ping을 보낼 때 처음부터 끝까지 무슨 일이 일어나는지 따라가 본다.

> [!NOTE]
> **한눈에 보기**
> - 스위치는 MAC만 본다
> - 다른 네트워크로 갈 땐 게이트웨이 MAC을 ARP로
> - 라우터를 지나면 MAC은 바뀌고 IP는 그대로
> - 169.254.x.x면 DHCP 실패

## 한눈에 보는 용어

**CIDR** : 주소 대역을 10.0.0.0/16처럼 슬래시 숫자로 쓰는 방법

**ARP** : "이 IP 가진 사람 MAC 주소 알려줘"라고 묻는 방법

**ARP 테이블** : 알아낸 IP ↔ MAC 짝을 저장해둔 표

**MAC 주소 테이블** : 스위치가 MAC ↔ 포트 짝을 배워둔 표

**라우팅 테이블** : 라우터가 목적지 ↔ 다음 경로를 적어둔 표

**169.254.x.x** : DHCP 서버를 못 찾아서 PC가 스스로 붙인 주소

## 1. 스위치는 IP를 모른다

L2 스위치는 MAC 주소만 본다. IP가 뭔지는 신경 안 쓴다. 출발지 MAC으로 배우고, 목적지 MAC으로 보내고, 모르면 뿌린다.

## 2. ARP — IP로 MAC 찾기

PC는 상대 IP는 알지만 실제로 보내려면 MAC 주소가 필요하다. 그래서 "192.168.1.20 누구야?"라고 전체에 묻고(브로드캐스트), 주인이 자기 MAC을 알려준다(유니캐스트).

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant A as 💻 PC A
    participant SW as 🔌 스위치
    participant G as 🔀 게이트웨이
    A->>SW: 192.168.1.1 MAC 누구야? (브로드캐스트)
    SW->>G: 같은 네트워크 전체에 뿌림
    G-->>A: 내 MAC은 이거야 (유니캐스트)
    Note over A: ARP 표에 저장
```

여기서 핵심 질문: <mark>**목적지가 다른 네트워크면 누구의 MAC을 물어보나? → 게이트웨이(라우터)의 MAC**</mark>이다. <mark>**다른 네트워크 PC의 MAC은 물어봐도 답이 안 온다**</mark>.

## 3. 라우터를 지날 때

| 바뀌는 것 | 안 바뀌는 것 |
|---|---|
| 출발지·목적지 MAC (구간마다 새로) | 출발지·목적지 IP |
| TTL (1씩 감소) | |

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("💻 PC A"):::pc -->|"MAC: A → 라우터<br/>IP: A → 서버"| R("🔀 라우터"):::fw -->|"MAC: 라우터 → 서버<br/>IP: A → 서버"| S("🖥️ 서버"):::srv
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 처음부터 끝까지 따라가기</summary>

PC A(192.168.1.10) → 서버(10.0.0.5)로 ping
1. A: 10.0.0.5는 내 네트워크가 아니네 → 게이트웨이(192.168.1.1)로 보내야지
2. A: 게이트웨이 MAC 모름 → ARP로 물어봄 → 라우터가 답함
3. A: 목적지 IP 10.0.0.5, 목적지 MAC은 라우터 MAC으로 프레임 전송
4. 스위치: 목적지 MAC 보고 라우터 포트로 전달
5. 라우터: 라우팅 테이블에서 10.0.0.0 경로 찾음 → 다음 구간 MAC을 ARP로 찾아서 새 프레임으로 다시 감싸서 보냄 (TTL - 1)
6. 서버가 받고, 응답은 반대 방향으로 같은 과정

</details>

## 4. 확인 명령

| 어디서 | 무엇 | 명령 |
|---|---|---|
| Windows | IP 설정 / ARP 표 | `ipconfig` / `arp -a` |
| 리눅스 | IP / 경로 / ARP | `ip a` / `ip route` / `ip neigh` |
| Cisco 스위치 | MAC 표 | `show mac address-table` |
| Cisco 라우터 | 경로 / ARP | `show ip route` / `show arp` |

## 정리

- 스위치는 MAC만 본다
- 다른 네트워크로 갈 땐 게이트웨이 MAC을 ARP로
- 라우터를 지나면 MAC은 바뀌고 IP는 그대로
- 169.254.x.x면 DHCP 실패
