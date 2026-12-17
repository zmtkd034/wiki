# 강의 6장 — BGP와 기업 네트워크 설계

> 회사와 통신사처럼 서로 다른 조직끼리 경로를 주고받는 BGP, 그리고 회사 네트워크를 계층으로 설계하는 법을 배운다.

> [!NOTE]
> **한눈에 보기**
> - BGP = 조직 사이 경로 교환, TCP 179
> - 출구 하나면 BGP 불필요
> - eBGP는 링크 IP, iBGP는 루프백
> - Active는 실패 중이라는 뜻

## 한눈에 보는 용어

**BGP** : 서로 다른 조직(AS) 사이에서 경로를 주고받는 프로토콜. 인터넷 전체가 BGP로 연결됨

**AS (Autonomous System)** : 하나의 조직이 관리하는 네트워크 묶음

**ASN** : AS 번호. 사설 ASN은 64512~65534

**AS_PATH** : 경로가 거쳐 온 AS 번호 목록. 루프 방지에도 씀

**eBGP** : 다른 AS끼리 맺는 BGP

**iBGP** : 같은 AS 안에서 맺는 BGP

**Next Hop** : 그 경로로 가려면 넘겨줄 다음 주소

**Path Vector** : 목적지와 함께 "어떤 경로로 왔는지"까지 알려주는 방식

## 1. OSPF로는 왜 부족한가

OSPF는 회사 안에서 모든 라우터가 같은 지도를 가지는 방식이라, 인터넷처럼 수많은 조직이 섞인 곳에서는 못 쓴다. 각 조직은 자기 내부를 공개하고 싶지도 않고, 자기 정책대로 경로를 고르고 싶어 한다. 그래서 조직 사이에는 BGP를 쓴다.

그렇다고 모든 회사가 BGP가 필요한 건 아니다. <mark>**통신사 하나, 출구 하나라면 기본 경로 한 줄이면 충분하다.**</mark> 통신사를 둘 이상 쓰거나 자기 IP 대역을 직접 광고할 때 필요하다.

<details>
<summary>📝 보충 설명 — OSPF와 BGP 비교</summary>

| | OSPF | BGP |
|---|---|---|
| 쓰는 곳 | 회사 안 | 조직 사이 |
| 방식 | 전체 지도 공유 | 경로와 거쳐 온 AS 목록 공유 |
| 길 고르는 기준 | Cost (속도) | 정책 (속성) |
| 연결 | IP 프로토콜 89 | TCP 179 |
| 속도 | 빠르게 수렴 | 느려도 안정적 |

</details>

## 2. eBGP와 iBGP

- **eBGP**: 다른 회사와의 창구. 보통 바로 연결된 링크 IP로 이웃을 맺는다
- **iBGP**: 같은 회사 라우터끼리. 루프백으로 이웃을 맺고(update-source), 끊기지 않게 한다

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph C1["🏢 우리 회사 AS"]
        direction LR
        B("🔀 내부 라우터"):::pc -.-|"iBGP"| A("🔀 경계 라우터"):::pc
    end
    subgraph C2["📡 통신사 AS"]
        ISP("🔀 ISP 라우터"):::srv
    end
    A ---|"eBGP"| ISP
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

iBGP로 받은 경로는 다른 iBGP 이웃에게 다시 넘기지 않는 규칙이 있어서, <mark>**iBGP 라우터끼리는 전부 서로 연결(Full Mesh)하거나 Route Reflector를 쓴다**</mark>.

## 3. 이웃 상태

Idle → Connect → Active → OpenSent → OpenConfirm → **Established**가 되면 성공이다. <mark>**Active는 "활발히 잘 됨"이 아니라 연결을 계속 시도 중이라는 뜻**</mark>이다. 이웃 IP로 ping부터 해본다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    I("Idle"):::bad --> C("Connect"):::srv --> AC("Active ⚠️<br/>재시도 중"):::fw --> OS("OpenSent"):::srv --> OC("OpenConfirm"):::srv --> E("✅ Established"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — show ip bgp에는 있는데 라우팅 표에 없다면</summary>

1. Next Hop에 실제로 갈 수 있는지
2. 그 경로가 정말 최선(>)으로 뽑혔는지
3. AD가 더 낮은 같은 경로(예: OSPF)가 이미 있는지

</details>

## 4. 기업 네트워크 계층 설계

- **Access**: PC가 연결되는 스위치
- **Distribution**: Access를 모으고 정책(ACL, VLAN 간 라우팅)을 적용
- **Core**: 빠르게 전달만

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart TB
    CORE("⚡ Core<br/>빠르게 전달만"):::fw --- D1("🧭 Distribution<br/>정책·ACL"):::srv
    CORE --- D2("🧭 Distribution"):::srv
    D1 --- A1("🔌 Access"):::pc
    D1 --- A2("🔌 Access"):::pc
    D2 --- A3("🔌 Access"):::pc
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

Core에 복잡한 규칙을 몰아넣으면 실수 하나가 회사 전체로 번진다. <mark>**규칙은 Distribution이나 경계 장비에 둔다**</mark>.

## 정리

- BGP = 조직 사이 경로 교환, TCP 179
- 출구 하나면 BGP 불필요
- eBGP는 링크 IP, iBGP는 루프백
- Active는 실패 중이라는 뜻
