# 실습 — GNS3 OSPF + eBGP + iBGP

> 회사 안은 OSPF, 회사 사이는 BGP로 연결해본 실습이다.

## 순서

<mark>**IP 설정(no shutdown) → OSPF(회사 안, 루프백 포함) → BGP**</mark>. 순서를 지키지 않으면 BGP 이웃이 안 맺어진다. iBGP는 루프백으로 이웃을 맺는데, <mark>**루프백까지 가는 길을 OSPF가 먼저 알려줘야 하기 때문이다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("1️⃣ IP + no shutdown"):::pc --> B("2️⃣ OSPF<br/>루프백 포함"):::srv --> C("3️⃣ BGP"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 설정 포인트

| 항목 | 내용 |
|---|---|
| eBGP | remote-as가 다른 번호, 바로 연결된 링크 IP로 이웃 |
| iBGP | remote-as가 같은 번호, 루프백으로 이웃 + update-source lo0 |
| 경계 라우터 | eBGP로 받은 경로를 iBGP로 넘길 때 next-hop-self |
| 경유 라우터 | 트래픽이 지나가는 중간 라우터도 BGP 경로가 필요 |
| 광고 | network 명령의 대역과 마스크가 라우팅 표에 정확히 있어야 광고됨 |

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph AS1["🏢 회사 A (예시 AS 65001)"]
        direction LR
        R1("🔀 R1"):::pc -.-|"iBGP 루프백"| R2("🔀 R2 경계"):::pc
    end
    subgraph AS2["🏢 회사 B (예시 AS 65002)"]
        direction LR
        R3("🔀 R3 경계"):::srv -.-|"iBGP 루프백"| R4("🔀 R4"):::srv
    end
    R2 ---|"eBGP 링크 IP"| R3
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — next-hop-self가 왜 필요한가</summary>

eBGP로 받은 경로의 Next Hop은 상대 회사 라우터 주소다. 이걸 그대로 iBGP로 넘기면 내부 라우터들은 그 외부 주소로 가는 길을 몰라서 경로를 못 쓴다. 경계 라우터가 "Next Hop은 나야"라고 바꿔서 넘겨주는 게 next-hop-self다.

</details>

## 확인 순서

`show ip bgp summary`(이웃 상태) → `show ip bgp`(받은 경로) → `ping 목적지 source 내루프백` → 끝나면 `wr`로 저장

ping할 때 source를 루프백으로 지정하는 이유는, <mark>**상대가 돌아오는 길을 아는 주소로 보내야 응답이 오기 때문이다**</mark>.
