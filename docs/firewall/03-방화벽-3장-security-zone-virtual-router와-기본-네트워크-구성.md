# 🔥 [AI 이용한 강력 방화벽 · 3장] Security Zone, Virtual Router와 기본 네트워크 구성 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 **3장**. 2장에서 관리 경로(Management)를 만들었다면, 이번엔 **사용자 트래픽이 다니는 데이터 경로**(ethernet1/1~1/3 · Zone · Virtual Router · Default Route)를 만듭니다.
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다(강의 슬라이드 제외). 💡 표시는 네트워크 과목 · 네트워크 보안 과목과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | Layer3 · Layer2 · Virtual Wire · Tap Interface · Security Zone(Z-UNTRUST · Z-TRUST · Z-DMZ) · Virtual Router(VR-LAB) · Connected/Static Route · Default Route · Interface Management Profile(PING-ONLY) · VPCS · show routing route/fib · test routing fib-lookup · show arp all |
| ✍️ 한 줄 요약 | 데이터 인터페이스를 **Layer3 + IP + Zone + Virtual Router**에 연결하고 **Default Route(0.0.0.0/0 → 10.0.0.1)** 를 넣는다. **Management Gateway ≠ Data Default Route**, **Gateway Ping(방화벽 자신 → Interface Mgmt Profile) ≠ Transit 트래픽(Zone 간 → Security Policy)**, **Route가 있다 ≠ 허용된다**. 이 장에선 Zone 간 통신이 **막히는 게 정상**(Interzone 기본 차단) |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [02-방화벽-2장-gns3-기반-palo-alto-vm-series-초기-구축.md](./02-방화벽-2장-gns3-기반-palo-alto-vm-series-초기-구축.md) · [../network/12-강의-4장-ipv4-서브네팅과-라우팅.md](../network/12-강의-4장-ipv4-서브네팅과-라우팅.md) (Static · Default Route) · [../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md](../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md) (3-Leg · Zone) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 방화벽 건물에 **출입문 3개**(ethernet1/1 외부 · 1/2 사무실 · 1/3 로비)를 달고, 각 문에 **구역 표지판(Zone)** 을 붙이고, 건물 안에 **길 안내 지도(Virtual Router)** 를 걸고, "모르는 곳은 정문 밖 큰길(Default Route)로"라고 적는 장이다. 아직 **"누가 어느 문을 지나도 되는지(Security Policy)"** 는 안 정했으니, 구역을 넘나드는 건 **다 막힌다**(정상).

- 🟢 **1회독**: 1 → 2 → 4 → 5 → 6 → 8 → 문제
- 🔬 **2회독**: 3 → 7 → 9(검증) → 10(장애)

## 🎯 학습 목표 체크리스트

- [ ] Management 경로와 Data 경로를 구분하고 서로 독립적으로 고장 날 수 있음을 설명할 수 있다
- [ ] Layer3 · Layer2 · Virtual Wire · Tap 인터페이스를 비교할 수 있다
- [ ] ethernet1/1~1/3에 Layer3 IP · Zone · Virtual Router를 CLI로 설정할 수 있다
- [ ] Zone 이름에 권한이 없음(TRUST라고 자동 허용 ❌)을 설명할 수 있다
- [ ] **Management Default Gateway와 Data Plane Default Route의 차이**를 설명할 수 있다
- [ ] Interface Management Profile이 왜 필요한지, Untrust에서 무엇을 막아야 하는지 말할 수 있다
- [ ] `show routing route` · `test routing fib-lookup` · `show arp all` 로 검증할 수 있다
- [ ] **Gateway Ping과 Transit 트래픽**, **Routing 결정과 Security 결정**을 구분할 수 있다

---

## 🟢 1. 관리 경로 vs 데이터 경로 ⭐

| | **Management Interface** | **Data Interface** |
|---|---|---|
| 용도 | Web UI · SSH · API · DNS · NTP · Update | **실제 사용자 트래픽 전달 + 보안 정책 적용** |
| 주소 예 | 192.168.56.10/24 | ethernet1/1~1/3 |

**서로 독립적으로 고장 난다**

- Web UI는 열리는데 사용자 PC는 외부와 통신 ❌
- 사용자 트래픽은 기존 세션으로 가는데 관리 접속 ❌
- Management DNS는 되는데 Data Interface엔 외부 DNS까지 Route 없음
- Data Default Route는 있는데 Management Update는 실패

→ 장애 분석은 **"관리 경로 문제냐, 데이터 경로 문제냐"부터 구분**

---

## 🔬 2. Palo Alto 인터페이스 유형

| 유형 | IP | 트래픽 전달 | 대표 용도 | 🍼 비유 |
|---|---|---|---|---|
| **Layer 3** ⭐ (이 장) | 있음 | **Routing** | 각 서브넷의 **Gateway**, 경계 방화벽 | 층 사이 계단 + 경비 |
| Layer 2 | 직접 안 씀 | Switching | VLAN 기반 분할 | 같은 층 복도 칸막이 |
| **Virtual Wire** | 보통 불필요 | **투명 Inline** (두 포트를 선처럼) | **기존망 변경 최소화**(IP 안 바꾸고 끼워 넣기) | 기존 복도에 검문소만 끼우기 |
| **Tap** | 불필요 | **전달 안 함** | **복제 트래픽 분석**(가시성) | CCTV만 설치, 문은 안 막음 |

- ⚠️ Interface Type을 바꾸면 Zone · Virtual Router · Policy · HA 참조가 영향을 받는다
- 💡 Tap = 네트워크 보안 6장 **SPAN · TAP**에 연결해 보기만 하는 모드

---

## 🟢 3. 표준 실습 주소 계획 ⭐

| 구분 | Interface | 주소 | Zone | 연결 |
|---|---|---|---|---|
| 관리 | Management | 192.168.56.10/24 | (없음) | Host-Only 관리망 |
| **외부** | **ethernet1/1** | **10.0.0.2/24** | **Z-UNTRUST** | ISP Router / 외부 VPCS |
| **내부** | **ethernet1/2** | **192.168.10.1/24** | **Z-TRUST** | TRUST-PC |
| **DMZ** | **ethernet1/3** | **192.168.20.1/24** | **Z-DMZ** | DMZ-SERVER |

| End Host | 주소 | Gateway |
|---|---|---|
| ISP-Router (Upstream) | 10.0.0.1/24 | — |
| TRUST-PC | 192.168.10.10/24 | 192.168.10.1 |
| DMZ-SERVER | 192.168.20.10/24 | 192.168.20.1 |

```text
                    [ISP 10.0.0.1]
                          │
                 e1/1 10.0.0.2  (Z-UNTRUST)
 [TRUST-PC] ── e1/2 192.168.10.1 ─ PA-VM ─ e1/3 192.168.20.1 ── [DMZ-SERVER]
 192.168.10.10    (Z-TRUST)          │        (Z-DMZ)          192.168.20.10
                                  MGMT 192.168.56.10 ── Host-Only
```

> 💡 네트워크 보안 11장 **3-Leg 구조**(Outside · Inside · DMZ)와 똑같은 그림을 Cisco 대신 Palo Alto로.

**Link 확인**: `show interface all` / `show interface ethernet1/1` → 이름 · Configured State · **Link State** · MAC · Speed/Duplex · Packet · **Error/Drop** Counter. ⚠️ **up = 케이블 · 상대 노드 활성**일 뿐, IP · Zone · VR · Policy가 맞다는 뜻 아님

---

## 🟢 4. Layer 3 Interface 구성

**Web UI**: `Network > Interfaces > Ethernet` → Type **Layer3** → Config에서 **Virtual Router · Zone** → IPv4 주소 → (Advanced에서) Interface Mgmt Profile → OK(**Candidate**)

```text
configure
set network interface ethernet ethernet1/1 layer3 ip 10.0.0.2/24
set network interface ethernet ethernet1/2 layer3 ip 192.168.10.1/24
set network interface ethernet ethernet1/3 layer3 ip 192.168.20.1/24
exit
```

| 부분 | 의미 |
|---|---|
| `set network interface` | 인터페이스 설정 시작 |
| `ethernet ethernet1/1` | 대상 인터페이스 |
| `layer3` | Layer 3 모드 |
| `ip 10.0.0.2/24` | IPv4 주소 + Prefix |

- 시작 전 `show network interface ethernet` · `show network virtual-router` 로 **기존 참조**(다른 VR · Zone · 규칙) 확인. 운영 · 공유 장비 정책을 실습 절차로 초기화 ❌
- ⚠️ Commit 전 Operational Mode 출력엔 **Running만** 보인다

> 💡 Cisco `interface g0/0` → `ip address ...` 와 같은 일. 차이: PAN-OS는 **Zone · VR에 넣고 Commit**해야 동작.

---

## 🟢 5. Security Zone ⭐

Zone = **보안 정책을 적용하는 논리 경계**. 정책은 인터페이스 이름보다 **Source Zone → Destination Zone**으로 방향 표현

```text
Z-TRUST   → Z-UNTRUST    (내부 사용자 인터넷)
Z-UNTRUST → Z-DMZ        (외부 → 공개 서버)
Z-TRUST   → Z-DMZ        (내부 → 공개 서버)
```

⚠️ **Zone 이름에 권한이 내장된 게 아니다.** "TRUST"라고 이름 붙였다고 자동 허용 ❌

```text
configure
set zone Z-UNTRUST network layer3 ethernet1/1
set zone Z-TRUST   network layer3 ethernet1/2
set zone Z-DMZ     network layer3 ethernet1/3
exit
```

**Web UI**: `Network > Zones` (Name · **Type Layer3** · Interfaces · User Identification은 7장)

**설계 원칙**: 보안 요구가 다르면 다른 Zone / 같은 정책이면 같은 Zone 가능 / 역할이 보이는 이름 / 주소 · 인터페이스 매핑 문서화 / **너무 넓으면 내부 이동 통제 어려움**(Lateral Movement) / 너무 잘게 나누면 운영 복잡

**Intrazone vs Interzone** (1장): 같은 Zone 안 = 기본 **허용**, Zone 사이 = 기본 **차단** → 4장에서 명시적 규칙으로

---

## 🟢 6. Virtual Router와 Default Route ⭐⭐

### 6-1. Virtual Router

= PAN-OS **Data Plane의 Routing Instance**. 인터페이스 + Routing Table → 목적지 IP로 **다음 Hop · 출력 인터페이스** 결정. Connected · Static · OSPF · BGP · RIP · 재분배 경로 관리 (이 장은 Connected + Static)

```text
configure
set network virtual-router VR-LAB interface ethernet1/1
set network virtual-router VR-LAB interface ethernet1/2
set network virtual-router VR-LAB interface ethernet1/3
exit
```

- 한 인터페이스는 **한 Virtual Router에만**
- IP를 가진 인터페이스가 VR에 들어가면 **Connected Route 자동 생성** (Static으로 다시 만들 필요 없음)

> 💡 네트워크 과목 5 · 6장 OSPF · BGP도 PA Virtual Router에서 돌릴 수 있다.

### 6-2. Management Gateway ≠ Data Default Route ⭐⭐

| | **Management Plane** | **Data Plane** |
|---|---|---|
| 설정 위치 | **Device > Setup** | **Network > Virtual Router** |
| 대상 | Web UI · SSH · Update · DNS · NTP | **사용자 · 서버 트래픽** |
| 기본 경로 | Management **Default Gateway** | **0.0.0.0/0 Static Route** |

→ Management에 192.168.56.1을 넣었다고 **TRUST-PC 인터넷 트래픽이 거기로 가지 않는다**

> 🍼 관리 사무실 직원용 퇴근길(Mgmt Gateway)과 손님 차량용 출구(Default Route)는 **다른 길**이다.

### 6-3. Static Default Route

```text
configure
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE destination 0.0.0.0/0
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE interface ethernet1/1
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE nexthop ip-address 10.0.0.1
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE metric 10
exit
```

| 설정 | 의미 |
|---|---|
| `DEFAULT-ROUTE` | Route 이름 |
| `destination 0.0.0.0/0` | 모든 목적지 (더 구체적 경로가 없을 때) |
| `interface ethernet1/1` | 출력 인터페이스 |
| `nexthop ip-address 10.0.0.1` | 다음 라우터 |
| `metric 10` | 같은 Prefix 경로 간 우선순위 |

**Web UI**: `Network > Virtual Routers > VR-LAB > Static Routes`

> 💡 Cisco `ip route 0.0.0.0 0.0.0.0 10.0.0.1` 과 같은 일 (네트워크 4장).

---

## 🟢 7. Interface Management Profile

Data Interface는 IP를 줘도 **자동으로 Ping · HTTPS · SSH에 응답하지 않는다** → 허용할 관리 서비스를 **Interface Management Profile**로 정의

```text
configure
set network profiles interface-management-profile PING-ONLY ping yes
set network interface ethernet ethernet1/1 layer3 interface-management-profile PING-ONLY
set network interface ethernet ethernet1/2 layer3 interface-management-profile PING-ONLY
set network interface ethernet ethernet1/3 layer3 interface-management-profile PING-ONLY
exit
```

**Web UI**: `Network > Network Profiles > Interface Mgmt` → 각 인터페이스 Advanced > Other Info

**보안 주의** ⚠️

- **Untrust에서 HTTPS · SSH · HTTP · Telnet을 무분별하게 허용 ❌** (관리 화면을 인터넷에 여는 것)
- Ping도 필요한 인터페이스 · Source에만
- 운영 관리 접속은 **전용 Management 인터페이스 / 승인된 관리망**

> 💡 네트워크 보안 11장 "관리 포트는 Management Zone에서만", 9장 VTY ACL과 같은 원칙.

---

## 🔬 8. 검증 ⭐

### 8-1. 인터페이스

`show interface all` → IP · Layer3 · Link Up · **Zone** · **VR** · Mgmt Profile

| 상태 | 해석 |
|---|---|
| Configured Up, **Link Up** | 설정 · 가상 링크 정상 |
| Configured Up, **Link Down** | 케이블 · 상대 노드 문제 |
| **Configured Down** | 관리적으로 비활성 |
| Link Up, **IP 없음** | Layer3 주소 누락 (Commit?) |

### 8-2. Routing Table

```text
show routing route
!  0.0.0.0/0        next-hop 10.0.0.1   ethernet1/1  static
!  10.0.0.0/24      connected           ethernet1/1
!  192.168.10.0/24  connected           ethernet1/2
!  192.168.20.0/24  connected           ethernet1/3
show routing fib                                          ! 실제 전달에 쓰이는 FIB
test routing fib-lookup virtual-router VR-LAB ip 8.8.8.8          ! → Default Route, e1/1, 10.0.0.1
test routing fib-lookup virtual-router VR-LAB ip 192.168.20.10    ! → Connected, e1/3
```

> 💡 `test routing fib-lookup` = "이 목적지면 어디로 나가?"를 **패킷 없이** 물어보는 명령. Linux `ip route get` 과 같은 역할 (네트워크 보안 4 · 6장).

### 8-3. VPCS · Gateway Ping · ARP

```text
! TRUST-PC (VPCS)
ip 192.168.10.10/24 192.168.10.1
save
show ip
ping 192.168.10.1

! Palo Alto (Operational)
ping source 192.168.10.1 host 192.168.10.10     ! source 지정 = 어느 Data Interface 기준인지 명확
ping source 192.168.20.1 host 192.168.20.10
ping source 10.0.0.2 host 10.0.0.1
show arp all                                    ! IP · MAC · Interface · 상태
```

ARP가 안 풀리면 **ICMP 이전 단계에서 멈춘다** → Layer 2 링크 · VLAN · 상대 Host · 주소 먼저 (네트워크 1장 ARP)

### 8-4. ⭐⭐ Gateway Ping ≠ Transit 트래픽

| 테스트 | 대상 | 관련 설정 | 이 장 결과 |
|---|---|---|---|
| TRUST-PC → **192.168.10.1** | **방화벽 인터페이스 자신** | **Interface Mgmt Profile** | ✅ 성공 |
| DMZ-SERVER → 192.168.20.1 | 방화벽 자신 | Interface Mgmt Profile | ✅ 성공 |
| TRUST-PC → **192.168.20.10** | 방화벽을 **통과**(Z-TRUST → Z-DMZ) | **Security Policy** | ❌ **차단 (정상)** |
| TRUST-PC → 10.0.0.1 | 통과(Z-TRUST → Z-UNTRUST) | Security Policy (+NAT, 5장) | ❌ 차단 (정상) |

- Zone 간 통신이 **성공하면 오히려 이상** → 기존 허용 규칙 · 실제 Zone 연결 확인
- Gateway Ping이 실패하면 → Mgmt Profile · Link · IP · ARP

### 8-5. Route가 있다 ≠ 허용된다 ⭐

```text
Routing  결정: 어느 Interface · Next Hop으로 보낼 것인가?    → Virtual Router
Security 결정: 이 Zone 간 Session을 허용할 것인가?          → Security Policy (4장)
```

→ **둘 다 만족**해야 Transit 트래픽이 전달된다

> 🍼 길 안내 지도(Route)에 "사무실 → 로비 길"이 그려져 있어도, 경비원(Policy)이 허가하지 않으면 못 지나간다.

> 💡 네트워크 보안 9장 "Routing은 됐는데 ACL이 막음"과 같은 구조.

---

## 🔬 9. 장애 분석

| 증상 | 확인 |
|---|---|
| **인터페이스에 IP가 안 보임** | **Commit 했나** → `show config diff` → Type Layer3? → Prefix 표기 → Commit Job Error |
| **Gateway Ping 실패** | VPCS IP · Mask · Gateway → 같은 서브넷? → GNS3 Link · Link State → 인터페이스 IP → **PING-ONLY 적용?** → `show arp all` |
| **Connected Route 없음** | 인터페이스 IP 있나 → **VR-LAB에 포함?** → Up? → Commit → **올바른 VR**을 보고 있나 |
| **Default Route 비활성** | Next Hop이 **인터페이스 서브넷 밖** / 출력 인터페이스 오류 / e1/1이 VR에 없음 / 더 낮은 Metric 동일 Prefix / Commit 안 함 |
| **FIB Lookup이 예상과 다름** | 목적지 IP 오타 → **더 구체적인 Prefix**(Longest Match) → Metric · AD |

**Transit 통신 체크 순서** (다음 장들로 이어짐)

1. 출발 Host의 Gateway가 맞나
2. 방화벽에 목적지 Route가 있나
3. 인터페이스가 올바른 Zone · VR에 있나 ← **이 장에서 완성**
4. **Security Policy**가 허용하나 ← 4장
5. **NAT**가 필요한가 ← 5장
6. 상대 Host의 **반환 Route**가 있나
7. 상대 Host 방화벽이 응답을 막나

---

## 🟢 10. 구성 체크리스트

| 항목 | 정상 기준 |
|---|---|
| ethernet1/1 | 10.0.0.2/24 · Layer3 · Link Up · **Z-UNTRUST** |
| ethernet1/2 | 192.168.10.1/24 · Layer3 · Link Up · **Z-TRUST** |
| ethernet1/3 | 192.168.20.1/24 · Layer3 · Link Up · **Z-DMZ** |
| Virtual Router | **VR-LAB** · e1/1~1/3 포함 |
| Connected Route | 세 /24 |
| Default Route | **0.0.0.0/0 → 10.0.0.1 (e1/1)** |
| Mgmt Profile | **PING-ONLY** |
| TRUST-PC / DMZ-SERVER | 192.168.10.10 → GW .1 / 192.168.20.10 → GW .1 |

완료 후 `save config to ...` · Export로 **기준점 백업** (2장)

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **Data Interface** | 사용자 트래픽이 지나가는 ethernet1/x |
| **Layer 3 Interface** | IP를 갖고 라우팅하는 인터페이스 (각 서브넷의 Gateway) |
| **Virtual Wire** | IP 없이 두 포트를 투명하게 이어 그 사이를 검사하는 모드 |
| **Tap Interface** | 복제 트래픽만 받아 분석, 전달 · 차단 안 함 |
| **Z-UNTRUST / Z-TRUST / Z-DMZ** | 외부 / 내부 사용자 / 공개 서버 Zone (이름엔 권한 없음) |
| **Virtual Router (VR)** | 방화벽 Data Plane의 라우팅 테이블 단위 |
| **Connected Route** | 인터페이스 IP 때문에 자동 생성되는 경로 |
| **Default Route (0.0.0.0/0)** | 더 구체적 경로가 없을 때 쓰는 기본 출구 |
| **Next Hop** | 다음에 패킷을 넘겨줄 라우터 주소 |
| **FIB** | 실제 전달에 쓰이는 경로 표 (Routing Table에서 뽑은 것) |
| **Interface Management Profile** | 데이터 인터페이스가 Ping · HTTPS · SSH에 응답할지 정하는 설정 |
| **Transit Traffic** | 방화벽을 **통과**하는 트래픽 (자기에게 오는 게 아님) |
| **VPCS** | GNS3의 가벼운 가상 PC (ip · ping · show ip) |

## 🧠 자기 점검 문제

**Q1.** Web UI는 잘 열리는데 TRUST-PC가 인터넷에 못 나간다. 왜 이상하지 않은가?
<details><summary>정답</summary>

Web UI는 **Management 경로**, 사용자 트래픽은 **Data 경로**(ethernet1/x · Zone · VR · Policy · NAT)다. 둘은 독립적으로 고장 난다.
</details>

**Q2.** IP를 바꾸지 않고 기존 망 중간에 방화벽을 투명하게 끼워 넣을 때, 복제 트래픽만 분석할 때 각각 쓰는 인터페이스 유형은?
<details><summary>정답</summary>

**Virtual Wire** / **Tap**.
</details>

**Q3.** Zone 이름을 Z-TRUST로 지으면 그 Zone 트래픽은 자동 허용되나?
<details><summary>정답</summary>

아니다. Zone 이름엔 권한이 없다. 허용은 **Security Policy**로 정한다.
</details>

**Q4.** Management Default Gateway를 192.168.56.1로 설정했다. TRUST-PC의 인터넷 트래픽도 그 Gateway로 나가나?
<details><summary>정답</summary>

아니다. 사용자 트래픽은 **Virtual Router의 0.0.0.0/0 Static Route**(Network > Virtual Router)를 따른다. Management Gateway(Device > Setup)는 관리 트래픽용.
</details>

**Q5.** ethernet1/2에 IP를 줬는데 TRUST-PC에서 192.168.10.1 Ping이 안 된다. Link · IP · ARP는 정상이다. 무엇을 확인하나?
<details><summary>정답</summary>

**Interface Management Profile**(PING-ONLY)이 그 인터페이스에 적용됐는지. 데이터 인터페이스는 IP만으론 Ping에 응답하지 않는다.
</details>

**Q6.** 이 장 구성 직후 TRUST-PC → DMZ-SERVER(192.168.20.10) Ping이 실패한다. 라우팅 장애인가?
<details><summary>정답</summary>

아니다. Route는 있지만(Connected) Z-TRUST → Z-DMZ는 **Interzone 기본 차단**이고 아직 **Security Policy가 없다**. 정상 결과다.
</details>

**Q7.** "Route가 있으니 통신된다"가 틀린 이유를 Routing 결정과 Security 결정으로 설명하라.
<details><summary>정답</summary>

Routing은 **어디로 보낼지**(VR), Security Policy는 **보내도 되는지**(Zone 간 허용)를 정한다. 둘 다 만족해야 Transit 트래픽이 전달된다.
</details>

**Q8.** Default Route가 Active가 아니다. 원인 3가지.
<details><summary>정답</summary>

Next Hop이 인터페이스 서브넷 밖 / 출력 인터페이스가 틀림 / e1/1이 VR-LAB에 없음 / 더 낮은 Metric의 동일 Prefix / Commit 안 함 중 3가지.
</details>

**Q9.** 8.8.8.8로 가는 패킷이 어느 인터페이스로 나갈지 패킷 없이 확인하는 명령은?
<details><summary>정답</summary>

`test routing fib-lookup virtual-router VR-LAB ip 8.8.8.8`
</details>

**Q10.** Untrust 인터페이스의 Interface Management Profile에 HTTPS · SSH를 허용하면 무엇이 문제인가?
<details><summary>정답</summary>

방화벽 **관리 화면을 외부(인터넷)에 노출**하게 된다. 관리 접속은 전용 Management 인터페이스나 승인된 관리망으로만.
</details>

## 📄 한 장 요약

- **관리 경로(Mgmt) ≠ 데이터 경로(ethernet1/x)**, 독립적으로 고장
- 인터페이스 유형: **Layer3**(Gateway · 라우팅) · Layer2 · **Virtual Wire**(투명 Inline) · **Tap**(복제 분석)
- 주소: e1/1 **10.0.0.2 (Z-UNTRUST)** · e1/2 **192.168.10.1 (Z-TRUST)** · e1/3 **192.168.20.1 (Z-DMZ)**
- `set network interface ethernet ethernet1/x layer3 ip ...` → `set zone ... network layer3 ...` → `set network virtual-router VR-LAB interface ...` → **Commit**
- **Zone 이름엔 권한 없음**. Intrazone 허용 · Interzone 차단(기본)
- Virtual Router = Data Plane 라우팅. Connected 자동, **Default Route 0.0.0.0/0 → 10.0.0.1 (e1/1)**
- ⭐ **Mgmt Default Gateway(Device > Setup) ≠ Data Default Route(Network > VR)**
- **Interface Management Profile(PING-ONLY)** 없으면 Gateway Ping 무응답. Untrust에 HTTPS · SSH 허용 ❌
- 검증: `show interface all` · `show routing route/fib` · **`test routing fib-lookup`** · `ping source ... host ...` · `show arp all`
- ⭐ **Gateway Ping(Mgmt Profile) ≠ Transit(Security Policy)** → 이 장에선 Zone 간 **차단이 정상**
- ⭐ **Route 있음 ≠ 허용**: Routing 결정 + Security 결정 둘 다
