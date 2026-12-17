# 실습 — GNS3 OSPF 멀티 Area

> 라우터 6대를 Area 0과 Area 100으로 나눠서 OSPF로 연결해본 실습이다.

## 구성

- Area 0: R1, R2, R3 (시리얼로 연결)
- Area 100: R3, R4, R5, R6 (스위치로 연결)
- R3가 두 Area에 걸친 **ABR**
- 주소 규칙: 끝자리 = 라우터 번호, 루프백은 번호 네 번 (R3 → 3.3.3.3)

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph A0["⭐ Area 0"]
        direction LR
        R1("🔀 R1"):::fw --- R2("🔀 R2"):::fw --- R3("🔀 R3 · ABR"):::srv
    end
    subgraph A100["Area 100"]
        SW("🔌 스위치"):::bad --- R4("🔀 R4"):::pc
        SW --- R5("🔀 R5"):::pc
        SW --- R6("🔀 R6"):::pc
    end
    R3 --- SW
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 순서

인터페이스 IP 넣고 켜기(no shutdown) → 모든 라우터에 루프백 만들기 → OSPF 설정 → 이웃 확인 → 경로 확인 → ping

## 막혔던 것과 해결

| 증상 | 원인 |
|---|---|
| 주소 중복 경고 | R6에 R5 주소를 잘못 넣음 |
| 인터페이스가 administratively down | no shutdown 빠뜨림 |
| ping은 되는데 이웃이 안 생김 | <mark>**OSPF network 줄에 대역 오타**</mark> |
| 다른 라우터 루프백이 경로표에 없음 | 그 라우터에 루프백을 안 만듦 |
| % Invalid input | 설정 모드에서 show를 침 → 앞에 do 붙이기 |
| Neighbor ID가 루프백이 아님 | OSPF를 켤 때 루프백이 없었음 (통신엔 상관없음) |

## 배운 것

<mark>**ping은 되는데 이웃이 안 생기면 OSPF 설정 문제, ping도 안 되면 IP나 인터페이스 문제.**</mark> 이 구분 하나로 원인 범위가 확 줄어든다.

<details>
<summary>📝 보충 설명 — 막혔을 때 점검 순서</summary>

1. `show ip int brief` → IP가 맞고 up/up인지
2. 옆 라우터로 ping → 선과 IP가 정상인지
3. `show run | section ospf` → network 줄 오타
4. `show ip ospf neighbor` → FULL인지
5. `show ip route` → 목적지가 경로표에 있는지

</details>

<details>
<summary>📝 보충 설명 — 루프백을 왜 만드나</summary>

루프백은 선이 없는 가상 인터페이스라 절대 down되지 않는다. 그래서 "이 라우터 자체"를 대표하는 주소로 쓰고, Router ID도 루프백으로 정해진다. 루프백이 없을 때 OSPF를 켜면 일반 인터페이스 IP가 Router ID가 된다.

</details>
