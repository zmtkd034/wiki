# 🧪 [실습] GNS3로 OSPF + eBGP/iBGP 구성하기 — AS100 ↔ AS200 ↔ AS300

> GNS3에서 직접 해 본 실습을 **이해 위주로** 다시 정리한 노트입니다. 명령어만 외우지 않고 "이 줄이 없으면 무엇이 깨지나"를 기준으로 설명합니다. 개념은 [16-강의-6장-bgp와-enterprise-network-설계.md](./16-강의-6장-bgp와-enterprise-network-설계.md), OSPF는 [14-강의-5장-ospf-동적-라우팅.md](./14-강의-5장-ospf-동적-라우팅.md)를 함께 보세요.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-10-30 |
| 🗂️ 분류 | Network |
| 🛠️ 사용 기술 | GNS3 · Cisco IOS (c3600) · Serial 링크 · Loopback · OSPF Area 0 · eBGP · iBGP Full Mesh · update-source · next-hop-self · network mask · ping source |
| ✍️ 한 줄 요약 | **AS200 안은 OSPF로 길을 깔고**, 그 위에서 **iBGP로 외부 경로를 공유**하고, **eBGP로 옆 회사(AS100, AS300)와 경로를 교환**해서 R1 ↔ R5 루프백끼리 통신시킨다 |
| ✅ 결과 | R1에서 `ping 5.5.5.5 source 1.1.1.1` → **성공률 100% (5/5), 왕복 120/123/128 ms** |
| 🔗 함께 보기 | [08-실습-gns3-ospf-nat-인터넷-연결.md](./08-실습-gns3-ospf-nat-인터넷-연결.md) · [17-실습-트러블슈팅-모음.md](./17-실습-트러블슈팅-모음.md) |

---

## 🧭 처음 읽는다면 (비전공자 가이드)

이 실습은 **회사 세 곳이 서로 물건(경로)을 주고받는 이야기**로 보면 쉽다.

| 네트워크 단어 | 비유 | 이 실습에서 |
|---|---|---|
| AS | 회사 하나 | AS100(R1), AS200(R2·R3·R4), AS300(R5) |
| OSPF | 회사 **안** 도로 지도 | AS200 안에서 R2·R3·R4가 서로의 위치(루프백)를 앎 |
| eBGP | **다른 회사와의** 계약 창구 | R1↔R2, R4↔R5 |
| iBGP | **같은 회사 지점끼리** 받은 정보 공유 | R2·R3·R4 서로 |
| Loopback | 절대 안 꺼지는 대표 전화번호 | 1.1.1.1 ~ 5.5.5.5 |
| next-hop-self | "그 물건은 **나한테** 주면 내가 전달할게" | R2, R4가 내부 지점에게 알릴 때 |

**🟢 1회독:** 1 → 2 → 3 → 4 → 5-1~5-4 → 6 → 9 → 11
**🔬 2회독:** 5-5 · 7 · 8 · 10(문제)

---

## 🎯 학습 목표 체크리스트

- [ ] IP를 라우터 번호 규칙(`11.1.XY.Z`)으로 빠르게 넣을 수 있다
- [ ] OSPF를 **AS200 안에서만** 돌리는 이유를 말할 수 있다
- [ ] `remote-as` 숫자만 보고 eBGP인지 iBGP인지 구분할 수 있다
- [ ] `update-source lo0`과 `next-hop-self`가 **없으면 무엇이 깨지는지** 설명할 수 있다
- [ ] R3가 eBGP 이웃이 없는데도 BGP를 켜야 하는 이유를 말할 수 있다
- [ ] `ping 5.5.5.5`만 치면 왜 실패하고, `source 1.1.1.1`을 붙이면 왜 성공하는지 안다

---

## 🟢 1. 토폴로지

```
   AS100                    AS200 (ISP / Cloud Network)                    AS300
 ┌────────┐  11.1.12.0/24  ┌────────┐ 11.1.23.0/24 ┌────────┐ 11.1.34.0/24 ┌────────┐  11.1.45.0/24  ┌────────┐
 │   R1   │s1/0 ─── s1/0  │   R2   │s1/1 ── s1/1 │   R3   │s1/2 ── s1/2 │   R4   │s1/3 ─── s1/3  │   R5   │
 │lo0 1.1.1.1│   eBGP      │lo0 2.2.2.2│           │lo0 3.3.3.3│           │lo0 4.4.4.4│   eBGP      │lo0 5.5.5.5│
 └────────┘               └────────┘              └────────┘              └────────┘               └────────┘
                               └──────────── OSPF Area 0 + iBGP (Full Mesh) ────────────┘
```

### IP 규칙 — 외울 필요 없음

**마지막 자리 = 라우터 번호.** 네트워크 `11.1.XY.0`은 "RX와 RY 사이 링크"라는 뜻이다.

| 링크 | 라우터 / 인터페이스 | IP |
|---|---|---|
| 11.1.12.0/24 | R1 s1/0 / R2 s1/0 | 11.1.12.**1** / 11.1.12.**2** |
| 11.1.23.0/24 | R2 s1/1 / R3 s1/1 | 11.1.23.**2** / 11.1.23.**3** |
| 11.1.34.0/24 | R3 s1/2 / R4 s1/2 | 11.1.34.**3** / 11.1.34.**4** |
| 11.1.45.0/24 | R4 s1/3 / R5 s1/3 | 11.1.45.**4** / 11.1.45.**5** |
| Loopback | R1~R5 lo0 | 1.1.1.1 ~ 5.5.5.5 (/24) |

---

## 🟢 2. 왜 3단계(IP → OSPF → BGP)로 나누나

**앞 단계가 안 되면 뒤 단계는 절대 안 된다.** 순서 자체가 시험 포인트다.

| 단계 | 하는 일 | 이게 없으면 |
|---|---|---|
| ① IP | 옆 라우터와 직접 통신 | 아무것도 안 됨 |
| ② OSPF (AS200) | R2·R3·R4가 서로의 **루프백**까지 가는 길을 앎 | iBGP가 루프백끼리 연결을 못 맺음 (iBGP는 OSPF 위에 올라탐) |
| ③ BGP | 회사끼리 1.1.1.0, 5.5.5.0 같은 경로를 주고받음 | R1은 5.5.5.5가 어디 있는지 모름 |

> 💡 IP만 넣은 상태에서는 **직접 연결된 구간만** 통신된다. R1의 라우팅 테이블에는 C(connected) 경로 2개뿐이다.

---

## 🟢 3. 1단계 — IP 설정

```
R1)
conf t
int lo0
 ip add 1.1.1.1 255.255.255.0
int s1/0
 ip add 11.1.12.1 255.255.255.0
 no sh

R2)
conf t
int lo0
 ip add 2.2.2.2 255.255.255.0
int s1/0
 ip add 11.1.12.2 255.255.255.0
 no sh
int s1/1
 ip add 11.1.23.2 255.255.255.0
 no sh

R3)
conf t
int lo0
 ip add 3.3.3.3 255.255.255.0
int s1/1
 ip add 11.1.23.3 255.255.255.0
 no sh
int s1/2
 ip add 11.1.34.3 255.255.255.0
 no sh

R4)
conf t
int lo0
 ip add 4.4.4.4 255.255.255.0
int s1/2
 ip add 11.1.34.4 255.255.255.0
 no sh
int s1/3
 ip add 11.1.45.4 255.255.255.0
 no sh

R5)
conf t
int lo0
 ip add 5.5.5.5 255.255.255.0
int s1/3
 ip add 11.1.45.5 255.255.255.0
 no sh
```

**검증:** `show ip int brief` → 설정한 인터페이스가 **up / up**. 옆 라우터로 `ping` (예: R1에서 `ping 11.1.12.2`).

> ⚠️ 물리 인터페이스는 기본이 꺼짐(administratively down)이라 `no shutdown`이 필수. 루프백은 만들면 바로 켜진다.

---

## 🟢 4. 2단계 — OSPF (AS200 안에서만)

```
R2)
router ospf 1
 network 2.2.2.0 0.0.0.255 area 0
 network 11.1.23.0 0.0.0.255 area 0

R3)
router ospf 1
 network 3.3.3.0 0.0.0.255 area 0
 network 11.1.23.0 0.0.0.255 area 0
 network 11.1.34.0 0.0.0.255 area 0

R4)
router ospf 1
 network 4.4.4.0 0.0.0.255 area 0
 network 11.1.34.0 0.0.0.255 area 0
```

| 포인트 | 설명 |
|---|---|
| `router ospf 1` | 1은 **이 라우터 안에서만 쓰는 프로세스 번호**. 이웃과 달라도 됨 (BGP의 AS 번호와 다름!) |
| `0.0.0.255` | 와일드카드 마스크 = 서브넷 마스크를 뒤집은 것. 메모에 /24라고 적어도 **입력은 반드시 와일드카드 + area** |
| R1, R5에는 OSPF 없음 | 다른 회사다. 회사 사이는 BGP로 연결 |
| 11.1.12.0, 11.1.45.0을 일부러 안 넣음 | 회사 경계 링크라서 사내 지도(OSPF)에 넣지 않음. 이 때문에 5-3의 next-hop-self가 필요해진다 |

**검증 (실제 결과):** R2에서 `show ip route ospf`

```
O   3.3.3.3 [110/65] via 11.1.23.3, Serial1/1
O   4.4.4.4 [110/129] via 11.1.23.3, Serial1/1
O   11.1.34.0 [110/128] via 11.1.23.3, Serial1/1
```

- 경로 앞 **O** = OSPF로 배운 경로, `[110/65]` = [AD / 비용]
- R3 이웃 확인: `show ip ospf neighbor` → 2.2.2.2, 4.4.4.4 둘 다 **FULL**
- 루프백끼리 확인: R2에서 `ping 4.4.4.4 source 2.2.2.2`

> ❓ **루프백을 /24로 설정했는데 왜 /32로 보이지?** OSPF는 루프백 인터페이스를 기본으로 **호스트 경로(/32)** 로 광고한다. 정상이다. (/24로 보이게 하려면 루프백에 `ip ospf network point-to-point`)

---

## 🟢 5. 3단계 — BGP

```
R1)
router bgp 100
 neighbor 11.1.12.2 remote-as 200
 network 1.1.1.0 mask 255.255.255.0

R2)
router bgp 200
 neighbor 11.1.12.1 remote-as 100
 neighbor 3.3.3.3 remote-as 200
 neighbor 3.3.3.3 update-source lo0
 neighbor 3.3.3.3 next-hop-self
 neighbor 4.4.4.4 remote-as 200
 neighbor 4.4.4.4 update-source lo0
 neighbor 4.4.4.4 next-hop-self

R3)
router bgp 200
 neighbor 2.2.2.2 remote-as 200
 neighbor 2.2.2.2 update-source lo0
 neighbor 4.4.4.4 remote-as 200
 neighbor 4.4.4.4 update-source lo0

R4)
router bgp 200
 neighbor 11.1.45.5 remote-as 300
 neighbor 2.2.2.2 remote-as 200
 neighbor 2.2.2.2 update-source lo0
 neighbor 2.2.2.2 next-hop-self
 neighbor 3.3.3.3 remote-as 200
 neighbor 3.3.3.3 update-source lo0
 neighbor 3.3.3.3 next-hop-self

R5)
router bgp 300
 neighbor 11.1.45.4 remote-as 200
 network 5.5.5.0 mask 255.255.255.0
```

### 5-1. eBGP / iBGP 구분법 — remote-as 숫자 하나만 보면 된다

| 내 AS | 이웃의 remote-as | 종류 | 이웃 주소로 쓰는 것 |
|---|---|---|---|
| 200 | 100 또는 300 (다름) | **eBGP** | 직접 연결된 링크 IP (11.1.12.1 등) |
| 200 | 200 (같음) | **iBGP** | 상대 **루프백** (2.2.2.2 등) |

### 5-2. `update-source lo0` — 없으면?

R2가 "3.3.3.3과 iBGP 하자"고 연락할 때, 출발지를 따로 안 정하면 **나가는 인터페이스 IP(11.1.23.2)** 로 보낸다.
그런데 R3는 "나는 **2.2.2.2**랑 계약했는데?" → 모르는 번호라서 거절 → 이웃이 **Active/Idle**에서 멈춤.

👉 **iBGP를 루프백으로 맺으면 양쪽 모두 `update-source lo0` 필수.** 루프백을 쓰는 이유: 물리 링크 하나가 끊겨도 OSPF가 다른 길을 찾아주면 세션이 유지된다.

### 5-3. `next-hop-self` — 없으면?

R1이 1.1.1.0을 R2에게 광고할 때 꼬리표 **NEXT_HOP = 11.1.12.1** 이 붙는다.
eBGP에서 받은 경로를 iBGP로 넘길 때 **NEXT_HOP은 기본적으로 바뀌지 않는다.** 그래서 R4는 "1.1.1.0은 11.1.12.1로 보내라"를 받는데, 11.1.12.0은 OSPF에 안 넣었으니 R4는 그 주소로 가는 길을 모른다 → **경로가 있어도 못 씀** (`show ip bgp`에서 `>` 표시가 안 붙음).

👉 R2·R4가 iBGP 이웃에게 `next-hop-self`로 "NEXT_HOP은 **나(내 루프백)** 로 해" → R4는 2.2.2.2를 OSPF로 아니까 사용 가능.

> 💡 해결법은 2가지: ① `next-hop-self` ② 경계 링크(11.1.12.0)도 OSPF에 넣기. 실무·시험에서는 ①이 표준.

### 5-4. R3는 eBGP 이웃도 없는데 왜 BGP를 켜나 ⭐

R1 → R5 패킷은 **반드시 R3를 지나간다.** R3가 5.5.5.0을 모르면 R3에서 버려진다 (R3 라우팅 테이블엔 OSPF 내부 경로뿐).
그래서 R3도 iBGP에 참여해서 1.1.1.0, 5.5.5.0을 배워야 한다.

토폴로지 그림에서 iBGP 박스가 R2~R4만 잇는 것처럼 보여도, **트래픽이 지나가는 모든 내부 라우터는 경로를 알아야 한다.**

### 5-5. 🔬 `network` 명령 — "창고에 실제 있는 것만"

BGP의 `network 1.1.1.0 mask 255.255.255.0`은 **라우팅 테이블에 똑같은 prefix와 mask가 있을 때만** 광고된다. lo0이 1.1.1.1/24라서 C 1.1.1.0/24가 있으므로 정확히 일치 → 광고됨.

| | OSPF `network` | BGP `network` |
|---|---|---|
| 뜻 | 이 대역의 **인터페이스에서 OSPF 켜기** | 이 **경로를 광고** |
| 마스크 | 와일드카드 (0.0.0.255) | 서브넷 마스크 (255.255.255.0), `mask` 키워드 |
| 테이블 일치 필요 | 아님 | **정확히 일치해야** 함 |

---

## 🟢 6. 검증

| 명령 | 어디서 | 정상 결과 |
|---|---|---|
| `show ip bgp summary` | 모든 라우터 | 이웃마다 맨 오른쪽(State/PfxRcd)에 **숫자** (Idle/Active는 실패) |
| `show ip bgp` | R2~R4 | 1.1.1.0, 5.5.5.0 앞에 `*>` (유효 + 최적) |
| `show ip route bgp` | R1 | `B 5.5.5.0 [20/0] via 11.1.12.2` |
| `ping 5.5.5.5 source 1.1.1.1` | R1 | `!!!!!` |

### 6-1. 왜 `source 1.1.1.1`을 붙여야 하나 ⭐

`ping 5.5.5.5`만 치면 출발지는 나가는 인터페이스 IP **11.1.12.1** 이 된다.
요청은 R5까지 가지만, R5는 **11.1.12.0으로 돌아가는 길을 모른다** (BGP로 광고한 건 1.1.1.0뿐). → 응답이 못 돌아와서 `.....`

👉 **통신은 왕복이다. 갈 길 + 돌아올 길 둘 다 있어야 한다.**

> 🔎 숫자 보는 법: BGP 경로의 AD — eBGP **20**, iBGP **200**, OSPF **110**.

---

## 🔬 7. 패킷 따라가기 — R1 → 5.5.5.5

| 순서 | 장비 | 무엇을 보고 | 어디로 |
|---|---|---|---|
| 1 | R1 | `B 5.5.5.0 via 11.1.12.2` (eBGP) | R2 |
| 2 | R2 | `B 5.5.5.0 via 4.4.4.4` (iBGP, next-hop-self 덕분) → 4.4.4.4는 OSPF로 R3 방향 | R3 |
| 3 | R3 | `B 5.5.5.0 via 4.4.4.4` (iBGP로 배움) | R4 |
| 4 | R4 | `B 5.5.5.0 via 11.1.45.5` (eBGP) | R5 |
| 5 | R5 | 5.5.5.5는 내 루프백 → 응답 생성, 같은 방식으로 역방향 | R4 → … → R1 |

---

## 🔬 8. 심화 — iBGP는 왜 Full Mesh인가

**iBGP 규칙: iBGP로 받은 경로는 다른 iBGP 이웃에게 다시 전달하지 않는다** (같은 회사 안에서 루프를 막기 위해).
그래서 R2가 받은 1.1.1.0을 R3에게 전달하려면 R2-R3이 **직접** iBGP를 맺어야 한다 → R2·R3·R4가 서로 다 연결 = **Full Mesh** (3대면 세션 3개, n대면 n(n-1)/2개).

라우터가 많아지면 세션이 폭증해서 실무에서는 **Route Reflector**로 줄인다 (시험에 이름 정도 나올 수 있음).

---

## 🛠️ 9. 트러블슈팅

| 증상 | 원인 | 해결 |
|---|---|---|
| 인터페이스 down | `no shutdown` 빠짐 | 인터페이스에서 `no sh` |
| OSPF 이웃 안 보임 | network 문에 오타, /24로 입력 | `show run \| section ospf`로 확인, 와일드카드로 |
| BGP 이웃 Idle/Active | iBGP에 update-source 빠짐 / 루프백 경로 없음(OSPF 문제) / remote-as 오타 | 루프백끼리 ping 먼저 → update-source 확인 |
| `show ip bgp`에 경로는 있는데 `>` 없음 | NEXT_HOP에 갈 수 없음 | iBGP 이웃에 `next-hop-self` |
| R2·R4는 되는데 R1↔R5가 안 됨 | R3에 BGP 경로 없음 | R3도 iBGP 참여 |
| `ping 5.5.5.5`만 실패 | 출발지 11.1.12.1의 복귀 경로 없음 | `ping 5.5.5.5 source 1.1.1.1` |
| 재부팅하니 설정 사라짐 | 저장 안 함 | `wr` (= copy run start) |
| 설정 직후 안 됨 | BGP는 느림 | 30초~1분 기다리기 |

---

## 📝 10. 시험 대비 문제

**Q1.** R2의 `neighbor 11.1.12.1 remote-as 100`과 `neighbor 3.3.3.3 remote-as 200`은 각각 eBGP인가 iBGP인가?
<details><summary>정답</summary>앞은 eBGP(내 AS 200 ≠ 100), 뒤는 iBGP(200 = 200).</details>

**Q2.** iBGP 이웃을 루프백으로 맺을 때 꼭 필요한 명령과 그 이유는?
<details><summary>정답</summary>`neighbor X update-source lo0`. 없으면 출발지가 물리 인터페이스 IP가 되어 상대가 설정한 이웃 주소(루프백)와 달라 세션이 안 맺어진다.</details>

**Q3.** `next-hop-self`를 빼면 R4의 `show ip bgp`에서 1.1.1.0은 어떻게 보이고 왜 그런가?
<details><summary>정답</summary>경로는 보이지만 NEXT_HOP이 11.1.12.1이고, R4는 그 주소로 가는 길을 몰라 최적(`>`)으로 선택되지 않는다. eBGP 경로를 iBGP로 넘길 때 NEXT_HOP이 바뀌지 않기 때문.</details>

**Q4.** R3에 BGP를 설정하지 않으면 어디서 무슨 일이 생기나?
<details><summary>정답</summary>R2·R4는 경로를 알지만 패킷이 지나가는 R3가 1.1.1.0/5.5.5.0을 몰라 R3에서 버려진다.</details>

**Q5.** `ping 5.5.5.5`는 실패하고 `ping 5.5.5.5 source 1.1.1.1`은 성공한다. 이유는?
<details><summary>정답</summary>기본 출발지 11.1.12.1은 BGP로 광고되지 않아 R5가 응답을 돌려보낼 길이 없다. 1.1.1.0은 광고되어 있어 왕복이 된다.</details>

**Q6.** OSPF에 11.1.12.0과 11.1.45.0을 넣지 않은 이유는?
<details><summary>정답</summary>다른 AS와 맞닿은 경계 링크라서. 회사 내부 지도(IGP)에는 내부 망만 넣고, 회사 사이는 BGP로 다룬다.</details>

**Q7.** `router ospf 1`의 1과 `router bgp 200`의 200의 차이는?
<details><summary>정답</summary>OSPF의 1은 라우터 내부 프로세스 번호(이웃과 달라도 됨). BGP의 200은 AS 번호(소속 회사를 나타내며 이웃이 remote-as로 맞춰야 함).</details>

**Q8.** BGP `network 1.1.1.0 mask 255.255.255.0`이 광고되는 조건은?
<details><summary>정답</summary>라우팅 테이블에 1.1.1.0/24가 정확히 같은 prefix·mask로 있어야 한다(여기선 lo0의 connected 경로).</details>

**Q9.** iBGP Full Mesh가 필요한 이유는?
<details><summary>정답</summary>iBGP로 받은 경로는 다른 iBGP 이웃에게 전달하지 않는 규칙(루프 방지) 때문에, 모든 iBGP 라우터가 서로 직접 세션을 맺어야 한다.</details>

**Q10.** eBGP, iBGP, OSPF의 AD 값은?
<details><summary>정답</summary>eBGP 20, OSPF 110, iBGP 200.</details>

---

## ✅ 11. 한 장 요약

```
순서:  IP(no sh) → OSPF(AS 안만, 루프백 포함) → BGP
eBGP:  remote-as 다름, 링크 IP로 이웃
iBGP:  remote-as 같음, 루프백으로 이웃 + update-source lo0
경계:  eBGP 받은 걸 iBGP로 넘기는 라우터는 next-hop-self
경유:  트래픽이 지나가는 내부 라우터(R3)도 BGP 경로 필요
광고:  network X mask Y (테이블에 정확히 있어야)
확인:  show ip bgp summary → show ip bgp → ping 목적지 source 내루프백
저장:  wr
```

---

## 📝 실습 후 채우기

- 결과: R1 `ping 5.5.5.5 source 1.1.1.1` → `!!!!!` Success rate 100% (5/5), round-trip 120/123/128 ms
- 막혔던 곳: 
- `show ip bgp` 출력 메모: 

## 7. 경력기술서용 메모

GNS3에서 3개 AS(5대 라우터) 토폴로지를 구성하여, AS 내부는 OSPF Area 0, AS 내부 경로 공유는 루프백 기반 iBGP Full Mesh(update-source, next-hop-self), AS 간은 eBGP로 설계·구축하고 엔드투엔드 통신(손실 0%)을 검증함.
