# 하이브리드 및 경계 보안 11장 — PrivateLink

> 다른 VPC의 서비스를 쓸 때, 네트워크를 통째로 연결하지 않고 서비스 하나만 열어주는 방법을 배우는 장이다. ([1~10장 정리](01-하이브리드-경계보안-통합-이론-정리.md))

> [!NOTE]
> **한눈에 보기**
> - PrivateLink는 서비스 하나만, 한 방향으로, IP가 겹쳐도 연결된다
> - 제공자는 반드시 NLB
> - NLB에는 클라이언트 IP, 웹 서버에는 NLB IP가 보인다
> - Terraform plan은 서버 안쪽 문제를 못 잡는다

## 한눈에 보는 용어

**PrivateLink** : 다른 VPC의 서비스 하나에만 사설로 접속하게 해주는 AWS 기능

**제공자(Provider)** : 서비스를 열어주는 쪽

**소비자(Consumer)** : 서비스를 가져다 쓰는 쪽

**Endpoint Service** : 제공자가 NLB 앞에 만드는 "이 서비스 공개합니다" 설정

**Interface Endpoint** : 소비자 VPC 서브넷에 생기는 네트워크 카드(ENI). 이 사설 IP로 접속함

**NLB** : 4계층 로드밸런서. PrivateLink 제공자는 반드시 NLB를 써야 함

**pendingAcceptance** : 소비자가 연결을 요청했지만 제공자가 아직 수락 안 한 상태

## 1. Peering이나 TGW와 뭐가 다른가

Peering이나 TGW는 두 건물 사이에 복도를 뚫는 것과 같다. 복도가 생기면 아무 방이나 오갈 수 있다. PrivateLink는 상대가 내 건물 1층에 창구 하나를 차려주는 것이다. 그 창구로만 요청할 수 있다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'htmlLabels':false,'curve':'basis','padding':18,'nodeSpacing':60,'rankSpacing':110}}}%%
flowchart TB
    subgraph P1["🛣️ Peering·TGW = 복도"]
        direction LR
        A1("🏢 VPC A 전체"):::pc <--> B1("🏢 VPC B 전체"):::srv
    end
    subgraph P2["🪟 PrivateLink = 창구 하나"]
        direction LR
        A2("💻 소비자"):::pc --> E2("🔌 엔드포인트"):::fw --> S2("🖥️ 서비스 하나<br/>NLB"):::srv
    end
    P1 ~~~ P2
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

그래서 세 가지가 다르다.
- 네트워크가 아니라 <mark>**서비스(NLB) 하나만 연결**</mark>된다
- 소비자에서 제공자 방향으로만 연결을 걸 수 있다. 제공자 서버가 먼저 소비자에게 접속하지 못한다
- 두 VPC 사이에 경로가 없어서 IP 대역이 겹쳐도 쓸 수 있다

<details>
<summary>📝 보충 설명 — VPC 엔드포인트 3종류</summary>

- **Gateway 엔드포인트**: S3, DynamoDB 전용. 라우팅 표에 경로를 추가하는 방식. 무료
- **Interface 엔드포인트**: 서브넷에 ENI가 생기고 그 사설 IP로 접속. 유료. 이번 장에서 쓰는 것
- **GWLB 엔드포인트**: 방화벽 같은 보안 장비로 트래픽을 보낼 때

</details>

## 2. 어떻게 구성하나

**제공자 쪽**: <mark>**웹 서버 앞에 NLB를 두고(ALB는 안 됨)**</mark>, Endpoint Service를 만들고, 접속을 허용할 계정(허용 주체)을 지정한다. 소비자가 요청하면 수락한다.

**소비자 쪽**: Interface Endpoint를 만들고 보안 그룹을 붙인다. 엔드포인트 이름이 길고 복잡해서, 보기 좋은 이름이 필요하면 Private Hosted Zone에 CNAME으로 등록한다.

수락하기 전까지는 pendingAcceptance 상태라 접속이 안 된다.

## 3. 제일 헷갈린 부분: 보안 그룹에 보이는 출발지 IP

| 구간 | 보이는 출발지 IP | 보안 그룹에 허용할 것 |
|---|---|---|
| 클라이언트 → 엔드포인트 | 클라이언트 IP | 클라이언트 |
| 엔드포인트 → NLB | 클라이언트 IP | 소비자 VPC 대역 |
| NLB → 웹 서버 | NLB IP | NLB 보안 그룹 |

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'htmlLabels':false,'curve':'basis','padding':18,'nodeSpacing':60,'rankSpacing':110}}}%%
flowchart LR
    A("💻 클라이언트<br/>10.1.0.5"):::pc --> E("🔌 엔드포인트"):::fw --> N("⚖️ NLB<br/>보이는 출발지 10.1.0.5"):::srv --> W("🖥️ 웹 서버<br/>보이는 출발지 NLB IP"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

처음엔 NLB에 엔드포인트 IP가 보일 줄 알았는데, <mark>**NLB에는 원래 클라이언트 IP가 보이고, 웹 서버에는 항상 NLB IP가 보인다.**</mark>

<details>
<summary>📝 보충 설명 — 원래 클라이언트 IP가 필요할 때</summary>

- NLB의 "클라이언트 IP 보존" 기능은 PrivateLink 트래픽에는 적용되지 않는다
- 웹 서버에서 원래 클라이언트 IP가 필요하면 **Proxy Protocol v2**를 켠다. 패킷 앞에 원래 주소 정보를 붙여서 보내주는 방식이다
- 소비자 VPC 대역을 모르면 NLB의 "PrivateLink 트래픽에 보안 그룹 규칙 적용"을 끄고, 허용 주체와 수락으로 통제한다
- <mark>**NLB 보안 그룹은 NLB를 만들 때 붙여야 한다**</mark>. 나중에는 붙일 수 없다

</details>

## 4. 실습하면서 알게 된 것

- 연결을 수락하고 나서 terraform plan을 돌려도 변경 없음이 나왔다. 연결 상태는 Terraform이 읽기만 하는 값이라 Drift가 아니다
- 일부러 장애를 내봤다
  - 엔드포인트 보안 그룹이나 NLB 보안 그룹을 막으면: 시간 초과, 서버 상태는 정상
  - 웹 서버 보안 그룹을 막으면: 서버가 전부 unhealthy로 바뀜 → 이럴 땐 서버 쪽부터 본다
  - 서버 프로그램을 127.0.0.1에서만 받게 바꾸면: 접속은 되는데 서버 한 대만 응답하는 부분 장애. <mark>**terraform plan에도 안 잡힌다**</mark>. Terraform은 서버 안쪽 설정까지는 모르기 때문이다. 그래서 상태 모니터링이 따로 필요하다
- NLB와 엔드포인트는 시간당 요금이 나와서 <mark>**실습 끝나면 바로 terraform destroy**</mark>

<details>
<summary>📝 보충 설명 — 127.0.0.1로 바인딩하면 왜 안 되나</summary>

- 127.0.0.1은 자기 자신만 가리키는 주소(localhost)다
- 서버 프로그램이 127.0.0.1에서만 받으면 같은 서버 안에서만 접속되고, 밖(NLB)에서 오는 요청은 거절된다
- 외부 요청을 받으려면 0.0.0.0(모든 네트워크 카드)이나 서버의 사설 IP로 받게 해야 한다

</details>

## 5. 안 될 때 보는 순서

1. 엔드포인트가 pendingAcceptance인가 → 제공자가 수락했는지, 허용 주체에 들어 있는지
2. 서버는 정상인데 접속이 안 되나 → 엔드포인트 보안 그룹 → NLB 보안 그룹
3. 서버가 전부 unhealthy인가 → 웹 서버 보안 그룹, 서버 프로그램
4. 이름이 안 풀리나 → Private Hosted Zone이 VPC에 연결됐는지

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'htmlLabels':false,'curve':'basis','padding':18,'nodeSpacing':60,'rankSpacing':110}}}%%
flowchart LR
    A{"pending<br/>Acceptance?"}:::srv -->|"예"| A1("✅ 제공자 수락"):::net
    A -->|"아니오"| B{"서버 healthy?"}:::srv
    B -->|"예"| B1("🧱 엔드포인트 SG → NLB SG"):::fw
    B -->|"아니오"| B2("🖥️ 서버 SG·프로그램"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 정리

- PrivateLink는 서비스 하나만, 한 방향으로, IP가 겹쳐도 연결된다
- 제공자는 반드시 NLB
- NLB에는 클라이언트 IP, 웹 서버에는 NLB IP가 보인다
- Terraform plan은 서버 안쪽 문제를 못 잡는다
