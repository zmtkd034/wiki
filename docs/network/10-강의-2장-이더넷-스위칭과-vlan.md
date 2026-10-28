# 📘 [강의 2장] Ethernet Switching과 VLAN — 공부 노트

> 강사님 2장 수업 내용을 **내 말로 다시 정리한 복습용 노트**입니다. 원문 교재를 옮기지 않고 이해한 내용 위주로 썼고, 수업 후 질문하며 더 파고든 내용(Native VLAN 취약점, 더블 태깅, MTU, Broadcast Domain)을 추가했습니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-10-27 |
| 🗂️ 분류 | Network |
| 🛠️ 사용 기술 | Ethernet · MAC · ARP · VLAN · IEEE 802.1Q · Trunk · Native VLAN · DTP · MTU · Cisco IOS · Packet Tracer |
| ✍️ 한 줄 요약 | 스위치는 **출발지 MAC으로 배우고 목적지 MAC으로 보낸다**. VLAN은 그 범위(브로드캐스트 도메인)를 논리적으로 자르고, 트렁크는 잘린 VLAN들을 태그로 구분해 스위치 사이로 이어 준다 |
| 🔗 함께 보기 | [02-네트워크-기초와-tcp-ip.md](./02-네트워크-기초와-tcp-ip.md) (1장) · [03-강의-2-6장-스위칭-라우팅-설계.md](./03-강의-2-6장-스위칭-라우팅-설계.md) (2~6장 개요) · [04-실습-2026-10-26-정적라우팅-vlan.md](./04-실습-2026-10-26-정적라우팅-vlan.md) |

<details>
<summary><b>📑 목차</b></summary>

- [🎯 학습 목표 체크리스트](#-학습-목표-체크리스트)
- [1. 이더넷 큰 그림](#1-이더넷-큰-그림)
- [2. 이더넷 프레임](#2-이더넷-프레임)
- [3. MAC 주소](#3-mac-주소)
- [4. 스위치 동작 원리](#4-스위치-동작-원리)
- [5. 통신 범위: 충돌 도메인 · 브로드캐스트 도메인](#5-통신-범위-충돌-도메인--브로드캐스트-도메인)
- [6. ARP와 스위치가 같이 움직이는 과정](#6-arp와-스위치가-같이-움직이는-과정)
- [7. VLAN](#7-vlan)
- [8. Access · Trunk · 802.1Q](#8-access--trunk--8021q)
- [9. Native VLAN](#9-native-vlan)
- [10. VLAN 보안: 더블 태깅과 Native VLAN 취약점](#10-vlan-보안-더블-태깅과-native-vlan-취약점)
- [11. MTU 깊게 보기](#11-mtu-깊게-보기)
- [12. Cisco IOS 기본 조작](#12-cisco-ios-기본-조작)
- [13. 실습 정리 (Packet Tracer)](#13-실습-정리-packet-tracer)
- [14. 트러블슈팅](#14-트러블슈팅)
- [15. 🧠 자기 점검 문제](#15--자기-점검-문제)
- [16. 📄 한 장 요약](#16--한-장-요약)
- [💬 2026-10-27 질문하며 더 파고든 것](#-2026-10-27-질문하며-더-파고든-것)

</details>

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 스위치는 **아파트 경비실**이다. 누가 몇 호(포트)에 사는지 외워 두고 택배를 그 집으로만 보낸다. VLAN은 한 건물을 **층별로 벽을 쳐서** 나눈 것이고, 트렁크는 층마다 색 스티커를 붙여 엘리베이터 하나로 여러 층 택배를 나르는 것이다.

| 🟢 먼저 볼 것 (기초) | 🔬 나중에 봐도 됨 (심화) |
|---|---|
| 1. 큰 그림 · 3. MAC 주소 · 4. 스위치 동작 원리 · 5. 충돌·브로드캐스트 도메인 · 6. ARP와 스위치 · 7. VLAN · 8. Access·Trunk · 12. IOS 기본 조작 · 13. 실습 | 2. 프레임 구조 세부 · 9. Native VLAN · 10. VLAN 보안(더블 태깅) · 11. MTU |

- 모르는 단어가 나오면 → [00-용어집.md](./00-용어집.md)에서 쉬운 말로 먼저 확인
- 읽다가 이해 안 되는 문장엔 **❓** 를 붙여 두고 다음 수업 때 질문하기 (이해되면 ❓ 지우고 내 말로 한 줄 고쳐 쓰기)
- 🔬 심화는 **2회독 때** 봐도 충분하다. 처음엔 🟢 기초만 읽고 실습부터 따라 해 보기


---

## 🎯 학습 목표 체크리스트

공부하고 나서 스스로 설명할 수 있으면 체크하기.

- [ ] 이더넷이 LAN에서 데이터를 옮기는 기본 원리를 말할 수 있다
- [ ] 이더넷 프레임의 필드와 역할, 최소·최대 크기를 말할 수 있다
- [ ] MAC 주소 구조(OUI)와 유니캐스트 · 브로드캐스트 · 멀티캐스트를 구분할 수 있다
- [ ] 스위치의 학습 · 필터링 · 포워딩 · 플러딩 · 에이징을 설명할 수 있다
- [ ] 충돌 도메인과 브로드캐스트 도메인의 차이를 장비별로 말할 수 있다
- [ ] ARP 캐시와 MAC 주소 테이블이 각각 무엇을 저장하는지 구분할 수 있다
- [ ] VLAN으로 스위치 하나를 여러 논리 LAN으로 나눌 수 있다
- [ ] Access 포트와 Trunk 포트, Tagged와 Untagged를 구분할 수 있다
- [ ] 802.1Q 태그 구조와 Native VLAN을 설명할 수 있다
- [ ] Native VLAN 관련 취약점(더블 태깅 등)과 대응 설정을 말할 수 있다
- [ ] Cisco 스위치에 VLAN · Trunk를 설정하고 `show` 명령으로 검증할 수 있다
- [ ] VLAN 통신 장애를 순서대로 좁혀 갈 수 있다

---

## 1. 이더넷 큰 그림

이더넷 = 유선 LAN의 사실상 표준. OSI로 보면 **1계층(케이블·신호)** 과 **2계층(프레임·MAC)** 을 함께 정의한다.

### 1-1. 표준 이름 읽는 법

`100BASE-TX`, `1000BASE-T`, `10GBASE-SR` 같은 이름은 세 조각으로 읽는다.

| 조각 | 뜻 | 예 |
|---|---|---|
| 앞 숫자 | 속도 | 100 = 100Mbps, 1000 = 1Gbps, 10G = 10Gbps |
| BASE | 베이스밴드 전송 | 거의 항상 BASE |
| 뒤 글자 | 매체 | T = 꼬임쌍선(구리), SX·SR·LR = 광케이블 종류·거리 |

➡️ 링크가 올라오려면 **장비 양쪽과 케이블이 같은 규격·속도를 지원**해야 한다.

### 1-2. NIC와 인터페이스 상태

NIC(PC의 랜카드, 스위치 포트 등)는 MAC 주소, 지원 속도, Duplex, 링크 상태, 송수신 프레임·오류 수를 가진다.

| 상태 | 의미 | 먼저 볼 것 |
|---|---|---|
| up | 물리 연결 정상 | — |
| down | 케이블·전원·상대 포트 문제 | 케이블, 상대 장비 |
| administratively down | 관리자가 `shutdown` 해 둠 | `no shutdown` |

확인: `show interfaces status` (여러 포트 한눈에), `show interfaces fa0/1` (상세 + 오류 카운터)

---

## 2. 이더넷 프레임

### 2-1. 계층별 포장 단위 (복습)

| 계층 | 단위 | 붙는 정보 |
|---|---|---|
| Application | Data | 사용자 데이터 |
| Transport | Segment / Datagram | 포트 번호 (TCP/UDP) |
| Network | Packet | 출발지·목적지 IP |
| Data Link | **Frame** | 출발지·목적지 MAC, FCS |
| Physical | Bit | 전기·빛·전파 신호 |

### 2-2. 프레임 필드

```text
| Preamble 7 | SFD 1 | Dst MAC 6 | Src MAC 6 | (802.1Q 4) | Type 2 | Payload 46~1500 | FCS 4 |
  └─ 크기 계산에서 보통 제외 ─┘ └──────────── 64 ~ 1518 Byte (태그 있으면 1522) ────────────┘
```

| 필드 | 크기 | 역할 |
|---|---|---|
| Preamble | 7B | 비트 타이밍 맞추는 반복 패턴 |
| SFD | 1B | "여기서부터 프레임 시작" 신호 |
| Destination MAC | 6B | 받을 인터페이스 |
| Source MAC | 6B | 보낸 인터페이스 (**스위치가 학습에 쓰는 값**) |
| EtherType / Length | 2B | 안에 든 상위 프로토콜 종류 |
| Payload | 46~1500B | IP 패킷 등. 46B보다 작으면 패딩으로 채움 |
| FCS | 4B | CRC 오류 검사 값 |

**크기 기준**: 최소 **64B** (미만이면 *runt*), 최대 **1518B** (초과하면 *giant*), 802.1Q 태그 프레임 **1522B**, QinQ **1526B**

### 2-3. EtherType

| 값 | 프로토콜 |
|---|---|
| `0x0800` | IPv4 |
| `0x0806` | ARP |
| `0x86DD` | IPv6 |
| `0x8100` | 802.1Q 태그가 붙어 있음 (TPID) |
| `0x88A8` | QinQ 바깥 태그 (802.1ad) |

### 2-4. FCS

보내는 쪽이 프레임 내용으로 CRC 값을 계산해 끝에 붙이고, 받는 쪽이 다시 계산해서 다르면 **버린다**.
FCS는 **검출만** 하고 복구는 안 한다 → 재전송은 TCP 같은 상위 계층 몫.

### 2-5. MTU와 프레임 크기는 다른 말

- **MTU 1500** = 프레임 안에 실을 수 있는 **IP 패킷** 최대 크기
- **프레임 1518** = 헤더 14 + 1500 + FCS 4
- 자세한 건 [11장](#11-mtu-깊게-보기)

---

## 3. MAC 주소

### 3-1. 구조와 표기

- 48비트 = 6바이트, 16진수로 표기
- `00:1A:2B:3C:4D:5E` (일반) = `001A.2B3C.4D5E` (Cisco 표기) → **같은 주소, 구분자만 다름**
- 앞 24비트 **OUI** = 제조사, 뒤 24비트 = 제조사가 붙인 고유 값
- 첫 바이트 맨 끝 비트(I/G): 0이면 유니캐스트, 1이면 멀티캐스트
- 첫 바이트 끝에서 둘째 비트(U/L): 1이면 로컬 관리 주소(직접·소프트웨어가 정한 주소)

> ⚠️ OS의 개인정보 보호 기능(랜덤 MAC), 가상머신, 컨테이너 때문에 공장 출고 MAC이 아닌 주소가 흔하다. **MAC만 보고 사람·장치를 단정하면 안 된다.**

### 3-2. 전달 대상별 종류

| 종류 | 대상 | 예 |
|---|---|---|
| Unicast | 인터페이스 하나 | 일반 PC ↔ PC |
| Broadcast | 같은 브로드캐스트 도메인 전부 | `FF:FF:FF:FF:FF:FF` (ARP 요청) |
| Multicast | 특정 그룹 | IPv4 `01:00:5E:..`, IPv6 `33:33:..` |

### 3-3. MAC vs IP

| | MAC | IPv4 |
|---|---|---|
| 계층 | 2계층 | 3계층 |
| 길이 | 48비트 | 32비트 |
| 역할 | **지금 이 구간**에서 다음에 받을 인터페이스 | 어느 네트워크의 어느 호스트 |
| 범위 | 현재 L2 구간 | 라우터 넘어 끝까지 |
| 라우터 통과 시 | **구간마다 바뀜** | 유지 (NAT 제외) |

---

## 4. 스위치 동작 원리

### 4-1. 핵심 한 줄

> **출발지 MAC으로 배우고(Learning), 목적지 MAC으로 보낸다(Forwarding).**
> 목적지 MAC으로 위치를 배우는 일은 절대 없다.

### 4-2. MAC 주소 테이블 (CAM 테이블)

스위치가 배운 **VLAN + MAC ↔ 포트** 관계. VLAN까지 같이 저장한다는 점이 중요.

| VLAN | MAC | Type | Port |
|---|---|---|---|
| 10 | 00AA.AAAA.AAAA | DYNAMIC | Fa0/1 |
| 10 | 00CC.CCCC.CCCC | DYNAMIC | Fa0/24 |
| 20 | 00BB.BBBB.BBBB | DYNAMIC | Fa0/2 |

### 4-3. 다섯 가지 동작

| 동작 | 언제 | 무엇을 |
|---|---|---|
| **Learning** | 프레임이 들어올 때마다 | 출발지 MAC + 들어온 포트 + VLAN 기록 (이미 있으면 시간 갱신) |
| **Forwarding** | 목적지 MAC을 알고, 다른 포트에 있을 때 | 그 포트로만 전송 (Known Unicast) |
| **Filtering** | 목적지가 들어온 포트와 같은 쪽일 때 | 버림 |
| **Flooding** | 목적지를 모르거나(Unknown Unicast) 브로드캐스트일 때 | **같은 VLAN**의 나머지 모든 포트로 복사 |
| **Aging** | 일정 시간 해당 MAC에서 프레임이 안 오면 | 엔트리 삭제 (Cisco 기본 **300초**) |

> 💡 플러딩도 **VLAN 안에서만** 한다. VLAN 10 브로드캐스트는 VLAN 20 포트로 절대 안 간다.

### 4-4. 판단 표

| 목적지 MAC 상태 | 스위치 동작 |
|---|---|
| 테이블에 있음, 다른 포트 | 해당 포트로만 Forwarding |
| 테이블에 있음, 들어온 포트와 같음 | Filtering |
| 테이블에 없음 | 같은 VLAN 다른 포트로 Flooding |
| `FFFF.FFFF.FFFF` | 같은 VLAN 다른 포트로 Flooding |
| 멀티캐스트 | 기본은 Flooding, IGMP Snooping 같은 기능이 있으면 필요한 포트로만 |

### 4-5. ➕ 스위칭 방식 (교재 밖 보충)

| 방식 | 언제 내보내나 | 장점 | 단점 |
|---|---|---|---|
| Store-and-Forward | 프레임 전부 받고 FCS 검사 후 | 깨진 프레임 차단 | 지연 약간 큼 |
| Cut-Through | 목적지 MAC 6B만 읽고 바로 | 지연 최소 | 깨진 프레임도 전달 |
| Fragment-Free | 처음 64B 받은 뒤 | runt(충돌 조각) 차단 | 절충 |

요즘 Catalyst는 대부분 Store-and-Forward.

---

## 5. 통신 범위: 충돌 도메인 · 브로드캐스트 도메인

### 5-1. 정의

- **충돌 도메인**: 동시에 보내면 신호가 부딪힐 수 있는 범위 (L1 개념). 허브 시절의 문제.
- **브로드캐스트 도메인**: L2 브로드캐스트가 닿는 범위 (L2 개념). 보통 **VLAN 1개 = 서브넷 1개 = 브로드캐스트 도메인 1개**

### 5-2. 장비별로 나누는가?

| 장비 | 충돌 도메인 | 브로드캐스트 도메인 |
|---|---|---|
| 허브 | ❌ 하나로 묶음 | ❌ |
| 스위치 | ✅ 포트마다 분리 | ❌ (VLAN 쓰면 VLAN마다 분리 ✅) |
| 라우터 | ✅ 인터페이스마다 | ✅ 인터페이스마다 |

> 📝 라우터 1대에 스위치 2대가 각각 붙어 있고 VLAN이 없으면 → 브로드캐스트 도메인 **2개**
> 📝 스위치가 여러 대 이어져 있어도 **같은 VLAN이면 같은 브로드캐스트 도메인**

### 5-3. Duplex와 Auto-Negotiation

| | Half Duplex | Full Duplex |
|---|---|---|
| 방식 | 한 번에 한 방향 (무전기) | 동시에 송수신 (전화) |
| 충돌 | 가능 (CSMA/CD 필요) | 없음 |

- 요즘 스위치 환경은 Full Duplex → 충돌 도메인의 실무 의미는 줄었고, **브로드캐스트 도메인 설계가 핵심**
- Auto-Negotiation: 양쪽이 지원하는 최적 Speed·Duplex를 자동 협상. **양쪽 다 auto**가 기본
- ⚠️ 한쪽만 수동 고정하면 상대는 Half로 떨어질 수 있음 → **Duplex mismatch** (느림, late collision, CRC 오류 증가)

### 5-4. 브로드캐스트를 만드는 트래픽

- ARP Request
- DHCP Discover / Request
- NetBIOS 등 이름·서비스 탐색
- (브로드캐스트는 아니지만) Unknown Unicast 플러딩도 도메인 전체로 퍼짐

### 5-5. 브로드캐스트 도메인이 너무 크면

- 모든 장비가 브로드캐스트를 받아 CPU로 처리 → 성능 저하
- ARP 스푸핑, DHCP 스푸핑 같은 L2 공격 범위 확대
- 장애가 퍼지는 범위 확대
- ➡️ 보통 /24(254대) 이하로, 부서·용도별로 VLAN 분리

### 5-6. ➕ 브로드캐스트 스톰

이더넷 헤더에는 **TTL이 없다** → L2 루프가 생기면 브로드캐스트가 끝없이 돌면서 불어나 몇 초 만에 도메인 전체 마비.

| 대책 | 역할 |
|---|---|
| STP | 루프 경로를 논리적으로 막음 |
| PortFast + BPDU Guard | PC 포트에 스위치가 꽂히면 포트 차단(err-disabled) |
| Storm Control | 포트별 브로드캐스트 비율 상한 |

```cisco
interface fa0/2
 spanning-tree portfast
 spanning-tree bpduguard enable
 storm-control broadcast level 1.00
 storm-control action shutdown
```

### 5-7. ➕ 라우터가 브로드캐스트를 대신 넘겨 주는 경우: DHCP 릴레이

DHCP 서버가 다른 서브넷에 있으면 라우터(또는 SVI)가 DHCP 브로드캐스트를 받아 **유니캐스트로 바꿔** 서버에 전달한다. 도메인을 넓히는 게 아니라 대리 전달.

```cisco
interface vlan 10
 ip helper-address 192.168.100.10
```

### 5-8. ➕ IPv6에는 브로드캐스트가 없다

ARP 대신 **NDP**가 **멀티캐스트**(Solicited-Node, `FF02::1:FFxx:xxxx`)를 쓴다. 다만 "브로드캐스트 도메인"이라는 말은 L2 플러딩 범위를 뜻하는 관용어로 계속 쓴다.

---

## 6. ARP와 스위치가 같이 움직이는 과정

### 6-1. 같은 서브넷 (PC-A 192.168.10.11 → PC-B 192.168.10.12, /24)

1. PC-A: 마스크로 계산해 보니 **같은 서브넷** → 상대 MAC이 필요
2. ARP 캐시에 없음 → **ARP Request를 브로드캐스트**로 보냄
3. 스위치: PC-A의 MAC + 들어온 포트 **학습**
4. 스위치: 브로드캐스트니까 같은 VLAN 나머지 포트로 **플러딩**
5. PC-B: "내 IP네" → **ARP Reply를 유니캐스트**로 응답
6. 스위치: 이번엔 PC-B의 MAC + 포트 **학습**
7. PC-A: ARP 캐시에 저장 → 이제 ICMP·실제 패킷을 PC-B MAC으로 전송 (스위치는 해당 포트로만 Forwarding)

> 💡 첫 ping 1개가 실패(Request timed out)하는 건 이 ARP 과정 때문인 경우가 많다. 정상.

### 6-2. 누가 무엇을 저장하나

| 저장 위치 | 관계 | 확인 명령 |
|---|---|---|
| **호스트 ARP 캐시** | IP ↔ MAC | Windows `arp -a` |
| **스위치 MAC 테이블** | VLAN + MAC ↔ 포트 | Cisco `show mac address-table` |

### 6-3. 다른 서브넷

목적지가 다른 서브넷이면 상대 MAC을 구하지 않는다. **게이트웨이 MAC을 ARP로 구해서** 게이트웨이로 보낸다.

- 프레임 목적지 MAC = **게이트웨이**
- 패킷 목적지 IP = **최종 목적지**

---

## 7. VLAN

### 7-1. 왜 쓰나

VLAN = 스위치(들)을 **논리적으로 여러 LAN으로 쪼개는** 기술. 같은 스위치에 꽂혀 있어도 VLAN이 다르면 다른 브로드캐스트 도메인.

- 부서·용도별 분리
- 브로드캐스트 범위 축소
- 물리 위치와 무관하게 같은 LAN 구성
- 변경·확장 관리가 쉬움
- 나중에 라우터·방화벽·ACL로 정책 걸 **경계**를 만들어 줌

> ⚠️ VLAN이 보안을 다 해결해 주진 않는다. VLAN 간 통신 정책은 **L3 이상(라우터, L3 스위치, 방화벽, ACL)** 에서 건다.

### 7-2. VLAN과 서브넷은 1:1

| VLAN | 이름 | 용도 | 서브넷 |
|---|---|---|---|
| 10 | DEV | 개발팀 | 192.168.10.0/24 |
| 20 | SEC | 보안팀 | 192.168.20.0/24 |
| 30 | GUEST | 방문자 | 192.168.30.0/24 |

VLAN 10 ↔ 20 통신은 L2만으로는 불가 → **Inter-VLAN Routing** 필요 (Router-on-a-Stick 또는 L3 스위치 SVI).

### 7-3. VLAN ID 범위

802.1Q의 VID는 12비트 → 0~4095, 그중 **0과 4095는 예약**.

| 범위 | 이름 | 비고 |
|---|---|---|
| 1 | Default VLAN | 모든 포트 기본값, **삭제 불가** |
| 2~1001 | Normal Range | 평소 쓰는 범위 |
| 1002~1005 | 레거시 예약 | Token Ring/FDDI용, 삭제 불가 |
| 1006~4094 | Extended Range | 구형 장비는 VTP transparent/v3 필요 |

➕ Normal Range VLAN 정보는 running-config가 아니라 플래시의 **`vlan.dat`** 에 저장된다.

### 7-4. VLAN 1을 그냥 두면?

설정 안 한 포트는 전부 VLAN 1, 기본 Native VLAN도 1, CDP·VTP·DTP 같은 제어 트래픽도 VLAN 1. 실습에선 괜찮지만 실무에서는 **사용자 · 관리 · Native VLAN을 분리**해서 설계한다. → [10장](#10-vlan-보안-더블-태깅과-native-vlan-취약점)

---

## 8. Access · Trunk · 802.1Q

### 8-1. Access 포트

- VLAN **하나**에 소속, PC·프린터·서버·IP 카메라 등 연결
- PC는 태그 없는 프레임을 보냄 → 스위치가 "이 포트는 VLAN 10" 이라 보고 VLAN 10으로 처리
- **PC는 자기가 몇 번 VLAN인지 모른다.** VLAN 소속은 스위치 포트 설정이 정한다

```cisco
interface fa0/1
 switchport mode access
 switchport access vlan 10
```

### 8-2. Trunk 포트가 필요한 이유

스위치 두 대에 VLAN 10, 20이 다 있을 때 VLAN마다 케이블을 따로 꽂으면 VLAN이 늘 때마다 포트·케이블이 늘어난다. → **링크 하나로 여러 VLAN을 보내고, 프레임마다 VLAN 번호 태그를 붙여 구분**하는 게 트렁크.

### 8-3. 802.1Q 태그 (4바이트)

출발지 MAC 바로 뒤에 끼워 넣고, 프레임이 바뀌었으니 **FCS는 다시 계산**.

```text
| TPID 16bit | PCP 3bit | DEI 1bit | VID 12bit |
|  0x8100    | 우선순위  | 폐기가능  | VLAN 번호  |
```

| 필드 | 의미 |
|---|---|
| TPID | "802.1Q 태그 프레임이다" 표시 (`0x8100`) |
| PCP | 우선순위 0~7 (802.1p CoS, QoS에 사용) |
| DEI | 혼잡 시 먼저 버려도 되는지 (옛 이름 CFI) |
| VID | VLAN ID → 사용 가능 **1~4094** |

### 8-4. Tagged vs Untagged

| 구간 | 태그 |
|---|---|
| PC ↔ Access 포트 | 없음 |
| 스위치 ↔ 스위치 Trunk | 있음 |
| Trunk 위의 **Native VLAN** 트래픽 | **없음** (Cisco 기본 동작) |

### 8-5. Allowed VLAN

```cisco
interface fa0/24
 switchport mode trunk
 switchport trunk allowed vlan 10,20
```

양쪽 스위치에 VLAN이 있어도 허용 목록에서 빠지면 트렁크를 못 지나간다.

> 💥 **실무 사고 1순위**: `allowed vlan 30` 은 목록을 **덮어쓴다** (10,20이 사라짐). 추가할 땐 반드시 `add`.

```cisco
switchport trunk allowed vlan add 30      ! 추가
switchport trunk allowed vlan remove 20   ! 제거
switchport trunk allowed vlan except 1    ! 1만 빼고 전부
no switchport trunk allowed vlan          ! 기본값(전체 허용)으로
```

### 8-6. ➕ ISL vs 802.1Q

| | 802.1Q | ISL |
|---|---|---|
| 표준 | IEEE 표준 | Cisco 독자 (거의 퇴출) |
| 방식 | 4B 태그 **삽입** | 프레임 전체를 26B 헤더 + 4B CRC로 **캡슐화** |
| Native VLAN | 있음 | **없음** (전부 캡슐화하니까 untagged 개념 자체가 없음) |

Packet Tracer의 2960은 802.1Q만 지원 → `switchport trunk encapsulation dot1q` 입력 불필요(명령 자체가 없을 수 있음). 3560 같은 장비에서만 필요.

### 8-7. ➕ DTP (Dynamic Trunking Protocol)

Cisco 독자. 포트끼리 트렁크 할지 자동 협상.

| 모드 | 동작 |
|---|---|
| `access` | 무조건 액세스 |
| `trunk` | 무조건 트렁크 |
| `dynamic desirable` | 적극적으로 트렁크 하자고 요청 |
| `dynamic auto` | 상대가 요청하면 응함 (수동적) |
| `nonegotiate` | DTP 메시지 끔 |

| | auto | desirable | trunk | access |
|---|---|---|---|---|
| **auto** | **Access** | Trunk | Trunk | Access |
| **desirable** | Trunk | Trunk | Trunk | Access |
| **trunk** | Trunk | Trunk | Trunk | ⚠️ 불일치 |
| **access** | Access | Access | ⚠️ 불일치 | Access |

> ⚠️ 암기: **auto + auto = Access** (둘 다 기다리기만 함)
> 🔒 보안상 DTP는 다 끄고 trunk/access를 **명시**한다.

### 8-8. Access vs Trunk 비교

| | Access | Trunk |
|---|---|---|
| 연결 대상 | PC, 프린터, 일반 서버 | 스위치, 라우터, VLAN 지원 서버·AP |
| VLAN 수 | 1개 | 여러 개 |
| 태그 | 없음 | 802.1Q 태그 |
| VLAN 결정 기준 | 포트에 설정된 Access VLAN | 프레임의 태그 (없으면 Native VLAN) |

### 8-9. ➕ "트렁킹"이라는 말의 다른 뜻

| 분야 | 뜻 |
|---|---|
| VLAN 트렁킹 | 이 노트의 의미 |
| 포트 트렁킹 | 링크 여러 개를 하나로 묶기. 표준명 **LACP(802.3ad)**, Cisco는 **EtherChannel**. HP 등이 "trunk"라고 부름 |
| 전화망 | 교환기 사이 공용 회선 |
| 무선 | TRS(주파수 공용 통신) |

---

## 9. Native VLAN

### 9-1. 정의

802.1Q 트렁크에서 **태그 없이 보내는 VLAN**.
- 보낼 때: Native VLAN 프레임은 태그를 안 붙임
- 받을 때: **태그 없는 프레임이 오면 Native VLAN 것으로 간주** ← 모든 취약점의 출발점
- Cisco 기본값 **VLAN 1**

왜 있나: 802.1Q를 모르는 옛 장비·허브와의 호환, CDP·VTP·DTP 같은 제어 트래픽 전달.

### 9-2. 설정

```cisco
vlan 99
 name NATIVE
interface fa0/24
 switchport mode trunk
 switchport trunk native vlan 99
```

VLAN 99를 먼저 만들고, **트렁크 반대편에도 똑같이** 설정.

### 9-3. Native VLAN 불일치

```text
SW1 (native 1) ── untagged (원래 VLAN 1 트래픽) ──▶ SW2 (native 99) → VLAN 99로 해석!
```

- 두 VLAN이 몰래 이어져 버림(브리징) → 보안 경계 붕괴
- Cisco의 탐지: CDP 로그 `%CDP-4-NATIVE_VLAN_MISMATCH`, PVST+는 포트를 **PVID inconsistent**로 막음
- ⚠️ CDP를 꺼 뒀거나 타사 장비면 탐지 못 할 수 있음

---

## 10. VLAN 보안: 더블 태깅과 Native VLAN 취약점

### 10-1. 더블 태깅 공격 (VLAN Hopping)

공격자가 VLAN 1(= Native VLAN) 포트에 있고, 목표는 VLAN 20 서버.

```mermaid
sequenceDiagram
    participant A as 공격자 (VLAN 1)
    participant S1 as SW1
    participant S2 as SW2
    participant T as 목표 (VLAN 20)
    A->>S1: [태그 1][태그 20][데이터]
    Note over S1: 바깥 태그 1 = Native VLAN<br/>트렁크로 내보낼 때 바깥 태그 제거
    S1->>S2: [태그 20][데이터]
    Note over S2: 남은 태그 20을 정상 태그로 믿음
    S2->>T: VLAN 20으로 전달
    T--xA: 응답은 공격자에게 안 돌아옴 (단방향)
```

**성립 조건**: ① 공격자 포트 VLAN = Native VLAN ② Native가 untagged로 전송 ③ 목표 VLAN이 트렁크에 허용 ④ 스위치 2대 이상
**한계**: 단방향이라 TCP 세션은 어렵지만 DoS, UDP 기반 공격엔 쓰일 수 있음

### 10-2. VLAN Hopping 두 종류

| 유형 | 방법 | 막는 법 |
|---|---|---|
| 스위치 스푸핑 | DTP로 스위치인 척 → 트렁크 형성 → 허용 VLAN 전부 접근 | 액세스 포트 `mode access` + `nonegotiate` |
| 더블 태깅 | Native VLAN의 태그 제거 동작 악용 | Native VLAN 변경 + Native 태깅 강제 |

### 10-3. Native VLAN 관련 취약점 모음

근본 원인 = **"태그 없으면 Native VLAN"** + **VLAN 1 기본값**

| # | 취약점 | 내용 |
|---|---|---|
| 1 | 더블 태깅 | Native VLAN에 사용자 포트가 섞여 있으면 성립 |
| 2 | VLAN 1 남용 | 사용자·관리·제어 트래픽이 한곳에 → 관리 인터페이스 접근 시도, CDP로 장비 모델·IOS 버전·IP 정찰, VTP/STP 위조 메시지 |
| 3 | Native 불일치 | 두 VLAN이 의도치 않게 이어짐 |
| 4 | 노출된 트렁크 | 서버(하이퍼바이저)·AP·IP 전화기·방화벽 쪽 트렁크가 뚫리면 태그 없는 프레임만으로 Native VLAN 진입. Native = 관리 VLAN이면 치명적 |
| 5 | DTP와 결합 | 트렁크를 맺어 버리면 위 공격이 훨씬 쉬워짐 |

> 💡 VLAN 1은 지울 수 없고 제어 프로토콜이 계속 쓴다. 목표는 "VLAN 1 삭제"가 아니라 **사용자·관리 트래픽을 VLAN 1에서 빼내는 것**.

### 10-4. 하드닝 템플릿

```cisco
! 1) 아무도 안 쓰는 Native 전용 VLAN, 미사용 포트용 VLAN
vlan 999
 name NATIVE_UNUSED
vlan 998
 name PARKING

! 2) Native VLAN에도 태그를 강제 → 더블 태깅 원천 차단
vlan dot1q tag native

! 3) 트렁크
interface fa0/24
 switchport mode trunk
 switchport trunk native vlan 999
 switchport trunk allowed vlan 10,20
 switchport nonegotiate

! 4) 액세스 포트
interface range fa0/1 - 23
 switchport mode access
 switchport nonegotiate
 spanning-tree portfast
 spanning-tree bpduguard enable

! 5) 안 쓰는 포트
interface range gi0/1 - 2
 switchport mode access
 switchport access vlan 998
 shutdown

! 6) 관리 IP는 전용 VLAN으로, VLAN 1 SVI는 끄기
interface vlan 1
 shutdown
interface vlan 100
 ip address 10.0.100.2 255.255.255.0
```

**체크리스트**
- [ ] Native VLAN을 미사용 전용 VLAN으로
- [ ] `vlan dot1q tag native`
- [ ] 트렁크 양쪽 Native 일치
- [ ] 허용 VLAN 최소화 (VLAN 1·Native는 가능하면 제외)
- [ ] 모든 포트 DTP 끄기
- [ ] 미사용 포트 shutdown + 격리 VLAN
- [ ] 관리 SVI를 전용 VLAN으로
- [ ] 외부 경계 포트 CDP/LLDP 끄기
- [ ] BPDU Guard / Root Guard
- [ ] (다음 단계) DHCP Snooping, DAI, Port Security, 802.1X

### 10-5. 더블 태깅의 "좋은" 버전: QinQ (802.1ad)

통신사가 일부러 태그를 두 겹 쓰는 표준 기술.

```text
| Dst MAC | Src MAC | S-Tag 0x88A8 | C-Tag 0x8100 | Type | Payload | FCS |
                      └ 통신사 VLAN   └ 고객 VLAN
```

- 고객끼리 같은 VLAN 번호를 써도 안 섞임
- VLAN 4094개 한계를 사실상 확장
- 메트로 이더넷에서 사용
- 태그 2개 = +8B → MTU 조정 필요

> 구조는 같지만, 공격은 **Native VLAN 태그 제거를 악용**한 것이고 QinQ는 **망 계층을 나누려고 설계**된 것.

---

## 11. MTU 깊게 보기

### 11-1. 크기 계산

```text
헤더 14 + Payload ≤1500(=MTU) + FCS 4 = 1518
                + 802.1Q 4                 = 1522
                + QinQ 추가 4              = 1526  ← 1518 살짝 넘는 걸 baby giant 라고 부름
```

구형 장비는 baby giant를 오류(giant)로 볼 수 있어서 QinQ·MPLS 망에서는 시스템 MTU를 넉넉히 올린다.

### 11-2. MTU보다 큰 패킷이 오면

| 상황 | 동작 |
|---|---|
| IPv4, DF 비트 꺼짐 | 라우터가 **단편화** → 목적지에서 재조립 (부하·지연↑, 조각 하나 잃으면 전체 재전송) |
| IPv4, DF 비트 켜짐 | 버리고 ICMP **Type 3 Code 4** (Fragmentation Needed) 회신 |
| IPv6 | 중간 라우터 단편화 **금지**, 버리고 ICMPv6 **Packet Too Big** 회신 |

### 11-3. PMTUD와 블랙홀

- **PMTUD**: DF를 켜고 보내서 돌아오는 ICMP로 경로 최소 MTU를 알아냄
- **블랙홀**: 방화벽이 ICMP를 통째로 막으면 통보가 안 옴 → 큰 패킷만 계속 사라짐

증상 🔍: ping·작은 요청은 됨 / 웹 페이지가 로딩 중 멈춤 / SSH는 붙는데 큰 출력에서 멈춤 / 파일 전송이 시작만 하고 진행 안 됨
➡️ ICMP를 다 막지 말고 **Type 3 Code 4, ICMPv6 Packet Too Big은 허용**

### 11-4. MTU vs MSS

```text
MSS = MTU − IP 헤더 20 − TCP 헤더 20 = 1500 − 40 = 1460
```

TCP는 SYN에서 MSS를 교환. 라우터가 SYN의 MSS를 줄여 주는 **MSS 클램핑**(`ip tcp adjust-mss`)을 쓰면 PMTUD 없이도 단편화를 피함 → 실무에서 많이 씀.

### 11-5. 터널·캡슐화별 MTU

| 환경 | 오버헤드 | 보통 MTU |
|---|---|---|
| 이더넷 | — | 1500 |
| PPPoE | 8B | **1492** (집 인터넷에서 자주 보는 값) |
| GRE | 24B | 1476 |
| IPsec | 50~70B+ | ~1400 |
| VXLAN | 50B | 안쪽 1500 유지하려면 바깥 ≥1550 |
| MPLS | 라벨당 4B | 라벨 수만큼 |

### 11-6. 점보 프레임

데이터센터·스토리지(iSCSI, NFS)에서 MTU 9000. 패킷 수가 줄어 CPU·헤더 오버헤드 감소.
⚠️ **경로상 NIC·스위치·라우터가 전부 같아야** 한다. 한 군데라도 다르면 블랙홀.

### 11-7. 확인과 설정

```bash
# 1472 + ICMP 8 + IP 20 = 1500
ping -f -l 1472 <IP>      # Windows
ping -M do -s 1472 <IP>   # Linux
ping -D -s 1472 <IP>      # macOS
```

```cisco
interface gi0/0
 mtu 1500                ! L2 인터페이스 기준
 ip mtu 1400             ! IP 패킷 기준
 ip tcp adjust-mss 1360  ! ip mtu − 40
system mtu 9000          ! Catalyst 전체, 모델에 따라 재부팅 필요
```

> ⚠️ `mtu` (L2) vs `ip mtu` (L3) 헷갈리지 않기

---

## 12. Cisco IOS 기본 조작

### 12-1. 모드

| 모드 | 프롬프트 | 용도 |
|---|---|---|
| User EXEC | `Switch>` | 제한된 확인 |
| Privileged EXEC | `Switch#` | 전체 확인·관리 |
| Global Config | `Switch(config)#` | 장비 전체 설정 |
| Interface Config | `Switch(config-if)#` | 포트 설정 |
| VLAN Config | `Switch(config-vlan)#` | VLAN 이름 등 |

```cisco
Switch> enable
Switch# configure terminal
Switch(config)# interface fa0/1
Switch(config-if)# exit      ! 한 단계 위로
Switch(config)# end          ! 바로 Privileged EXEC로
```

### 12-2. 알아 두면 편한 것

- 설정 모드에서 show 쓰려면 앞에 `do` → `do show vlan brief`
- 설정 지우기는 앞에 `no` → `no switchport access vlan 10`
- ⚠️ `no vlan 10` 은 VLAN 자체를 지운다 → 그 VLAN 포트들 통신 끊김. 영향 범위 확인 후 사용
- 저장: `copy running-config startup-config` (안 하면 재부팅 시 날아감)
  - running-config = RAM, 지금 동작 중
  - startup-config = NVRAM, 부팅 때 읽음
- Packet Tracer 파일 저장(.pkt)과 장비 설정 저장은 **별개**

---

## 13. 실습 정리 (Packet Tracer)

### 13-1. 목표

스위치 2대에 VLAN 10·20을 만들고, 같은 VLAN은 스위치를 건너서도 통신되고 다른 VLAN은 안 되는 것을 확인. MAC 학습을 관찰.

### 13-2. 구성

```text
 PC-A (VLAN10)        PC-C (VLAN10)
   │ Fa0/1               │ Fa0/1
  [SW1]──Fa0/24 ═══ Fa0/24──[SW2]      ═══ 802.1Q Trunk
   │ Fa0/2               │ Fa0/2
 PC-B (VLAN20)        PC-D (VLAN20)
```

| PC | 스위치 포트 | VLAN | IP | 게이트웨이 |
|---|---|---|---|---|
| PC-A | SW1 Fa0/1 | 10 | 192.168.10.11/24 | 없음 |
| PC-B | SW1 Fa0/2 | 20 | 192.168.20.11/24 | 없음 |
| PC-C | SW2 Fa0/1 | 10 | 192.168.10.12/24 | 없음 |
| PC-D | SW2 Fa0/2 | 20 | 192.168.20.12/24 | 없음 |

- 장비: 2960 × 2, PC × 4. 스위치 사이도 Straight-Through 써도 됨 (Auto-MDIX)
- 라우터가 없으니 게이트웨이는 비워 둠 (Inter-VLAN Routing은 다음 실습에서)

### 13-3. 설정 (SW1, SW2 거의 동일)

```cisco
enable
configure terminal
hostname SW1
!
vlan 10
 name DEV
vlan 20
 name SEC
!
interface fa0/1
 description PC-A_VLAN10
 switchport mode access
 switchport access vlan 10
interface fa0/2
 description PC-B_VLAN20
 switchport mode access
 switchport access vlan 20
interface fa0/24
 description TRUNK_TO_SW2
 switchport mode trunk
 switchport trunk allowed vlan 10,20
end
copy running-config startup-config
```

SW2는 hostname, description(PC-C, PC-D, TRUNK_TO_SW1)만 바꿔서 동일하게.

> 💡 **VLAN은 스위치마다 따로 만들어야 한다.** SW1에 만들었다고 트렁크 타고 SW2에 생기지 않는다 (VTP를 안 쓰는 한).
> 💡 VLAN 이름은 사람 보기용, 실제 구분은 **번호(ID)**.

### 13-4. 검증

| 확인 | 명령 | 기대 결과 |
|---|---|---|
| VLAN 존재·이름·포트 | `show vlan brief` | 10 DEV(Fa0/1), 20 SEC(Fa0/2). **트렁크 포트는 여기 안 보임** |
| 트렁크 | `show interfaces trunk` | Fa0/24 trunking, 802.1q, native 1, allowed 10,20 |
| 포트 상세 | `show interfaces fa0/1 switchport` | Administrative/Operational Mode, Access VLAN |
| 링크 | `show interfaces status` | connected |

| 테스트 | 결과 | 이유 |
|---|---|---|
| PC-A → PC-C (`ping 192.168.10.12`) | ✅ 성공 (첫 1개 실패 가능) | 같은 VLAN, 트렁크로 전달 |
| PC-B → PC-D | ✅ 성공 | 같은 VLAN |
| PC-A → PC-B / PC-D | ❌ 실패가 **정상** | 다른 서브넷인데 게이트웨이·L3 장비 없음 |

### 13-5. MAC 테이블 관찰

ping 후 SW1에서 `show mac address-table`:

| VLAN | MAC | Port | 해석 |
|---|---|---|---|
| 10 | PC-A | Fa0/1 | 직접 연결 |
| 10 | PC-C | **Fa0/24** | SW1 입장에선 SW2 쪽에 있음 |
| 20 | PC-B | Fa0/2 | 직접 연결 |
| 20 | PC-D | **Fa0/24** | 원격 PC 둘 다 트렁크 포트 쪽 |

```cisco
show mac address-table vlan 10
clear mac address-table dynamic   ! 스위치 MAC 테이블만 지움 (PC ARP 캐시는 그대로)
show mac address-table dynamic
```

지우고 다시 ping 하면 재학습되는 걸 볼 수 있다.

### 13-6. Simulation 모드에서 볼 포인트

필터를 ARP, ICMP만 두고 Capture/Forward로 한 칸씩:
- ARP Request 목적지 MAC = 브로드캐스트
- SW1이 VLAN 10 안에서만 플러딩, 트렁크로 넘길 때 VLAN 10 표시
- **VLAN 20의 PC-D에는 VLAN 10 브로드캐스트가 안 감** ← VLAN이 브로드캐스트 도메인을 나눈다는 증거
- PDU 상세에서 Src/Dst MAC, EtherType, Src/Dst IP, ICMP 타입, 들어오고 나간 인터페이스 확인
- 같은 IP 패킷이라도 링크 종류(Access/Trunk)에 따라 이더넷 헤더·VLAN 정보가 달라짐

---

## 14. 트러블슈팅

### 14-1. 순서 (한 번에 여러 개 바꾸지 않기)

1. PC IP·마스크
2. PC ↔ 스위치 링크 up?
3. 꽂힌 포트 번호가 맞나?
4. 그 포트의 Access VLAN
5. 양쪽 스위치에 VLAN 존재?
6. 스위치 사이가 트렁크인가?
7. 트렁크 Allowed VLAN
8. MAC 테이블에 예상 포트로 학습되나?
9. 같은 VLAN 테스트인지 다른 VLAN 테스트인지 구분해서 해석

### 14-2. 증상별

| 증상 | 의심 | 확인 | 조치 |
|---|---|---|---|
| 같은 스위치 같은 VLAN도 안 됨 | IP·마스크, 포트 down, Access VLAN 오류 | PC 설정, `show interfaces status`, `show vlan brief` | IP·포트 VLAN 수정 |
| 같은 스위치는 되는데 건너편 스위치로 안 됨 | 트렁크 미구성·down | `show interfaces trunk` | 양쪽 트렁크·링크 |
| VLAN 10은 되는데 20만 안 됨 | VLAN 20 미생성, Allowed 제외 | `show vlan brief`, `show interfaces trunk` | VLAN 생성, `allowed vlan add 20` |
| 다른 VLAN끼리 안 됨 | 정상 (L3 없음) | 게이트웨이·라우팅 장비 유무 | Inter-VLAN Routing 구성 |
| MAC이 엉뚱한 포트에 보임 | 케이블 잘못 꽂음, 장치 이동 | `show mac address-table` | 연결 수정 후 재학습 |
| 트렁크 경고, untagged 트래픽 이상 | Native VLAN 불일치 | `show interfaces trunk`, CDP 로그 | 양쪽 Native 일치 |
| 트렁크가 안 맺힘 | DTP auto + auto | `show interfaces fa0/24 switchport` | 한쪽 이상 `mode trunk` |
| 느리고 오류 많음 | Duplex mismatch | `show interfaces` (late collision, CRC) | 양쪽 auto 또는 양쪽 동일 고정 |
| 작은 건 되는데 큰 전송이 멈춤 | MTU / PMTUD 블랙홀 | DF ping | MTU 맞추기, MSS 클램핑, ICMP 허용 |
| 네트워크 전체가 갑자기 마비 | 브로드캐스트 스톰 (L2 루프) | 브로드캐스트 카운터 급증, STP 토폴로지 변경 | 루프 링크 차단, BPDU Guard·Storm Control |
| 포트가 갑자기 꺼짐 | err-disabled (BPDU Guard 등) | `show interfaces status err-disabled` | 원인 제거 후 `shutdown` → `no shutdown` |
| 첫 ping 하나만 실패 | ARP·MAC 학습 중 | 다시 ping | 정상 |

### 14-3. 명령어 치트시트

| 목적 | 명령 |
|---|---|
| VLAN·포트 소속 | `show vlan brief` |
| 트렁크·Native·Allowed | `show interfaces trunk` |
| 포트 모드·DTP 상태 | `show interfaces fa0/1 switchport` |
| MAC 테이블 | `show mac address-table [vlan N]` |
| 에이징 시간 | `show mac address-table aging-time` |
| 포트 상태 한눈에 | `show interfaces status` |
| 인터페이스 상세·오류·MTU | `show interfaces fa0/1` |
| 특정 포트 설정만 | `show running-config interface fa0/24` |
| CDP 이웃 (Native VLAN도 보임) | `show cdp neighbors detail` |
| STP 불일치 포트 | `show spanning-tree inconsistentports` |
| err-disabled | `show interfaces status err-disabled` |

---

## 15. 🧠 자기 점검 문제

답을 먼저 생각해 보고 펼쳐서 확인하기.

**Q1.** 스위치는 어떤 주소로 학습하고, 어떤 주소로 전달을 결정할까?
<details><summary>정답</summary>출발지 MAC으로 학습, 목적지 MAC으로 전달.</details>

**Q2.** 일반 이더넷 프레임의 최소·최대 크기와, 802.1Q 태그가 붙으면?
<details><summary>정답</summary>64B ~ 1518B. 태그가 붙으면 최대 1522B. (Preamble·SFD 제외)</details>

**Q3.** `00:1A:2B:3C:4D:5E` 와 `001A.2B3C.4D5E` 는 다른 주소일까?
<details><summary>정답</summary>같은 주소. 표기만 다르다(Cisco 표기).</details>

**Q4.** 목적지 MAC이 테이블에 없을 때 스위치는?
<details><summary>정답</summary>들어온 포트를 뺀 같은 VLAN 포트로 Flooding (Unknown Unicast Flooding). 응답이 오면 그때 학습.</details>

**Q5.** 라우터 1대에 스위치 3대가 각각 연결, VLAN 없음. 브로드캐스트 도메인 수는?
<details><summary>정답</summary>3개. 라우터 인터페이스마다 나뉜다.</details>

**Q6.** 스위치 2대가 트렁크로 연결되어 있고 둘 다 VLAN 10·20을 쓴다. 브로드캐스트 도메인 수는?
<details><summary>정답</summary>2개. 스위치 수와 상관없이 같은 VLAN이면 같은 브로드캐스트 도메인.</details>

**Q7.** 호스트 ARP 캐시와 스위치 MAC 테이블은 각각 무엇을 저장할까?
<details><summary>정답</summary>ARP 캐시 = IP ↔ MAC, MAC 테이블 = VLAN·MAC ↔ 포트.</details>

**Q8.** 다른 서브넷으로 보낼 때 프레임의 목적지 MAC은?
<details><summary>정답</summary>기본 게이트웨이의 MAC. (목적지 IP는 최종 목적지)</details>

**Q9.** PC는 자신이 VLAN 10이라는 걸 알고 있을까?
<details><summary>정답</summary>모른다. 태그 없는 프레임을 보낼 뿐이고, VLAN 소속은 스위치 포트 설정이 정한다.</details>

**Q10.** 802.1Q 태그 크기, VID 비트 수, 사용 가능한 VLAN 범위는?
<details><summary>정답</summary>4바이트, 12비트, 1~4094 (0과 4095 예약).</details>

**Q11.** 양쪽 포트 모두 `dynamic auto` 면?
<details><summary>정답</summary>Access. 둘 다 요청을 기다리기만 하므로 트렁크가 안 맺힌다.</details>

**Q12.** `switchport trunk allowed vlan 30` 을 입력했더니 VLAN 10·20이 끊겼다. 왜?
<details><summary>정답</summary>목록을 덮어썼기 때문. 추가하려면 `allowed vlan add 30`.</details>

**Q13.** ISL에는 Native VLAN이 왜 없을까?
<details><summary>정답</summary>모든 프레임을 캡슐화하니까 "태그 없는 프레임"이라는 개념 자체가 없다.</details>

**Q14.** 트렁크 양쪽 Native VLAN이 1과 99로 다르면 무슨 일이?
<details><summary>정답</summary>태그 없는 프레임이 반대편에서 다른 VLAN으로 해석돼 두 VLAN이 섞인다. CDP가 mismatch 로그, PVST+가 PVID inconsistent로 포트 차단.</details>

**Q15.** 더블 태깅 공격이 성립하려면 공격자 포트는 어떤 VLAN이어야 할까? 왜 단방향일까?
<details><summary>정답</summary>트렁크의 Native VLAN과 같은 VLAN. 응답은 정상 경로로 가서 공격자에게 돌아오지 않기 때문.</details>

**Q16.** 더블 태깅을 원천 차단하는 전역 명령은?
<details><summary>정답</summary>`vlan dot1q tag native` (Native VLAN에도 태그를 붙여 바깥 태그가 벗겨지지 않게 함)</details>

**Q17.** QinQ에서 S-Tag와 C-Tag는 누가 쓰고 TPID는?
<details><summary>정답</summary>S-Tag = 통신사(0x88A8), C-Tag = 고객(0x8100).</details>

**Q18.** PPPoE 환경의 MTU와 맞는 MSS는?
<details><summary>정답</summary>MTU 1492, MSS 1452 (1492 − 40).</details>

**Q19.** ping은 되는데 웹 페이지가 로딩 중에 멈춘다. 1순위 의심은?
<details><summary>정답</summary>PMTUD 블랙홀. 경로에 MTU 작은 구간이 있는데 ICMP Fragmentation Needed가 막힌 상태.</details>

**Q20.** L2 루프가 생기면 브로드캐스트가 끝없이 도는 근본 이유는?
<details><summary>정답</summary>이더넷 헤더에 TTL 같은 수명 필드가 없어서.</details>

**Q21.** SW1에 VLAN 10을 만들었다. 트렁크로 연결된 SW2에도 자동으로 생길까?
<details><summary>정답</summary>아니다(VTP 미사용 시). 스위치마다 따로 만들어야 한다.</details>

**Q22.** `clear mac address-table dynamic` 을 하면 PC의 ARP 캐시도 지워질까?
<details><summary>정답</summary>아니다. 스위치 MAC 테이블만 지운다.</details>

---

## 16. 📄 한 장 요약

```text
[스위치]
  출발지 MAC → 학습 (VLAN + MAC ↔ 포트),  목적지 MAC → 전달
  모르면/브로드캐스트면 → 같은 VLAN 안에서만 Flooding,  300초 안 쓰면 Aging

[프레임]
  64 ~ 1518B (태그 +4 → 1522, QinQ → 1526),  MTU 1500 = 안에 실리는 IP 패킷 크기
  EtherType: 0800 IPv4 / 0806 ARP / 86DD IPv6 / 8100 802.1Q / 88A8 QinQ

[도메인]
  충돌 = 스위치 포트마다,  브로드캐스트 = 라우터 인터페이스마다 / VLAN마다
  VLAN 1개 = 서브넷 1개 = 브로드캐스트 도메인 1개

[VLAN]
  Access = VLAN 1개, 태그 X (PC쪽)
  Trunk  = VLAN 여러 개, 802.1Q 4B 태그 (스위치 사이)
  Native = 트렁크에서 태그 없이 가는 VLAN, 기본 1, 양쪽 반드시 일치
  다른 VLAN끼리 = L3 필요 (Router-on-a-Stick / SVI)

[DTP]  auto+auto = Access,  보안상 전부 끄고 명시

[보안]  Native = 미사용 VLAN,  vlan dot1q tag native,  nonegotiate,
        미사용 포트 shutdown,  관리 VLAN 분리,  BPDU Guard

[MTU]  MSS = MTU − 40,  PPPoE 1492,  ICMP Type3 Code4 막지 말기,  점보는 경로 전체 통일

[장애]  링크 → 포트 VLAN → VLAN 존재 → 트렁크 → Allowed → Native → MAC 테이블
```

---

## 💬 2026-10-27 질문하며 더 파고든 것

수업 끝나고 궁금한 걸 하나씩 물어보며 따라간 순서. 본문 해당 장에 내용을 녹여 두었고, 여기는 흐름 기록용.

```text
트렁킹 → Native VLAN → 더블 태깅 → Native VLAN 취약점 → MTU → Broadcast Domain
```

| 순서 | 질문 | 한 줄 정리 | 본문 |
|---|---|---|---|
| 1 | 트렁킹이 뭐야? | 링크 하나로 여러 VLAN을 태그로 구분해 보냄. 분야마다 뜻이 다름(LACP·전화망·TRS) | [8장](#8-access--trunk--8021q) |
| 2 | Native VLAN? | 트렁크에서 태그 없이 가는 VLAN, 기본 1, 양쪽 일치 필수 | [9장](#9-native-vlan) |
| 3 | 더블 태깅? | 공격(VLAN Hopping, 단방향) vs 정상 기술(QinQ) | [10장](#10-vlan-보안-더블-태깅과-native-vlan-취약점) |
| 4 | Native VLAN 취약점? | "태그 없으면 Native" + VLAN 1 기본값이 근본 원인 → 미사용 VLAN + 태깅 강제 + DTP 끄기 | [10-3](#10-3-native-vlan-관련-취약점-모음) |
| 5 | MTU? | 1500, 태그마다 +4B, PMTUD 블랙홀, MSS 클램핑 | [11장](#11-mtu-깊게-보기) |
| 6 | Broadcast Domain? | 브로드캐스트가 닿는 범위, 라우터·VLAN으로만 나뉨, 루프면 스톰 | [5장](#5-통신-범위-충돌-도메인--브로드캐스트-도메인) |

**🔗 개념끼리 이어 보기**
- VLAN = 브로드캐스트 도메인을 **논리적으로 자르는** 것
- Trunk = 잘린 도메인들을 **스위치 사이로 이어 주는** 것
- Native 불일치·더블 태깅 = 그 **경계를 무너뜨리는** 문제
- 태그(4B)·QinQ(8B) → 프레임이 커짐 → **MTU** 고려
- VLAN끼리 통신 → **L3** 필요

---

## ⏭️ 다음에 볼 것

- [ ] [실습] Trunk / Router-on-a-Stick (05번 예정 항목)
- [ ] STP / Rapid PVST+ (루트 선출, 포트 역할·상태, PortFast·BPDU Guard 실습)
- [ ] EtherChannel (LACP / PAgP)
- [ ] VTP (모드와 위험성)
- [ ] L2 보안 실습: Port Security, DHCP Snooping, DAI
