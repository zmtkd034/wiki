# 강의 5장 — OSPF 동적 라우팅

> 라우터끼리 길 정보를 자동으로 주고받게 하는 OSPF를 배운다.

> [!NOTE]
> **한눈에 보기**
> - OSPF는 내가 가진 네트워크만 적고 나머지는 이웃이 알려줌
> - 이웃 조건: Area, 서브넷, 타이머, 인증 일치
> - 모든 Area는 Area 0에 연결
> - 기본 Cost는 고속 링크를 구분 못 함

## 한눈에 보는 용어

**동적 라우팅** : 라우터끼리 경로를 자동으로 주고받는 방식

**OSPF** : 회사 내부에서 가장 많이 쓰는 동적 라우팅 프로토콜 (Link-State 방식)

**Neighbor (이웃)** : OSPF를 주고받는 옆 라우터

**Router ID** : OSPF에서 라우터를 구분하는 이름표 (IP 모양)

**Area** : OSPF 지도를 나눈 구역. Area 0이 중심(백본)

**ABR** : 두 Area에 걸쳐 있는 라우터

**DR / BDR** : 여러 라우터가 한 스위치에 모였을 때 대표 / 부대표

**Cost** : OSPF가 길을 고를 때 쓰는 비용. 낮을수록 좋은 길

**루프백 인터페이스** : 선 없는 가상 인터페이스. 절대 안 꺼져서 Router ID로 많이 씀

## 1. 왜 동적 라우팅인가

정적 라우팅은 라우터가 늘어날수록 적을 경로가 기하급수로 많아지고, 링크가 끊기면 사람이 직접 고쳐야 한다. OSPF는 라우터끼리 알아서 지도를 공유하고, 장애가 나면 자동으로 다른 길을 찾는다.

그렇다고 다 알아서 하는 건 아니다. <mark>**주소 설계, Area, Cost, 어느 인터페이스에서 켤지는 사람이 정한다**</mark>.

<details>
<summary>📝 보충 설명 — 정적 라우팅과 OSPF 설정의 차이</summary>

- 정적 라우팅은 **모르는 곳**을 적는다 ("10.2.0.0은 저쪽으로")
- OSPF는 **내가 가진 것**만 적는다 ("나한테 10.1.0.0 붙어 있어"). 나머지는 이웃이 알려준다

</details>

## 2. OSPF가 길을 배우는 순서

Hello로 이웃을 찾는다 → 이웃과 지도 정보(LSA)를 교환한다 → 모두 같은 지도를 갖는다 → 각자 최단 경로를 계산한다(SPF)

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("👋 Hello<br/>이웃 찾기"):::pc --> B("🗺️ LSA 교환<br/>지도 나누기"):::srv --> C("📚 모두 같은 지도"):::srv --> D("🧮 SPF<br/>최단 경로 계산"):::fw --> E("✅ 라우팅 표"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

이웃이 되려면 양쪽의 <mark>**Area, 서브넷, Hello/Dead 타이머, 인증 설정이 같아야 한다.**</mark> 상태가 FULL이 되면 완료.

<details>
<summary>📝 보충 설명 — 외워둘 숫자</summary>

- OSPF는 IP 프로토콜 번호 89 (TCP/UDP 아님)
- Hello 10초, Dead 40초 (기본)
- AD 110
- 멀티캐스트 224.0.0.5 (모든 OSPF 라우터), 224.0.0.6 (DR/BDR)

</details>

## 3. Router ID

라우터 이름표다. 정해지는 순서: 직접 지정한 값 → 루프백 중 가장 큰 IP → 일반 인터페이스 중 가장 큰 IP. <mark>**실무에선 직접 지정한다**</mark>. 이미 돌고 있을 때 바꾸려면 OSPF를 재시작해야 하는데, 그동안 경로가 잠깐 다 사라진다.

## 4. Area를 나누는 이유

라우터가 많으면 지도가 커져서 계산이 무거워진다. 구역을 나누면 구역 안의 자세한 변화는 그 안에서만 처리한다. <mark>**모든 Area는 Area 0에 붙어야 한다.**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph A0["⭐ Area 0 백본"]
        R1("🔀 R1"):::fw --- R2("🔀 R2"):::fw
    end
    subgraph A1["Area 1"]
        R3("🔀 R3"):::pc
    end
    subgraph A2["Area 2"]
        R4("🔀 R4"):::srv
    end
    R1 --- R3
    R2 --- R4
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 5. Cost의 함정

기본 설정으로는 100M, 1G, 10G가 전부 Cost 1이 돼서 빠른 길과 느린 길을 구분 못 한다. <mark>**기준 대역폭(auto-cost reference-bandwidth)을 올려서 맞춘다**</mark>.

## 6. DR은 한 번 뽑히면 안 바뀐다

Priority가 더 높은 라우터가 나중에 붙어도 지금 DR을 밀어내지 않는다. 원하는 라우터를 DR로 만들려면 OSPF를 재시작해야 한다.

## 정리

- OSPF는 내가 가진 네트워크만 적고 나머지는 이웃이 알려줌
- 이웃 조건: Area, 서브넷, 타이머, 인증 일치
- 모든 Area는 Area 0에 연결
- 기본 Cost는 고속 링크를 구분 못 함
