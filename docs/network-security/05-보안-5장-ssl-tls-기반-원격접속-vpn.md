# 네트워크 보안 5장 — 원격접속 VPN (OpenVPN)

> 재택근무자 노트북 한 대가 회사망에 접속하는 VPN이다. 4장은 네트워크끼리, 5장은 사람 한 명이다.

> [!NOTE]
> **한눈에 보기**
> - 원격접속 VPN = 사람 단위, 인증 먼저, 접속 후에도 최소 권한
> - SSL VPN의 실체는 TLS
> - 내부망에 VPN Pool로 돌아오는 경로 필요
> - 퇴사자는 인증서 폐기 + CRL 배포

## 한눈에 보는 용어

**Remote Access VPN** : 사용자 PC 한 대가 회사 내부망에 접속하는 VPN

**SSL VPN** : 이름만 SSL이고 실제로는 TLS로 암호화하는 VPN

**OpenVPN** : 대표적인 오픈소스 TLS 기반 VPN. 기본 UDP 1194

**tun0** : VPN이 만드는 가상 네트워크 카드

**Split Tunnel** : 회사망 가는 트래픽만 VPN으로, 나머지는 그냥 인터넷으로

**Full Tunnel** : 모든 트래픽을 VPN으로

**VPN Pool** : VPN 접속자에게 나눠주는 IP 대역 (예: 10.8.0.0/24)

**CRL** : 폐기된 인증서 목록. 퇴사자 인증서를 여기 넣어서 접속을 막음

## 1. 사람을 먼저 확인한다

원격접속 VPN은 아무나 회사망에 들어오게 하는 문이라서 사용자와 기기를 먼저 인증한다. OpenVPN은 사람마다 클라이언트 인증서를 주고, 여기에 계정·MFA를 더한다. 접속한 뒤에도 필요한 곳만 갈 수 있게 최소 권한을 준다.

<details>
<summary>📝 보충 설명 — OpenVPN 구조를 4장 IPsec과 비교하면</summary>

- **Control Channel**(TLS로 인증·키 교환) ≈ IPsec의 IKE
- **Data Channel**(실제 데이터 암호화) ≈ IPsec의 ESP
- **tls-crypt**: 인증 전 패킷까지 암호화해서 아무나 접속 시도를 못 하게 막는 옵션. 사용자 인증은 아님
- IPsec은 네트워크끼리(Site-to-Site), OpenVPN은 사람 단위에 주로 씀

</details>

## 2. Split과 Full

- Split: 회사망 경로만 VPN으로 보냄 → 인터넷이 빠르지만 집 인터넷 트래픽은 회사가 못 봄
- Full: 전부 VPN으로 → 회사 보안 장비를 다 거치지만 느림

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart TB
    subgraph SPL["✂️ Split Tunnel"]
        direction LR
        L1("💻 노트북"):::pc --> V1("🔒 VPN"):::fw --> C1("🏢 회사망"):::srv
        L1 --> I1(("🌐 인터넷 직접")):::net
    end
    subgraph FUL["📦 Full Tunnel"]
        direction LR
        L2("💻 노트북"):::pc --> V2("🔒 VPN"):::fw --> C2("🏢 회사 거쳐서<br/>회사망·인터넷 전부"):::srv
    end
    SPL ~~~ FUL
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 3. 터널은 붙는데 응답이 안 온다

실습에서 막힌 곳이다. VPN 접속자는 10.8.0.x 주소를 받는데, 내부 서버는 이 대역을 모른다. 그래서 <mark>**내부 서버(또는 그 라우터)에 "10.8.0.0/24는 VPN 서버로" 경로를 넣어야 응답이 돌아간다.**</mark> <mark>**VPN Pool은 회사망이나 집 공유기 대역(192.168.0.x)과 겹치지 않게 정한다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant L as 💻 노트북 10.8.0.6
    participant V as 🛡️ VPN 서버
    participant S as 🖥️ 내부 서버
    L->>V: 요청
    V->>S: 출발지 10.8.0.6
    Note over S: 10.8.0.0/24 경로가 없으면<br/>응답을 엉뚱한 곳으로 보냄
    S-->>V: 경로가 있으면 VPN 서버로
    V-->>L: 응답 도착
```

## 4. 인증서 관리

- <mark>**CA 개인키(ca.key)는 절대 복사하지 않는다**</mark>
- 사용자에게 주는 .ovpn 파일에는 그 사람 개인키가 들어 있다 → 600 권한, 공유·커밋 금지
- <mark>**퇴사자는 인증서를 폐기(revoke)하고 CRL을 다시 만들어 배포한다**</mark>. <mark>**CRL도 유효기간이 있어서 만료되면 아무도 접속을 못 한다**</mark>

<details>
<summary>📝 보충 설명 — AWS Client VPN에서 헷갈린 것</summary>

- **Target Network Association**: VPN이 어느 서브넷으로 들어갈지 (길)
- **Authorization Rule**: 누가 어느 대역에 갈 수 있는지 (허가)
- 둘은 다르다. 길이 있어도 허가가 없으면 못 간다
- 그래도 안 되면 EC2 보안 그룹을 본다

</details>

## 정리

- 원격접속 VPN = 사람 단위, 인증 먼저, 접속 후에도 최소 권한
- SSL VPN의 실체는 TLS
- 내부망에 VPN Pool로 돌아오는 경로 필요
- 퇴사자는 인증서 폐기 + CRL 배포
