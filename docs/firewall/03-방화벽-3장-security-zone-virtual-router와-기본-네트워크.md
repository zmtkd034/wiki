# 🔥 [AI 이용한 강력 방화벽 · 3장] Security Zone, Virtual Router와 기본 네트워크 구성 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 3장. 2장에서 관리 설정을 끝냈다면, 이번엔 **데이터 인터페이스 · Zone · Virtual Router · Default Route**를 구성합니다. 강의 자료를 바탕으로 내 말로 풀어 쓴 복습용 노트입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | Layer 3 / Layer 2 / Virtual Wire / Tap Interface · Security Zone · Virtual Router · Static Default Route · Interface Management Profile · FIB · VPCS · ARP |
| ✍️ 한 줄 요약 | 데이터 인터페이스는 **IP(Layer 3) + Security Zone + Virtual Router** 셋이 다 있어야 동작한다. Zone = 정책의 출발 · 목적 영역, Virtual Router = 길 찾기. Gateway ping이 되려면 **Interface Management Profile**(ping 허용)이 필요하고, **라우팅이 돼도 Zone 간 통신은 Security Policy가 없으면 차단**(interzone-default = Deny) |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [02-방화벽-2장-gns3-기반-palo-alto-초기-구축.md](./02-방화벽-2장-gns3-기반-palo-alto-초기-구축.md) · [../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md](../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md) (Zone 설계) · [../network/12-강의-4장-ipv4-서브네팅과-라우팅.md](../network/12-강의-4장-ipv4-서브네팅과-라우팅.md) (Static · Longest Prefix Match) |

## 🧭 처음 읽는다면

> 🍼 **쉽게 말하면** — 경비 시스템(방화벽)에 **출입문 3개**를 달고 각 문에 **구역 이름표**(Zone: 외부 · 사무실 · 로비)를 붙이고, 안내판(Virtual Router)에 **"모르는 곳은 정문 밖 큰길로"**(Default Route)를 적는 장. 그런데 아직 **출입 규칙(Security Policy)은 없어서**, 각 문 앞까지는 갈 수 있지만(Gateway ping) 다른 구역으로는 못 넘어간다(Zone 간 차단). 이게 이 장의 **정상 결과**다.

## 📑 목차

1. [Management vs Data Interface](#-1-management-vs-data-interface)
2. [Palo Alto Interface 유형](#-2-palo-alto-interface-유형)
3. [실습 주소 계획](#-3-실습-주소-계획)
4. [Layer 3 Interface · Security Zone · Virtual Router](#-4-layer-3-interface--security-zone--virtual-router)
5. [Default Route와 Interface Management Profile](#-5-default-route와-interface-management-profile)
6. [전체 CLI · Commit · 검증](#-6-전체-cli--commit--검증)
7. [VPCS · Ping · ARP · Zone 간 통신](#-7-vpcs--ping--arp--zone-간-통신)
8. [기본 네트워크 장애 분석](#-8-기본-네트워크-장애-분석)
9. [자기 점검 문제](#9--자기-점검-문제)
10. [한 장 요약](#10--한-장-요약)

---

## 🟢 1. Management vs Data Interface

| | **Management Interface** | **Data Interface** (ethernet1/x) |
|---|---|---|
| 처리 | **Management Plane** | **Data Plane** |
| 용도 | Web UI · SSH · 업데이트 · 로그 전송 | **사용자 트래픽 전달 · 검사** |
| 라우팅 | Management **Default Gateway**(2장 `deviceconfig system`) | **Virtual Router**의 라우팅 테이블 |

⚠️ 두 경로는 **완전히 별개**. Management Gateway를 설정해도 Client 트래픽에는 영향 없고, Virtual Router Default Route를 넣어도 Management 통신엔 영향 없다.

## 🟢 2. Palo Alto Interface 유형 ⭐

| 유형 | 동작 | IP | 언제 |
|---|---|---|---|
| **Layer 3** | **라우터처럼** 서브넷 사이를 라우팅 (Gateway 역할) | ✅ | **이 과정의 표준**, NAT · VPN 필요할 때 |
| Layer 2 | **스위치처럼** 같은 서브넷 안에서 전달 | ❌ (VLAN Interface로 L3 가능) | 기존 L2 망 사이에 끼울 때 |
| **Virtual Wire** | 인터페이스 2개를 **투명한 선**으로 묶음, 라우팅 · 스위칭 안 함 | ❌ | 기존 네트워크 **변경 없이** 중간에 삽입(Bump-in-the-wire) |
| **Tap** | 스위치 **SPAN 포트의 복사본**을 받아 **보기만** | ❌ | 차단 없이 가시성 확인 · PoC |

> 🍼 Layer 3 = 교차로의 **교통경찰**(길 안내 + 검문), Virtual Wire = 도로 중간에 세운 **검문소**(길은 안 바꾸고 검사만), Tap = 도로 옆 **CCTV**(보기만, 막지 못함).

> 💡 Tap = 보안 6장 **SPAN**으로 받은 트래픽을 분석하는 것과 같은 개념. 막지는 못한다.

## 🟢 3. 실습 주소 계획

```text
                  [ISP-Router / 외부 VPCS 10.0.0.1]
                               │
                  ethernet1/1 10.0.0.2/24   (Z-UNTRUST)
 [TRUST-PC]──ethernet1/2 192.168.10.1/24 ── PA-VM-01 ── ethernet1/3 192.168.20.1/24 ──[DMZ-SERVER]
 192.168.10.10    (Z-TRUST)                  │            (Z-DMZ)                   192.168.20.10
                                  Management 192.168.56.10 (Host-Only)
```

| 구분 | Interface | 주소 | Zone | 연결 |
|---|---|---|---|---|
| 관리망 | Management | 192.168.56.10/24 | — | Windows Host-Only |
| 외부망 | **ethernet1/1** | **10.0.0.2/24** | **Z-UNTRUST** | ISP-Router / 외부 VPCS(10.0.0.1) |
| 내부망 | **ethernet1/2** | **192.168.10.1/24** | **Z-TRUST** | TRUST-PC 192.168.10.10 |
| DMZ망 | **ethernet1/3** | **192.168.20.1/24** | **Z-DMZ** | DMZ-SERVER 192.168.20.10 |

**원칙**: Management 서브넷과 Data 서브넷 **중복 ❌**, L3 인터페이스마다 **다른 서브넷** (네트워크 4장)

## 🟢 4. Layer 3 Interface · Security Zone · Virtual Router ⭐⭐

**데이터 인터페이스가 동작하려면 세 가지가 다 필요하다**

| 요소 | 하는 일 | 빠지면 |
|---|---|---|
| **Layer 3 + IP** | Gateway 주소 | 통신 자체 불가 |
| **Security Zone** | 정책의 **출발 · 목적 영역** (인터페이스는 Zone에 **하나만** 속함) | **정책 적용 불가 → 트래픽 처리 안 됨** |
| **Virtual Router** | 라우팅 테이블 · 경로 선택 | Connected Route 없음 → 전달 불가 |

### Security Zone

- Zone = **같은 보안 정책을 적용할 인터페이스 묶음** (보안 11장 Zone 개념의 제품 구현)
- 이 장: **Z-UNTRUST · Z-TRUST · Z-DMZ** (이름 규칙 `Z-` 접두어)
- 설계 원칙: 신뢰 수준 · 역할별, 너무 잘게도 너무 크게도 ❌, 이름만 보고 의미를 알게

| 구분 | 의미 | 예 | 기본 동작 |
|---|---|---|---|
| **Intrazone** | **같은 Zone** 안에서 방화벽 통과 | Z-TRUST → Z-TRUST | **intrazone-default = Allow** |
| **Interzone** | **다른 Zone** 사이 | Z-TRUST → Z-UNTRUST | **interzone-default = Deny** |

→ 실제 업무 정책은 기본 규칙에 기대지 말고 **이름 · 목적 · 로그가 있는 명시적 규칙**으로 (4장)

### Virtual Router

- 방화벽 안의 **라우팅 인스턴스** (이 장: **VR-LAB**). 인터페이스를 VR에 넣으면 **Connected Route** 자동 생성
- ⚠️ Management Default Gateway와 **별개** (1절)

Web UI 위치: `Network > Interfaces > Ethernet` · `Network > Zones` · `Network > Virtual Routers`

## 🟢 5. Default Route와 Interface Management Profile

### Static Default Route

```text
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE destination 0.0.0.0/0
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE interface ethernet1/1
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE nexthop ip-address 10.0.0.1
set network virtual-router VR-LAB routing-table ip static-route DEFAULT-ROUTE metric 10
```

- **0.0.0.0/0** = 더 구체적인 경로가 없을 때 쓰는 길 → 외부 Next Hop **10.0.0.1**
- **Longest Prefix Match**: 192.168.20.10은 Connected 192.168.20.0/24가 /0보다 구체적이라 DMZ로 (네트워크 4장)

### Interface Management Profile ⭐

데이터 인터페이스(Gateway 주소)에 **ping · SSH · HTTPS 같은 관리 서비스를 허용할지** 정하는 프로파일. **없으면 Gateway ping도 응답 안 함**

```text
set network profiles interface-management-profile PING-ONLY ping yes
set network interface ethernet ethernet1/2 layer3 interface-management-profile PING-ONLY
```

⚠️ 보안 주의
- **Untrust 인터페이스에 HTTPS · SSH · HTTP · Telnet 허용 ❌** (인터넷에 관리 포트 노출 — 보안 8장 NET-003)
- Ping도 필요한 인터페이스 · Source만
- 운영 관리 접속은 **전용 Management 인터페이스 / 승인된 관리망**

> 🍼 Interface Management Profile = 출입문(Gateway)이 **"똑똑" 노크(ping)에 대답할지** 정하는 설정. 대답 안 해도 문이 고장 난 건 아니다.

## 🔬 6. 전체 CLI · Commit · 검증

```text
configure
set network interface ethernet ethernet1/1 layer3 ip 10.0.0.2/24
set network interface ethernet ethernet1/2 layer3 ip 192.168.10.1/24
set network interface ethernet ethernet1/3 layer3 ip 192.168.20.1/24

set zone Z-UNTRUST network layer3 ethernet1/1
set zone Z-TRUST   network layer3 ethernet1/2
set zone Z-DMZ     network layer3 ethernet1/3

set network virtual-router VR-LAB interface ethernet1/1
set network virtual-router VR-LAB interface ethernet1/2
set network virtual-router VR-LAB interface ethernet1/3
(Default Route 4줄 — 5절)

set network profiles interface-management-profile PING-ONLY ping yes
set network interface ethernet ethernet1/1 layer3 interface-management-profile PING-ONLY
set network interface ethernet ethernet1/2 layer3 interface-management-profile PING-ONLY
set network interface ethernet ethernet1/3 layer3 interface-management-profile PING-ONLY

run show config diff
commit
exit
```

> ⚠️ 시작 전에 **기존 참조 확인**: 기본 설정에 ethernet1/1 · 1/2가 Virtual Wire 등으로 묶여 있으면 L3로 못 바꿈 → `show network virtual-wire` 등으로 확인 후 정리

### 검증

| 명령 | 확인 |
|---|---|
| `show interface all` / `show interface ethernet1/2` | IP · Zone · VR · **Link 상태(up)** |
| `show routing route` | Connected 3개 + **Static 0.0.0.0/0** (Active) |
| `show routing fib` | 실제 전달에 쓰는 **FIB** |
| `test routing fib-lookup virtual-router VR-LAB ip 8.8.8.8` | → ethernet1/1 · 10.0.0.1 (Default) |
| `test routing fib-lookup virtual-router VR-LAB ip 192.168.20.10` | → ethernet1/3 (Connected) |

- **Configured State ≠ Link State**: 설정은 됐는데 GNS3 링크가 안 꽂혀 있으면 down
- **Route가 안 보이면**: 인터페이스가 VR에 안 들어감, 링크 down, Commit 안 함, Next Hop이 연결된 서브넷 밖

## 🟢 7. VPCS · Ping · ARP · Zone 간 통신

### VPCS 설정

```text
TRUST-PC>   ip 192.168.10.10/24 192.168.10.1     ! 주소 · Gateway
            save
DMZ-SERVER> ip 192.168.20.10/24 192.168.20.1
EXT(ISP)>   ip 10.0.0.1/24 10.0.0.2
            show ip
```

### Ping · ARP

```text
TRUST-PC> ping 192.168.10.1                          ! Gateway ping
PA-VM-01> ping source 192.168.10.1 host 192.168.10.10 ! 방화벽에서 직접 연결된 Host로 (source 지정)
PA-VM-01> show arp all                               ! IP ↔ MAC 학습 확인
```

- ARP가 먼저 성공해야 ping이 간다 (네트워크 1장). ARP는 되는데 ping이 안 되면 **Management Profile**

### ⭐⭐ 이 장의 예상 결과 (Security Policy 없음 상태)

| 테스트 | 결과 | 이유 |
|---|---|---|
| TRUST-PC → **192.168.10.1** (자기 Gateway) | ✅ 성공 | 방화벽 **자신**에게 가는 ping + PING-ONLY |
| DMZ-SERVER → **192.168.20.1** | ✅ 성공 | 같은 이유 |
| TRUST-PC → **192.168.20.10** (DMZ 서버) | ❌ 차단 | Z-TRUST → Z-DMZ **Interzone = 기본 Deny** |
| TRUST-PC → **10.0.0.1** (외부) | ❌ 차단 | Z-TRUST → Z-UNTRUST **기본 Deny** |

> ⭐ **"Route가 있다 = 허용된다"가 아니다.** 라우팅은 **길을 아는 것**, Security Policy는 **지나가도 되는지**. 이 차단은 라우팅 실패가 아니라 **정책 차단** → 4장에서 정책을 만들고 같은 테스트 반복

> 💡 보안 9장 "Gateway ping 성공 ≠ 서비스 접근", 11장 "ACL 적용 후 ping 실패는 정상"과 같은 사고방식. **Transit Traffic**(방화벽을 통과하는)과 **방화벽 자신으로 가는 트래픽**을 구분한다.

Web UI 확인: `Network > Virtual Routers > More Runtime Stats` (Route Table · FIB)

## 🔬 8. 기본 네트워크 장애 분석

| 증상 | 확인 |
|---|---|
| 인터페이스 Down | GNS3 링크 연결 · Adapter 매핑(2장), Commit 여부 |
| 인터페이스에 IP 없음 | Layer 3 유형인지, Commit, Virtual Wire 잔재 |
| **Gateway ping 실패** | **Interface Management Profile**, Link, IP · 서브넷, ARP(`show arp all`), VPCS Gateway |
| Connected Route 없음 | 인터페이스가 **Virtual Router에 안 들어감** |
| Default Route가 Active 아님 | Next Hop(10.0.0.1)이 연결된 서브넷인지, ethernet1/1 up인지 |
| FIB Lookup 결과가 이상 | 더 구체적인 경로, VR 이름, Metric |
| **Zone 혼동** | 같은 Zone(Intrazone, 기본 Allow)인지 다른 Zone(Interzone, 기본 Deny)인지 |
| Zone 간 통신 실패 | **정상**(정책 없음) → 4장 |

## 9. 🧠 자기 점검 문제

**Q1.** Palo Alto 데이터 인터페이스가 통신하려면 필요한 3가지는?
<details><summary>정답</summary>

**Layer 3 IP 주소 · Security Zone · Virtual Router**. (그리고 Commit, Zone 간 통신엔 Security Policy)
</details>

**Q2.** Layer 3 · Virtual Wire · Tap 인터페이스를 비교하라.
<details><summary>정답</summary>

Layer 3 = IP를 갖고 라우팅(Gateway 역할), Virtual Wire = 두 포트를 투명하게 연결해 **망 변경 없이** 중간 검사, Tap = SPAN 복사본을 받아 **보기만**(차단 ❌).
</details>

**Q3.** Intrazone과 Interzone의 기본 동작은?
<details><summary>정답</summary>

Intrazone(같은 Zone) = **기본 Allow**, Interzone(다른 Zone) = **기본 Deny**. 실무는 명시적 규칙으로.
</details>

**Q4.** TRUST-PC에서 Gateway 192.168.10.1로 ping이 안 된다. ARP는 정상이다. 가장 먼저 볼 것은?
<details><summary>정답</summary>

**Interface Management Profile**(ping 허용)이 ethernet1/2에 적용됐는지.
</details>

**Q5.** Default Route가 있는데 TRUST-PC → 10.0.0.1 ping이 실패한다. 라우팅 문제인가?
<details><summary>정답</summary>

아니다(이 장 기준). Z-TRUST → Z-UNTRUST **Interzone 기본 Deny**, Security Policy가 없어서 **정책 차단**이다.
</details>

**Q6.** 특정 목적지로 실제 어떤 경로가 선택되는지 확인하는 명령은?
<details><summary>정답</summary>

`test routing fib-lookup virtual-router VR-LAB ip <목적지>` (`show routing route` · `show routing fib` 도).
</details>

**Q7.** Untrust 인터페이스의 Interface Management Profile에 HTTPS · SSH를 허용하면 안 되는 이유는?
<details><summary>정답</summary>

인터넷 쪽에 **관리 서비스가 노출**돼 공격 표면이 커진다. 관리는 전용 Management 인터페이스나 승인된 관리망에서.
</details>

**Q8.** Management Default Gateway와 Virtual Router Default Route의 차이는?
<details><summary>정답</summary>

Management Gateway = Management Plane(관리 통신)용, Virtual Router Default Route = Data Plane(사용자 트래픽)용. **서로 영향 없음**.
</details>

## 10. 📄 한 장 요약

- **Management**(관리 · Mgmt Gateway) ≠ **Data**(ethernet1/x · Virtual Router)
- 인터페이스 유형: **Layer 3**(표준, 라우팅) · Layer 2 · **Virtual Wire**(투명 삽입) · **Tap**(보기만)
- 주소: e1/1 **10.0.0.2** Z-UNTRUST · e1/2 **192.168.10.1** Z-TRUST · e1/3 **192.168.20.1** Z-DMZ, Next Hop 10.0.0.1
- ⭐ 데이터 인터페이스 = **IP + Zone + Virtual Router**(VR-LAB) + Commit
- Zone: **Intrazone 기본 Allow / Interzone 기본 Deny**
- Default Route 0.0.0.0/0 → 10.0.0.1, **Longest Prefix Match**
- **Interface Management Profile(PING-ONLY)** 없으면 Gateway ping 무응답. Untrust에 HTTPS · SSH ❌
- 검증: `show interface all` · `show routing route/fib` · `test routing fib-lookup` · `show arp all` · `ping source ... host ...`
- ⭐ 예상 결과: Gateway ping ✅, **Zone 간 ❌ = 정책 차단(정상)**. Route ≠ 허용
