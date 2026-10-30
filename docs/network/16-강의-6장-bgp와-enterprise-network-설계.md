# 📘 [강의 6장] BGP와 Enterprise Network 설계 — 공부 노트 + Packet Tracer 실습 가이드

> 강사님 6장 자료를 **내 말로 다시 정리한 복습용 노트**입니다. 교재 문장을 옮기지 않고, 5장(OSPF)과 비교하면서 "회사끼리는 길을 어떻게 주고받나"와 "회사 네트워크는 어떤 모양으로 짓나"를 이해하는 데 초점을 맞췄습니다. 실습 결과(출력·스크린샷)는 직접 해 본 뒤 **📝 실습 후 채우기** 칸에 적습니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-10-30 |
| 🗂️ 분류 | Network |
| 🛠️ 사용 기술 | BGP-4 · AS · ASN · Private ASN · eBGP · iBGP · TCP 179 · Neighbor State · network 명령 · Null0 · AS_PATH · NEXT_HOP · next-hop-self · Weight · LOCAL_PREF · MED · Best Path · AD · Access/Distribution/Core · Collapsed Core · Routed Access · Failure Domain · HSRP/VRRP · ECMP · maximum-prefix · Cisco IOS · Packet Tracer |
| ✍️ 한 줄 요약 | OSPF는 **회사 안**에서 가장 싼 길을 찾고, BGP는 **회사(AS)끼리** "누구 길을 받아 줄지, 어디로 나갈지"를 **정책**으로 정한다. 그리고 회사 네트워크는 **입구(Access) · 층 관리실(Distribution) · 중앙 고속도로(Core)** 로 역할을 나눠 지어야 장애가 퍼지지 않는다 |
| 🔗 함께 보기 | [14-강의-5장-ospf-동적-라우팅.md](./14-강의-5장-ospf-동적-라우팅.md) · [11-강의-3장-stp와-스위칭-안정화.md](./11-강의-3장-stp와-스위칭-안정화.md) · [10-강의-2장-이더넷-스위칭과-vlan.md](./10-강의-2장-이더넷-스위칭과-vlan.md) · [03-강의-2-6장-스위칭-라우팅-설계.md](./03-강의-2-6장-스위칭-라우팅-설계.md) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 5장 OSPF는 **한 택배 회사 안**의 기사들이 무전으로 지도를 맞추는 방식이었다. 그런데 택배가 **다른 택배 회사**로 넘어가야 하면? 회사끼리는 지도를 통째로 보여 주지 않는다. 대신 **계약 창구(이웃)** 를 하나 정해 두고 "우리가 배달해 줄 수 있는 동네 목록"만 **등기우편(TCP 179)** 으로 주고받는다. 동네 목록에는 **지금까지 거쳐 온 회사 도장(AS_PATH)** 이 찍혀 있고, 각 회사는 가장 싼 길보다 **계약·사내 지침(정책)** 에 따라 어느 회사로 넘길지 고른다. 이게 BGP다.

BGP 단어를 이 비유에 맞춰 보면

| BGP 단어 | 비유 | 한 줄 뜻 |
|---|---|---|
| AS | 택배 회사 하나 | 한 주체가 같은 규칙으로 운영하는 네트워크 묶음 |
| ASN | 사업자 등록번호 | AS를 구분하는 번호 (실습은 65001 같은 사설 번호) |
| eBGP | 다른 회사와의 계약 창구 | 서로 **다른** ASN 사이의 BGP |
| iBGP | 같은 회사 지점끼리 공유 | **같은** ASN 안의 BGP |
| TCP 179 | 등기우편 창구 | BGP 이웃은 TCP 연결부터 맺고 그 위로 대화 |
| Prefix | 배달 가능한 동네 | 192.168.10.0/24 같은 목적지 네트워크 |
| AS_PATH | 거쳐 온 회사 도장 목록 | 짧을수록 보통 선호, 내 도장이 있으면 루프라서 버림 |
| NEXT_HOP | 다음에 넘겨줄 창구 주소 | 여기에 **실제로 갈 수 있어야** 경로를 쓸 수 있음 |
| LOCAL_PREF | 사내 지침 "나갈 땐 A사 우선" | 우리 AS에서 **나가는 출구** 선택, 높을수록 선호 |
| MED | 이웃에게 "들어올 땐 이 문으로" 부탁 | **들어오는 입구** 제안, 낮을수록 선호, 강제 아님 |
| Weight | 이 라우터 혼자만의 취향 | 시스코 전용, 남에게 안 알려짐, 높을수록 선호 |
| network 명령 | 창고에 **실제 있는** 물건만 카탈로그에 올리기 | 라우팅 테이블에 **똑같은 Prefix·Mask** 가 있어야 광고 |

회사 네트워크 설계 단어는 **건물**로 생각하면 쉽다

| 설계 단어 | 비유 | 한 줄 뜻 |
|---|---|---|
| Access Layer | 각 층 사무실 콘센트 | PC·전화·AP가 꽂히는 곳 |
| Distribution Layer | 층별 관리실 | 여러 Access를 모으고 규칙(ACL·게이트웨이)을 적용 |
| Core Layer | 건물 중앙 고속 엘리베이터 | 관리실끼리 빠르게만 연결, 복잡한 규칙은 두지 않음 |
| Collapsed Core | 관리실 겸 엘리베이터 | 작은 건물은 Distribution과 Core를 한 장비로 합침 |
| Failure Domain | 방화문으로 나뉜 구역 | 고장 하나가 번지는 범위, 작을수록 좋음 |
| 이중화 | 비상계단 | 길이 하나 막혀도 다른 길로, 단 **진짜 따로 있어야** 의미 있음 |

| 🟢 먼저 볼 것 (기초) | 🔬 나중에 봐도 됨 (심화) |
|---|---|
| 1. 왜 BGP · 2. AS와 ASN · 3. BGP 성격 · 4. eBGP/iBGP(4-1~4-3) · 6. Neighbor 상태 · 7. 이웃 설정 · 8. network 명령(8-1~8-3) · 9. Attribute 표 · 11. 확인 명령어 · 12. 실습 1·2 · 13. 트러블슈팅 · 14·15. 계층형 설계 · 17. 이중화 · 19. 주소·문서 · 22. 종합 장애 해결 · 24. Q1~Q6 | 4-4. iBGP 전달 금지와 Full Mesh · 5. 메시지 5종 · 8-4. Summary와 Null0 · 9-2. Attribute 하나씩 · 10. Best Path 순서 · 12. 실습 3(iBGP) · 16. L2/L3 경계 · 18. Routing 설계 · 20. 설계 예시 · 21. 보안·운영 · 24. Q7~Q10 |

- 모르는 단어가 나오면 → [00-용어집.md](./00-용어집.md)의 **7. BGP · Enterprise 설계** 표에서 쉬운 말로 먼저 확인
- 읽다가 이해 안 되는 문장엔 **❓** 를 붙여 두고 다음 수업 때 질문하기 (이해되면 ❓ 지우고 내 말로 한 줄 고쳐 쓰기)
- 🔬 심화는 **2회독 때** 봐도 충분하다. 처음엔 🟢 기초만 읽고 실습 1부터 따라 해 보기
- 5장 OSPF 노트를 옆에 열어 두고 "OSPF는 이렇게 했는데 BGP는 왜 다르지?"를 비교하며 읽으면 좋다

---

## 🎯 학습 목표 체크리스트

- [ ] OSPF(회사 안)와 BGP(회사 사이)의 쓰임새를 구분할 수 있다
- [ ] AS와 ASN, 사설 ASN 범위를 설명할 수 있다
- [ ] eBGP와 iBGP의 차이를 설명할 수 있다
- [ ] BGP가 TCP 179를 쓰는 이유와, 그래서 이웃 주소까지 **먼저 길이 있어야** 하는 이유를 설명할 수 있다
- [ ] BGP 메시지 종류와 Neighbor 상태(Idle ~ Established)를 설명할 수 있다
- [ ] network 명령이 **언제 광고되고 언제 안 되는지** 설명할 수 있다
- [ ] AS_PATH · NEXT_HOP · LOCAL_PREF · MED · Weight의 역할을 설명할 수 있다
- [ ] Best Path를 고르는 대표 순서를 말할 수 있다
- [ ] 시스코 라우터에 eBGP · iBGP 이웃을 설정할 수 있다 (실습)
- [ ] show ip bgp summary / show ip bgp / show ip route bgp 출력을 읽을 수 있다 (실습)
- [ ] BGP 이웃 · 광고 장애를 순서대로 진단할 수 있다
- [ ] Access · Distribution · Core 역할과 3계층 vs Collapsed Core를 비교할 수 있다
- [ ] 이중화 · Failure Domain · 경로 대칭성을 고려해 회사 네트워크를 설계할 수 있다
- [ ] 운영에 필요한 주소 · VLAN · Routing 문서를 만들 수 있다

---

## 🟢 1. 왜 BGP가 필요한가

### 1-1. OSPF로는 왜 부족한가

OSPF는 **한 조직 안**에서 모두가 같은 지도를 보고 **Cost가 가장 낮은 길**을 고른다. 그런데 회사와 통신사(ISP), 통신사와 통신사 사이에서는 "가장 싼 길"만으로 정할 수 없는 질문이 생긴다.

- 우리 회사 네트워크 중 **어디까지 바깥에 알릴까?**
- 인터넷 회선이 둘이면 **어느 통신사로 먼저 나갈까?** 어느 쪽을 **예비**로 둘까?
- 남의 회사 트래픽이 **우리 회사를 지나가게** 허용할까?
- 어떤 경로는 **받지 않거나 막고** 싶다

> 💡 이런 걸 정하는 게 **정책(Policy)** 이다. BGP는 "길 계산기"라기보다 **정책을 표현하는 도구**라고 생각하면 쉽다

### 1-2. BGP를 실제로 쓰는 곳

- 통신사(ISP)끼리 인터넷 경로 교환 → 인터넷 자체가 BGP로 연결돼 있다
- 회사 ↔ 통신사 연결, 특히 통신사 **두 곳 이상**을 쓰는 **Multi-Homing**
- 대형 데이터센터 · 클라우드 네트워크
- MPLS VPN, 대규모 WAN, 회사끼리 전용망 연결

### 1-3. OSPF vs BGP 한눈에

| 구분 | OSPF (5장) | BGP (6장) |
|---|---|---|
| 분류 | IGP (내부용) | EGP, Path Vector |
| 주로 쓰는 범위 | 한 AS **안** | AS **사이**, 정책이 중요한 곳 |
| 이웃 찾기 | Hello로 **자동** 발견 | 상대 IP를 **직접** 적어 줌 |
| 무엇을 보고 고르나 | 링크 상태 + Cost 합계 | Prefix + Path Attribute(정책) |
| 전송 방식 | IP 프로토콜 89 | **TCP 179** |
| 목표 | 내부 최단 경로 | 정책에 맞는 경로 |
| 수렴 | 빠른 편 | 느려도 **안정성** 우선 |

### 1-4. 우리 회사도 BGP가 꼭 필요할까?

> ⚠️ 아니다. **통신사 하나 · 출구 하나**라면 기본 경로(0.0.0.0/0) 정적 한 줄이면 충분하다. 인터넷 전체 경로(Full Route)를 받는 건 메모리 · CPU · 운영 능력이 많이 필요하다. BGP는 **출구가 여럿이고 정책이 필요할 때** 꺼내는 도구다

---

## 🟢 2. AS와 ASN

### 2-1. AS (Autonomous System)

**한 주체가 같은 라우팅 규칙으로 운영하는 네트워크 묶음**이다. 통신사, 클라우드 회사, 대학, 대기업이 각자 자기 AS를 가질 수 있다. → 비유: **택배 회사 하나**

### 2-2. ASN (AS Number)

AS를 구분하는 번호다. → 비유: **사업자 등록번호**

| 종류 | 크기 | 메모 |
|---|---|---|
| 2-Byte ASN | 16비트 | 초기 방식 |
| 4-Byte ASN | 32비트 | 번호가 모자라서 확장 |

공인 ASN은 인터넷 주소 관리 기관에서 **할당받아야** 하고, 실습 · 사설 연결에서는 **사설(Private) ASN** 을 쓴다. 사설 IP(192.168.x.x)와 같은 개념이다.

### 2-3. 사설 ASN 범위 (외워 둘 것)

| 구분 | 범위 |
|---|---|
| 16비트 사설 | **64512 ~ 65534** |
| 32비트 사설 | 4200000000 ~ 4294967294 |

> 💡 이 노트 실습의 65001, 65002가 여기에 속한다. 사설 ASN은 **공용 인터넷에 그대로 내보내면 안 되므로** 출구에서 걸러 내는 정책이 필요하다

### 2-4. AS_PATH — 거쳐 온 회사 도장

경로 정보가 AS를 하나 지날 때마다 그 AS의 번호가 **앞에** 붙는다.

~~~
AS_PATH: 65010 65020 65030
~~~

- 오른쪽 끝 **65030** 이 이 동네(Prefix)를 처음 알린 **출발 회사**
- 65020 → 65010 순서로 전달되어 지금 나에게 왔다는 뜻
- 보통은 도장이 **적은(짧은) 길**을 좋아한다. 단, 더 먼저 비교하는 정책이 있으면 그게 이긴다 (10장 참고)
- **루프 방지**: 받은 경로에 **내 ASN이 이미 있으면** "한 바퀴 돌아온 길"이므로 버린다

---

## 🟢 3. BGP는 어떤 성격인가

### 3-1. Path Vector — "어디로" + "어떤 경로로"

BGP는 목적지(Prefix)만 알리는 게 아니라 **거쳐 온 AS 목록과 여러 꼬리표(Attribute)** 를 함께 보낸다. 받는 쪽은 그걸 보고 **정책에 맞는 최선의 길(Best Path)** 을 고른다.

### 3-2. TCP 179 — 등기우편 창구

| 항목 | 값 |
|---|---|
| 전송 프로토콜 | TCP (IP 프로토콜 번호 6) |
| 포트 | **179** |

- TCP가 순서 · 오류 · 재전송을 알아서 챙겨 주니, BGP는 "확실히 전달됐나"를 따로 신경 쓸 필요가 줄어든다
- ⚠️ 그래서 **이웃 IP까지 ping이 먼저 돼야** 한다. 직접 붙어 있지 않은 iBGP 이웃이면 OSPF나 정적 경로로 **길부터 깔아야** BGP가 시작된다
- 방화벽 · ACL에서 **TCP 179** 가 막히면 이웃이 안 맺어진다 (OSPF는 프로토콜 89였던 것과 비교)

### 3-3. 바뀐 것만 알린다 (Incremental Update)

처음 이웃이 될 때 한 번 몽땅 주고받고, 그다음엔 **바뀐 부분만** 보낸다. 전체 표를 주기적으로 계속 보내지 않는다.

### 3-4. 느려도 안정적으로

인터넷 규모의 수많은 경로를 다루므로 **잦은 변화보다 안정**을 중시한다. 그래서 OSPF보다 장애 반영(수렴)이 느릴 수 있다.

~~~mermaid
flowchart LR
    A["이웃 IP까지 길 있음 (ping)"] --> B["TCP 179 연결"]
    B --> C["OPEN 교환 (ASN 확인)"]
    C --> D["Established"]
    D --> E["UPDATE로 Prefix 교환"]
    E --> F["Best Path 선택"]
    F --> G["AD 비교 후 라우팅 테이블 설치"]
~~~

---

## 🟢 4. eBGP와 iBGP

### 4-1. eBGP — 다른 회사와의 계약 창구

**서로 다른 ASN** 라우터끼리 맺는 BGP다.

~~~
R1: AS 65001  ←── eBGP ──→  R2: AS 65002
~~~

- 보통 **직접 연결된 포트 IP** 로 이웃을 맺는다
- 시스코 eBGP는 기본 **TTL 1** 로 보낸다 → 라우터를 하나 이상 건너야 하는 이웃은 추가 설정(Multi-Hop)이 필요하다

### 4-2. iBGP — 같은 회사 지점끼리

**같은 ASN** 라우터끼리 맺는 BGP다. 바깥에서 받은 경로를 **회사 안의 다른 BGP 라우터에 전달**하고, 회사 정책(LOCAL_PREF 등)을 안에서 유지하는 데 쓴다.

~~~
R1: AS 65001  ←── iBGP ──→  R2: AS 65001
~~~

### 4-3. 비교표

| 구분 | eBGP | iBGP |
|---|---|---|
| 상대 ASN | **다름** | **같음** |
| 기본 TTL | 보통 1 | 보통 255 |
| AS_PATH | 내보낼 때 **내 ASN 추가** | 같은 회사 안이라 **추가 안 함** |
| NEXT_HOP | 내보낼 때 보통 **나로 바꿈** | 기본은 **안 바꿈** (eBGP에서 받은 값 그대로) → 실습 3의 함정 |
| 용도 | 회사 사이 경로 교환 | 회사 안으로 BGP 경로 전달 |
| 기본 AD | **20** | **200** |

### 4-4. 🔬 iBGP 전달 금지 규칙과 Full Mesh

- iBGP로 **받은** 경로는 다른 iBGP 이웃에게 **다시 넘기지 않는다**. iBGP는 AS_PATH에 도장을 안 찍어서 루프를 알아챌 방법이 없기 때문이다
- 그래서 원래 방식은 iBGP 라우터 **모두가 서로 직접** 이웃을 맺어야 한다 (Full Mesh)

~~~
필요한 iBGP 세션 수 = n × (n − 1) / 2
4대 → 6개 · 10대 → 45개 · 100대 → 4950개
~~~

- 라우터가 많아지면 감당이 안 되므로 **Route Reflector**(대표가 대신 전달) 또는 **Confederation**(회사 안을 작은 AS로 쪼갬)을 쓴다. 이 장에서는 이름만 알고 넘어간다

---

## 🔬 5. BGP 메시지 5종

| 메시지 | 비유 | 하는 일 |
|---|---|---|
| OPEN | 명함 교환 | ASN · 버전 · Hold Time · Router ID 교환. **상대 ASN이 내가 적은 remote-as와 다르면 여기서 실패** |
| UPDATE | 동네 목록 추가 · 삭제 | 새 Prefix 광고(NLRI + Attribute), 없어진 Prefix 철회 |
| KEEPALIVE | "아직 계약 유효해요" | 세션이 살아 있음을 알림. Hold Time 동안 아무 메시지도 없으면 이웃 Down |
| NOTIFICATION | 계약 해지 통보 | 오류(ASN 불일치 등)를 알리고 세션 종료 |
| ROUTE-REFRESH | "목록 다시 보내 주세요" | 세션을 끊지 않고 경로 재전송 요청 |

---

## 🟢 6. Neighbor 상태 — 계약이 맺어지기까지

| 상태 | 뜻 |
|---|---|
| Idle | 준비 단계 (아직 아무것도 안 함) |
| Connect | TCP 연결이 되길 기다리는 중 |
| **Active** | TCP 연결 실패 → **다시 시도하는 중** |
| OpenSent | 내 OPEN을 보냈고 상대 OPEN을 기다림 |
| OpenConfirm | 상대 OPEN 확인, KEEPALIVE 기다림 |
| **Established** | ✅ 정상. 이제 UPDATE를 주고받는다 |

### 6-1. ⚠️ Active는 "활발히 잘 됨"이 아니다

이름 때문에 헷갈리지만 BGP에서 **Active = TCP를 못 맺고 계속 재시도 중**이라는 뜻일 수 있다. 이때 확인할 것

- 이웃 IP로 **ping** 이 되나?
- **TCP 179** 가 ACL · 방화벽에 막히지 않았나?
- 양쪽 **remote-as** 가 상대 ASN과 맞나?
- 내가 보내는 출발 IP(Update Source)와 상대가 적어 둔 이웃 IP가 같은가?
- 라우터를 건너는 eBGP라면 Multi-Hop 설정이 필요한가?

### 6-2. Established여도 끝이 아니다

이웃이 맺어진 것과 **필요한 경로가 실제로 광고 · 설치된 것**은 별개다. show ip bgp와 show ip route bgp까지 봐야 한다. (5장 OSPF에서 "FULL이라고 끝이 아니다"와 같은 교훈)

---

## 🟢 7. 이웃 설정 명령

### 7-1. BGP 켜기

~~~
R1(config)# router bgp 65001
~~~

| 부분 | 뜻 |
|---|---|
| router bgp | BGP 설정 모드로 들어감 |
| 65001 | **내가 속한 ASN** |

> ⚠️ OSPF의 router ospf 10 에서 10은 **내 라우터 안에서만** 쓰는 번호였다. BGP의 65001은 **상대가 실제로 확인하는 진짜 회사 번호**다. 틀리면 이웃이 안 맺어진다

### 7-2. 이웃 지정

~~~
R1(config-router)# neighbor 203.0.113.2 remote-as 65002
R2(config-router)# neighbor 203.0.113.1 remote-as 65001
~~~

| 부분 | 뜻 |
|---|---|
| neighbor 203.0.113.2 | 이웃이 될 **상대 IP** |
| remote-as 65002 | **상대가 속한 ASN** |

- 양쪽 모두 **상대 IP + 상대 ASN** 을 적는다 (거울처럼)
- 내 ASN과 remote-as가 같으면 iBGP, 다르면 eBGP — 따로 "eBGP 모드" 같은 건 없다

### 7-3. 설명 달기 (습관)

~~~
R1(config-router)# neighbor 203.0.113.2 description EBGP_TO_AS65002
~~~

장애 때 "이 이웃이 누구였지?"를 바로 알 수 있다.

### 7-4. 지우기와 세션 초기화

~~~
R1(config-router)# no neighbor 203.0.113.2 remote-as 65002   ! 이웃 삭제
R1# clear ip bgp 203.0.113.2                                  ! 세션 다시 맺기
~~~

> ⚠️ clear ip bgp는 세션을 끊었다 다시 맺으므로 **그동안 경로가 빠지고 트래픽이 흔들린다**. 실무에서는 세션을 안 끊는 Soft Reset · Route Refresh를 먼저 검토한다

---

## 🟢 8. network 명령 — "창고에 실제 있는 것만 카탈로그에"

### 8-1. 사용법

~~~
R1(config)# router bgp 65001
R1(config-router)# network 192.168.10.0 mask 255.255.255.0
~~~

"192.168.10.0/24를 BGP 표에 올려서 이웃에게 알려 줘"라는 요청이다.

### 8-2. 정확히 똑같은 경로가 있어야 광고된다

BGP network는 **내 라우팅 테이블에 Prefix와 Mask가 정확히 똑같은 경로**가 있을 때만 광고한다.

| 내 라우팅 테이블 | network 명령 | 결과 |
|---|---|---|
| C 192.168.10.0/24 | network 192.168.10.0 mask 255.255.255.0 | ✅ 광고됨 (정확히 일치) |
| C 192.168.10.0/24 | network 192.168.10.0 mask 255.255.254.0 (/23) | ❌ 광고 안 됨 (/23 경로가 없음) |
| (없음) | network 172.16.10.0 mask 255.255.255.0 | ❌ 광고 안 됨 → 실습 2에서 확인 |

> 💡 "창고(라우팅 테이블)에 없는 물건은 카탈로그(BGP)에 못 올린다"로 기억

### 8-3. OSPF network vs BGP network — 이름만 같다

| 구분 | OSPF network | BGP network |
|---|---|---|
| 하는 일 | 걸리는 **포트에서 OSPF를 켜고** Area 지정 | 라우팅 테이블의 **정확한 Prefix를 BGP에 올림** |
| 마스크 | **Wildcard** (0.0.0.255) | **일반 마스크** (255.255.255.0) |
| 이웃 | 그 포트에서 Hello로 자동 | neighbor 명령으로 따로 |

### 8-4. 🔬 Summary(요약) 광고와 Null0

여러 작은 네트워크를 큰 덩어리 하나로 알리고 싶으면, 그 큰 덩어리 경로가 라우팅 테이블에 **정확히** 있어야 한다. 그래서 Null0로 일부러 만든다.

~~~
R1(config)# ip route 192.168.0.0 255.255.0.0 null0
R1(config)# router bgp 65001
R1(config-router)# network 192.168.0.0 mask 255.255.0.0
~~~

- **Null0** = 쓰레기통 포트. 요약 범위 안인데 실제로 없는 목적지로 온 패킷을 **버려서** 루프를 막는다
- 세부 경로(예: 192.168.10.0/24)는 더 길어서(Longest Prefix Match) 여전히 그쪽으로 잘 간다
- ⚠️ 요약 범위 안에 **우리가 실제로 가진 네트워크만** 있는지 먼저 설계할 것

---

## 🟢 9. Path Attribute — 경로에 붙은 꼬리표

### 9-1. 왜 꼬리표가 필요한가

BGP는 속도나 Hop 수 하나로 길을 고르지 않는다. 여러 꼬리표를 **정해진 순서대로** 비교하면서 회사 정책을 반영한다.

| Attribute | 비유 | 하는 일 | 어느 쪽을 좋아하나 |
|---|---|---|---|
| Weight | 이 라우터 혼자만의 취향 | 시스코 전용, 그 라우터 안에서만 의미 | **높은** 값 |
| LOCAL_PREF | 사내 지침 | 우리 AS에서 **나가는 출구** 선택 | **높은** 값 |
| Locally Originated | 내가 직접 만든 경로 | network · Aggregate로 내가 만든 경로 | 내가 만든 쪽 |
| AS_PATH | 회사 도장 목록 | 거쳐 온 AS 목록, 루프 방지 | 보통 **짧은** 쪽 |
| ORIGIN | 출신 표시 | 어떻게 BGP에 들어왔나 | IGP > EGP > Incomplete |
| MED | 이웃에게 하는 부탁 | **들어오는 입구** 제안 | 보통 **낮은** 값 |
| NEXT_HOP | 다음 창구 주소 | 패킷을 넘길 다음 라우터 | **갈 수 있어야** 함 (필수) |

> 💡 방향으로 외우기: **LOCAL_PREF = 나가는 길(Outbound)**, **MED · AS_PATH Prepend = 들어오는 길(Inbound)에 영향**

### 9-2. 🔬 하나씩 조금 더

**Weight** — 이웃에게 안 알려지고 그 라우터 하나에서만 쓰인다.

~~~
R1(config-router)# neighbor 203.0.113.2 weight 200
~~~

이 이웃에게 받은 경로를 R1이 더 좋아하게 만든다.

**LOCAL_PREF** — 회사 안 iBGP 이웃에게는 전달되지만, 보통 바깥(eBGP)으로는 안 나간다. 실무에서는 **Route Map** 과 묶어 "이 Prefix는 A통신사로 나가라"처럼 쓴다.

**AS_PATH Prepending** — 내 ASN을 **일부러 여러 번** 찍어서 내 경로를 길어 보이게 → 상대가 그 길을 덜 좋아하게 유도한다. 다만 상대 회사 정책이 우선이라 **효과가 보장되진 않는다**.

**MED** — "우리 회사로 들어올 땐 이 입구를 써 주세요"라는 **제안**이다. 명령이 아니어서 상대 정책 · 비교 조건에 따라 무시될 수 있다.

**NEXT_HOP** — BGP가 1등으로 뽑아도 **NEXT_HOP까지 가는 길이 없으면** 라우팅 테이블에 못 들어간다. iBGP에서 특히 자주 터진다.

~~~
R2(config-router)# neighbor 10.0.12.1 next-hop-self
~~~

R2가 R1에게 경로를 넘길 때 NEXT_HOP을 **"외부 창구 주소" 대신 "내(R2) 주소"** 로 바꿔 준다 → 실습 3

---

## 🔬 10. Best Path — 1등 경로 고르는 순서

### 10-1. 입문용 대표 순서 (시스코 기준)

1. **NEXT_HOP에 갈 수 없으면** 탈락
2. **Weight** 높은 쪽
3. **LOCAL_PREF** 높은 쪽
4. **내가 만든** 경로
5. **AS_PATH** 짧은 쪽
6. **ORIGIN** 비교 (IGP > EGP > Incomplete)
7. 조건이 맞으면 **MED** 낮은 쪽
8. **eBGP > iBGP**
9. NEXT_HOP까지 **IGP Metric** 낮은 쪽
10. 그래도 같으면 Router ID · 이웃 주소 등으로 결판

> 💡 외우기: **"갈 수 있나 → 내 취향(W) → 회사 지침(LP) → 내 것 → 짧은 길(AS) → 출신(O) → 부탁(MED) → 바깥 우선 → 가까운 출구 → 동점 처리"**

> ⚠️ 실제 순서와 세부 조건은 제조사 · 버전 · 설정마다 다를 수 있다. 헷갈리면 외운 것보다 **show ip bgp 〈Prefix〉** 로 후보와 Best 표시를 직접 본다

### 10-2. BGP 1등 ≠ 바로 라우팅 테이블

BGP 1등은 **BGP 표 안에서의 1등**일 뿐이다. 같은 목적지를 OSPF · 정적 경로도 알고 있으면 **AD(신뢰도)** 로 다시 겨룬다.

| 경로 출처 | 기본 AD |
|---|---|
| eBGP | **20** |
| OSPF | 110 |
| iBGP | **200** |

- 같은 Prefix면 → eBGP(20)가 OSPF(110)를 이기고, OSPF(110)가 iBGP(200)를 이긴다
- 그리고 실제 패킷 전달에서는 언제나 **더 긴 Prefix(Longest Prefix Match)** 가 먼저다 (13번 노트 복습)

---

## 🟢 11. 확인 명령어

### 11-1. show ip bgp summary — 이웃 성적표

~~~
R1# show ip bgp summary
Neighbor        V    AS MsgRcvd MsgSent TblVer InQ OutQ Up/Down  State/PfxRcd
203.0.113.2     4 65002      20      21      5   0    0 00:10:12          1
~~~

| 칸 | 읽는 법 |
|---|---|
| Neighbor / AS | 상대 IP와 ASN |
| Up/Down | 세션이 유지된 시간 |
| **State/PfxRcd** | **숫자**면 Established + 받은 Prefix 개수 ✅ / **Idle · Active 같은 글자**면 세션 실패 ❌ |

### 11-2. show ip bgp — BGP 표 전체

Prefix, NEXT_HOP, Metric(MED), LocPrf, Weight, Path(AS_PATH)를 본다. 맨 앞 기호

| 기호 | 뜻 |
|---|---|
| * | 쓸 수 있는 경로(Valid) |
| > | **1등(Best)** |
| i | (맨 앞쪽) iBGP로 배움 / (맨 끝) ORIGIN이 IGP |
| r | 라우팅 테이블 설치 실패(RIB-failure) |

> 💡 같은 글자도 **위치에 따라 뜻이 달라진다**. 출력 맨 위의 Status codes 설명을 같이 본다

### 11-3. 더 자세히

~~~
R1# show ip bgp 192.168.20.0          ! 이 Prefix의 모든 후보와 1등 이유
R1# show ip bgp neighbors 203.0.113.2  ! 이웃 상태 · 타이머 · 메시지 통계 · 정책
R1# show ip route bgp                  ! 실제 라우팅 테이블에 들어간 BGP 경로(B)
~~~

> ⚠️ **show ip bgp에는 있는데 show ip route bgp에 없다?** → ① NEXT_HOP에 갈 수 있나 ② 정말 1등(>)인가 ③ AD가 더 낮은 같은 경로(OSPF · 정적)가 이미 있나

---

## 🟢 12. 🧪 Packet Tracer 실습

> 💡 Packet Tracer 버전 · 라우터 종류에 따라 BGP 명령이 안 될 수 있다. **2911** 등 BGP를 지원하는 ISR 라우터를 쓴다. 모든 설정 뒤에는 copy running-config startup-config로 저장.

### 실습 1 — 두 회사(AS) 사이 eBGP

**토폴로지**

~~~
[PC-A]──SW1──(G0/0) R1 (G0/1)────────(G0/0) R2 (G0/1)──SW2──[PC-B]
192.168.10.0/24      AS 65001   203.0.113.0/30   AS 65002     192.168.20.0/24
~~~

**연결표**

| 시작 | 포트 | 끝 | 포트 |
|---|---|---|---|
| PC-A | Fa0 | SW1 | Fa0/1 |
| SW1 | Fa0/24 | R1 | G0/0 |
| R1 | G0/1 | R2 | G0/0 |
| R2 | G0/1 | SW2 | Fa0/24 |
| SW2 | Fa0/1 | PC-B | Fa0 |

**주소 · ASN 계획**

| 장비 | 포트 | IP | Prefix | ASN |
|---|---|---|---|---|
| R1 | G0/0 | 192.168.10.1 | /24 | 65001 |
| R1 | G0/1 | 203.0.113.1 | /30 | 65001 |
| R2 | G0/0 | 203.0.113.2 | /30 | 65002 |
| R2 | G0/1 | 192.168.20.1 | /24 | 65002 |
| PC-A | Fa0 | 192.168.10.10 (GW .1) | /24 | - |
| PC-B | Fa0 | 192.168.20.10 (GW .1) | /24 | - |

> 💡 203.0.113.0/24, 198.51.100.0/24는 **문서 · 실습용으로 예약된 주소**다. 진짜 인터넷 주소로 쓰지 않는다

**① 포트 설정 (R1, R2도 같은 방식)**

~~~
Router> enable
Router# configure terminal
Router(config)# hostname R1
R1(config)# interface gigabitEthernet 0/0
R1(config-if)# description AS65001_LAN
R1(config-if)# ip address 192.168.10.1 255.255.255.0
R1(config-if)# no shutdown
R1(config-if)# interface gigabitEthernet 0/1
R1(config-if)# description EBGP_TO_AS65002
R1(config-if)# ip address 203.0.113.1 255.255.255.252
R1(config-if)# no shutdown
R1(config-if)# end
~~~

R2는 G0/0 = 203.0.113.2/30 (EBGP_TO_AS65001), G0/1 = 192.168.20.1/24 (AS65002_LAN)

**② BGP 전에 직결 ping 먼저**

~~~
R1# ping 203.0.113.2
~~~

> ⚠️ 여기서 실패하면 BGP를 볼 필요도 없다. 포트 상태 · /30 마스크 · 케이블부터

**③ BGP 설정**

~~~
R1(config)# router bgp 65001
R1(config-router)# bgp log-neighbor-changes
R1(config-router)# neighbor 203.0.113.2 remote-as 65002
R1(config-router)# neighbor 203.0.113.2 description EBGP_TO_R2
R1(config-router)# network 192.168.10.0 mask 255.255.255.0

R2(config)# router bgp 65002
R2(config-router)# bgp log-neighbor-changes
R2(config-router)# neighbor 203.0.113.1 remote-as 65001
R2(config-router)# neighbor 203.0.113.1 description EBGP_TO_R1
R2(config-router)# network 192.168.20.0 mask 255.255.255.0
~~~

bgp log-neighbor-changes = 이웃이 Up/Down될 때 로그 남기기

**④ 확인**

| 명령 | 기대 결과 |
|---|---|
| R1# show ip bgp summary | State/PfxRcd = **1** (처음엔 잠깐 기다릴 수 있음) |
| R1# show ip bgp | 192.168.20.0/24 · Next Hop 203.0.113.2 · Path **65002 i** |
| R1# show ip route bgp | B 192.168.20.0/24 [20/0] via 203.0.113.2 |
| R2# show ip bgp | 192.168.10.0/24 · Next Hop 203.0.113.1 · Path **65001 i** |
| PC-A> ping 192.168.20.10 | 성공 |
| PC-A> tracert 192.168.20.10 | 192.168.10.1 → 203.0.113.2 → 192.168.20.10 |

> 💡 PC 통신이 되려면 라우터 경로뿐 아니라 **PC의 Default Gateway** 와 **돌아오는 길**도 맞아야 한다. 이 실습은 양쪽이 서로 network로 광고하므로 돌아오는 길이 자동으로 생긴다

📝 **실습 후 채우기**: show ip bgp summary 출력 / show ip bgp 출력 / tracert 결과

### 실습 2 — network는 "있는 것만" 광고한다

**① 없는 네트워크를 광고해 보기**

~~~
R1(config)# router bgp 65001
R1(config-router)# network 172.16.10.0 mask 255.255.255.0
R1(config-router)# end
R1# show ip route 172.16.10.0
R1# show ip bgp 172.16.10.0
~~~

→ 라우팅 테이블에 172.16.10.0/24가 없으니 **BGP 표에도 안 생긴다**

**② Loopback으로 진짜 경로 만들기**

~~~
R1(config)# interface loopback 10
R1(config-if)# description BGP_TEST_NETWORK
R1(config-if)# ip address 172.16.10.1 255.255.255.0
R1(config-if)# end
R1# show ip route connected
R1# show ip bgp 172.16.10.0
R2# show ip bgp 172.16.10.0
R2# show ip route bgp
~~~

→ Loopback이 켜지면 C 172.16.10.0/24가 생기고, **명령을 다시 안 쳐도** BGP 표에 올라가 R2까지 전달된다

**③ 광고 멈추기**

~~~
R1(config)# router bgp 65001
R1(config-router)# no network 172.16.10.0 mask 255.255.255.0
~~~

→ Loopback(C 경로)은 그대로 있어도 R2에게는 더 이상 안 알린다. **"창고에 있음"과 "카탈로그에 올림"은 따로**

📝 **실습 후 채우기**: ①②③ 각각의 R2 show ip bgp 결과 비교

### 실습 3 — 🔬 iBGP와 next-hop-self

**구성**: R1(회사 안 라우터) ═iBGP═ R2(회사 출구) ─eBGP─ R3(다른 회사)

~~~
[PC-A]──R1 ══ iBGP ══ R2 ── eBGP ── R3──[PC-S]
10.10.10.0/24   10.0.12.0/30   203.0.113.0/30   198.51.100.0/24
└────────── AS 65001 ──────────┘        └ AS 65002 ┘
~~~

| 장비 | 포트 | IP | Prefix | 역할 |
|---|---|---|---|---|
| R1 | G0/0 | 10.10.10.1 | /24 | 회사 LAN 게이트웨이 |
| R1 | G0/1 | 10.0.12.1 | /30 | iBGP 링크 |
| R2 | G0/0 | 10.0.12.2 | /30 | iBGP 링크 |
| R2 | G0/1 | 203.0.113.1 | /30 | eBGP 링크 |
| R3 | G0/0 | 203.0.113.2 | /30 | eBGP 링크 |
| R3 | G0/1 | 198.51.100.1 | /24 | 외부 LAN 게이트웨이 |
| PC-A | NIC | 10.10.10.10 | /24 | GW 10.10.10.1 |
| PC-S | NIC | 198.51.100.10 | /24 | GW 198.51.100.1 |

**① 포트 설정 후 직결 확인**: R1# ping 10.0.12.2 · R2# ping 203.0.113.2

**② BGP 설정**

~~~
R1(config)# router bgp 65001
R1(config-router)# neighbor 10.0.12.2 remote-as 65001
R1(config-router)# neighbor 10.0.12.2 description IBGP_TO_EDGE_R2
R1(config-router)# network 10.10.10.0 mask 255.255.255.0

R2(config)# router bgp 65001
R2(config-router)# neighbor 10.0.12.1 remote-as 65001
R2(config-router)# neighbor 10.0.12.1 description IBGP_TO_R1
R2(config-router)# neighbor 10.0.12.1 next-hop-self
R2(config-router)# neighbor 203.0.113.2 remote-as 65002
R2(config-router)# neighbor 203.0.113.2 description EBGP_TO_R3

R3(config)# router bgp 65002
R3(config-router)# neighbor 203.0.113.1 remote-as 65001
R3(config-router)# neighbor 203.0.113.1 description EBGP_TO_AS65001
R3(config-router)# network 198.51.100.0 mask 255.255.255.0
~~~

- R1은 내 ASN = 상대 ASN = 65001 → **iBGP**
- R2는 이웃이 둘: 65001(iBGP) + 65002(eBGP)

**③ next-hop-self가 왜 필요한가**

| | next-hop-self 없음 | next-hop-self 있음 |
|---|---|---|
| R1이 받은 198.51.100.0/24의 NEXT_HOP | 203.0.113.2 (R3, **R1은 갈 길 모름**) | 10.0.12.2 (R2, **직결이라 갈 수 있음**) |
| R1 라우팅 테이블 | 설치 안 됨 ❌ | B 198.51.100.0/24 설치 ✅ |

> 💡 비유: 지점(R1)에게 "다른 회사 창구 번호"를 알려 주면 지점은 거기까지 가는 길을 모른다. 출구 담당(R2)이 **"그 건은 나한테 넘겨"** 라고 자기 번호를 알려 주는 게 next-hop-self

**④ 확인**

| 명령 | 기대 결과 |
|---|---|
| R2# show ip bgp summary | 이웃 2개(65001, 65002) 모두 숫자 |
| R1# show ip bgp 198.51.100.0 | NEXT_HOP **10.0.12.2** |
| R1# show ip route bgp | B 198.51.100.0/24 [**200**/0] via 10.0.12.2 (iBGP라 AD 200) |
| R3# show ip bgp 10.10.10.0 | AS_PATH에 **65001** 포함 |
| PC-A> ping 198.51.100.10 | 성공 |
| PC-S> ping 10.10.10.10 | 성공 (돌아오는 길 확인) |

🔬 **해 볼 것**: R2에서 no neighbor 10.0.12.1 next-hop-self 후 R1의 show ip bgp / show ip route bgp를 비교해 보기

📝 **실습 후 채우기**: next-hop-self 전 · 후 R1 출력 비교

---

## 🟢 13. BGP 트러블슈팅

### 13-1. 확인 순서 (아래층부터 위로)

1. 포트가 **up/up** 인가
2. 이웃 IP로 **ping** 이 되나
3. router bgp **내 ASN** 이 맞나
4. 양쪽 **remote-as** 가 상대 ASN과 맞나
5. show ip bgp summary에서 **어느 상태에 멈췄나**
6. ACL · 방화벽이 **TCP 179** 를 막지 않나
7. **Established** 인가
8. 광고할 Prefix가 내 라우팅 테이블에 **정확히** 있나
9. show ip bgp에 Prefix와 **1등(>)** 이 있나
10. **NEXT_HOP** 에 갈 수 있나
11. show ip route bgp에 **설치**됐나
12. Prefix Filter · Route Map 등 **정책**이 막고 있지 않나
13. **돌아오는 길**도 있나

### 13-2. 증상별 원인

| 증상 | 의심할 것 | 확인 | 해결 방향 |
|---|---|---|---|
| 이웃이 Idle · Active | IP 도달 불가, ASN 오류, TCP 179 차단 | ping, show ip bgp summary | 연결 · 경로 · ACL · remote-as 수정 |
| Established인데 받은 Prefix 0 | 상대가 광고 안 함, 정책 차단 | 양쪽 show ip bgp, 설정 | network 조건 · Filter 확인 |
| network 넣었는데 광고 안 됨 | 정확히 같은 경로가 없음 | show ip route 〈Prefix〉 | 정확한 경로 · Mask 만들기 |
| BGP 표엔 있는데 라우팅 테이블엔 없음 | NEXT_HOP 도달 불가, 1등 아님, AD 낮은 경로 있음 | show ip bgp 〈Prefix〉, show ip route | IGP · next-hop-self · AD 확인 |
| 회사 안 라우터가 외부 경로를 못 씀 | eBGP NEXT_HOP을 모름 | NEXT_HOP · 라우팅 테이블 | 출구 라우터에 next-hop-self |
| ping이 한 방향만 됨 | 돌아오는 경로 없음 | 반대편 BGP · 라우팅 테이블 | 출발지 Prefix 광고 · 돌아오는 경로 추가 |
| 예상 못 한 출구로 나감 | Weight · LOCAL_PREF · AS_PATH · MED | Prefix 상세 출력 | Attribute · 정책 점검 |

### 13-3. show 먼저, clear는 나중에

~~~
show ip interface brief
show ip route 〈이웃 IP〉
show ip bgp summary
show ip bgp neighbors 〈이웃 IP〉
show ip bgp 〈Prefix〉
show ip route bgp
~~~

> ⚠️ 원인을 안 고치고 clear ip bgp만 반복하면 **같은 장애가 다시** 난다. 상태 · 원인부터 모은다

---

## 🟢 14. 회사 네트워크는 층을 나눠 짓는다 (계층형 설계)

### 14-1. 왜 나누나

스위치 · 라우터를 그때그때 아무렇게나 이어 붙이면 **트래픽이 어디로 가는지, 고장이 어디까지 번지는지, 늘릴 땐 어떻게 하는지** 예측이 안 된다. 역할을 층으로 나누면

- 장비 · 링크마다 **할 일이 분명**해진다
- 고장 범위를 **잘라 내기** 쉽다
- 늘릴 때 **같은 블록을 복사**하듯 확장한다
- 규칙(ACL · 라우팅)을 **어디에 넣을지** 정해진다
- 성능 · 이중화 계획, 운영 표준을 세우기 쉽다

~~~mermaid
flowchart TB
    C1["Core 1"] --- C2["Core 2"]
    C1 --- D1["Distribution 1"]
    C1 --- D2["Distribution 2"]
    C2 --- D1
    C2 --- D2
    D1 --- A1["Access 1 (1층)"]
    D1 --- A2["Access 2 (2층)"]
    D2 --- A1
    D2 --- A2
    A1 --- P1["PC · 전화 · AP"]
    A2 --- P2["PC · 프린터 · 카메라"]
~~~

### 14-2. Access Layer — 각 층 콘센트

사용자 장비가 처음 꽂히는 곳

- PC · IP 전화 · 프린터 · AP · 카메라 연결
- Access VLAN 지정 (10장)
- PortFast · BPDU Guard (11장)
- PoE로 전화 · AP에 전원 공급
- Port Security 등 기본 접근 제어
- 위층(Distribution)으로 Uplink

### 14-3. Distribution Layer — 층별 관리실

여러 Access를 모으고 **규칙을 적용하는 경계**

- VLAN 사이 라우팅(Inter-VLAN Routing), VLAN · 서브넷 경계
- 경로 요약 · 필터링
- ACL · QoS 정책
- STP Root 담당 (11장)
- 게이트웨이 이중화 (HSRP · VRRP)
- Core로 라우팅 연결

### 14-4. Core Layer — 중앙 고속 엘리베이터

Distribution 블록끼리 **빠르고 안정적으로만** 잇는다

- 고속 전달, 이중 경로, 빠른 수렴
- 복잡한 정책은 **최소한**으로

> ⚠️ Core에 세부 규칙을 몰아넣으면 고장 · 변경 실수의 영향이 회사 전체로 번진다. 규칙은 **Distribution이나 경계 장비**에 둔다

### 14-5. 비교

| 계층 | 연결 대상 | 주요 기능 | 가장 중요한 것 |
|---|---|---|---|
| Access | 사용자 장비 | VLAN · 포트 보호 · PoE | 연결성 · 포트 보안 |
| Distribution | Access와 Core | 라우팅 · 정책 · 모으기 | 경로 제어 · 장애 격리 |
| Core | Distribution 블록 | 고속 전달 · 이중화 | 단순함 · 성능 · 가용성 |

---

## 🟢 15. 3계층 vs Collapsed Core

| 구분 | 3계층 | Collapsed Core |
|---|---|---|
| 장비 층 | Access · Distribution · Core | Access · (Distribution+Core) |
| 어울리는 규모 | 중대형 캠퍼스, 건물 여러 동 | 소 · 중형, 건물 한두 동 |
| 비용 | 높은 편 | 낮은 편 |
| 확장 | Distribution 블록 단위로 붙이기 | 커지면 재설계 필요할 수 있음 |
| 운영 | 층이 많아 복잡 | 비교적 단순 |

> 💡 층이 많을수록 좋은 설계가 아니다. **사용자 수 · 건물 수 · 트래픽 · 허용 가능한 장애 수준 · 예산**으로 고른다

---

## 🔬 16. Layer 2 / Layer 3 경계는 어디에?

| 방식 | 모양 | 장점 | 주의 |
|---|---|---|---|
| Layer 2 Access | Access → Distribution을 **Trunk** 로, 게이트웨이(SVI)는 Distribution | 같은 VLAN을 여러 Access에 펼칠 수 있음 | STP · VLAN 설계가 중요, **고장 범위가 커질 수 있음** |
| Routed Access | Access ↔ Distribution을 **L3 1:1 링크** 로 | STP 의존 감소, OSPF + **ECMP** 로 빠른 수렴 | Access가 L3 지원해야 함, VLAN이 좁은 범위로 제한 |

| 요구사항 | 검토할 방식 |
|---|---|
| 같은 VLAN을 여러 Access에 펼쳐야 함 | Layer 2 Access |
| 고장 범위를 작게 유지해야 함 | Routed Access |
| Access 장비가 L2만 지원 | Distribution 게이트웨이 방식 |
| Uplink 여러 개를 동시에 쓰고 싶음 | Routed 링크 + ECMP |

---

## 🟢 17. 이중화와 Failure Domain

### 17-1. 무엇을 이중으로?

Access Uplink · Distribution/Core 장비 · 기본 게이트웨이 · WAN/인터넷 회선 · 전원과 모듈 · 라우팅 경로

### 17-2. ⚠️ 두 개라고 다 이중화가 아니다

선이 두 가닥이어도 **같은 전원 · 같은 케이블 통로 · 같은 통신사 · 같은 장비**에 묶여 있으면 고장 한 번에 둘 다 끊긴다. 확인할 것

- 케이블이 **물리적으로 다른 길**로 가나?
- **다른 장비**에 꽂혔나?
- **전원**이 분리됐나?
- 회선 **통신사 · 인입 경로**가 다른가?
- 예비 경로가 **실제 트래픽을 감당할 용량**인가?

### 17-3. Failure Domain — 방화문 구역

**고장 하나가 영향을 주는 범위**. VLAN · STP 영역을 너무 넓게 펼치면 L2 문제(루프 · 브로드캐스트 폭주)가 회사 전체로 번진다. 계층 설계 · 라우팅 경계 · 요약으로 **방화문을 친다**.

### 17-4. 대표 이중화 기술

| 영역 | 기술 | 하는 일 |
|---|---|---|
| L2 루프 방지 | STP · RSTP | 겹친 링크 중 루프 없는 길만 사용 (11장) |
| 링크 묶기 | EtherChannel | 여러 선을 논리적 한 선처럼 |
| 게이트웨이 | HSRP · VRRP | PC의 기본 게이트웨이를 두 장비가 나눠 맡음 |
| L3 경로 | OSPF · BGP · ECMP | 고장 시 다른 경로 선택 |
| 인터넷 출구 | 통신사 2곳 + BGP | 외부 연결 이중화와 정책 |

### 17-5. 🔬 갈 때 길 = 올 때 길? (경로 대칭성)

Stateful 방화벽 · NAT · 일부 로드밸런서는 **세션을 기억**한다. 요청은 방화벽 A로 나갔는데 응답이 방화벽 B로 들어오면(비대칭) B는 모르는 세션이라 **버릴 수 있다**. 이중 경로를 설계할 땐 **가는 길과 오는 길을 같이** 본다.

---

## 🔬 18. 회사 라우팅 설계

### 18-1. 구간별 역할 분담

| 구간 | 흔한 선택 | 목적 |
|---|---|---|
| Access–Distribution | 정적 · OSPF · Routed Access | 캠퍼스 내부 연결 |
| Distribution–Core | OSPF · IS-IS | 빠른 내부 수렴 |
| 회사–통신사 | 정적 Default 또는 **eBGP** | 인터넷 출구 |
| 회사 안 출구 쪽 | iBGP 또는 재배포 | 바깥 경로를 안으로 전달 |

> 💡 한 줄 정리: **OSPF = 회사 안 길, BGP = 회사 사이 정책 길**

### 18-2. Default Route vs Full Route

- 통신사 하나 · 출구 하나 → **기본 경로**가 가장 단순
- 통신사 둘 + 세밀한 정책 · 들어오는 트래픽 조절 필요 → BGP로 **어디까지 받을지** 검토
- 인터넷 전체 경로는 메모리 · CPU · 운영 역량이 크게 필요 → 작은 라우터에 무작정 받지 않는다

### 18-3. 경로 요약 전에 확인할 것

- Prefix가 **2진수 경계**에 맞나? (13번 노트)
- 요약 범위 안 네트워크를 **우리가 실제로 다 가지고** 있나?
- 세부 경로가 사라졌을 때 **블랙홀**이 생기지 않나?
- 다른 곳에 **더 구체적인 Prefix** 가 있지 않나?

### 18-4. 재배포(Redistribution) 주의

OSPF ↔ BGP를 서로 퍼 나를 수 있지만, 양방향으로 막 퍼 나르면 **루프 · 엉뚱한 경로 · 경로 폭증**이 생긴다. Prefix Filter · Tag · Metric · Default · 요약 정책을 **먼저 설계**한다.

---

## 🟢 19. 주소 · VLAN 설계와 운영 문서

### 19-1. 용도별로 나누기 (예시)

| 영역 | VLAN · 서브넷 예 | 용도 |
|---|---|---|
| 사용자 | VLAN 10 · 10.10.10.0/24 | 일반 PC |
| 서버 | VLAN 20 · 10.10.20.0/24 | 앱 · DB 서버 |
| 관리 | VLAN 30 · 10.10.30.0/24 | 네트워크 장비 관리 |
| 보안 장비 | VLAN 40 · 10.10.40.0/24 | 방화벽 · IDS/IPS 관리 |
| 게스트 | VLAN 50 · 10.10.50.0/24 | 방문자 인터넷 |
| 라우터 연결 | 10.255.0.0/30 등 | 1:1 링크 |

> 💡 숫자는 예시일 뿐. 실제로는 회사 주소 계획을 따른다

### 19-2. 주소 계획표에 적을 것

사이트 · 건물별 주소 블록 / VLAN ID와 이름 / 네트워크와 Prefix / 기본 게이트웨이 / DHCP 범위 / 고정 · 예약 주소 / 라우터 연결 네트워크 / Loopback / 요약 가능한 범위 / **앞으로 늘어날 여유**

### 19-3. 관리 네트워크는 따로

장비 관리 트래픽은 사용자 트래픽과 **분리**한다(관리 VLAN 또는 별도 Out-of-Band 망). 접속 가능한 관리 PC와 프로토콜도 제한한다.

### 19-4. 운영 문서 세트

| 문서 | 들어갈 내용 |
|---|---|
| 장비 목록 | 호스트명 · 모델 · 시리얼 · OS 버전 · 위치 · 관리 IP |
| 포트(Interface) 표 | 내 장비 · 상대 장비 · 포트 · 속도 · VLAN · IP · 설명 |
| VLAN 표 | VLAN ID · 이름 · 서브넷 · 게이트웨이 · 사용 부서 |
| IPv4 주소 계획 | 사이트별 블록 · DHCP · 고정 · 예약 |
| 라우팅 표 | 프로토콜 · 프로세스 · Area · **ASN · 이웃 · 광고 Prefix** |
| 정책 표 | ACL · 방화벽 Zone · 허용 출발지/목적지/서비스 |
| 장애 전환 표 | 고장 대상 · 감지 방법 · 대체 경로 · 복구 방법 |

### 19-5. 포트 설명 규칙

~~~
interface gigabitEthernet 0/1
 description TO-DIST01_G0/1_TRANSIT
~~~

**상대 장비 · 상대 포트 · 용도**를 적어 두면 장애 때 케이블을 금방 찾는다.

### 19-6. 변경 전 · 후 비교용 명령 (Baseline)

~~~
show ip interface brief
show interfaces status
show vlan brief
show interfaces trunk
show spanning-tree
show ip route
show ip ospf neighbor
show ip bgp summary
show ip bgp
~~~

장비 역할에 없는 명령은 빼고, **언제 찍었는지와 정상 기준**을 함께 적는다.

### 19-7. 저장과 백업

~~~
copy running-config startup-config
~~~

장비 안 저장만으로는 부족하다. **중앙 백업 · 버전 관리 · 변경 사유 · 작업자 · 되돌리기(Rollback) 절차**까지 관리한다. → DevOps의 Git 관리와 같은 생각

---

## 🔬 20. 설계 예시 — 300명 본사

### 20-1. 요구사항

본사 300명 / 개발 · 운영 · 보안 부서 분리 / 서버존 · 게스트망 분리 / Access 이중 Uplink / 인터넷 회선 2개 / 내부는 OSPF / 출구는 eBGP 또는 주 · 예비 정적 경로 검토

### 20-2. 층별 배치

| 층 · 영역 | 기능 |
|---|---|
| Access | 단말 연결 · Access VLAN · PortFast · BPDU Guard · PoE |
| Distribution | SVI 게이트웨이 · Inter-VLAN Routing · ACL · STP Root · OSPF |
| Core | Distribution 블록 사이 고속 L3 전달 · ECMP |
| Internet Edge | 통신사 연결 · BGP 또는 Default · Prefix 필터 |
| Security Edge | 방화벽 정책 · NAT · VPN · 위협 검사 |

### 20-3. 스스로 답해 볼 질문

- 각 VLAN의 기본 게이트웨이는 **어디**에 있나?
- Access Uplink 하나가 끊기면 **어느 길로** 바뀌나?
- Distribution 한 대가 죽어도 게이트웨이가 **유지**되나?
- OSPF Area와 Router ID는 어떻게 정하나?
- 인터넷 주 · 예비를 **어떤 Attribute** 로 조절하나? (나갈 땐 LOCAL_PREF, 들어올 땐 Prepend · MED)
- 돌아오는 트래픽도 **같은 방화벽 클러스터**를 지나나?
- 고장 시 영향받는 VLAN · 사이트는 **어디까지**인가?

### 20-4. 고장을 가정하고 검증

Access Uplink Down / Distribution Down / Core 링크 Down / OSPF 이웃 Down / 주 통신사 Down / BGP Prefix 철회 / 게이트웨이 장비 Down / 방화벽 한 대 Down
→ 각각 **어떻게 감지 · 어디로 전환 · 얼마나 끊김 · 어떻게 복구**하는지 적는다

---

## 🔬 21. 기본 보안 · 운영 체크

> 이 장은 설계 관점의 기본만. 구체적인 경계 보안은 다음 교과목에서 배운다

| 영역(Plane) | 비유 | 할 일 |
|---|---|---|
| Management (관리) | 관리실 출입 | Telnet 대신 **SSH**, 관리 출발지 제한, AAA · 개인 계정, SNMPv3, **NTP 시간 맞추기**, 중앙 Syslog · 모니터링 |
| Control (제어) | 기사들 무전 · 계약 | OSPF는 필요한 포트만 + 사용자 LAN Passive, BGP 이웃 IP · ASN 명확히, 받는 · 보내는 **Prefix 필터**, **최대 Prefix 수 제한** |
| Data (데이터) | 실제 택배 | VLAN · 서브넷 구분, ACL · 방화벽으로 필요한 것만, 비대칭 경로 확인, MTU · QoS, 브로드캐스트 · 고장 범위 제한 |

~~~
R1(config-router)# neighbor 203.0.113.2 maximum-prefix 1000 80
~~~

| 값 | 뜻 |
|---|---|
| 1000 | 이 이웃에게서 받을 최대 Prefix 수 |
| 80 | 최대치의 80%에 오면 경고 |

> 💡 상대가 실수로 경로를 왕창 보내도 내 라우터가 터지지 않게 하는 **안전 퓨즈**. 값은 계약된 Prefix 수 + 정상 증가 범위로 정한다

---

## 🟢 22. 종합 장애 해결

### 22-1. 아래층부터

1. **물리**: 전원 · 케이블 · 링크 · 속도 · 에러
2. **데이터링크**: VLAN · Trunk · STP · MAC 테이블
3. **네트워크**: IP · 마스크 · 게이트웨이 · 라우팅 테이블
4. **라우팅 프로토콜**: OSPF · BGP 이웃과 광고 Prefix
5. **정책**: ACL · 방화벽 · Route Filter · NAT
6. **애플리케이션**: DNS · TCP/UDP 포트 · 서비스 상태

### 22-2. BGP만 보지 말고 내부 라우팅도 같이

- BGP **이웃 IP까지** IGP(OSPF · 정적) 경로가 있나?
- BGP **NEXT_HOP까지** 경로가 있나?
- 출구 라우터가 **회사 내부 Prefix를 BGP로 광고**하나?
- 회사 안 라우터가 **외부 Prefix나 기본 경로**를 받나?
- **돌아오는 길**이 있나?

### 22-3. 가까운 곳부터 ping

~~~
ping 〈내 게이트웨이〉
ping 〈바로 옆 이웃〉
ping 〈먼 라우터 포트〉
ping 〈먼 PC〉
traceroute 〈먼 PC〉
~~~

어디서부터 실패하는지로 **고장 구간을 좁힌다** (4장 구간별 ping과 같은 방법)

---

## 🟢 23. 실무에서 지킬 습관

- 이웃마다 **description**, 포트마다 **상대 장비 · 포트 · 용도** 설명
- BGP 설정 전에 **이웃 IP ping부터**, 바꾼 뒤엔 **summary → bgp → route bgp → 끝단 ping** 순서로 확인
- 받는 · 보내는 Prefix에 **필터 + maximum-prefix** 를 습관처럼
- clear ip bgp는 **원인 파악 후 최소한으로**
- 이중화는 **선 개수가 아니라 독립성 · 용량 · 실제 전환 테스트**로 판단
- **주소 · VLAN · 포트 · 라우팅 이웃 · 광고 Prefix** 는 문서로, 설정은 **중앙 백업 + 버전 관리**
- 정상일 때만 보지 말고 **고장 상황을 가정해서** 검증

---

## 🟢 24. ✍️ 자기 점검 문제

**Q1.** BGP는 어떤 프로토콜 · 포트를 쓸까? OSPF와 비교하면?

<details><summary>정답</summary>TCP 179(IP 프로토콜 번호 6). OSPF는 포트 없이 IP 프로토콜 89. 그래서 BGP는 이웃 IP까지 TCP 연결이 먼저 돼야 하고, 방화벽 · ACL에서 TCP 179를 허용해야 한다</details>

**Q2.** R1에 router bgp 65001 / neighbor 10.0.12.2 remote-as 65001 이 있다. eBGP일까 iBGP일까?

<details><summary>정답</summary>iBGP. 내 ASN과 상대 ASN이 같기 때문이다</details>

**Q3.** 라우팅 테이블에 C 192.168.10.0/24만 있다. network 192.168.10.0 mask 255.255.254.0 은 광고될까?

<details><summary>정답</summary>안 된다. BGP network는 Prefix와 Mask가 정확히 같은 경로가 라우팅 테이블에 있어야 광고한다. /23 경로가 없으므로 BGP 표에 생기지 않는다</details>

**Q4.** show ip bgp summary에서 State/PfxRcd가 Active로 보인다. 잘 되고 있는 걸까?

<details><summary>정답</summary>아니다. TCP 연결을 못 맺고 재시도 중일 수 있다. 이웃 IP ping, TCP 179 차단, 양쪽 remote-as, 출발 IP 일치, Multi-Hop 필요 여부를 확인한다</details>

**Q5.** 나는 AS 65020이다. AS_PATH가 65010 65020 65030 인 경로를 받으면?

<details><summary>정답</summary>버린다. 내 ASN(65020)이 이미 들어 있으므로 한 바퀴 돌아온 루프 경로로 판단한다. 참고로 이 Prefix를 처음 알린 AS는 맨 오른쪽 65030이다</details>

**Q6.** 우리 회사에서 "나갈 때는 A통신사 우선"으로 하고 싶다. LOCAL_PREF와 MED 중 무엇을 쓰고, 값은 높게일까 낮게일까?

<details><summary>정답</summary>LOCAL_PREF를 A통신사 경로에 더 높게 준다. LOCAL_PREF는 우리 AS에서 나가는 출구 선택용이고 높을수록 선호한다. MED는 이웃에게 들어오는 입구를 제안하는 값(낮을수록 선호)이다</details>

**Q7.** 🔬 iBGP 라우터 5대를 Full Mesh로 연결하려면 세션이 몇 개 필요할까? 왜 Full Mesh가 필요할까?

<details><summary>정답</summary>5 × 4 / 2 = 10개. iBGP로 받은 경로는 다른 iBGP 이웃에게 다시 넘기지 않는 규칙(루프 방지) 때문에 모두가 직접 이웃이어야 한다. 규모가 크면 Route Reflector · Confederation을 쓴다</details>

**Q8.** 🔬 실습 3에서 R1의 show ip bgp에는 198.51.100.0/24가 NEXT_HOP 203.0.113.2로 있는데 라우팅 테이블에는 없다. 원인과 해결은?

<details><summary>정답</summary>iBGP는 기본적으로 NEXT_HOP을 안 바꿔서, R1이 모르는 203.0.113.2가 NEXT_HOP으로 남았다. 거기까지 갈 길이 없으니 설치되지 않는다. R2에서 neighbor 10.0.12.1 next-hop-self를 넣거나, 203.0.113.0/30을 IGP로 R1에게 알려 준다</details>

**Q9.** 🔬 같은 Prefix를 eBGP와 OSPF로 동시에 배웠다. 라우팅 테이블에는 무엇이 들어갈까? iBGP와 OSPF라면?

<details><summary>정답</summary>eBGP(AD 20)가 OSPF(110)를 이긴다. iBGP(200)와 OSPF(110)라면 OSPF가 이긴다. 단, Prefix 길이가 다르면 AD보다 Longest Prefix Match가 먼저다</details>

**Q10.** 🔬 인터넷 회선을 2개 계약했는데 둘 다 같은 통신사이고, 같은 관로로 건물에 들어와 같은 라우터에 꽂혀 있다. 이중화가 됐다고 할 수 있을까?

<details><summary>정답</summary>충분하지 않다. 통신사 장애 · 관로 공사 · 라우터 고장 한 번에 둘 다 끊긴다. 통신사 · 인입 경로 · 장비 · 전원을 분리하고, 예비 회선 용량과 실제 전환을 테스트해야 진짜 이중화다</details>

---

## 🟢 25. 배운 점 / 개선할 점

- OSPF는 **"가장 싼 길"**, BGP는 **"계약과 정책에 맞는 길"** 이라는 관점 차이가 가장 크게 와닿았다
- BGP의 network는 OSPF처럼 "켜기"가 아니라 **"이미 있는 경로를 카탈로그에 올리기"** 라는 점이 헷갈렸지만 실습 2로 확실히 하기
- iBGP는 NEXT_HOP을 안 바꾼다 → **BGP 표엔 있는데 라우팅 테이블엔 없는** 이유. 5장의 "FULL인데 경로가 없음"과 같은 류의 함정
- 설계 파트는 결국 **고장이 번지는 범위를 작게, 길은 진짜로 두 개, 문서는 꼼꼼히** 로 요약된다. DevOps에서 가용영역(AZ) 분산 · 장애 격리를 하는 이유와 같은 생각이다
- 다음 단계: 실습 1~3을 Packet Tracer로 직접 해 보고 출력 붙이기, 실습 3에서 next-hop-self를 뺐다 넣었다 하며 차이 기록하기

📝 **실습 후 채우기**: (실제로 막혔던 부분과 해결 과정)

## 🟢 26. 경력기술서용 메모 (내 역할 / 결과 / 수치)

> 📝 실습을 마친 뒤 실제 수치로 고쳐 쓴다

- Packet Tracer에서 **사설 ASN 2개(65001 · 65002) 간 eBGP** 를 구성하고, 양쪽 LAN Prefix 광고 · 끝단 PC 간 양방향 통신 검증
- **iBGP + eBGP 혼합 토폴로지(라우터 3대)** 에서 next-hop-self 적용 전 · 후 NEXT_HOP · 라우팅 테이블 설치 여부를 비교해 원인 분석
- network 명령 광고 조건(정확한 Prefix 일치)을 Loopback으로 재현하고, BGP 이웃 · 광고 장애 진단 절차(13단계) 정리
- 계층형(Access · Distribution · Core) Enterprise 설계 원칙과 이중화 · Failure Domain · 운영 문서 체크리스트 정리

---

## ➡️ 다음에 이어서

라우팅(정적 → OSPF → BGP)과 회사 네트워크 설계까지 큰 그림이 한 바퀴 돌았다. 학습 현황의 예정 항목인 **[실습] OSPF / eBGP** 를 실제로 해 보면서 이 노트의 📝 칸을 채우고, 이어서 **NAT · DHCP · DNS · ACL** 로 넘어가 "인터넷 출구(Internet Edge)에서 실제로 무슨 일이 일어나는지"를 채운다.
