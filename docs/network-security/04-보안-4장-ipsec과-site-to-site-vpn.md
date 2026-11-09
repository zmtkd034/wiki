# 📗 [네트워크 보안 · 강의 4장] IPsec과 Site-to-Site VPN — 공부 노트

> ⚠️ **과목 구분**: 2026-11월 시작한 "네트워크 보안" 과목의 **4장**입니다. 3장(암호화 · PKI · TLS)의 개념을 그대로 가져다 VPN에 적용하는 장입니다.
>
> 강의 자료 4장의 목차를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 원문을 옮기지 않고, 비전공자도 읽을 수 있게 비유 · 예시 위주로 정리했습니다. 💡 표시는 내가 직접 해 본 실습(netplan IP 변경, vi 편집, SSH 키)과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-04 |
| 🗂️ 분류 | Network Security |
| 🛠️ 사용 기술 | IPsec(ESP · Tunnel Mode) · IKEv2 · strongSwan · PSK/인증서 인증 · Linux XFRM · netplan · sysctl(IP Forwarding) · iptables/nftables · tcpdump · Cisco IOS(GRE · Crypto Map) |
| ✍️ 한 줄 요약 | Site-to-Site VPN은 두 지점 게이트웨이 사이에 **암호화 터널**을 만들어 내부망끼리 인터넷 너머로 안전하게 통신하게 한다. **IKE가 협상 · 인증 · 키 생성**, **ESP가 실제 패킷 보호**. 터널이 UP이어도 라우팅 · 포워딩 · 방화벽 · NAT 예외가 틀리면 통신은 안 된다 |
| 🔗 강의 자료 | [Notion · 4장](https://narrow-theater-918.notion.site/4-IPsec-Site-to-Site-VPN-40cb92d6e7ac81b9b1b4c862346b62ab) |
| 🔗 함께 보기 | [03-보안-3장-암호화와-pki-및-tls-기초.md](./03-보안-3장-암호화와-pki-및-tls-기초.md) (이 장의 기초) · [02-보안-2장-ubuntu-linux-기초.md](./02-보안-2장-ubuntu-linux-기초.md) · [../network/](../network/) (라우팅 · ACL · NAT) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 서울 본사와 부산 지사가 사내망을 하나처럼 쓰고 싶은데, 전용선은 비싸니까 **인터넷 위에 "보이지 않는 전용 터널"** 을 뚫는 것이 Site-to-Site VPN이다. 편지(원래 패킷)를 **잠긴 금고**(ESP 암호화)에 넣고, 금고 겉에 **본사 → 지사 주소**(새 외부 IP 헤더)를 붙여서 택배로 보낸다. 택배 기사(인터넷 라우터)는 겉 주소만 보고 배달하고, 금고 안은 못 본다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 7 → 8 → 9 → 10 → 16(문제)
- 🔬 **2회독**: 6, 11, 12(실습 전체) → 13 → 14(장애) → 15(GRE · Cisco)
- 📖 단어가 막히면 [00-용어집.md](./00-용어집.md) 6절 "IPsec · Site-to-Site VPN" 먼저 (비유 + 정확한 설명)
- 💡 **실습 장비**: Ubuntu Server 2대를 **본사 / 지사 VPN 게이트웨이(strongSwan)** 로 쓰고, 가운데 **WAN Router** 1대가 인터넷 역할, 양쪽에 **테스트 Client** 1대씩

## 📑 목차

1. [VPN이 필요한 이유](#-1-vpn이-필요한-이유)
2. [VPN 유형](#-2-vpn-유형)
3. [Tunneling과 Encapsulation](#-3-tunneling과-encapsulation)
4. [IPsec 구성요소](#-4-ipsec-구성요소)
5. [ESP vs AH, Transport vs Tunnel Mode](#-5-esp-vs-ah-transport-vs-tunnel-mode)
6. [IKE와 IKEv2 협상](#-6-ike와-ikev2-협상)
7. [SA · SPI · Traffic Selector](#-7-sa--spi--traffic-selector)
8. [Algorithm · 인증 방식 · NAT-T](#-8-algorithm--인증-방식--nat-t)
9. [Policy-Based vs Route-Based, 통신 흐름](#-9-policy-based-vs-route-based-통신-흐름)
10. [실습 구성도와 주소 설계](#-10-실습-구성도와-주소-설계)
11. [실습: strongSwan Site-to-Site VPN 구성](#-11-실습-strongswan-site-to-site-vpn-구성)
12. [실습: 검증](#-12-실습-검증)
13. [장애 분석 9단계](#-13-장애-분석-9단계)
14. [대표 장애와 장애 실습](#-14-대표-장애와-장애-실습)
15. [GRE와 Cisco IOS IPsec (선택 실습)](#-15-gre와-cisco-ios-ipsec-선택-실습)
16. [자기 점검 문제](#16--자기-점검-문제)
17. [명령어 치트시트](#17-명령어-치트시트)
18. [한 장 요약](#18--한-장-요약)

## 🎯 학습 목표 체크리스트

- [ ] Site-to-Site · Remote Access · Host-to-Host VPN을 구분할 수 있다
- [ ] IPsec에서 IKE · ESP · SA · Policy가 각각 무슨 일을 하는지 말할 수 있다
- [ ] ESP와 AH, Transport Mode와 Tunnel Mode를 구분할 수 있다
- [ ] IKEv2의 IKE_SA_INIT · IKE_AUTH와 IKE SA · Child SA를 설명할 수 있다
- [ ] UDP 500 · UDP 4500 · IP Protocol 50을 정확히 구분해 방화벽에 열 수 있다
- [ ] strongSwan으로 두 Ubuntu 게이트웨이 사이에 IKEv2 PSK 터널을 구성할 수 있다
- [ ] `ipsec statusall` · `ip xfrm` · `tcpdump` 로 터널이 **실제로** 트래픽을 보호하는지 검증할 수 있다
- [ ] "터널은 UP인데 통신이 안 된다"를 9단계 순서로 좁혀 갈 수 있다

---

## 🟢 1. VPN이 필요한 이유

인터넷은 남의 장비를 지나가는 공용 도로다. VPN은 그 위에 **논리적으로 보호된 전용 통로(터널)** 를 만든다.

| 보안 기능 | IPsec에서 담당하는 것 | 3장 연결 |
|---|---|---|
| 기밀성 | ESP 암호화 | 대칭키 (AES) |
| 무결성 | ESP 무결성 또는 AEAD | HMAC · AES-GCM |
| Peer 인증 | PSK 또는 인증서 | 인증서 · 전자서명 |
| **Replay 방지** | **Sequence Number** | (새 개념) 녹화한 패킷을 다시 보내는 공격 차단 |

> ⚠️ **터널이 생겼다고 상대 지점을 무조건 믿으면 안 된다.** 지사 PC가 악성코드에 감염되면 그 PC가 **터널을 타고 본사를 공격**할 수 있다. VPN 구간에도 접근제어(방화벽)를 건다. (1장 "보안은 여러 겹")

---

## 🟢 2. VPN 유형

| 구분 | **Site-to-Site** | Remote Access | Host-to-Host |
|---|---|---|---|
| 터널 양 끝 | 두 네트워크의 **게이트웨이** | 사용자 장치 ↔ 게이트웨이 | 통신하는 두 호스트 |
| 대표 사례 | 본사 ↔ 지사, IDC ↔ 클라우드 VPC | 재택근무자의 사내망 접속 | 서버 간 특정 통신 보호 |
| 사용자 VPN 프로그램 | **필요 없음** | 필요함 | OS 설정 필요 |

이 장은 **Site-to-Site**, Remote Access VPN은 다음 장(5장)에서 다룬다.

> 🍼 Site-to-Site = 두 건물 사이 지하 통로 (직원은 통로가 있는지도 모르고 그냥 걸어감). Remote Access = 직원 각자가 출입 카드 들고 들어오는 문.

> 💡 AWS의 **Site-to-Site VPN**(온프레미스 ↔ VPC)이 바로 이 구조다. DevOps 취업 관점에서 클라우드 하이브리드 연결의 기본.

---

## 🟢 3. Tunneling과 Encapsulation

```text
[원래 패킷]  10.10.10.10 → 10.10.20.10 | ICMP 데이터
                         ↓ left-vpn이 통째로 암호화 + 새 겉봉투
[터널 패킷]  192.168.20.20 → 192.168.30.30 | ESP 헤더 | 🔒(원래 패킷 전체) | ESP 무결성 값
```

- 원래 패킷 전체를 암호화하고 **새 외부 IP 헤더**(게이트웨이 WAN 주소)를 붙이는 것 = **Encapsulation**
- 중간 라우터는 **겉 헤더만** 보고 전달 → 내부 주소 10.10.x.x를 몰라도 됨
- 받는 쪽(right-vpn)은 **SPI**로 어느 SA인지 찾고 → 무결성 · Replay 검사 → 복호화 → 원래 목적지로 전달

> ⚠️ **터널이 UP이어도** Client의 Default Gateway, IP Forwarding, 방화벽, NAT 예외, 반환 경로 중 **하나만 틀려도 통신 실패.** 이 장 장애 분석의 핵심 문장.

---

## 🟢 4. IPsec 구성요소

**IPsec** = IP 패킷을 보호하는 **프로토콜 묶음**. TLS와 달리 **네트워크 계층(L3)** 에서 동작해서, 애플리케이션을 고치지 않고 **TCP · UDP · ICMP를 전부** 보호한다.

| 구성요소 | 역할 | 🍼 비유 |
|---|---|---|
| **IKE** | Peer 인증, 알고리즘 협상, Key 생성 | 두 회사 보안팀이 만나서 "금고 종류 · 비밀번호 정하기" |
| **ESP** | 실제 IP 패킷 암호화 + 무결성 | 실제로 금고에 넣어 보내기 |
| **SA** | 협상된 알고리즘 + Key 묶음 (**단방향**) | 합의서 한 장 (갈 때용, 올 때용 따로) |
| **Policy (SPD)** | **어떤 트래픽**을 보호할지 | "본사 ↔ 지사 내부망 트래픽만 금고에 넣어라" 규칙 |

> 🔬 Linux에서는 **strongSwan(charon 데몬)이 IKE 협상**을 하고, 그 결과(SA · Policy)를 **커널의 XFRM**에 넣는다. 실제 암호화는 **커널**이 한다.

### TLS vs IPsec (3장 연결)

| | TLS | IPsec |
|---|---|---|
| 계층 | TCP 위 (L4~L7) | IP (L3) |
| 보호 단위 | 애플리케이션 연결 하나 | 선택한 네트워크 트래픽 전체 |
| 앱 수정 | 앱이 TLS 지원해야 | 필요 없음 |
| 대표 | HTTPS | Site-to-Site VPN |

---

## 🟢 5. ESP vs AH, Transport vs Tunnel Mode

### ESP vs AH ⭐

| 항목 | AH | **ESP** |
|---|---|---|
| 암호화 (기밀성) | ❌ | ✅ |
| 무결성 · 인증 | ✅ | ✅ |
| **IP Protocol Number** | **51** | **50** |
| NAT 통과 | 어려움 (IP 헤더까지 무결성 검사 → NAT가 주소 바꾸면 깨짐) | NAT-T로 가능 |

- Site-to-Site VPN은 **ESP**를 쓴다
- ⚠️ **50, 51은 IP 프로토콜 번호다. TCP · UDP 포트가 아니다!** (시험 함정)
- AES-GCM 같은 AEAD는 암호화 + 무결성을 한 번에 (3장 4절)

### Transport vs Tunnel Mode ⭐

| 구분 | Transport Mode | **Tunnel Mode** |
|---|---|---|
| 보호 대상 | 원래 **Payload만** | 원래 **IP 패킷 전체** |
| 새 외부 IP 헤더 | 안 붙임 | **붙임** |
| 주 사용 | Host-to-Host | **Site-to-Site VPN** |

> 🍼 Transport = 편지 내용만 암호로 쓰고 봉투(주소)는 원래 것. Tunnel = 편지를 봉투째 금고에 넣고 금고에 새 주소 붙이기 → 내부 주소까지 숨김.

### MTU 주의

Tunnel Mode는 헤더가 추가돼서 **패킷이 커진다** → 작은 ping은 되는데 큰 전송이 실패하면 MTU 문제 의심.

```bash
ping -c 4 -M do -s 1300 10.10.20.10   # -M do: 쪼개기(Fragment) 금지, -s: 크기
```

---

## 🔬 6. IKE와 IKEv2 협상

**IKE (Internet Key Exchange)** = Peer 인증 · 알고리즘 협상 · **Diffie-Hellman Key 교환** · SA 생성/갱신을 **자동**으로

- 새로 구축하면 **IKEv2**. IKEv1은 옛날 장비 호환용
- IKEv1 **Phase 1 / Phase 2** ≈ IKEv2 **IKE SA / Child SA** (이름 섞어 쓰지 말 것)

### 방화벽에서 열어야 할 것 ⭐⭐

| 트래픽 | 용도 |
|---|---|
| **UDP 500** | IKE 협상 |
| **UDP 4500** | NAT가 있을 때 IKE + ESP 전달 (**NAT-T**) |
| **IP Protocol 50** | ESP 데이터 (NAT 없을 때, Native ESP) |

> ⚠️ "UDP 50"이나 "TCP 50"을 열면 **ESP를 허용한 게 아니다.** 프로토콜 번호 50을 허용해야 한다.

### IKEv2 협상 = 2번 교환 (요청 · 응답 4개 메시지) ⭐

| 교환 | 하는 일 | 암호화? |
|---|---|---|
| **IKE_SA_INIT** | 알고리즘 협상, **DH 공개값 + Nonce 교환** → IKE SA Key 생성 | 아직 인증 전 |
| **IKE_AUTH** | Identity 확인, **PSK 또는 인증서로 인증**, Traffic Selector 합의 → **첫 Child SA 생성** | ✅ 앞에서 만든 Key로 보호 |

이후:
- **CREATE_CHILD_SA**: Rekey (Key 교체)
- **INFORMATIONAL**: DPD(상대 살아 있나 확인), SA 삭제

> 🍼 IKE_SA_INIT = 처음 만나서 "우리끼리만 아는 암호" 정하기 (아직 서로 신분 확인 전). IKE_AUTH = 그 암호로 귓속말하면서 신분증 교환 + "어떤 트래픽 보낼지" 합의.

---

## 🔬 7. SA · SPI · Traffic Selector

### SA (Security Association)

**한 방향** 트래픽에 쓸 알고리즘 · Key · SPI · Lifetime 묶음 → **양방향 통신엔 SA 2개** 필요

| 구분 | IKE SA | Child SA |
|---|---|---|
| 보호 대상 | IKE **제어** 메시지 | 실제 **사용자 데이터** (ESP) |
| IKEv1 이름 | Phase 1 | Phase 2 (IPsec SA) |
| 실습 수명 | 8시간 (`ikelifetime`) | 1시간 (`lifetime`) |

- **SPI**: 받는 장비가 "이 패킷엔 어느 SA를 적용하지?" 찾는 **식별 번호**. ⚠️ **Key가 아니다**
- SA는 수명이 끝나기 전에 **새 Key로 Rekey**

### Traffic Selector (= Proxy ID, Encryption Domain) ⭐

터널로 보호할 **Local ↔ Remote 서브넷 조합**

| 위치 | Local | Remote |
|---|---|---|
| left-vpn | 10.10.10.0/24 | 10.10.20.0/24 |
| right-vpn | 10.10.20.0/24 | 10.10.10.0/24 |

**양쪽이 거울처럼 대칭**이어야 한다. Prefix(/24 vs /25)나 방향이 다르면 → **TS_UNACCEPTABLE** 협상 실패, 또는 일부 주소만 통신

---

## 🔬 8. Algorithm · 인증 방식 · NAT-T

### Proposal

양쪽 Proposal에 **공통 조합이 하나 이상** 있어야 성공

| 구분 | 실습 설정 | 의미 |
|---|---|---|
| IKE Proposal | `aes256-sha256-modp2048` | 암호화 AES-256 · 무결성 SHA-256 · **DH Group 14** |
| ESP Proposal | `aes256-sha256` | 데이터 암호화 · 무결성 |

- **Diffie-Hellman**: Key를 직접 보내지 않고 양쪽이 **같은 비밀을 각자 계산** (3장 TLS 1.3 ECDHE와 같은 원리)
- Child SA 만들 때도 새 DH를 하면 **PFS**(Perfect Forward Secrecy) 강화 (3장 Forward Secrecy)
- ❌ **DES, 3DES, MD5, 약한 DH Group(1 · 2 · 5)** 은 쓰지 않는다

### PSK vs 인증서

| | PSK (미리 공유한 비밀번호) | 인증서 |
|---|---|---|
| 구성 | 단순 | CA · 인증서 관리 필요 |
| 적합 | 소규모 Lab, Peer 적을 때 | 게이트웨이 많은 기업 |
| 약점 | Peer 늘수록 배포 · 교체 어려움 | PKI 운영 부담 |

PSK는 **길고 랜덤하게**, 예제 값을 운영에 그대로 쓰지 말 것

### NAT Traversal (NAT-T) ⭐

- ESP는 **포트가 없어서** NAT(특히 PAT)가 제대로 변환을 못 함
- IKE가 경로에 NAT가 있다고 감지하면 → **ESP를 UDP 4500에 감싸서** 보냄 = NAT-T
- 이번 Lab은 wan-router에 NAT가 없으니 **Native ESP (Protocol 50)** 가 보임

---

## 🔬 9. Policy-Based vs Route-Based, 통신 흐름

| 구분 | **Policy-Based** | Route-Based |
|---|---|---|
| 트래픽 선택 | Traffic Selector(정책)에 맞으면 암호화 | **터널 인터페이스(VTI)로 라우팅**되면 암호화 |
| 터널 인터페이스 | 없음 | 있음 (`tunnel0`, `vti0` 등) |
| 장점 | 설정 단순 | 서브넷 많을 때 · 동적 라우팅(OSPF/BGP) 쓸 때 유리 |
| 이 장 실습 | ✅ strongSwan `ipsec.conf` | |

> 💡 10월 네트워크 과목의 **OSPF · BGP**를 VPN 위에서 돌리려면 Route-Based가 필요하다.

### ping 한 번이 가는 길 (left-client → right-client) ⭐

1. Client가 Default Gateway **10.10.10.1(left-vpn)** 으로 보냄
2. left-vpn에서 패킷이 **10.10.10.0/24 → 10.10.20.0/24 정책**과 일치
3. Child SA가 없으면 strongSwan이 **IKEv2 협상**으로 만듦
4. 커널이 **ESP로 암호화 + 겉 헤더 192.168.20.20 → 192.168.30.30**
5. wan-router는 **겉 헤더만** 보고 right-vpn으로
6. right-vpn이 **SPI로 SA 찾기 → 검증 · 복호화 → 10.10.20.10에 전달**
7. 응답(Echo Reply)은 **반대 방향 SA**로 돌아옴

→ **어느 단계에서 멈췄는지** 구분하는 게 장애 분석의 전부 (13절)

---

## 🔬 10. 실습 구성도와 주소 설계

```text
 [left-client]          [left-vpn]              [wan-router]             [right-vpn]          [right-client]
 10.10.10.10 ──LAN── ens34 10.10.10.1      ens33 192.168.20.1      ens34 10.10.20.1 ──LAN── 10.10.20.10
   (VMnet4)          ens33 192.168.20.20 ─WAN─  ens34 192.168.30.1 ─WAN─ ens33 192.168.30.30   (VMnet5)
                          (VMnet2)                  (VMnet3)
             ◀═══════════════ IPsec 터널 (10.10.10.0/24 ⇄ 10.10.20.0/24) ═══════════════▶
```

| VM | 인터페이스 | IP | 역할 |
|---|---|---|---|
| left-client | ens33 | 10.10.10.10/24 | GW 10.10.10.1 |
| left-vpn | ens34 (LAN) / ens33 (WAN) | 10.10.10.1/24 / 192.168.20.20/24 | 왼쪽 VPN Peer |
| wan-router | ens33 / ens34 | 192.168.20.1/24 / 192.168.30.1/24 | 인터넷 역할 |
| right-vpn | ens33 (WAN) / ens34 (LAN) | 192.168.30.30/24 / 10.10.20.1/24 | 오른쪽 VPN Peer |
| right-client | ens33 | 10.10.20.10/24 | GW 10.10.20.1 |

**핵심 설계 포인트**

- 4개 네트워크는 **서로 다른 가상 스위치(VMnet)**, 가상 스위치 DHCP는 끄기
- ⭐ **wan-router에는 내부망(10.10.x.x) 경로와 NAT를 넣지 않는다** → 진짜 인터넷 라우터도 사설 주소를 모르니까. 그래야 "통신이 되면 = 터널로 갔다"가 증명됨
- ⚠️ 단일 VMnet8에서 게이트웨이끼리 ping 되는 걸로 **VPN 검증을 대신하지 않는다**
- **양쪽 내부망 주소가 겹치면 안 됨** (둘 다 192.168.1.0/24면 게이트웨이가 로컬/원격 구분 불가). WAN · VMware NAT 대역과도 겹치지 않게
- 인터페이스 이름은 `ip -br link` 로 확인 (ens33이 아니라 eth0, enp0s3일 수도)

> 💡 **오늘 한 netplan IP 변경이 바로 이 실습 준비 단계다.** Ubuntu-SVR(192.168.30.x 대역)이 오른쪽 게이트웨이 WAN 쪽에 해당. 실습할 땐 ens32 같은 실제 인터페이스 이름으로 바꿔서 적용.

---

## 🔬 11. 실습: strongSwan Site-to-Site VPN 구성

### 11-1. netplan으로 주소 설정 (`/etc/netplan/01-vpn-lab.yaml`)

**left-vpn**

```yaml
network:
  version: 2
  ethernets:
    ens33:                        # WAN
      addresses: [192.168.20.20/24]
      routes:
        - to: 192.168.30.0/24     # 상대 WAN만 wan-router로
          via: 192.168.20.1
    ens34:                        # LAN
      addresses: [10.10.10.1/24]
```

**right-vpn**: WAN `192.168.30.30/24`, route `192.168.20.0/24 via 192.168.30.1`, LAN `10.10.20.1/24`

**wan-router**: ens33 `192.168.20.1/24`, ens34 `192.168.30.1/24` + IP Forwarding (`/etc/sysctl.d/99-wan-router.conf`)

**Client**: 각자 주소 + `routes: - to: default via 10.10.10.1` (오른쪽은 10.10.20.1)

- ⚠️ **상대 내부망(10.10.20.0/24) 경로는 직접 넣지 않는다** → strongSwan이 Child SA 설치할 때 자동 추가 (12-3)
- Default Route가 2개 생기지 않게 주의, YAML은 **탭 금지 · 스페이스만**

```bash
sudo netplan generate   # 문법 확인
sudo netplan try        # 제한 시간 안에 Enter 안 누르면 원래대로 롤백 (원격 작업 시 안전장치!)
sudo netplan apply
```

> 💡 `netplan try` 는 처음 알았다. SSH로 접속해서 IP 바꾸다 연결 끊겨도 자동 복구되니까 원격 작업할 땐 apply 대신 try부터.

### 11-2. 기본 연결 확인 (VPN 전에!)

```bash
# left-vpn에서
ip -br address && ip route
ping -c 4 192.168.20.1
ip route get 192.168.30.30          # → via 192.168.20.1 dev ens33 나와야 함
ping -c 4 192.168.30.30             # 상대 게이트웨이 WAN
ping -c 4 10.10.10.10               # 내 쪽 Client
```

✅ 이 단계에서 **left-client → 10.10.20.10 ping은 실패해야 정상** (wan-router가 내부망 경로를 모르니까). VPN 구성 후 성공하면 터널로 간 것.

> ⚠️ 기본 네트워크가 안 되는데 VPN 설정부터 만지면 원인 구분이 불가능해진다.

### 11-3. IP Forwarding (양쪽 VPN 게이트웨이)

> 🍼 Linux는 기본적으로 **"나한테 온 택배만 받는"** 모드. 게이트웨이처럼 **남의 택배를 옆 인터페이스로 넘겨주려면** Forwarding을 켜야 한다.

```bash
sysctl net.ipv4.ip_forward               # 0이면 꺼짐
sudo sysctl -w net.ipv4.ip_forward=1     # 즉시 적용 (재부팅하면 사라짐)

# 영구 적용
sudo tee /etc/sysctl.d/99-ipsec-lab.conf > /dev/null <<'EOF'
net.ipv4.ip_forward=1
net.ipv4.conf.all.send_redirects=0
net.ipv4.conf.default.send_redirects=0
net.ipv4.conf.all.accept_redirects=0
net.ipv4.conf.default.accept_redirects=0
EOF
sudo sysctl --system
```

| 설정 | 의미 |
|---|---|
| `ip_forward=1` | 인터페이스 사이 IPv4 전달 허용 |
| `send_redirects=0` | 게이트웨이가 ICMP Redirect를 보내지 않음 |
| `accept_redirects=0` | 외부 ICMP Redirect로 내 라우팅이 바뀌는 것 방지 |

> 💡 2장 7절의 `tee` + Here Document(`<<'EOF'`) 조합. sudo 권한으로 파일 쓰기할 때 쓰는 패턴.

### 11-4. strongSwan 설치

```bash
sudo apt update
sudo apt install -y strongswan strongswan-pki libcharon-extra-plugins tcpdump
ipsec version
systemctl status strongswan-starter --no-pager
systemctl list-unit-files | grep -E 'strongswan|charon'   # 서비스 이름 확인
sudo cp -a /etc/ipsec.conf /etc/ipsec.conf.orig            # 백업 (-a: 권한 보존)
```

이 장은 `/etc/ipsec.conf` + `ipsec` 명령을 쓰는 **starter 방식**

### 11-5. `/etc/ipsec.conf` (left-vpn) ⭐

```text
config setup
    uniqueids=yes

conn s2s-lab
    type=tunnel
    keyexchange=ikev2
    authby=psk

    left=192.168.20.20
    leftid=192.168.20.20
    leftsubnet=10.10.10.0/24

    right=192.168.30.30
    rightid=192.168.30.30
    rightsubnet=10.10.20.0/24

    ike=aes256-sha256-modp2048!
    esp=aes256-sha256!

    ikelifetime=8h
    lifetime=1h
    rekeymargin=3m
    keyingtries=%forever

    dpdaction=restart
    dpddelay=30s

    fragmentation=yes
    auto=start
```

| 설정 | 의미 |
|---|---|
| `type=tunnel` | Tunnel Mode (패킷 전체 보호) |
| `keyexchange=ikev2` | IKEv2 |
| `authby=psk` | Pre-Shared Key 인증 |
| `left` / `leftid` / `leftsubnet` | **나**의 WAN 주소 / 내 Identity / 내 뒤의 보호 네트워크 |
| `right` / `rightid` / `rightsubnet` | **상대** WAN 주소 / 기대하는 상대 Identity / 상대 뒤 보호 네트워크 |
| `ike` / `esp` | IKE SA / Child SA 알고리즘 Proposal |
| `ikelifetime` / `lifetime` | IKE SA 수명 / Child SA 수명 |
| `rekeymargin=3m` | 만료 3분 전에 Rekey 시작 |
| `keyingtries=%forever` | 실패해도 계속 재시도 |
| `dpdaction=restart` · `dpddelay=30s` | 30초마다 상대 생존 확인(DPD), 죽었으면 재연결 |
| `fragmentation=yes` | 큰 IKE 메시지 조각내기 허용 |
| `auto=start` | 서비스 시작 시 자동 연결 |

- 🔬 Proposal 끝의 **`!`** = "**이 조합만** 허용(strict)". 없으면 기본 Proposal도 같이 제안한다. 붙이기 전에 양쪽 지원 알고리즘 확인
- ⚠️ **left = 지리적 왼쪽이 아니다.** 각 설정 파일에서 **left = 나(Local), right = 상대(Remote)**

**right-vpn** 은 left ↔ right 값을 **거울처럼 뒤집는다**

| left-vpn 파일 | right-vpn 파일 |
|---|---|
| `left=192.168.20.20` | `right=192.168.20.20` |
| `right=192.168.30.30` | `left=192.168.30.30` |
| `leftsubnet=10.10.10.0/24` | `rightsubnet=10.10.10.0/24` |
| `rightsubnet=10.10.20.0/24` | `leftsubnet=10.10.20.0/24` |

### 11-6. PSK (`/etc/ipsec.secrets`)

```text
# left-vpn
192.168.20.20 192.168.30.30 : PSK "<실습용-긴-랜덤-값>"
# right-vpn
192.168.30.30 192.168.20.20 : PSK "<같은 값>"
```

```bash
sudo chown root:root /etc/ipsec.secrets
sudo chmod 600 /etc/ipsec.secrets       # 일반 사용자가 읽으면 안 됨
openssl rand -base64 32                 # 실습 PSK 랜덤 생성
```

> 💡 3장 "개인키는 600" 원칙과 같다. 그리고 **PSK 실제 값은 이 위키에 적지 않는다** (README 규칙 + 강의 자료도 "Wiki · Chat · 소스코드에 평문으로 남기지 말 것").

### 11-7. 방화벽 · NAT

- WAN 방화벽: **Peer 주소에서 오는 UDP 500, UDP 4500, ESP(Protocol 50)** 허용 + 내부 서브넷 사이 **FORWARD** 양방향 허용

```bash
sudo ufw status verbose
sudo nft list ruleset
sudo iptables -S
sudo iptables -t nat -S
```

- 격리된 Lab에서만 `sudo ufw disable` 로 IPsec 자체를 먼저 검증 가능. **운영에서 방화벽 끄기로 해결 ❌**
- iptables가 내부적으로 nftables를 쓸 수 있으니 **두 도구로 같은 규칙을 중복 관리하지 않기**
- ⭐ **NAT 예외**: 게이트웨이가 인터넷용 MASQUERADE를 하고 있다면, VPN 트래픽이 **먼저 NAT돼서 출발지가 바뀌면 Traffic Selector와 안 맞는다** → 예외 규칙을 **맨 앞**에

```bash
sudo iptables -t nat -I POSTROUTING 1 -s 10.10.10.0/24 -d 10.10.20.0/24 -j ACCEPT   # (left 예시)
```

`-I POSTROUTING 1` = 체인 **1번 위치**에 삽입 → MASQUERADE보다 먼저 평가. 이번 Lab은 NAT가 없으니 기존 NAT 있을 때만 검토.

### 11-8. 서비스 시작과 연결

```bash
sudo systemctl restart strongswan-starter
sudo ipsec up s2s-lab           # → connection 's2s-lab' established successfully
sudo ipsec status
sudo ipsec statusall
```

`statusall` 에서 볼 것:

- [ ] IKEv2 **ESTABLISHED**
- [ ] Local / Remote Peer 주소 맞나
- [ ] `10.10.10.0/24 === 10.10.20.0/24` Selector 보이나
- [ ] Child SA **INSTALLED**
- [ ] ESP 알고리즘이 설정과 같나
- [ ] Inbound / Outbound **Byte · Packet Counter 증가**하나

IKE SA가 안 생기면 → Peer WAN 연결 → UDP 500/4500 → IKE 버전 → Proposal → Identity → PSK/인증서 순으로 확인 (내부 서브넷 라우트는 아직 다음 단계 문제)

---

## 🔬 12. 실습: 검증

### 12-1. XFRM Policy · State (커널이 실제로 들고 있는 것)

```bash
sudo ip xfrm policy     # dir out / in / fwd, tmpl, proto esp, mode tunnel
sudo ip xfrm state      # 외부 src/dst, ESP, SPI, mode tunnel, replay window, 알고리즘, seq
```

left-vpn 기준 Policy: **out** 10.10.10.0/24 → 10.10.20.0/24, **in** 반대, **fwd** 복호화된 패킷을 LAN으로 넘기는 정책

> ⚠️ `ip xfrm state` 출력에는 **실제 Key 값**이 보일 수 있다. 화면 공유 · 로그 수집 · 문서 첨부 시 주의.

### 12-2. 통계 · 오류 카운터

```bash
sudo ip -s xfrm state
cat /proc/net/xfrm_stat
```

| Counter | 의미 |
|---|---|
| `XfrmInNoStates` | 받은 패킷에 맞는 SA 없음 |
| `XfrmInStateSeqError` | Replay / Sequence 문제 |
| `XfrmInStateExpired` | 만료된 SA로 수신 |
| `XfrmInTmplMismatch` | Policy 템플릿 불일치 |
| `XfrmOutNoStates` | 보낼 때 쓸 SA 없음 |

### 12-3. 라우트가 안 보이는데? (Table 220) 🔬

Policy-Based라서 `tunnel0` 같은 인터페이스 라우트가 없어도 정상. strongSwan은 상대 서브넷 경로를 **main 테이블이 아니라 Routing Table 220**에 넣는다.

```bash
ip route show table 220
# 10.10.20.0/24 via 192.168.20.1 dev ens33 ... src 10.10.10.1
```

`src 10.10.10.1` 덕분에 게이트웨이 자신이 보내는 패킷도 내부 서브넷 Selector에 맞을 수 있다.

### 12-4. 실제 통신 검증

```bash
# left-client
ping -c 4 10.10.20.10           # 첫 패킷은 IKE 협상 때문에 늦거나 1개 손실될 수 있음
# right-client
ping -c 4 10.10.10.10

# 애플리케이션 포트까지 (right-client에서 웹서버)
mkdir -p ~/vpn-web && printf 'Site-to-Site VPN test\n' > ~/vpn-web/index.html
cd ~/vpn-web && python3 -m http.server 8080 --bind 10.10.20.10
# left-client에서
curl -v http://10.10.20.10:8080/
```

ping은 되는데 curl만 실패 → VPN이 아니라 **서버 Listen 주소 · TCP 8080 방화벽 · 앱 상태** 확인 (`ss -ntlp | grep ':8080'`)

### 12-5. SA Counter로 "진짜 터널을 탔는지" 증명 ⭐

트래픽 **전후로** `sudo ipsec statusall` / `sudo ip -s xfrm state` 비교

| 상태 | 추정 |
|---|---|
| In · Out 둘 다 증가 | 양방향 터널 통신 정상 |
| **Out만 증가** | 상대가 처리 못 함 or **반환 경로 없음** |
| **In만 증가** | 내 쪽 응답이 정책에 안 맞거나 못 나감 |
| 둘 다 그대로 | 패킷이 **IPsec Policy에 안 걸림** (Selector · 출발지 주소 확인) |

> ESTABLISHED 상태만 보는 것보다 **Counter 증가가 훨씬 강한 증거**

출발지 주소 함정: 게이트웨이에서 직접 테스트하면 **WAN 주소가 출발지**로 잡혀 Selector에 안 맞을 수 있다.

```bash
ip route get 10.10.20.10 from 10.10.10.10
ping -c 4 -I 10.10.10.1 10.10.20.10      # 출발지 지정
```

→ **내부 Client에서 검증하는 게 실제 흐름과 가장 같다**

### 12-6. tcpdump로 암호화 눈으로 확인 ⭐

```bash
# WAN (ens33): 암호화된 겉 패킷
sudo tcpdump -ni ens33 'udp port 500 or udp port 4500 or ip proto 50'
#  → 192.168.20.20 > 192.168.30.30: ESP(spi=0x..., seq=0x...)   ← 안의 ICMP는 안 보임

# LAN (ens34): 원래 평문 패킷
sudo tcpdump -ni ens34 'host 10.10.10.10 and host 10.10.20.10'
#  → 10.10.10.10 > 10.10.20.10: ICMP echo request              ← 그대로 보임
```

| 옵션 | 의미 |
|---|---|
| `-n` | 이름 변환 안 함 (빠르고 정확) |
| `-i ens33` | 캡처할 인터페이스 |
| `ip proto 50` | Native ESP |
| `-vv` | 자세히 |
| `-w 파일.pcap` | 파일로 저장 (Wireshark로 열기) |

IKE 협상을 다시 보려면: 터미널1에서 캡처 켜 두고, 터미널2에서 `sudo ipsec down s2s-lab && sudo ipsec up s2s-lab` → IKE_SA_INIT · IKE_AUTH 보임 (IKE_AUTH 내용은 암호화돼서 안 보임)

> ⚠️ pcap 파일에도 IP · 시각 같은 운영 정보가 들어 있다. 외부 공유 전 검토. 양쪽 동시 캡처 시 **NTP로 시간 맞추기**.

### 12-7. 로그

```bash
sudo journalctl -u strongswan-starter --since '10 minutes ago' --no-pager
```

| 로그 메시지 | 확인할 것 |
|---|---|
| **no proposal chosen** | IKE 또는 ESP 알고리즘 공통 조합 없음 |
| **AUTHENTICATION_FAILED** | PSK · 인증서 · Identity |
| **no shared key found** | `ipsec.secrets` 의 Identity가 설정과 다름 |
| **TS_UNACCEPTABLE** | Local/Remote 서브넷 · Prefix 비대칭 |
| **peer not responding** | WAN 라우팅 · UDP 500/4500 · Peer 주소 |
| CHILD_SA ... established | Child SA · Selector 설치됨 |

- PSK는 `cat` 으로 화면에 띄우지 말고 `sudo stat` / `sudo sha256sum /etc/ipsec.secrets` 로 변경 여부만 비교 (3장 Hash 활용!)
- 장애 났다고 **DES · 3DES · MD5 · SHA-1 · 약한 DH를 켜서 해결 ❌**

---

## 🔬 13. 장애 분석 9단계

> 💡 **아래 계층부터 하나씩 지운다.** 여러 설정을 동시에 바꾸지 말고, 패킷이 **어디까지 갔는지 증거**로 범위를 좁힌다. (3장 TLS 오류 분석의 "DNS → Routing → ... → TLS"와 같은 사고방식)

| 단계 | 확인 | 명령 |
|---|---|---|
| 1 | **인터페이스 · 주소** (UP? 올바른 IF? Prefix? 중복 IP?) | `ip -br link` · `ip -br address` |
| 2 | **WAN Peer 연결** (ping 막혔을 수 있으니 tcpdump로도) | `ip route get 192.168.30.30` · `ping` |
| 3 | **IKE 포트 · 패킷** (500/4500 쓰나? 요청 나가나? 응답 오나?) | `sudo ss -unlp` · `tcpdump ... udp port 500` |
| 4 | **IKE SA** (버전 · Proposal · Identity · PSK · DH Group) | `ipsec statusall` · `journalctl` |
| 5 | **Child SA** (ESP Proposal · Selector · Mode · PFS · Lifetime) | `ipsec statusall` |
| 6 | **XFRM Policy · State** (방향 · 실제 src/dst) | `ip xfrm policy` · `ip xfrm state` |
| 7 | **Routing · Forwarding** (Client GW, 게이트웨이 경로) | `sysctl net.ipv4.ip_forward` · `ip route get 10.10.20.10` |
| 8 | **Firewall · NAT** (FORWARD 차단? VPN 트래픽 MASQUERADE? 반환 허용?) | `nft list ruleset` · `iptables -S FORWARD` · `iptables -t nat -S POSTROUTING` |
| 9 | **Counter · Capture** (어느 인터페이스까지 도달?) | `ip -s xfrm state` · LAN/WAN `tcpdump` |

```bash
# 3단계 IKE 소켓 확인
sudo ss -unlp | grep -E ':(500|4500)\b'
```

---

## 🔬 14. 대표 장애와 장애 실습

### 14-1. 증상별 원인

| 증상 | 확인할 것 |
|---|---|
| **no proposal chosen** | IKE/ESP 암호화 · 무결성 · DH Group · PFS · IKE 버전 공통 조합 (예: 한쪽 `aes256-sha256-modp2048`, 다른 쪽 `aes128-sha1-modp1024` 만) |
| **AUTHENTICATION_FAILED** | PSK 불일치 · **앞뒤 공백/따옴표** · leftid/rightid · 인증서 체인 · **시스템 시간** |
| IKE SA ✅ / Child SA ❌ | 인증은 됐는데 데이터용 협상 실패 → 서브넷 · Prefix · ESP Proposal · PFS |
| **터널 UP인데 ping 실패** | Client GW · IP Forwarding · FORWARD 차단 · 상대 Client 방화벽(ICMP) · 반환 경로 · NAT 예외 · Selector와 실제 주소 |
| **한 방향만 통신** | 반대 방향 방화벽 · 상대 Client GW · 비대칭 라우팅 · 한쪽 NAT · XFRM in/fwd · Stateful 세션 |
| **작은 건 되고 큰 건 안 됨** | MTU (`ping -M do -s 1200/1300/1400`) · ICMP 차단 · TCP MSS |
| **재부팅 후 안 붙음** | `auto=start`? 서비스 enable? sysctl 영구 설정? 방화벽 규칙 영구 저장? |
| **주기적으로 끊김** (1시간 / 8시간마다) | Lifetime · Rekey Proposal 불일치 · NAT 매핑 변경 · 중간 방화벽 세션 타임아웃 · DPD |

```bash
systemctl is-enabled strongswan-starter
sudo systemctl enable strongswan-starter
```

### 14-2. 장애 실습 5종 (일부러 망가뜨리고 고치기) ⭐

| 실습 | 망가뜨리기 | 예상 관찰 | 복구 |
|---|---|---|---|
| 잘못된 Peer 주소 | `right=192.168.30.99` | IKE 요청은 나가는데 **응답 없음**, SA 안 생김 | 원래 주소로 |
| IKE Proposal 불일치 | 한쪽만 `ike=aes128-sha256-modp3072!` | 로그에 **no proposal chosen** | 양쪽 같은 안전한 조합 |
| PSK 불일치 | 한쪽 PSK만 변경 (먼저 `sudo cp -a /etc/ipsec.secrets /etc/ipsec.secrets.lab-backup`) | IKE_SA_INIT은 되고 **IKE_AUTH에서 인증 실패** | 백업 복원 |
| Traffic Selector 불일치 | 한쪽만 `rightsubnet=10.10.20.0/25` | **TS_UNACCEPTABLE** 또는 일부 주소만 통신 | 양쪽 대칭으로 |
| IP Forwarding 끄기 | `sysctl -w net.ipv4.ip_forward=0` | **IKE SA · Child SA 다 정상인데** Client끼리 실패. LAN에 패킷 보이는데 WAN으로 안 나감 | `=1` + 영구 설정 확인 |

> 🍼 마지막 실습이 핵심 교훈: **"터널 상태 정상 ≠ 통신 정상"**. 금고 배송 계약(SA)은 다 됐는데, 게이트웨이가 물건을 금고에 넣어 주지(Forwarding) 않는 상황.

### 14-3. 🔬 Forwarding · Firewall · NAT 심화

**iptables 체인 구분** ⭐

| Chain | 대상 |
|---|---|
| **INPUT** | 게이트웨이 **자신에게** 오는 트래픽 (IKE UDP 500 등) |
| OUTPUT | 게이트웨이가 **만들어 보내는** 트래픽 |
| **FORWARD** | 게이트웨이를 **통과**하는 내부망 사이 트래픽 |

→ INPUT에서 UDP 500을 열어도 **실제 데이터는 FORWARD에서 막힐 수 있다**

```bash
sudo iptables -L FORWARD -n -v --line-numbers   # 테스트 전후 DROP 규칙 Counter 증가 = 강한 증거
sudo iptables -t nat -L -n -v --line-numbers
sudo grep -R '^[[:space:]]*net.ipv4.ip_forward' /etc/sysctl.conf /etc/sysctl.d   # 영구 설정 찾기
```

- **Stateful**: 반환은 `ESTABLISHED,RELATED` 로 허용 가능하지만, **첫 패킷**이 막히면 세션 자체가 안 생김
- **rp_filter** (Reverse Path Filter): 비대칭 경로를 위조 출발지로 오판할 수 있음. 0(끔) / 1(Strict) / 2(Loose). **무작정 0으로 끄지 말고 라우팅부터 정상화**
- **반환 경로**: right-client에서 `ip route get 10.10.10.10` → 10.10.20.1로 가야 함. 요청 캡처만 보고 성공 판단 ❌. NAT 고친 뒤엔 **새 Flow로** 검증 (conntrack 기존 상태 영향)

### 14-4. 🔬 MTU · 성능

```bash
ping -c 4 -M do -s 1200 10.10.20.10
ping -c 4 -M do -s 1400 10.10.20.10
iperf3 -s                                  # 서버
iperf3 -c 10.10.20.10 -t 20                # 클라이언트 (-R 역방향, -u -b 10M UDP)
mpstat -P ALL 1                            # 암호화는 CPU 먹음 (sysstat 패키지)
ip -s link show ens33                      # RX/TX Error · Drop 증가량
```

- 증상: SSH는 되는데 큰 출력에서 멈춤, 웹 첫 화면 일부만, 파일 업/다운 중단
- **TCP MSS 조정**은 TCP에만 효과 (UDP · ICMP는 해결 안 됨)
- ⚠️ ICMP를 **전부** 막으면 Path MTU Discovery용 "Fragmentation Needed"까지 막혀서 **Black Hole** 발생 → 필요한 ICMP 타입은 허용

### 14-5. 구성값 비교표 (장애 분석용 템플릿)

| 항목 | 왼쪽 GW | 오른쪽 GW |
|---|---|---|
| WAN IP / Peer IP | 192.168.20.20 / 192.168.30.30 | 192.168.30.30 / 192.168.20.20 |
| WAN Next Hop | 192.168.20.1 | 192.168.30.1 |
| Local ID / Expected Peer ID | 192.168.20.20 / 192.168.30.30 | 192.168.30.30 / 192.168.20.20 |
| Local / Remote Subnet | 10.10.10.0/24 / 10.10.20.0/24 | 10.10.20.0/24 / 10.10.10.0/24 |
| IKE / 인증 | IKEv2 / PSK | IKEv2 / 같은 PSK |
| IKE / ESP Proposal | AES-256 · SHA-256 · MODP-2048 / AES-256 · SHA-256 | 동일 |
| Mode / Lifetime | Tunnel / IKE 8h · Child 1h | 동일 |
| DPD | 30초, restart | 동일 |

> 💡 실무에서도 상대 회사 네트워크팀과 VPN 붙일 때 이런 표를 주고받는다. **양쪽 값을 한 표에 놓고 보면 불일치가 바로 보인다.** (PSK 값 자체는 표에 쓰지 않음)

### 14-6. 운영 보안 원칙

- **PSK**: 길고 랜덤, 터널마다 다르게, 티켓 · **위키** · 소스코드 · 채팅에 평문 금지, 주기적 교체, 담당자 변경 · 사고 시 즉시 교체. 규모 커지면 **인증서 + 중앙 PKI**
- **최소 권한 Selector**: `0.0.0.0/0 ↔ 0.0.0.0/0` ❌. 필요한 서브넷 · 서비스만 + 터널 안에도 방화벽
- **오래된 것 제거**: DES · 3DES · MD5 · 약한 DH · **IKEv1 Aggressive Mode**. 호환 때문에 필요하면 위험 문서화 + 교체 계획
- **이중화**: 게이트웨이 · ISP 회선 · 터널 여러 개 + 동적 라우팅 장애 전환 (단일 장애 지점 제거)
- **모니터링**: SA 상태, Up/Down 이벤트, 인증 실패, Rekey 실패, Byte/Packet, Drop · Replay 오류, 지연 · 손실, **인증서 만료일** + 상대 서비스 **실제 Health Check**
- **변경 관리**: 알고리즘 · 서브넷을 한쪽만 바꾸면 즉시 장애 → 양쪽 동시 변경 계획

---

## 🔬 15. GRE와 Cisco IOS IPsec (선택 실습)

### 15-1. GRE ≠ 암호화 ⭐

- **GRE** = 패킷을 다른 IP 패킷 안에 넣는 **터널링(캡슐화)만**. **암호화 없음**
- **IP Protocol 47** (⚠️ TCP/UDP 47 아님). 추가 크기: 외부 IPv4 20B + GRE 4B
- Wireshark `gre` 필터로 캡처하면 **안쪽 IP · ICMP가 평문으로 보임** → "캡슐화는 암호화가 아니다" (3장 "Encoding은 암호화가 아니다"와 같은 교훈)

> 🍼 GRE = 투명 비닐봉지에 넣어 보내기 (주소는 새로 붙였지만 안이 다 보임). IPsec = 잠긴 금고.

**Cisco R1 GRE 예시** (R1 WAN 203.0.113.1, R2 WAN 198.51.100.1, R1 LAN 192.168.10.0/24, R2 LAN 192.168.40.0/24)

```text
ip route 198.51.100.1 255.255.255.255 203.0.113.2     ! 상대 WAN(/32) → 물리 Next Hop
interface Tunnel0
 ip address 10.255.0.1 255.255.255.252
 tunnel source GigabitEthernet0/0
 tunnel destination 198.51.100.1
 tunnel mode gre ip
 no shutdown
ip route 192.168.40.0 255.255.255.0 Tunnel0           ! 상대 LAN(/24) → 터널
```

⚠️ **Recursive Routing**: 상대 WAN 경로까지 Tunnel0으로 보내면, 터널 목적지에 가려고 같은 터널을 또 타는 루프 → **상대 WAN은 물리 경로, 상대 LAN만 터널로**

검증: `show ip interface brief` · `show interfaces Tunnel0` · `ping 10.255.0.2 source 10.255.0.1` → 그리고 **PC1 → PC2 실제 통신**까지 (터널 up/up만으로 증명 ❌)

### 15-2. Cisco 정책 기반 IPsec (IKEv1 예제 해석)

```text
crypto isakmp policy 10                      ! IKEv1 Phase 1 조건 (번호 = 내 장비 안 우선순위)
 encryption aes 256
 hash sha256
 authentication pre-share
 group 14                                    ! DH Group
 lifetime 86400                              ! IKE SA 수명(초) ≠ ESP SA 수명
crypto isakmp key <LAB_PSK> address 198.51.100.1
crypto ipsec transform-set TS-VPN esp-aes 256 esp-sha256-hmac   ! 실제 데이터(ESP) 조건
 mode tunnel
ip access-list extended VPN-TRAFFIC           ! Crypto ACL: "보호할 트래픽"
 permit ip 192.168.10.0 0.0.0.255 192.168.40.0 0.0.0.255
crypto map CM-VPN 10 ipsec-isakmp
 set peer 198.51.100.1
 set transform-set TS-VPN
 match address VPN-TRAFFIC
interface GigabitEthernet0/0
 crypto map CM-VPN                            ! WAN 인터페이스에 적용해야 동작
```

| Cisco | strongSwan 대응 |
|---|---|
| `crypto isakmp policy` | `ike=` |
| `transform-set` | `esp=` |
| Crypto ACL (`match address`) | `leftsubnet` / `rightsubnet` |
| `set peer` | `right=` |
| `crypto map` 을 인터페이스에 | (커널 XFRM Policy) |

### 15-3. ⭐ 같은 "permit / deny"인데 뜻이 다른 ACL 3종

| ACL 용도 | permit | deny |
|---|---|---|
| **Crypto ACL** | IPsec으로 **보호할 대상** | 보호 안 함 |
| **NAT ACL** | NAT **할 대상** | NAT에서 **제외** (VPN 예외) |
| **Interface Filter** | 통과 | **차단** |

→ ACL 이름만 보지 말고 **그 ACL을 누가 참조하는지**(crypto map / ip nat / interface) 따라가야 한다. (10월 네트워크 ACL과 연결)

NAT 예외 예시 (R1):

```text
ip access-list extended NAT-INTERNET
 deny   ip 192.168.10.0 0.0.0.255 192.168.40.0 0.0.0.255   ! VPN 트래픽은 PAT 제외
 permit ip 192.168.10.0 0.0.0.255 any
ip nat inside source list NAT-INTERNET interface GigabitEthernet0/0 overload
```

### 15-4. Cisco 진단

```text
show crypto isakmp sa          ! IKEv1 (IKEv2 장비면 show crypto ikev2 sa) → QM_IDLE = 협상 OK
show crypto ipsec sa           ! encaps(보낸 ESP) / decaps(받은 ESP) 카운터
show crypto session
show access-lists VPN-TRAFFIC
show ip nat translations
```

- **encaps만 증가, decaps 그대로** → 상대 수신 · 복호화 · 반환 경로 (12-5 Counter 해석과 같음)
- 카운터는 **테스트 전후 차이**로 본다 (초기값 있을 수 있음)
- 라우터 WAN끼리 ping은 Crypto ACL에 안 걸려서 **VPN 검증이 아니다**

### 15-5. 인증서 기반 VPN (3장 PKI 연결)

- 흐름: **개인키 생성 → CSR 생성 · 서명 → CA가 신청자 확인 → CA 서명 → 인증서 설치** (개인키는 CA로 보내지 않음, 3장 13-4와 동일)
- Cisco: `crypto pki trustpoint` (CA 신뢰 설정 이름), `crypto pki authenticate` (CA 인증서 받기), `show crypto pki certificates`, `show clock detail` · `show ntp status` (**시간 틀리면 인증서 검증 실패**)
- ❌ RSA 1024, `grant auto`(신청자 확인 없이 자동 승인)를 운영 기본값으로 쓰지 않기
- ⚠️ 인증 방식(PSK/인증서)과 경로 방식(Policy/VTI/GRE)은 **별개**. 인증서 쓴다고 VTI가 생기지 않고, 인증 방식 바꿨다고 데이터 암호(ESP)가 강해지지 않는다

---

## 16. 🧠 자기 점검 문제

**Q1.** Site-to-Site VPN과 Remote Access VPN의 차이를 터널 양 끝과 사용자 프로그램 기준으로 말하라.
<details><summary>정답</summary>

Site-to-Site는 **두 네트워크의 게이트웨이** 사이 터널이고 내부 사용자는 VPN 프로그램이 **필요 없다**. Remote Access는 **사용자 장치 ↔ 게이트웨이** 터널이고 클라이언트가 필요하다.
</details>

**Q2.** IPsec에서 IKE와 ESP의 역할을 각각 한 줄로.
<details><summary>정답</summary>

IKE = Peer 인증 · 알고리즘 협상 · Key 생성(SA 생성/갱신). ESP = 실제 IP 패킷의 암호화 · 무결성 · Replay 방지.
</details>

**Q3.** ESP와 AH 중 Site-to-Site VPN에 쓰는 것과 이유, 각각의 IP Protocol 번호는?
<details><summary>정답</summary>

**ESP(50)**. AH(51)는 암호화(기밀성)를 제공하지 않는다. 둘 다 TCP/UDP 포트가 아니라 IP 프로토콜 번호다.
</details>

**Q4.** Tunnel Mode와 Transport Mode의 차이는? Site-to-Site는 어느 쪽?
<details><summary>정답</summary>

Tunnel Mode는 원래 IP 패킷 **전체**를 보호하고 **새 외부 IP 헤더**를 붙인다. Transport는 Payload만 보호하고 원래 헤더를 쓴다. Site-to-Site는 **Tunnel Mode**.
</details>

**Q5.** 게이트웨이 WAN 방화벽에서 IPsec을 위해 허용해야 할 3가지는?
<details><summary>정답</summary>

**UDP 500**(IKE), **UDP 4500**(NAT-T), **IP Protocol 50**(ESP). UDP/TCP 50을 여는 건 ESP 허용이 아니다.
</details>

**Q6.** IKEv2의 두 교환 이름과 각각 끝나면 생기는 것은?
<details><summary>정답</summary>

**IKE_SA_INIT** → 알고리즘 협상 + DH + Nonce → IKE SA Key 생성(인증 전). **IKE_AUTH** → 암호화된 상태로 인증(PSK/인증서) + Traffic Selector 합의 → **첫 Child SA** 생성.
</details>

**Q7.** SA가 "단방향"이라는 건 무슨 뜻인가? SPI는 Key인가?
<details><summary>정답</summary>

SA 하나는 한 방향 트래픽만 담당해서 양방향 통신엔 **SA 2개**가 필요하다. SPI는 받는 쪽이 적용할 SA를 찾는 **식별값**이지 **Key가 아니다**.
</details>

**Q8.** 한쪽은 상대 서브넷을 `10.10.20.0/24`, 다른 쪽은 자기 서브넷을 `10.10.20.0/25` 로 적었다. 어떤 일이 생기나?
<details><summary>정답</summary>

Traffic Selector가 비대칭이라 **TS_UNACCEPTABLE**로 Child SA 협상이 실패하거나 **일부 주소만** 통신된다. 양쪽 Local/Remote를 거울처럼 맞춰야 한다.
</details>

**Q9.** NAT-T가 필요한 이유는?
<details><summary>정답</summary>

ESP에는 **포트 번호가 없어서** NAT(PAT)가 제대로 변환하지 못한다. IKE가 NAT를 감지하면 ESP를 **UDP 4500**에 감싸서 보낸다.
</details>

**Q10.** `ipsec statusall` 에서 ESTABLISHED · INSTALLED인데 Client 간 ping이 실패한다. 의심할 것 5가지 이상.
<details><summary>정답</summary>

Client Default Gateway, **IP Forwarding(ip_forward=0)**, FORWARD 체인 차단, 상대 Client 방화벽(ICMP), **반환 경로**, **NAT 예외 누락**, Selector와 실제 출발지 주소 불일치. SA Counter가 안 오르면 정책 불일치, Out만 오르면 상대 쪽 · 반환 경로.
</details>

**Q11.** 실습에서 wan-router에 10.10.x.x 경로와 NAT를 넣지 않는 이유는?
<details><summary>정답</summary>

실제 인터넷 라우터처럼 사설 내부망을 모르게 해야, Client 간 통신이 **오직 터널을 통해서만** 가능해진다. 라우터가 직접 전달해 버리면 VPN 검증이 의미가 없다.
</details>

**Q12.** tcpdump로 WAN과 LAN 인터페이스를 각각 캡처하면 무엇이 보이나?
<details><summary>정답</summary>

WAN(ens33): **ESP(spi, seq)** 또는 UDP 4500 — 게이트웨이 WAN 주소끼리, 안쪽 내용 안 보임. LAN(ens34): **원래 ICMP/TCP** 평문 — 10.10.x.x 주소 그대로.
</details>

**Q13.** GRE 터널로 PC1 → PC2 통신에 성공했다. 이 캡처를 "암호화 증거"로 낼 수 있나?
<details><summary>정답</summary>

아니다. GRE는 **캡슐화만** 하고 암호화하지 않는다(IP Protocol 47). 캡처하면 안쪽 IP · ICMP가 평문으로 보인다. 암호화하려면 IPsec을 함께 써야 한다.
</details>

**Q14.** Cisco에서 Crypto ACL의 permit, NAT ACL의 deny, 인터페이스 필터 deny는 각각 무슨 뜻인가?
<details><summary>정답</summary>

Crypto ACL permit = IPsec **보호 대상**. NAT ACL deny = NAT **제외**(VPN 예외). 인터페이스 deny = 패킷 **차단**. 같은 단어도 참조하는 기능에 따라 의미가 다르다.
</details>

**Q15.** 장애를 빨리 해결하려고 양쪽에 3DES · MD5 · DH Group 2를 추가했다. 무엇이 문제인가?
<details><summary>정답</summary>

약한 알고리즘을 열어서 **보안 수준을 낮춘 것**이다. 양쪽 지원 목록과 조직 보안 기준을 확인하고 **안전한 공통 조합**을 골라야 한다.
</details>

## 17. 명령어 치트시트

| 목적 | 명령 |
|---|---|
| 인터페이스 · 주소 | `ip -br link` · `ip -br address` |
| 라우팅 · 특정 경로 | `ip route` · `ip route get 10.10.20.10` · `ip route show table 220` |
| netplan 안전 적용 | `sudo netplan generate` → `sudo netplan try` → `sudo netplan apply` |
| IP Forwarding | `sysctl net.ipv4.ip_forward` · `sudo sysctl -w net.ipv4.ip_forward=1` · `sudo sysctl --system` |
| strongSwan 설치 | `sudo apt install -y strongswan strongswan-pki libcharon-extra-plugins tcpdump` |
| 버전 · 서비스 | `ipsec version` · `systemctl status strongswan-starter --no-pager` |
| 연결 시작 / 종료 | `sudo ipsec up s2s-lab` / `sudo ipsec down s2s-lab` |
| 상태 (간단 / 상세) | `sudo ipsec status` / `sudo ipsec statusall` |
| XFRM | `sudo ip xfrm policy` · `sudo ip xfrm state` · `sudo ip -s xfrm state` · `cat /proc/net/xfrm_stat` |
| IKE 소켓 | `sudo ss -unlp \| grep -E ':(500\|4500)\b'` |
| IKE · ESP 캡처 | `sudo tcpdump -ni ens33 'udp port 500 or udp port 4500 or ip proto 50'` |
| 평문 쪽 캡처 | `sudo tcpdump -ni ens34 'host 10.10.10.10 and host 10.10.20.10'` |
| 로그 | `sudo journalctl -u strongswan-starter --since '10 minutes ago'` |
| 방화벽 · NAT | `sudo nft list ruleset` · `sudo iptables -L FORWARD -n -v --line-numbers` · `sudo iptables -t nat -S` |
| PSK 파일 점검 (출력 없이) | `sudo stat /etc/ipsec.secrets` · `sudo sha256sum /etc/ipsec.secrets` |
| MTU | `ping -c 4 -M do -s 1400 10.10.20.10` |
| 성능 | `iperf3 -s` / `iperf3 -c 10.10.20.10 -t 20` |
| Cisco | `show crypto isakmp sa` · `show crypto ipsec sa` · `show crypto session` · `show interfaces Tunnel0` |

## 18. 📄 한 장 요약

- **Site-to-Site VPN** = 두 게이트웨이 사이 암호화 터널, 내부 사용자는 VPN 프로그램 불필요
- **IPsec** = L3에서 IP 패킷 보호 → 앱 수정 없이 TCP · UDP · ICMP 전부
- **IKE** = 인증 · 협상 · Key 생성 / **ESP** = 실제 암호화 · 무결성 · Replay 방지 / **SA** = 단방향 합의서 / **SPI** = SA 식별값(Key 아님)
- **ESP = Protocol 50**, AH = 51 (AH는 암호화 X). **포트 아님!**
- **Tunnel Mode** = 패킷 통째로 + 새 외부 헤더 → Site-to-Site의 기본. 헤더 늘어나서 **MTU 주의**
- **방화벽**: UDP 500(IKE) · UDP 4500(NAT-T) · Protocol 50(ESP)
- **IKEv2** = IKE_SA_INIT(DH · Nonce) → IKE_AUTH(인증 · Selector · 첫 Child SA). IKEv1 Phase 1/2 ≈ IKE SA / Child SA
- **Traffic Selector**는 양쪽이 **거울 대칭** (아니면 TS_UNACCEPTABLE)
- strongSwan: `left` = 나, `right` = 상대, `ipsec.secrets` 는 **600**, PSK는 위키에 적지 않기
- **IP Forwarding** 안 켜면 SA 다 정상이어도 Client끼리 안 됨
- **NAT 예외**를 MASQUERADE보다 **먼저** (`-I POSTROUTING 1`)
- 검증은 ESTABLISHED가 아니라 **SA Counter 증가 + WAN에선 ESP, LAN에선 평문** 캡처로
- 장애: **IF/주소 → WAN → IKE 포트 → IKE SA → Child SA → XFRM → Routing/Forwarding → FW/NAT → Counter/Capture**
- 약한 알고리즘 켜서 해결 ❌, 방화벽 꺼서 해결 ❌
- **GRE(47)** = 캡슐화만, 암호화 X. Cisco ACL은 참조하는 기능(crypto / nat / interface)에 따라 permit · deny 의미가 다름

## 📎 강의 자료 4장 체크 포인트

- [ ] VPN 필요성 · 유형 · Tunneling
- [ ] IPsec 구성요소 · ESP/AH · Transport/Tunnel Mode
- [ ] IKE · IKEv2 협상 · SA · Traffic Selector
- [ ] Algorithm · PSK/인증서 · NAT-T · Policy/Route-Based
- [ ] strongSwan 실습 환경 · netplan · IP Forwarding (실습)
- [ ] ipsec.conf · ipsec.secrets 양쪽 구성 (실습)
- [ ] 방화벽 · NAT 예외 · 연결 시작 (실습)
- [ ] XFRM · Client 통신 · tcpdump · 로그 검증 (실습)
- [ ] 장애 분석 순서 · 대표 장애 · 장애 실습 5종
- [ ] Forwarding · Firewall · NAT · 반환 경로 · MTU · DPD/Rekey
- [ ] 구성값 비교표 · 운영 보안
- [ ] GRE · Cisco IPsec · PKI 기반 VPN (선택)

## 19. 배운 점 / 경력기술서용 메모

**배운 점**

- 오늘 netplan으로 Ubuntu 서버 IP를 바꾼 게 이 장 실습(게이트웨이 WAN/LAN 주소 설계)의 첫 단계였다. `netplan try` 를 알았으면 더 안전하게 했을 것.
- "터널 UP ≠ 통신 정상". IP Forwarding 하나만 꺼도 SA는 멀쩡한데 통신이 안 된다는 게 인상적. 상태 메시지보다 **Counter와 캡처**가 증거.
- 3장에서 배운 DH · Forward Secrecy · PKI · Hash가 그대로 IKE · PFS · 인증서 VPN · PSK 파일 변경 확인에 쓰인다.
- 📝 실습 후 채우기:

**경력기술서용 메모 (내 역할 / 결과 / 수치)**

- 📝 실습 후 채우기: (예: Ubuntu + strongSwan으로 IKEv2 Site-to-Site VPN 구축(VM 5대, 서브넷 2개), SA Counter · tcpdump로 ESP 암호화 검증, 장애 시나리오 5종 재현 · 복구 절차 문서화)
