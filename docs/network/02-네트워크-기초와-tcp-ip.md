# 네트워크 기초와 TCP/IP

> 패킷이 PC에서 출발해 다른 네트워크의 서버까지 가는 과정을 이해하는 노트다.

> [!NOTE]
> **한눈에 보기**
> - IP는 끝까지, MAC은 구간마다
> - 같은 네트워크면 직접, 다르면 게이트웨이로
> - 스위치는 MAC, 라우터는 IP
> - 장애는 아래 계층부터

## 한눈에 보는 용어

**IP 주소** : 어느 네트워크의 어느 컴퓨터인지 (3계층, 끝까지 유지)

**MAC 주소** : 지금 이 구간에서 누구에게 넘길지 (2계층, 구간마다 바뀜)

**포트** : 그 컴퓨터의 어느 프로그램인지 (4계층)

**스위치** : MAC 주소를 보고 같은 네트워크 안에서 전달하는 장비

**라우터** : IP 주소를 보고 다른 네트워크로 보내는 장비

**게이트웨이** : 내 네트워크 밖으로 나갈 때 거치는 라우터 주소

**ARP** : IP 주소로 MAC 주소를 알아내는 방법

**TCP / UDP** : 확인하며 확실히 보내는 방식 / 확인 없이 빠르게 보내는 방식

## 1. 주소 3총사

택배로 비유하면 IP는 최종 받는 사람 주소, MAC은 지금 구간의 다음 배달 기사, 포트는 그 집의 몇 호실이다. IP는 처음부터 끝까지 그대로지만 <mark>**MAC은 라우터를 지날 때마다 바뀐다.**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    IP("🌐 IP<br/>최종 받는 사람 주소<br/>끝까지 그대로"):::net ~~~ MAC("🚚 MAC<br/>이번 구간 배달 기사<br/>구간마다 바뀜"):::srv ~~~ PORT("🚪 포트<br/>그 집의 몇 호실"):::pc
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 2. PC가 보낼지 말지 정하는 법

1. 목적지가 나랑 같은 네트워크인가? (내 IP와 마스크로 계산)
2. 같으면 → 상대 MAC을 ARP로 찾아서 직접 보냄
3. <mark>**다르면 → 게이트웨이 MAC을 ARP로 찾아서 라우터에 넘김**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A(["📦 보낼 패킷"]):::pc --> Q{"목적지가<br/>같은 네트워크?"}:::srv
    Q -->|"예"| B("🔎 상대 MAC을 ARP로"):::net
    Q -->|"아니오"| D("🔎 게이트웨이 MAC을 ARP로"):::fw
    B --> C(["📨 직접 전송"]):::net
    D --> E(["🔀 라우터에 넘김"]):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — OSI 7계층 / TCP/IP 4계층</summary>

| OSI | TCP/IP | 예 |
|---|---|---|
| 7 응용, 6 표현, 5 세션 | 응용 | HTTP, DNS, SSH |
| 4 전송 | 전송 | TCP, UDP |
| 3 네트워크 | 인터넷 | IP, ICMP |
| 2 데이터링크, 1 물리 | 네트워크 접근 | 이더넷, MAC, 케이블 |

보낼 때는 위에서 아래로 헤더를 붙이고(캡슐화), 받을 때는 아래에서 위로 떼어낸다.

</details>

## 3. TCP와 UDP

TCP는 연결을 먼저 맺고(SYN, SYN-ACK, ACK) 받았는지 확인하면서 보낸다. 웹, SSH처럼 정확해야 하는 데 쓴다. UDP는 확인 없이 바로 보내서 빠르다. DNS, 영상 통화처럼 속도가 중요한 데 쓴다.

## 4. 안 될 때 보는 순서

<mark>**아래 계층부터: 케이블·링크 → IP·마스크·게이트웨이 → ARP → 라우팅 → 방화벽 → 포트·서비스**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🔌 케이블·링크"):::pc --> B("🔢 IP·마스크·GW"):::pc --> C("🔎 ARP"):::srv --> D("🗺️ 라우팅"):::srv --> E("🛡️ 방화벽"):::fw --> F("🚪 포트·서비스"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 정리

- IP는 끝까지, MAC은 구간마다
- 같은 네트워크면 직접, 다르면 게이트웨이로
- 스위치는 MAC, 라우터는 IP
- 장애는 아래 계층부터
