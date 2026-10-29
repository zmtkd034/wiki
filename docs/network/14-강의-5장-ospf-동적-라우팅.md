# 📘 [강의 5장] OSPF 기반 Dynamic Routing — 공부 노트 + Packet Tracer 실습 가이드

> 강사님 5장 자료를 **내 말로 다시 정리한 복습용 노트**입니다. 교재 문장을 옮기지 않고, 4장(정적 라우팅)과 비교하면서 "라우터가 어떻게 길을 스스로 배우나"를 이해하는 데 초점을 맞췄습니다. 실습 결과(출력·스크린샷)는 직접 해 본 뒤 **📝 실습 후 채우기** 칸에 적습니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-10-29 |
| 🗂️ 분류 | Network |
| 🛠️ 사용 기술 | OSPFv2 · Link-State · SPF · LSA · LSDB · Router ID · Area 0 · Cost · DR/BDR · Wildcard Mask · Passive Interface · Default Route 광고 · Cisco IOS · Packet Tracer |
| ✍️ 한 줄 요약 | 정적 라우팅은 **내가 길을 하나하나 알려 주는 것**, OSPF는 **라우터끼리 지도를 공유해서 각자 최단 경로를 계산**하게 하는 것. 길이 끊기면 지도가 갱신되고 경로도 **자동으로** 바뀐다 |
| 🔗 함께 보기 | [12-강의-4장-ipv4-서브네팅과-라우팅.md](./12-강의-4장-ipv4-서브네팅과-라우팅.md) · [13-cidr-arp-스위치와-라우터-패킷-흐름.md](./13-cidr-arp-스위치와-라우터-패킷-흐름.md) · [03-강의-2-6장-스위칭-라우팅-설계.md](./03-강의-2-6장-스위칭-라우팅-설계.md) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 4장에서는 택배 기사(라우터)에게 모르는 동네 길을 **손으로 하나하나** 알려 줬다(정적 경로). OSPF는 기사들이 **무전으로 자기 주변 도로 상황을 서로 알려 주고**, 모두가 **같은 지도책**을 완성한 다음, 각자 **내비게이션처럼 최단 경로를 계산**하는 방식이다. 도로 하나가 막히면 바로 무전으로 알리고, 모두 지도를 고쳐서 우회로를 찾는다.

OSPF 단어를 이 비유에 맞춰 보면

| OSPF 단어 | 비유 | 한 줄 뜻 |
|---|---|---|
| Hello | "나 여기 있어" 무전 인사 | 옆 라우터를 찾고, 살아 있는지 계속 확인 |
| Neighbor | 무전이 닿는 옆 기사 | Hello를 주고받은 이웃 라우터 |
| LSA | 내 주변 도로 상황 보고서 | 내 링크·네트워크·Cost 정보 |
| LSDB | 모두가 똑같이 맞춘 지도책 | 받은 LSA를 모은 데이터베이스 |
| SPF | 내비게이션 최단 경로 계산 | 지도책으로 나에게서 출발하는 최단 경로 계산 |
| Cost | 도로 통행료 | 낮을수록 좋은 길, 구간 합이 가장 작은 길 선택 |
| Router ID | 기사 사번 | 라우터를 구분하는 이름표 (IP 모양) |
| Area 0 | 본사 구역 | 모든 구역이 연결돼야 하는 중심 구역 |
| DR | 단체 무전방 반장 | 여러 라우터가 한 스위치에 모였을 때 정보 교환 대표 |
| Passive Interface | 손님(PC) 쪽 무전기 끄기 | 광고는 하되 Hello는 안 보냄 |

| 🟢 먼저 볼 것 (기초) | 🔬 나중에 봐도 됨 (심화) |
|---|---|
| 1. 왜 동적 라우팅 · 2. OSPF 한눈에 · 3. 길을 배우는 순서 · 4. Neighbor 상태(FULL만 기억) · 5. Router ID · 6. Area · 7. Cost 기본 · 9. OSPF 켜기 · 10. Passive · 11. 확인 명령어 · 12. 실습 · 14. 트러블슈팅 · 16. 자기 점검 Q1~Q6 | 3-3. Packet 5종 · 4-3. 2-Way가 정상인 경우 · 6-3. Router 유형 · 7-4. Reference Bandwidth · 8. DR/BDR · Timer · 13. Default Route 광고 · 16. Q7~Q10 |

- 모르는 단어가 나오면 → [00-용어집.md](./00-용어집.md)의 **6. OSPF** 표에서 쉬운 말로 먼저 확인
- 읽다가 이해 안 되는 문장엔 **❓** 를 붙여 두고 다음 수업 때 질문하기 (이해되면 ❓ 지우고 내 말로 한 줄 고쳐 쓰기)
- 🔬 심화는 **2회독 때** 봐도 충분하다. 처음엔 🟢 기초만 읽고 실습 1부터 따라 해 보기
- 4장 노트의 GNS3 실습을 떠올리면서 읽으면 좋다 → "정적 경로로 하던 일을 OSPF가 대신 해 준다"

---

## 🎯 학습 목표 체크리스트

- [ ] 정적 라우팅과 동적 라우팅의 차이를 설명할 수 있다
- [ ] IGP와 EGP, Distance Vector와 Link-State를 구분할 수 있다
- [ ] OSPF가 길을 배우는 순서(Hello → LSDB 동기화 → SPF → 라우팅 테이블)를 설명할 수 있다
- [ ] Neighbor 상태(Down ~ Full)와 각 단계의 의미를 설명할 수 있다
- [ ] Router ID가 정해지는 순서를 알고 직접 지정할 수 있다
- [ ] Area 0의 역할을 설명할 수 있다
- [ ] OSPF Cost를 계산하고 인터페이스 Cost를 바꿔 경로를 조정할 수 있다
- [ ] Wildcard Mask를 계산하고 network 명령을 해석할 수 있다
- [ ] Passive Interface를 언제, 왜 쓰는지 설명할 수 있다
- [ ] 라우터 3대로 Single-Area OSPF를 구성하고 show 명령으로 검증할 수 있다 (실습)
- [ ] 링크 장애 · Cost 변경 시 경로가 바뀌는 것을 확인할 수 있다 (실습)

---

## 🟢 1. 왜 동적 라우팅이 필요한가

### 1-1. 정적 경로의 한계 (4장 실습을 떠올리며)

4장에서 라우터 3대 · 네트워크 4개만 연결하는데도 R1, R3, 윈도우에 경로를 따로 넣어야 했다. 라우터가 30대라면?

- 라우터마다 **모르는 네트워크 수만큼** 경로를 손으로 넣어야 한다
- 네트워크가 하나 늘면 **여러 라우터를 돌아다니며** 다시 설정해야 한다
- 링크가 끊겨도 **우회로를 스스로 못 찾는다** (백업 경로도 사람이 미리 넣어야 함)
- 오타 · 다음 홉 실수 · 돌아오는 경로 누락 같은 **사람 실수**가 늘어난다

### 1-2. 정적 vs 동적 비교

| 구분 | 정적 라우팅 | 동적 라우팅 (OSPF 등) |
|---|---|---|
| 경로를 누가 만드나 | 관리자가 직접 입력 | 라우터끼리 정보를 주고받아 학습 |
| 구성이 바뀌면 | 사람이 수정 | 자동으로 다시 계산 |
| 장비 부담 | 거의 없음 | CPU · 메모리 · 제어용 트래픽 사용 |
| 어울리는 규모 | 작고 잘 안 바뀌는 네트워크 | 중대형, 자주 바뀌는 네트워크 |
| 장애 대응 | 백업 경로를 미리 넣어 둬야 함 | 대체 경로를 스스로 선택 |

> 💡 둘은 **같이 쓰는 경우가 많다**. 회사 내부는 OSPF로 자동 학습하고, 인터넷으로 나가는 길은 기본 경로(0.0.0.0/0) 하나를 정적으로 넣은 뒤 OSPF로 내부에 나눠 준다 → 13장 참고

> ⚠️ 동적 라우팅이라고 다 알아서 하는 건 아니다. **주소 설계 · Area · Cost · 어디서 켤지**는 여전히 사람이 정한다

### 1-3. IGP와 EGP

| 구분 | 어디서 쓰나 | 대표 |
|---|---|---|
| IGP (내부용) | 한 회사 · 한 조직(AS) 안 | **OSPF**, IS-IS, EIGRP, RIP |
| EGP (외부용) | 서로 다른 조직(AS) 사이 | BGP → 다음 장 |

---

## 🟢 2. OSPF 한눈에

### 2-1. 길 정보를 나누는 두 가지 방식

| 구분 | Distance Vector | Link-State |
|---|---|---|
| 비유 | **옆 사람 말만 믿고** 가기 ("저쪽으로 3정거장이래") | **지도를 직접 보고** 계산하기 |
| 주고받는 것 | 목적지까지 거리와 방향 | 라우터와 링크의 상태 |
| 전체 구조를 아나 | 거의 모름 | 같은 Area 안의 지도를 다 가짐 |
| 대표 | RIP | **OSPF**, IS-IS |

### 2-2. OSPF 특징

- **Link-State 방식의 IGP**, 이 장에서는 IPv4용인 **OSPFv2**
- 경로를 알릴 때 **Prefix 길이(/24, /30 …)도 함께** 보낸다 → VLSM · CIDR 지원
- 길의 좋고 나쁨은 **Cost**로 판단 (낮을수록 좋음)
- **Area**로 큰 네트워크를 구역별로 나눌 수 있다
- Cost가 같은 길이 여러 개면 **동시에 나눠 쓸 수 있다**
- 시스코 기준 **AD = 110** (정적 경로 1보다 신뢰도가 낮음 → 같은 목적지면 정적 경로가 이긴다)

### 2-3. 외워 둘 숫자

| 숫자 | 뜻 | 왜 중요한가 |
|---|---|---|
| **IP 프로토콜 89** | OSPF는 TCP · UDP 포트를 안 쓰고 IP 위에 바로 실림 | 방화벽 · ACL에서 **포트가 아니라 프로토콜 89**를 허용해야 함 |
| **224.0.0.5** | 링크 위 모든 OSPF 라우터에게 (멀티캐스트) | Hello가 이 주소로 나간다 |
| **224.0.0.6** | DR과 BDR에게만 | 🔬 8장 DR 참고 |
| **110** | OSPF 경로의 AD | 라우팅 테이블에서 [110/x] 로 보임 |
| **10 / 40** | Hello 10초, Dead 40초 (이더넷 기본) | 양쪽이 같아야 이웃이 됨 |

> 💡 224.0.0.5 · 224.0.0.6은 **바로 옆 링크에서만** 쓰는 주소라서 라우터가 다른 네트워크로 넘기지 않는다

---

## 🟢 3. OSPF는 어떻게 길을 배우나

### 3-1. 전체 순서

~~~mermaid
flowchart LR
A["① Hello 보내기<br/>(나 여기 있어)"] --> B["② 이웃 발견<br/>Neighbor"]
B --> C["③ 정보 교환할 사이 맺기<br/>Adjacency"]
C --> D["④ LSA 교환<br/>(도로 상황 보고서)"]
D --> E["⑤ LSDB 동기화<br/>(모두 같은 지도책)"]
E --> F["⑥ SPF 계산<br/>(내 기준 최단 경로)"]
F --> G["⑦ 라우팅 테이블에 설치"]
G -. 링크 변화 발생 .-> D
~~~

### 3-2. 헷갈리는 세 가지 구분

| 이름 | 비유 | 하는 일 |
|---|---|---|
| **LSA** | 도로 상황 보고서 한 장 | 내 링크 · 연결된 네트워크 · Cost 정보를 담아 알림 |
| **LSDB** | 보고서를 모은 지도책 | 같은 Area의 라우터들은 **똑같은 지도책**을 가짐 |
| **SPF 트리** | 내비가 계산한 경로 | 지도책으로 **나를 출발점**으로 한 최단 경로 계산 |
| **라우팅 테이블** | 최종 길 안내판 | 실제로 패킷을 보낼 때 보는 표 |

> 💡 같은 지도책(LSDB)을 가져도 **출발점이 다르니까** 라우터마다 계산 결과와 다음 홉은 다르다. 서울역에서 보는 지도와 부산역에서 보는 지도가 같아도 "다음에 탈 기차"는 다른 것과 같다

<details>
<summary>🔬 <b>심화</b> — 3-3. OSPF Packet 5종 (펼쳐 보기)</summary>

### 3-3. OSPF Packet 5종

| 번호 | 이름 | 비유 | 하는 일 |
|---|---|---|---|
| 1 | Hello | 무전 인사 | 이웃 찾기, 관계 유지 (Router ID · Area · Timer · 이웃 목록 등이 들어 있음) |
| 2 | DBD (Database Description) | 지도책 **목차** 비교 | 내가 가진 LSA 목록 요약을 보여 줌 |
| 3 | LSR (Link-State Request) | "그 페이지 보내 줘" | 나한테 없거나 오래된 LSA 요청 |
| 4 | LSU (Link-State Update) | 페이지 전달 | 요청받은 LSA를 실어 보냄 |
| 5 | LSAck | "잘 받았어" | 받은 것 확인 |

> 💡 OSPF는 TCP를 안 쓰지만, **LSAck로 스스로 수신 확인**을 해서 중요한 정보가 빠지지 않게 한다

</details>

---

## 🟢 4. Neighbor 상태 — 이웃이 되기까지

### 4-1. 단계 흐름

~~~mermaid
flowchart LR
D[Down] --> I[Init] --> W[2-Way] --> S[ExStart] --> E[Exchange] --> L[Loading] --> F[FULL ✅]
~~~

| 상태 | 쉬운 말 |
|---|---|
| Down | 상대 Hello를 아직 못 받음 |
| Init | 상대 Hello는 받았는데, 상대는 **아직 나를 모름** (상대 이웃 목록에 내 ID가 없음) |
| 2-Way | 서로 상대 목록에서 **자기 ID를 확인** → "우리 서로 알지?" |
| ExStart | 지도책 비교를 누가 주도할지(Master/Slave) 정함 |
| Exchange | **목차(DBD)** 를 주고받음 |
| Loading | 없는 페이지를 **요청(LSR)하고 받음(LSU)** |
| **FULL** | 지도책 동기화 완료 → **정상 목표 상태** |

> 🎯 기초 단계에서는 **"FULL이면 정상, 중간에 멈춰 있으면 설정 불일치를 의심"** 만 기억해도 충분하다

### 4-2. 이웃이 안 맺어질 때 맞춰야 하는 것

- [ ] 인터페이스가 **up/up** 인가
- [ ] 양쪽이 **같은 서브넷**인가 (예: 10.0.12.1/30 ↔ 10.0.12.2/30)
- [ ] 양쪽 인터페이스에서 **OSPF가 켜져** 있는가
- [ ] **Area 번호**가 같은가
- [ ] **Hello / Dead 시간**이 같은가
- [ ] 실수로 **Passive** 걸어 두지 않았는가
- [ ] **Router ID가 겹치지** 않는가
- [ ] Network Type · 인증 설정이 맞는가
- [ ] ACL이 **프로토콜 89**를 막고 있지 않은가
- [ ] **MTU**가 다르지 않은가 (다르면 ExStart · Exchange에서 멈춤)

<details>
<summary>🔬 <b>심화</b> — 4-3. 2-Way에 멈춰 있는데 정상인 경우 (펼쳐 보기)</summary>

### 4-3. Neighbor와 Adjacency는 다르다

- **Neighbor** = Hello로 서로 알아본 사이
- **Adjacency** = 실제로 지도책(LSDB)을 주고받는 사이

여러 라우터가 스위치 하나에 같이 붙어 있으면(이더넷 브로드캐스트 네트워크), 모두가 모두와 지도책을 주고받지 않고 **반장(DR) · 부반장(BDR)** 하고만 FULL을 맺는다. 그래서 **반장이 아닌 라우터(DROther)끼리는 2-Way로 남는 게 정상**이다.

반대로 **라우터 2대가 1:1로 직접 연결**된 실습에서 2-Way · ExStart 등에 오래 머물면 그건 설정 문제다.

</details>

---

## 🟢 5. Router ID — 라우터의 사번

### 5-1. 개념

- OSPF 안에서 라우터를 구분하는 **32비트 이름표**
- **IP 주소처럼 생겼지만 통신용 주소는 아니다** (예: 1.1.1.1, 2.2.2.2)
- 같은 OSPF 안에서 **절대 겹치면 안 된다**

### 5-2. 정해지는 순서

1. **router-id 명령으로 직접 지정한 값** ← 가장 우선
2. 켜져 있는 **Loopback** 인터페이스 중 가장 높은 IP
3. 켜져 있는 **물리** 인터페이스 중 가장 높은 IP

> 💡 Loopback이 물리 인터페이스보다 우선한다. 물리 포트 IP가 더 커도 Loopback이 있으면 Loopback이 뽑힌다

### 5-3. 직접 지정 (실무 권장)

~~~
R1(config)# router ospf 10
R1(config-router)# router-id 1.1.1.1
~~~

| 부분 | 뜻 |
|---|---|
| router ospf 10 | OSPF **프로세스 10번** 설정으로 들어감 |
| router-id 1.1.1.1 | 이 라우터의 사번을 1.1.1.1로 고정 |

> 💡 **프로세스 번호(10)는 라우터 내부에서만 쓰는 번호**라서 이웃과 달라도 이웃이 된다. 다만 헷갈리지 않게 보통 다 같은 번호로 맞춘다 (Area 번호는 반드시 같아야 함 — 둘을 헷갈리지 말 것)

### 5-4. 이미 돌고 있을 때 바꾸면

Router ID를 바꿔도 바로 적용되지 않을 수 있다. 적용하려면

~~~
R1# clear ip ospf process
~~~

> ⚠️ OSPF를 **재시작**하는 명령이라 이웃 관계와 OSPF 경로가 **잠깐 다 사라졌다가** 다시 생긴다. 실습에서는 괜찮지만 운영 장비에서는 작업 시간을 잡고 해야 한다

---

## 🟢 6. Area — 구역 나누기

### 6-1. 왜 나누나

라우터 수백 대가 한 구역이면 모두가 **두꺼운 지도책**을 들고, 어디서 길 하나만 바뀌어도 **전부 다시 계산**해야 한다. 그래서 구역(Area)으로 나눠 지도책 크기와 변화의 영향 범위를 줄인다.

### 6-2. Area 0 = Backbone (본사 구역)

- 여러 Area를 쓸 때 **다른 Area는 모두 Area 0에 이어져** 있어야 한다
- 입문 · 작은 네트워크는 전부 Area 0에 넣는 **Single-Area OSPF**로 시작한다 (이 노트의 실습도 전부 Area 0)

<details>
<summary>🔬 <b>심화</b> — 6-3. 라우터 역할 이름 (펼쳐 보기)</summary>

### 6-3. 라우터 역할 이름

| 이름 | 뜻 |
|---|---|
| Internal Router | 모든 OSPF 인터페이스가 한 Area 안에 있음 |
| Backbone Router | 인터페이스가 하나라도 Area 0에 있음 |
| ABR | 두 개 이상의 Area를 잇는 라우터 (그중 하나는 Area 0) |
| ASBR | OSPF 밖(다른 프로토콜 · 외부 경로)의 경로를 OSPF 안으로 가져옴 |

한 라우터가 여러 역할을 동시에 가질 수 있다. Single-Area로 Neighbor · LSDB · Cost를 먼저 익히면 Multi-Area가 훨씬 쉬워진다.

</details>

---

## 🟢 7. Cost — 도로 통행료

### 7-1. 규칙

- 목적지까지 **나가는 인터페이스들의 Cost를 다 더한 값**이 가장 작은 길을 고른다
- 라우팅 테이블의 [110/**2**] 에서 뒤 숫자가 이 합계(Metric)

### 7-2. 기본 계산

**Cost = 기준 대역폭(Reference Bandwidth) ÷ 인터페이스 대역폭**, 기준은 기본 **100 Mbps**

| 인터페이스 | 계산 | Cost |
|---|---|---|
| 10 Mbps | 100 ÷ 10 | 10 |
| 100 Mbps (FastEthernet) | 100 ÷ 100 | 1 |
| 1 Gbps (GigabitEthernet) | 100 ÷ 1000 | 1 (최소값) |
| 10 Gbps | 100 ÷ 10000 | 1 (최소값) |

> ⚠️ 기본값 그대로면 **100M · 1G · 10G가 전부 Cost 1** → 빠른 길과 느린 길을 구분 못 한다 (🔬 7-4에서 해결)

### 7-3. 예시로 감 잡기 (실습 2 토폴로지)

R1 → R3 LAN(192.168.30.0/24)으로 가는 길이 두 개일 때, 모든 Gi 포트 Cost가 1이면

| 경로 | 지나가는 출구 | 합계 | 결과 |
|---|---|---|---|
| R1 → R3 직통 | R1 G0/2(1) + R3 G0/1(1) | **2** | ✅ 선택 |
| R1 → R2 → R3 | R1 G0/1(1) + R2 G0/1(1) + R3 G0/1(1) | 3 | 대기 |

R1 G0/2에 **ip ospf cost 50**을 주면 직통 = 50 + 1 = 51 > 3 → **R2를 거치는 길로 바뀐다** (실습 3)

### 7-4. 인터페이스 Cost 직접 바꾸기

~~~
R1(config)# interface gigabitEthernet 0/2
R1(config-if)# ip ospf cost 50
R1(config-if)# no ip ospf cost        ! 원래대로 되돌리기
~~~

- 직접 넣은 Cost가 대역폭으로 계산한 값보다 **우선**한다
- Cost는 **나가는 방향** 기준 → 돌아오는 길도 바꾸려면 **반대편 라우터에도** 같은 정책을 넣는다

<details>
<summary>🔬 <b>심화</b> — 7-5. Reference Bandwidth와 bandwidth 명령 (펼쳐 보기)</summary>

### 7-5. 기준 대역폭 올리기

~~~
R1(config)# router ospf 10
R1(config-router)# auto-cost reference-bandwidth 10000
~~~

- 단위는 **Mbps** → 10000 = 10 Gbps 기준. 이제 1G = 10, 10G = 1로 구분된다
- ⚠️ **OSPF 안의 모든 라우터에 같은 값**을 넣어야 한다. 라우터마다 기준이 다르면 같은 링크를 서로 다른 값으로 계산한다

### 7-6. bandwidth 명령 주의

~~~
R1(config-if)# bandwidth 100000
~~~

- 단위는 **Kbps** (100000 = 100 Mbps) — Reference Bandwidth(Mbps)와 단위가 다르니 주의
- Cost 계산에 쓰이는 **장부상 숫자**일 뿐, **실제 포트 속도를 바꾸지 않는다**

</details>

---

<details>
<summary>🔬 <b>심화</b> — 8. DR/BDR와 Timer (펼쳐 보기)</summary>

## 🔬 8. DR/BDR와 Timer

### 8-1. DR/BDR가 왜 필요한가

라우터 5대가 스위치 하나에 같이 붙어 있으면, 모두가 모두와 지도책을 주고받을 때 관계 수가 너무 많아진다. 그래서 **단체 무전방 반장(DR)** 과 **부반장(BDR)** 을 뽑아서 다들 반장하고만 지도를 맞춘다. 나머지는 DROther.

### 8-2. 반장 뽑는 규칙

1. 인터페이스 **Priority가 가장 높은** 라우터
2. 같으면 **Router ID가 가장 높은** 라우터
3. **Priority 0**이면 후보에서 빠짐

~~~
R1(config-if)# ip ospf priority 100
~~~

> ⚠️ **한 번 뽑힌 반장은 안 바뀐다 (Non-Preemptive)**. Priority 높은 라우터가 나중에 붙어도 지금 DR을 밀어내지 않는다. 원하는 라우터를 DR로 만들려면 켜는 순서를 고려하거나 이웃을 다시 맺어야 하는데, 운영 중이면 경로에 영향이 있다

### 8-3. 1:1 연결에는 반장이 없다

라우터 2대만 직접 연결된 Point-to-Point 타입에서는 DR/BDR를 뽑지 않는다. 이더넷 포트를 1:1 타입으로 지정하려면

~~~
R1(config-if)# ip ospf network point-to-point
~~~

양쪽 타입을 맞춘다.

### 8-4. Hello · Dead Timer

- **Hello**: 인사 보내는 주기 (이더넷 기본 10초)
- **Dead**: 이 시간 동안 인사가 없으면 이웃이 죽었다고 판단 (기본 40초)
- 확인: show ip ospf interface g0/1 → Hello 10, Dead 40 표시
- 바꾸기: ip ospf hello-interval 5 / ip ospf dead-interval 20
- ⚠️ **양쪽이 다르면 이웃이 안 된다**. 줄이면 장애를 빨리 알아채지만 제어 트래픽이 늘고 잠깐의 지연에도 민감해진다

</details>

---

## 🟢 9. OSPF 켜는 두 가지 방법

### 9-1. network 명령 방식

~~~
R1(config)# router ospf 10
R1(config-router)# network 10.0.12.0 0.0.0.3 area 0
~~~

> 🍼 오해 주의 — "10.0.12.0 네트워크를 광고해라"가 아니다. **"내 인터페이스 중 IP가 이 범위에 걸리는 포트를 찾아서"** ① 거기서 OSPF를 켜고 ② Area 0에 넣고 ③ 그 포트의 네트워크를 광고하라는 뜻이다

### 9-2. Wildcard Mask

**Wildcard = 255.255.255.255 − 서브넷 마스크** (마스크를 뒤집은 것)

| Prefix | 서브넷 마스크 | Wildcard |
|---|---|---|
| /24 | 255.255.255.0 | 0.0.0.255 |
| /26 | 255.255.255.192 | 0.0.0.63 |
| /30 | 255.255.255.252 | 0.0.0.3 |
| /32 | 255.255.255.255 | 0.0.0.0 |

- **0 = 반드시 같아야 함, 1 = 상관없음**
- 0.0.0.0 → 모든 비트가 같아야 함 → **딱 그 IP 하나**를 가진 포트만 고른다

~~~
R1(config-router)# network 10.0.12.1 0.0.0.0 area 0
~~~

### 9-3. 인터페이스 방식

~~~
R1(config)# interface gigabitEthernet 0/1
R1(config-if)# ip ospf 10 area 0
~~~

- 와일드카드 범위를 잘못 잡아 **엉뚱한 포트까지 켜지는 실수**가 없다
- 설정만 보고도 **어느 포트에서 OSPF가 도는지** 바로 보인다
- 두 방식을 같은 포트에 겹쳐 쓸 필요는 없다 → **한 가지로 통일**

---

## 🟢 10. Passive Interface — PC 쪽 무전기 끄기

### 10-1. 왜 필요한가

- PC가 있는 LAN으로 Hello를 보내 봐야 PC는 OSPF를 모르니 **쓸데없는 트래픽**
- 누군가 그 LAN에 라우터를 몰래 꽂으면 **이웃이 되어 경로를 퍼뜨릴 위험**

Passive를 걸면 **Hello는 끄고, 그 LAN 네트워크 광고는 계속**한다.

### 10-2. 설정

~~~
R1(config)# router ospf 10
R1(config-router)# passive-interface gigabitEthernet 0/0
~~~

### 10-3. 운영에서 쓰는 안전한 방식

~~~
R1(config-router)# passive-interface default              ! 일단 전부 끄고
R1(config-router)# no passive-interface gigabitEthernet 0/1  ! 라우터끼리 연결된 포트만 켬
~~~

새 포트가 생겨도 기본이 Passive라서 실수로 Hello가 새 나가지 않는다.

---

## 🟢 11. 확인 명령어

| 명령 | 언제 쓰나 | 볼 것 |
|---|---|---|
| show ip protocols | OSPF 설정이 제대로 들어갔나 | 프로세스 번호, Router ID, 광고 범위, Passive 포트 |
| show ip ospf | OSPF 전체 상태 | Router ID, Area 수, SPF 실행 정보, 기준 대역폭 |
| show ip ospf interface brief | 어느 포트에서 OSPF가 도나 (**가장 많이 씀**) | 포트, Area, Cost, 상태, 이웃 수 |
| show ip ospf interface g0/1 | 특정 포트 자세히 | Network Type, Cost, DR/BDR, Hello/Dead |
| show ip ospf neighbor | 이웃이 잘 맺어졌나 (**가장 많이 씀**) | 이웃 Router ID, **FULL** 여부 |
| show ip ospf database | 지도책 내용 | 라우터들이 같은 LSA를 갖고 있나 |
| show ip route ospf | OSPF로 배운 경로만 | O 로 시작하는 줄 |
| traceroute 주소 | 실제로 어느 길로 가나 | 지나가는 라우터 순서 |

### 11-1. show ip ospf neighbor 읽기

~~~
Neighbor ID   Pri   State      Dead Time   Address      Interface
2.2.2.2         1   FULL/DR    00:00:35    10.0.12.2    GigabitEthernet0/1
~~~

| 칸 | 뜻 |
|---|---|
| Neighbor ID | 상대 **Router ID** (IP 주소 아님!) |
| Pri | 상대 포트의 Priority |
| State | **FULL** + 상대 역할(DR/BDR/-) |
| Dead Time | 이 시간 안에 Hello가 안 오면 이웃 끊김 (계속 줄었다 다시 차는 게 정상) |
| Address | 상대 포트의 실제 IP |
| Interface | 내 쪽 연결 포트 |

### 11-2. 라우팅 테이블 한 줄 쪼개 보기

~~~
O    192.168.30.0/24 [110/3] via 10.0.12.2, 00:02:15, GigabitEthernet0/1
~~~

| 부분 | 뜻 |
|---|---|
| O | OSPF로 배운 경로 (같은 Area 안) |
| 192.168.30.0/24 | 목적지 네트워크 |
| 110 | AD (OSPF) |
| 3 | Cost 합계 (Metric) |
| via 10.0.12.2 | 다음 홉 (바로 옆 라우터) |
| 00:02:15 | 경로를 배운 지 지난 시간 |
| GigabitEthernet0/1 | 내보낼 포트 |

---

## 🟢 12. 🧪 Packet Tracer 실습

> 📝 아직 직접 해 보지 않은 상태로 정리한 **실습 가이드**입니다. 해 보면서 각 단계 체크박스에 ✅ 하고, 실제 출력이나 막힌 부분을 **📝 실습 후 채우기**에 적습니다.

### 12-1. 토폴로지

~~~mermaid
flowchart LR
PA["PC-A<br/>192.168.10.10"] --- SW1[SW1]
SW1 ---|G0/0<br/>LAN 10| R1["R1<br/>RID 1.1.1.1"]
R1 ---|10.0.12.0/30| R2["R2<br/>RID 2.2.2.2"]
R2 ---|10.0.23.0/30| R3["R3<br/>RID 3.3.3.3"]
R3 ---|G0/1<br/>LAN 30| SW3[SW3]
SW3 --- PC["PC-C<br/>192.168.30.10"]
R1 -.-|"실습 2에서 추가<br/>10.0.13.0/30"| R3
~~~

장비: 라우터 2911 × 3 (R1~R3), 스위치 2960 × 2 (SW1, SW3), PC × 2

| 연결 | 포트 |
|---|---|
| PC-A ↔ SW1 | Fa0 ↔ Fa0/1 |
| SW1 ↔ R1 | Fa0/24 ↔ G0/0 |
| R1 ↔ R2 | G0/1 ↔ G0/0 |
| R2 ↔ R3 | G0/1 ↔ G0/0 |
| R3 ↔ SW3 | G0/1 ↔ Fa0/24 |
| SW3 ↔ PC-C | Fa0/1 ↔ Fa0 |
| R1 ↔ R3 (실습 2) | G0/2 ↔ G0/2 |

### 12-2. 주소 계획

| 장비 | 포트 | IP | 용도 |
|---|---|---|---|
| R1 | G0/0 | 192.168.10.1/24 | LAN 10 게이트웨이 |
| R1 | G0/1 | 10.0.12.1/30 | R1–R2 링크 |
| R1 | Loopback0 | 1.1.1.1/32 | Router ID · 관리용 |
| R2 | G0/0 | 10.0.12.2/30 | R1–R2 링크 |
| R2 | G0/1 | 10.0.23.1/30 | R2–R3 링크 |
| R2 | Loopback0 | 2.2.2.2/32 | Router ID · 관리용 |
| R3 | G0/0 | 10.0.23.2/30 | R2–R3 링크 |
| R3 | G0/1 | 192.168.30.1/24 | LAN 30 게이트웨이 |
| R3 | Loopback0 | 3.3.3.3/32 | Router ID · 관리용 |
| PC-A | Fa0 | 192.168.10.10/24 | GW 192.168.10.1 |
| PC-C | Fa0 | 192.168.30.10/24 | GW 192.168.30.1 |

> 💡 라우터끼리 링크는 장비가 2대뿐이라 **/30**, Router ID용 Loopback은 주소 하나라 **/32** (4장 서브넷 계산 복습)

### 12-3. 4장(정적)과 비교 — 무엇을 설정하나

| 장비 | 직접 아는 네트워크 | 정적 라우팅이었다면 | OSPF에서는 |
|---|---|---|---|
| R1 | 192.168.10.0, 10.0.12.0, 1.1.1.1 | 모르는 4개(10.0.23.0, 192.168.30.0, 2.2.2.2, 3.3.3.3)를 ip route로 | **내 네트워크 3개만 network로 선언** |
| R2 | 10.0.12.0, 10.0.23.0, 2.2.2.2 | 모르는 4개 | 내 것 3개만 |
| R3 | 10.0.23.0, 192.168.30.0, 3.3.3.3 | 모르는 4개 | 내 것 3개만 |

> 🍼 핵심 차이 — 정적 라우팅은 **"모르는 곳"을 적고**, OSPF는 **"내가 가진 것"만 적는다**. 나머지는 이웃이 알려 준다

### 실습 1 — 라우터 3대 Single-Area OSPF

**① 인터페이스 설정 (R1)**

~~~
Router> enable
Router# configure terminal
Router(config)# hostname R1
R1(config)# interface gigabitEthernet 0/0
R1(config-if)# description LAN10_GATEWAY
R1(config-if)# ip address 192.168.10.1 255.255.255.0
R1(config-if)# no shutdown
R1(config-if)# interface gigabitEthernet 0/1
R1(config-if)# description TRANSIT_TO_R2
R1(config-if)# ip address 10.0.12.1 255.255.255.252
R1(config-if)# no shutdown
R1(config-if)# interface loopback 0
R1(config-if)# description ROUTER_ID
R1(config-if)# ip address 1.1.1.1 255.255.255.255
R1(config-if)# end
~~~

**② 인터페이스 설정 (R2)**

~~~
Router(config)# hostname R2
R2(config)# interface gigabitEthernet 0/0
R2(config-if)# ip address 10.0.12.2 255.255.255.252
R2(config-if)# no shutdown
R2(config-if)# interface gigabitEthernet 0/1
R2(config-if)# ip address 10.0.23.1 255.255.255.252
R2(config-if)# no shutdown
R2(config-if)# interface loopback 0
R2(config-if)# ip address 2.2.2.2 255.255.255.255
R2(config-if)# end
~~~

**③ 인터페이스 설정 (R3)**

~~~
Router(config)# hostname R3
R3(config)# interface gigabitEthernet 0/0
R3(config-if)# ip address 10.0.23.2 255.255.255.252
R3(config-if)# no shutdown
R3(config-if)# interface gigabitEthernet 0/1
R3(config-if)# ip address 192.168.30.1 255.255.255.0
R3(config-if)# no shutdown
R3(config-if)# interface loopback 0
R3(config-if)# ip address 3.3.3.3 255.255.255.255
R3(config-if)# end
~~~

> 💡 Loopback은 케이블이 필요 없는 **가상 포트**라서 shutdown하지 않는 한 항상 up → Router ID · 관리 주소로 쓰기 좋다

**④ OSPF 켜기 전에 바로 옆끼리 먼저 확인**

~~~
R1# show ip interface brief      ! 전부 up/up 인지
R1# ping 10.0.12.2               ! R1 → R2
R2# ping 10.0.23.2               ! R2 → R3
~~~

> ⚠️ 여기서 실패하면 OSPF 문제가 아니다. **주소 · 마스크 · 케이블 · no shutdown**부터 고친다 (4장에서 배운 "가까운 곳부터")

**⑤ OSPF 설정**

~~~
R1(config)# router ospf 10
R1(config-router)# router-id 1.1.1.1
R1(config-router)# network 192.168.10.0 0.0.0.255 area 0
R1(config-router)# network 10.0.12.0 0.0.0.3 area 0
R1(config-router)# network 1.1.1.1 0.0.0.0 area 0
R1(config-router)# passive-interface gigabitEthernet 0/0
~~~

~~~
R2(config)# router ospf 10
R2(config-router)# router-id 2.2.2.2
R2(config-router)# network 10.0.12.0 0.0.0.3 area 0
R2(config-router)# network 10.0.23.0 0.0.0.3 area 0
R2(config-router)# network 2.2.2.2 0.0.0.0 area 0
~~~

~~~
R3(config)# router ospf 10
R3(config-router)# router-id 3.3.3.3
R3(config-router)# network 10.0.23.0 0.0.0.3 area 0
R3(config-router)# network 192.168.30.0 0.0.0.255 area 0
R3(config-router)# network 3.3.3.3 0.0.0.0 area 0
R3(config-router)# passive-interface gigabitEthernet 0/1
~~~

> 💡 R1 G0/0, R3 G0/1은 **PC 쪽 LAN이라 Passive**. R2는 두 포트 모두 라우터와 연결돼 있어서 Passive를 걸면 안 된다

**⑥ PC 설정**

| PC | IP | Mask | Gateway |
|---|---|---|---|
| PC-A | 192.168.10.10 | 255.255.255.0 | 192.168.10.1 |
| PC-C | 192.168.30.10 | 255.255.255.0 | 192.168.30.1 |

**⑦ 검증 체크리스트**

- [ ] show ip ospf neighbor → R1: 이웃 1개(R2), R2: 2개(R1, R3), R3: 1개(R2), 상태 **FULL**
- [ ] show ip ospf interface brief → 각 포트가 Area 0, Cost 1
- [ ] R1 show ip route ospf → **O** 로 10.0.23.0/30, 192.168.30.0/24, 2.2.2.2/32, 3.3.3.3/32
- [ ] R3 show ip route ospf → **O** 로 10.0.12.0/30, 192.168.10.0/24, 1.1.1.1/32, 2.2.2.2/32
- [ ] PC-A → ping 192.168.10.1 → ping 192.168.30.1 → ping 192.168.30.10 (가까운 곳부터)
- [ ] PC-A → tracert 192.168.30.10 → R1 → R2 → R3 순서로 지나감
- [ ] show ip ospf database → 세 라우터가 같은 Router LSA 목록을 가짐
- [ ] copy running-config startup-config 로 저장

> 🍼 4장과 비교 포인트 — **돌아오는 길(응답 경로)을 따로 넣지 않았는데도** ping이 된다. R3도 OSPF로 192.168.10.0을 배웠기 때문

📝 **실습 후 채우기**: (neighbor 출력, route 출력, 막혔던 부분)

### 실습 2 — 길이 두 개일 때, 하나가 끊기면?

**① R1–R3 직통 링크 추가 (10.0.13.0/30)**

~~~
R1(config)# interface gigabitEthernet 0/2
R1(config-if)# description DIRECT_TO_R3
R1(config-if)# ip address 10.0.13.1 255.255.255.252
R1(config-if)# no shutdown
R1(config-if)# router ospf 10
R1(config-router)# network 10.0.13.0 0.0.0.3 area 0
~~~

~~~
R3(config)# interface gigabitEthernet 0/2
R3(config-if)# description DIRECT_TO_R1
R3(config-if)# ip address 10.0.13.2 255.255.255.252
R3(config-if)# no shutdown
R3(config-if)# router ospf 10
R3(config-router)# network 10.0.13.0 0.0.0.3 area 0
~~~

**② 어느 길을 고르나**

~~~
R1# show ip ospf neighbor          ! R3가 새 이웃으로 보이는지
R1# show ip route 192.168.30.0
R1# traceroute 192.168.30.10
~~~

예상: Cost 합계가 더 작은 **직통(G0/2)** 선택 → 7-3 표 참고

**③ 직통 링크 끊기**

~~~
R1(config)# interface gigabitEthernet 0/2
R1(config-if)# shutdown
~~~

**④ 우회로 확인**

~~~
R1# show ip ospf neighbor          ! R3 직통 이웃이 사라졌는지
R1# show ip route 192.168.30.0     ! 다음 홉이 10.0.12.2(R2)로 바뀌었는지
R1# traceroute 192.168.30.10
~~~

PC-A에서 ping 192.168.30.10 을 다시 → 바뀌는 순간 몇 개 손실될 수 있지만 **사람이 아무것도 안 해도** 복구된다

~~~mermaid
flowchart LR
subgraph 평소
A1[R1] -->|직통 Cost 2| C1[R3 LAN]
end
subgraph 직통 장애 후
A2[R1] -->|1| B2[R2] -->|1| C2[R3] -->|1| D2[R3 LAN]
end
~~~

**⑤ 복구** → G0/2에서 no shutdown → 다시 직통 경로로 돌아오는지 확인

- [ ] 평소엔 직통, 끊으면 R2 경유, 살리면 다시 직통 — 세 번 다 확인

📝 **실습 후 채우기**: (장애 전후 show ip route 비교, ping 손실 개수)

### 실습 3 — Cost로 일부러 길 바꾸기

직통 링크가 살아 있는 상태에서 **R2를 거치는 길을 쓰도록** 만든다.

~~~
R1# show ip ospf interface gigabitEthernet 0/2   ! 바꾸기 전 Cost 기록
R1# show ip route 192.168.30.0                   ! 바꾸기 전 다음 홉 기록
~~~

~~~
R1(config)# interface gigabitEthernet 0/2
R1(config-if)# ip ospf cost 50
~~~

~~~
R3(config)# interface gigabitEthernet 0/2
R3(config-if)# ip ospf cost 50       ! 돌아오는 방향도 같이
~~~

~~~
R1# show ip route 192.168.30.0
R1# traceroute 192.168.30.10
R3# show ip route 192.168.10.0
~~~

예상: 직통 51 vs R2 경유 3 → **R2 경유 선택** (양방향 모두)

되돌리기: 양쪽 G0/2에서 no ip ospf cost → 직통으로 돌아오는지 확인

- [ ] Cost 변경 전 · 후 · 원복 세 번 다 확인
- [ ] R1 방향과 R3 방향 **둘 다** 확인 (한쪽만 바꾸면 가는 길과 오는 길이 달라진다)

📝 **실습 후 채우기**:

---

<details>
<summary>🔬 <b>심화</b> — 13. 인터넷 가는 기본 경로를 OSPF로 나눠 주기 (펼쳐 보기)</summary>

## 🔬 13. Default Route 광고

내부 라우터들이 인터넷 경로를 전부 알 필요 없이, 출구 라우터(R1)가 "모르는 건 나한테 보내"라고 OSPF로 알려 주게 한다.

~~~
R1(config)# ip route 0.0.0.0 0.0.0.0 <ISP쪽-다음홉>
R1(config)# router ospf 10
R1(config-router)# default-information originate
~~~

- R1 라우팅 테이블에 **기본 경로가 실제로 있을 때만** OSPF로 광고한다
- 다른 라우터에는 이렇게 보인다 → O*E2 0.0.0.0/0 [110/1] via 10.0.12.1 (E2 = OSPF 밖에서 들어온 경로)

> ⚠️ default-information originate **always** 는 R1에 기본 경로가 없어도 광고한다. 진짜 출구가 없는데 광고하면 내부 패킷이 R1으로 몰려와서 **버려진다**. 꼭 필요한 경우만 쓴다

</details>

---

## 🟢 14. 트러블슈팅

### 14-1. 확인 순서 (아래층부터 위로)

1. 포트가 **up/up** 인가 → show ip interface brief
2. 바로 옆 라우터 IP로 **ping** 되는가
3. 양쪽이 **같은 서브넷**인가
4. 그 포트에서 **OSPF가 켜졌나** → show ip ospf interface brief
5. **Area 번호**가 같은가
6. 실수로 **Passive** 걸지 않았나 → show ip protocols
7. **Hello/Dead · Network Type** 이 같은가
8. **Router ID 중복**은 없나
9. Neighbor가 **어느 단계에서 멈췄나** → show ip ospf neighbor
10. 지도책(LSDB)에 목적지 정보가 있나 → show ip ospf database
11. 라우팅 테이블에 **O 경로가 설치**됐나
12. AD가 더 낮은 경로(정적 1)나 **더 긴 Prefix** 경로가 이기고 있지 않나
13. **돌아오는 길**도 있나 (4장 교훈!)

### 14-2. 증상별 원인

| 증상 | 의심할 것 | 확인 | 해결 |
|---|---|---|---|
| 이웃이 아예 안 보임 | 포트 down, 서브넷 · Area · Timer 불일치, Passive | show ip interface brief, show ip ospf interface | 포트 · OSPF 설정 맞추기 |
| INIT에 멈춤 | 내 Hello는 상대에게 안 가고, 상대 것만 옴 (한쪽 방향 차단) | 양방향 ACL, 포트 상태 | 프로토콜 89 양방향 허용 |
| EXSTART · EXCHANGE에 멈춤 | 양쪽 **MTU** 다름 | show interfaces | MTU 맞추기 |
| FULL인데 경로가 없음 | network 누락, LSDB에 없음, 더 좋은 경로가 이김 | show ip ospf database, show ip route | 광고 범위 · 경로 선택 기준 확인 |
| PC 쪽 LAN이 광고 안 됨 | LAN 포트가 OSPF에 포함 안 됨 | show ip protocols, show ip ospf interface brief | network 또는 ip ospf 추가 |
| PC 쪽으로 Hello가 나감 | Passive 안 걸음 | show ip protocols | 사용자 LAN Passive |
| 예상과 다른 길로 감 | Cost · Reference Bandwidth가 라우터마다 다름 | show ip ospf interface, show ip route | 전체 Cost 기준 통일 |
| 기본 경로가 안 퍼짐 | 출구 라우터에 기본 경로 없음, originate 누락 | 출구 라우터 show ip route, show run | 기본 경로 · 광고 설정 확인 |

### 14-3. 설정 한 번에 보기

~~~
R1# show running-config | section router ospf
R1# show running-config interface gigabitEthernet 0/1
~~~

> 💡 Packet Tracer · IOS 버전에 따라 | section 같은 필터가 안 될 수 있다. 그럴 땐 show running-config 전체를 본다

### 14-4. debug는 마지막에

~~~
R1# debug ip ospf adj     ! 이웃 맺는 과정 실시간 보기
R1# undebug all           ! 반드시 끄기
~~~

> ⚠️ debug는 메시지가 쏟아지고 CPU를 많이 쓴다. **show 명령으로 먼저** 보고, 정말 필요할 때만 잠깐 켠다

---

## 🟢 15. 실무에서 지킬 습관

- **Router ID는 직접 지정**하고 주소 관리 문서에 적어 둔다 (중복 방지)
- **라우터끼리 연결된 포트만** 이웃을 맺고, PC · 서버 LAN과 Loopback은 **Passive**
- 작은 네트워크는 **Area 0 하나**로 시작. Area를 늘리는 게 항상 좋은 설계는 아니다
- **기준 대역폭은 모든 라우터에 똑같이**, Cost를 바꿀 땐 **반대 방향 경로도** 같이 확인
- 설정 바꾸기 전 · 후로 **이웃 목록 · OSPF 포트 · Cost · LSDB · 라우팅 테이블 · traceroute · 장애 시 우회로**를 비교
- 이웃이 FULL이라고 끝이 아니다 → **실제 경로와 끝단 PC 간 통신**까지 확인

---

## 🟢 16. ✍️ 자기 점검 문제

**Q1.** OSPF는 TCP · UDP 몇 번 포트를 쓸까? 방화벽에서 무엇을 열어야 할까?

<details><summary>정답</summary>포트를 쓰지 않는다. IP 위에 바로 실리는 IP 프로토콜 89를 쓰므로, 방화벽 · ACL에서는 프로토콜 89를 허용해야 한다</details>

**Q2.** router-id를 안 넣었다. Loopback0 = 3.3.3.3, G0/1 = 192.168.30.1 이면 Router ID는?

<details><summary>정답</summary>3.3.3.3. 직접 지정이 없으면 물리 포트보다 Loopback이 우선이다 (물리 포트 IP가 더 커도)</details>

**Q3.** 10.0.12.0/30 네트워크에 걸리는 포트에서 OSPF를 켜려면 network 명령의 Wildcard는?

<details><summary>정답</summary>255.255.255.255 − 255.255.255.252 = 0.0.0.3 → network 10.0.12.0 0.0.0.3 area 0</details>

**Q4.** show ip ospf neighbor에서 상대가 계속 INIT로 보인다. 무슨 뜻일까?

<details><summary>정답</summary>상대 Hello는 내게 오는데, 상대는 아직 내 Hello를 못 받아 이웃 목록에 내 Router ID가 없다는 뜻. 한쪽 방향 통신이 막혔을 가능성(ACL 등)을 확인한다</details>

**Q5.** 실습 2에서 Cost가 모두 1일 때 R1 → 192.168.30.0/24의 직통 경로와 R2 경유 경로 Cost 합계는? R1 G0/2에 cost 50을 주면?

<details><summary>정답</summary>직통 = R1 G0/2(1) + R3 G0/1(1) = 2, R2 경유 = 1 + 1 + 1 = 3 → 직통 선택. Cost 50을 주면 직통 = 51 → R2 경유(3) 선택</details>

**Q6.** R1 G0/0에 Passive를 걸면 LAN 10(192.168.10.0/24)은 다른 라우터에게 안 알려질까?

<details><summary>정답</summary>알려진다. Passive는 그 포트에서 Hello와 이웃 맺기만 멈추고, 그 네트워크 광고는 계속한다</details>

**Q7.** 🔬 1G 링크와 10G 링크가 둘 다 Cost 1로 보인다. 어떻게 구분하게 할까?

<details><summary>정답</summary>auto-cost reference-bandwidth 10000 처럼 기준 대역폭을 올린다(단위 Mbps). OSPF 안의 모든 라우터에 같은 값을 넣어야 한다</details>

**Q8.** 🔬 R1은 router ospf 10, R2는 router ospf 20 으로 설정했다. 이웃이 될 수 있을까?

<details><summary>정답</summary>될 수 있다. 프로세스 번호는 라우터 내부에서만 쓰는 값이다. 반면 Area 번호는 같아야 한다</details>

**Q9.** 🔬 이웃은 FULL인데 특정 네트워크가 라우팅 테이블에 O로 안 보인다. 무엇을 확인할까?

<details><summary>정답</summary>① 상대가 그 네트워크를 network로 광고했는지 ② LSDB에 정보가 있는지 ③ 같은 목적지로 AD가 더 낮은 경로(예: 정적 경로 AD 1)가 이미 있어서 그게 설치된 건 아닌지</details>

**Q10.** 🔬 DR이 이미 정해진 스위치에 Priority 255인 라우터를 새로 연결했다. DR이 바뀔까?

<details><summary>정답</summary>바로 바뀌지 않는다. DR 선출은 선점하지 않는다(Non-Preemptive). 기존 DR이 사라지거나 이웃 관계가 다시 맺어질 때 반영된다</details>

---

## 🟢 17. 배운 점 / 개선할 점

- 정적 라우팅은 **"모르는 곳"을 적는 일**, OSPF는 **"내가 가진 것"만 선언하는 일**이라는 차이가 가장 크게 와닿았다
- 4장에서 고생한 **돌아오는 길 누락** 문제가 OSPF에서는 양쪽이 서로 광고하므로 자연스럽게 해결된다
- 이웃 상태(INIT, EXSTART …)가 **어느 단계에서 멈췄는지**가 곧 장애 힌트라는 점 → 4장의 "구간별 ping"과 같은 사고방식
- 다음 단계: 실습 1~3을 Packet Tracer로 직접 해 보고 출력 붙이기, 4장 GNS3 토폴로지를 정적 경로 대신 OSPF로 다시 구성해 보기

📝 **실습 후 채우기**: (실제로 막혔던 부분과 해결 과정)

## 🟢 18. 경력기술서용 메모 (내 역할 / 결과 / 수치)

> 📝 실습을 마친 뒤 실제 수치로 고쳐 쓴다

- Packet Tracer에서 **라우터 3대 · 네트워크 6개(LAN 2 · 링크 3 · Loopback)** Single-Area OSPF 구성, 정적 경로 없이 끝단 PC 간 통신 검증
- 이중 경로 환경에서 **링크 장애 시 자동 우회 · 복구**와 **Cost 조정에 따른 경로 변경**을 양방향으로 확인
- Passive Interface · Router ID 고정 등 운영 기본 원칙을 적용하고, Neighbor 상태 기반 트러블슈팅 절차 정리

---

## ➡️ 다음 장 예고

OSPF는 **한 회사 안**에서 빠르게 최단 경로를 찾는 데 좋다. 하지만 **회사와 회사, ISP와 ISP 사이**에서는 "가장 싼 길"보다 계약 · 정책이 더 중요하다. 다음 장(6장)은 조직(AS) 사이에서 경로를 주고받는 **BGP** — AS · ASN, eBGP/iBGP, TCP 179 이웃, Next Hop, Path Attribute, Best Path, OSPF와 BGP의 역할 분담, 계층형 Enterprise 설계.
