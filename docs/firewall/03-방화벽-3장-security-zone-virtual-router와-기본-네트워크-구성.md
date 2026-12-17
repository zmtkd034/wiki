# 방화벽 3장 — Zone, Virtual Router, 기본 네트워크

> 방화벽에 길(라우팅)과 구역(Zone)을 만드는 장이다.

> [!NOTE]
> **한눈에 보기**
> - 관리 포트 게이트웨이와 데이터 기본 경로는 다른 곳에 설정
> - ping 응답은 Interface Management Profile로 허용
> - 라우팅 통과와 정책 허용은 별개

## 한눈에 보는 용어

**Zone(구역)** : 인터페이스를 신뢰 수준별로 묶은 이름표 (Trust, Untrust, DMZ)

**Virtual Router** : 방화벽 안의 라우터. 사용자 트래픽을 어디로 보낼지 정함

**기본 경로(Default Route)** : 모르는 목적지는 다 이쪽으로 보내라는 경로. 0.0.0.0/0으로 씀

**Layer3 인터페이스** : IP 주소를 가지고 게이트웨이 역할을 하는 인터페이스

**Virtual Wire** : IP 없이 선 중간에 투명하게 끼워 넣는 방식

**Tap 모드** : 트래픽을 복사해서 보기만 하는 방식 (막지는 못함)

**Interface Management Profile** : 데이터 인터페이스에 ping 같은 관리용 응답을 허용하는 설정

## 1. 관리 길과 데이터 길은 따로다

방화벽에는 관리자용 길(관리 포트)과 사용자 트래픽 길(ethernet 포트)이 따로 있다. 그래서 하나가 고장 나도 다른 하나는 멀쩡할 수 있다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart TB
    subgraph M["⚙️ 관리 길"]
        direction LR
        ADM("👩‍💻 관리자"):::pc --> MG("관리 포트<br/>관리용 게이트웨이"):::srv
    end
    subgraph D["📦 데이터 길"]
        direction LR
        USR("💻 사용자"):::pc --> ETH("🛡️ ethernet 포트"):::fw --> VR("🧭 Virtual Router<br/>기본 경로 0.0.0.0/0"):::srv
    end
    M ~~~ D
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

헷갈렸던 게 기본 게이트웨이였다. 관리 포트에 넣은 게이트웨이는 관리용일 뿐이고, <mark>**사용자 트래픽이 쓰는 기본 경로는 Virtual Router에 따로 넣어야 한다**</mark>. 이걸 몰라서 "게이트웨이 넣었는데 왜 인터넷이 안 되지?" 했다.

## 2. 인터페이스와 Zone

실습에서는 Layer3 방식으로 ethernet1/1을 Untrust, 1/2를 Trust, 1/3을 DMZ에 넣었다. 각 인터페이스가 그 구역 PC들의 게이트웨이가 된다.

내부 PC에서 방화벽 게이트웨이로 ping이 안 가면 Interface Management Profile에서 ping을 허용했는지 본다. 단, <mark>**인터넷 쪽(Untrust)에 웹 관리나 SSH를 허용하면 안 된다**</mark>.

<details>
<summary>📝 보충 설명 — 게이트웨이, 라우팅</summary>

- **게이트웨이**: 내 네트워크 밖으로 나갈 때 거치는 문. 보통 라우터나 방화벽 주소다.
- **라우팅**: 패킷을 목적지까지 어느 길로 보낼지 정하는 것. 라우터는 "이 주소면 이쪽 문으로" 하는 표(라우팅 테이블)를 가지고 있다.
- **0.0.0.0/0**: "모든 주소"라는 뜻. 표에 없는 목적지는 다 여기로 간다.

</details>

## 3. 길이 있다고 통과되는 건 아니다

방화벽은 패킷이 오면 두 번 판단한다. 먼저 "어디로 보낼지"(라우팅), 그 다음 "보내도 되는지"(보안 정책). 그래서 <mark>**경로가 있어도 보안 정책에서 허용하지 않으면 막힌다.**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A(["📦 패킷"]):::pc --> B{"🧭 경로 있나?"}:::srv
    B -->|"없음"| X1(["🗑️ 버림"]):::bad
    B -->|"있음"| C{"🛡️ 정책 허용?"}:::fw
    C -->|"아니오"| X2(["🗑️ 버림"]):::bad
    C -->|"예"| OK(["✅ 전달"]):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

이 장까지 하면 Zone 사이 통신이 안 되는데, 그게 정상이다. 아직 허용 규칙을 안 만들었으니까.

## 정리

- 관리 포트 게이트웨이와 데이터 기본 경로는 다른 곳에 설정
- ping 응답은 Interface Management Profile로 허용
- 라우팅 통과와 정책 허용은 별개
