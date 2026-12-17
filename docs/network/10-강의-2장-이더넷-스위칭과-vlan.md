# 강의 2장 — 이더넷 스위칭과 VLAN

> 스위치가 어떻게 프레임을 보내는지, VLAN으로 네트워크를 어떻게 나누는지 배운다.

> [!NOTE]
> **한눈에 보기**
> - 출발지 MAC으로 배우고, 목적지 MAC으로 보낸다
> - VLAN = 브로드캐스트 범위 나누기
> - PC 쪽 Access, 스위치끼리 Trunk
> - 다른 VLAN은 L3 장비 필요

## 한눈에 보는 용어

**스위치** : 같은 네트워크 안에서 MAC 주소를 보고 프레임을 전달하는 장비

**MAC 주소 테이블** : 어느 MAC이 어느 포트에 있는지 스위치가 배워둔 표

**Flooding** : 목적지를 모를 때 같은 VLAN의 모든 포트로 뿌리는 것

**브로드캐스트** : 네트워크 전체에 보내는 메시지 (예: ARP 요청)

**VLAN** : 스위치 하나를 논리적으로 여러 네트워크로 나누는 것

**Access 포트** : PC가 연결되는 포트. VLAN 하나만

**Trunk 포트** : 스위치끼리 연결하는 포트. 여러 VLAN을 태그 붙여서 같이 보냄

**802.1Q** : Trunk에서 VLAN 번호 태그를 붙이는 표준

**Native VLAN** : Trunk에서 태그 없이 가는 VLAN (기본 1)

## 1. 스위치는 어떻게 배우나

프레임이 들어오면 <mark>**출발지 MAC을 보고 "이 MAC은 이 포트에 있구나" 배우고, 목적지 MAC을 보고 보낼 포트를 정한다.**</mark> 표에 없으면 같은 VLAN의 모든 포트로 뿌린다(Flooding). 300초 동안 안 쓰이면 표에서 지운다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    F(["📨 프레임 도착"]):::pc --> L("📝 출발지 MAC 배움<br/>이 포트에 있구나"):::srv --> Q{"목적지 MAC<br/>표에 있나?"}:::srv
    Q -->|"있음"| P("➡️ 그 포트로만"):::net
    Q -->|"없음"| FL("📢 같은 VLAN 전체로<br/>Flooding"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 2. VLAN을 왜 쓰나

브로드캐스트는 네트워크 전체에 퍼진다. PC가 많아지면 브로드캐스트가 너무 많아지고, 부서 간 분리도 안 된다. VLAN으로 나누면 브로드캐스트가 그 VLAN 안에서만 돈다.

<mark>**VLAN 1개 = 서브넷 1개 = 브로드캐스트 도메인 1개**</mark>로 기억한다. <mark>**다른 VLAN끼리는 라우터(또는 L3 스위치)를 거쳐야 통신된다**</mark>.

<details>
<summary>📝 보충 설명 — 충돌 도메인과 브로드캐스트 도메인</summary>

- **충돌 도메인**: 동시에 보내면 신호가 부딪히는 범위. 스위치는 포트마다 나뉨
- **브로드캐스트 도메인**: 브로드캐스트가 퍼지는 범위. 라우터 인터페이스마다, VLAN마다 나뉨

</details>

## 3. Access와 Trunk

PC 쪽은 Access(VLAN 하나, 태그 없음), 스위치끼리는 Trunk(여러 VLAN, 802.1Q 태그 4바이트)다. <mark>**Trunk는 허용 VLAN 목록과 Native VLAN이 양쪽에서 같아야 한다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    PC1("💻 PC VLAN 10"):::pc ---|"Access"| SW1("🔌 스위치 1"):::srv
    PC3("💻 PC VLAN 20"):::net ---|"Access"| SW1
    SW1 ===|"Trunk · 802.1Q 태그"| SW2("🔌 스위치 2"):::srv
    SW2 ---|"Access"| PC2("💻 PC VLAN 10"):::pc
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 다른 VLAN끼리 통신하는 방법</summary>

- **Router-on-a-Stick**: 라우터 포트 하나를 VLAN별 서브 인터페이스로 나눠서 Trunk로 연결
- **SVI**: L3 스위치 안에 VLAN별 가상 인터페이스를 만들어 게이트웨이로 씀 (실무에서 많이 씀)

</details>

## 정리

- 출발지 MAC으로 배우고, 목적지 MAC으로 보낸다
- VLAN = 브로드캐스트 범위 나누기
- PC 쪽 Access, 스위치끼리 Trunk
- 다른 VLAN은 L3 장비 필요
