# 📘 [네트워크 보안 · 강의 5장] SSL/TLS 기반 원격접속 VPN — 공부 노트

> ⚠️ **과목 구분**: 2026-11월 시작한 "네트워크 보안" 과목의 **5장**입니다. 4장(Site-to-Site, 지점 ↔ 지점)에 이어 이번엔 **사람(단말) ↔ 회사**를 잇는 Remote Access VPN입니다.
>
> 강의 자료 5장과 하위 페이지 "AWS Client VPN 실습"을 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 원문을 옮기지 않고, 비유 · 비교표 위주로 정리했습니다. 💡 표시는 3장 · 4장과 내 실습 경험(SSH 키, netplan)을 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-04 |
| 🗂️ 분류 | Network Security |
| 🛠️ 사용 기술 | OpenVPN · Easy-RSA(PKI) · TLS Control Channel · tls-crypt · CRL · TUN(tun0) · Split/Full Tunnel · GNS3(Cisco R1·R2 Serial) · netplan · UFW · tcpdump/Wireshark · AWS Client VPN · ACM |
| ✍️ 한 줄 요약 | Remote Access VPN은 **사용자 단말을 인증한 뒤** 암호화 터널로 내부망에 붙인다. OpenVPN은 **TLS(Control Channel)로 인증서 검증 · 키 협상**, **Data Channel로 실제 패킷 암호화**. 터널이 붙어도 Route Push · IP Forwarding · 방화벽 · **반환 경로**가 맞아야 내부 서비스에 닿는다 |
| 🔗 강의 자료 | [Notion · 5장](https://narrow-theater-918.notion.site/5-SSL-TLS-VPN-f93b92d6e7ac827aadf9816fcdf2f7cd) (하위 페이지: AWS Client VPN 실습) |
| 🔗 함께 보기 | [03-보안-3장-암호화와-pki-및-tls-기초.md](./03-보안-3장-암호화와-pki-및-tls-기초.md) (TLS · 인증서 · CRL) · [04-보안-4장-ipsec과-site-to-site-vpn.md](./04-보안-4장-ipsec과-site-to-site-vpn.md) (비교 대상) · [../aws/](../aws/) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 4장 Site-to-Site가 "두 건물 사이 지하 통로"라면, 5장 Remote Access VPN은 **"직원 한 명 한 명에게 사원증(인증서)을 주고, 집에서도 사원증을 찍으면 회사 안 특정 방까지 들어올 수 있게 하는 비밀 출입문"** 이다. 문 앞에서 사원증이 진짜인지(CA 서명), 분실 신고된 건 아닌지(CRL) 확인하고, 들어온 사람에게 **임시 내선번호**(VPN Pool IP 10.8.0.x)를 준다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 6 → 13(문제)
- 🔬 **2회독**: 7 ~ 10(실습) → 11(장애) → 12(AWS Client VPN)
- 📖 단어가 막히면 [00-용어집.md](./00-용어집.md) 7절 "원격접속 VPN · OpenVPN" 먼저 (비유 + 정확한 설명)
- 💡 3장 13-4절 **"자체 CA 만들고 서버 인증서 발급"** 을 OpenSSL 대신 **Easy-RSA**로 하는 게 이 장 실습의 절반이다

## 📑 목차

1. [Remote Access VPN 개요](#-1-remote-access-vpn-개요)
2. [SSL VPN과 TLS VPN](#-2-ssl-vpn과-tls-vpn)
3. [OpenVPN 동작 구조 (TUN · 두 채널 · tls-crypt)](#-3-openvpn-동작-구조)
4. [인증 방식](#-4-인증-방식)
5. [Split Tunnel vs Full Tunnel](#-5-split-tunnel-vs-full-tunnel)
6. [VPN Pool과 반환 경로](#-6-vpn-pool과-반환-경로)
7. [실습 환경 (GNS3)](#-7-실습-환경-gns3)
8. [실습: Router · netplan · OpenVPN · 인증서](#-8-실습-router--netplan--openvpn--인증서)
9. [실습: 접속 · 검증 · 인증서 폐기](#-9-실습-접속--검증--인증서-폐기)
10. [IPsec(4장) vs OpenVPN(5장) 비교](#-10-ipsec4장-vs-openvpn5장-비교)
11. [장애 분석과 운영 원칙](#-11-장애-분석과-운영-원칙)
12. [AWS Client VPN 실습](#-12-aws-client-vpn-실습)
13. [자기 점검 문제](#13--자기-점검-문제)
14. [명령어 치트시트](#14-명령어-치트시트)
15. [한 장 요약](#15--한-장-요약)

## 🎯 학습 목표 체크리스트

- [ ] Site-to-Site와 Remote Access VPN의 차이(연결 대상 · 인증 단위 · Client 주소)를 말할 수 있다
- [ ] "SSL VPN"이라는 이름과 실제 TLS 버전을 구분할 수 있다
- [ ] OpenVPN의 TUN, Control Channel, Data Channel, tls-crypt 역할을 설명할 수 있다
- [ ] Split Tunnel과 Full Tunnel을 OpenVPN 설정(`push`)으로 구분할 수 있다
- [ ] VPN Pool로 가는 **반환 경로**가 왜 필요한지 설명할 수 있다
- [ ] Easy-RSA로 CA · Server · Client 인증서와 CRL을 만들 수 있다
- [ ] `server.conf` 와 `.ovpn` Profile을 작성하고 접속할 수 있다
- [ ] 인증서 폐기(revoke + CRL)로 특정 사용자만 차단할 수 있다
- [ ] AWS Client VPN의 Target Network Association과 Authorization Rule 차이를 말할 수 있다

---

## 🟢 1. Remote Access VPN 개요

SSH · RDP · DB 포트를 인터넷에 **직접 열면** 공격 표면이 커진다. Remote Access VPN은 **먼저 사용자 · 단말을 인증**하고 → 암호화 터널 → **허용된 내부 자원만** 접근시킨다.

| 구분 | Site-to-Site (4장) | **Remote Access (5장)** |
|---|---|---|
| 연결 대상 | 네트워크 ↔ 네트워크 | **사용자 단말 ↔ 네트워크** |
| 터널 양 끝 | 양쪽 Gateway | **VPN Client ↔ VPN Server** |
| Client 주소 | 기존 내부 서브넷 그대로 | **VPN Pool에서 할당** (예: 10.8.0.x) |
| 인증 단위 | Gateway | **사용자와 단말** |

> ⚠️ **VPN에 붙었다고 내부망 전체를 믿으면 안 된다.** 감염된 노트북, 탈취된 인증서로도 접속할 수 있다 → 접속 후에도 **최소 권한 · 접근제어** (1장 · 4장과 같은 원칙)

> 💡 요즘 실무에선 이 생각을 더 밀어붙인 게 **제로 트러스트(ZTNA)**: "VPN 안이니까 믿는다"가 아니라 요청마다 사용자 · 단말 · 권한을 확인.

---

## 🟢 2. SSL VPN과 TLS VPN

- **SSL은 TLS의 옛날 버전이고 지금은 안전하지 않다** (3장 14절). 제품 이름이 "SSL VPN"이어도 실제는 TLS → **이름 말고 지원 TLS 버전을 확인**
- TLS VPN 장점: **NAT · 방화벽 통과가 쉽다**(4장 IPsec은 UDP 500/4500 + ESP가 필요했음), 인증서 + 사용자 인증을 같이 걸기 쉽다

| | OpenVPN 기본 | 대안 |
|---|---|---|
| 포트 | **UDP 1194** | **TCP 443** (UDP 막힌 호텔 · 카페 와이파이용 프로필) |
| 주의 | | **TCP 안에 TCP**를 넣으면 재전송이 겹쳐 느려질 수 있음 ("TCP meltdown") |

> 🍼 TCP over TCP = 등기우편 안에 또 등기우편. 안쪽 편지가 늦으면 바깥 우편도 재발송, 안쪽도 재발송 → 서로 재발송하느라 더 막힌다.

---

## 🟢 3. OpenVPN 동작 구조

접속하면 Client에 **가상 인터페이스 `tun0`** 이 생긴다. 내부망으로 가는 패킷 → `tun0` 으로 들어감 → OpenVPN이 암호화 → **실제 NIC**(ens34 등)로 UDP 1194에 담아 전송.

```text
[앱] curl 192.168.40.10
   │  (평문 IP 패킷)
   ▼
 tun0 (10.8.0.2) ──▶ OpenVPN 프로세스: 🔒 암호화
                          │
                          ▼
                     ens34 → UDP 1194 → 인터넷 → vpn-server ens34 → 복호화 → tun0 → ens35 → 내부망
```

| 구성요소 | 역할 |
|---|---|
| **TUN** | **L3 IP 패킷** 처리 가상 인터페이스. Remote Access는 보통 이것 |
| TAP | L2 이더넷 프레임 처리. 특별한 L2 요구(브로드캐스트 등) 있을 때만 |
| **Control Channel** | **TLS**로 Server · Client 인증서 검증 + Key 협상 (3장 TLS Handshake 그대로) |
| **Data Channel** | 협상된 Key로 **실제 IP 패킷 암호화** (AES-GCM 등 AEAD) |
| **tls-crypt** | Control Channel 패킷을 **공유 Key로 한 번 더 감싸서**, 이 Key 없는 접속은 TLS 시작 전에 바로 버림 |

> ⚠️ **tls-crypt Key는 사용자 인증이 아니다.** 사용자 인증은 **Client 인증서**가 한다. tls-crypt는 "문 앞에서 아예 모르는 사람은 노크도 못 하게" 하는 것 → 포트 스캔 · DoS · TLS 취약점 공격 표면 감소

> 🔬 4장과 대응: Control Channel ≈ **IKE**, Data Channel ≈ **ESP**. 구조가 같다!

---

## 🟢 4. 인증 방식

| 방식 | 설명 |
|---|---|
| **Client 인증서** | 단말(사람)마다 **고유 인증서 + 개인키** 발급. 분실 · 퇴사 시 **그 인증서만 폐기** |
| 사용자 계정 | LDAP, Active Directory, RADIUS 연동 |
| **MFA** | 비밀번호 · 인증서 + **OTP 또는 Push 승인** |

- 실습은 PKI 원리를 익히려고 **Client 인증서만** 사용
- 운영은 **인증서 + 계정 + MFA** 조합 (인증서 파일만 훔치면 들어오는 걸 막기 위해)

> 💡 오늘 한 **SSH 키 등록**과 같은 발상: "비밀번호 대신 나만 가진 개인키로 증명". 다만 SSH는 서버에 공개키를 직접 등록(`authorized_keys`)하고, OpenVPN은 **CA가 서명한 인증서**로 신뢰한다(3장 PKI).

---

## 🟢 5. Split Tunnel vs Full Tunnel

| 구분 | **Split Tunnel** | Full Tunnel |
|---|---|---|
| VPN으로 보내는 트래픽 | **내부망(192.168.40.0/24)만** | **전부** |
| OpenVPN 설정 | `push "route 192.168.40.0 255.255.255.0"` | `push "redirect-gateway def1"` |
| 장점 | VPN 서버 부하 작음, 유튜브는 집 인터넷으로 | 회사 방화벽 · 로깅을 **모든 트래픽**에 적용 |
| 주의 | 단말이 외부망과 내부망에 **동시 연결** (감염 단말이 다리 역할 가능) | 서버에 NAT · DNS · 회선 용량 필요 |

이 장 실습은 **Split Tunnel**

> 🍼 Split = 회사 서류만 회사 퀵서비스로, 개인 택배는 집 택배로. Full = 모든 택배를 회사 우편실 거쳐서 (회사가 다 검사 가능, 대신 우편실이 바쁨).

---

## 🟢 6. VPN Pool과 반환 경로

- Server가 Client에게 **VPN Pool 10.8.0.0/24**에서 주소 할당 (Server 자신은 **10.8.0.1**)
- Pool은 **내부망 · 사용자 집 네트워크와 겹치면 안 됨** (집 공유기가 10.8.0.x면 충돌)

### ⭐⭐ 반환 경로 (이 장의 핵심 함정)

요청은 갔는데 **응답이 못 돌아오는** 상황:

```text
remote-client(10.8.0.2) ──터널──▶ vpn-server ──▶ internal-client(192.168.40.10)   ✅ 요청 도착
internal-client: "10.8.0.2? 내 Default Route는 ens33(NAT)이니까 그쪽으로!" ──▶ 🕳️  ❌ 응답 증발
```

→ 해결: **internal-client에 `10.8.0.0/24 via 192.168.40.254`(vpn-server) 라우트 추가**. 내부 라우터가 따로 있으면 그 라우터에 같은 Static Route.

> 💡 4장 14-3절 "반환 경로"와 같은 문제. **터널이 붙어도 응답 길이 없으면 실패.** 다른 해결책은 vpn-server에서 **MASQUERADE(NAT)** 해서 출발지를 192.168.40.254로 바꾸는 것(이번 실습은 라우트 방식이라 NAT 불필요).

- **IP로는 되는데 이름(도메인)으로 안 되면 DNS 문제** → `push "dhcp-option DNS 내부DNS주소"` 로 내부 DNS 배포

---

## 🔬 7. 실습 환경 (GNS3)

4장처럼 **GNS3**. Ubuntu VM 3대 + Cisco Router 2대(R1, R2) + GNS3 스위치 2대. **R1–R2 Serial 링크가 인터넷 역할**.

```text
[remote-client]          [R1]                         [R2]           [vpn-server]
 ens34 192.168.20.10 ─ Switch1 ─ Fa0/0 .254  S1/0 ── Serial ── S1/0  Fa0/0 .254 ─ ens34 192.168.30.10 (WAN)
        192.168.20.0/24           10.1.12.1  10.1.12.0/24  10.1.12.2      192.168.30.0/24
                                                                           ens35 192.168.40.254 (LAN)
                                                                                 │ Switch2  192.168.40.0/24
                                                                         [internal-client] 192.168.40.10
                         VPN Pool: 10.8.0.0/24  (vpn-server tun0 = 10.8.0.1)
```

| 장비 | 인터페이스 | IP | 역할 |
|---|---|---|---|
| remote-client | ens34 | 192.168.20.10/24 | 외부(집)에 있는 VPN Client |
| R1 | Fa0/0 / S1/0 | 192.168.20.254 / 10.1.12.1 | Client망 GW / 인터넷 구간 |
| R2 | S1/0 / Fa0/0 | 10.1.12.2 / 192.168.30.254 | 인터넷 구간 / Server WAN GW |
| vpn-server | ens34 (WAN) / ens35 (LAN) | 192.168.30.10 / 192.168.40.254 | OpenVPN 서버 + 내부망 GW |
| internal-client | ens34 | 192.168.40.10/24 | 내부 테스트 서버 |
| (모든 VM) | ens33 | DHCP | **VMware NAT — 패키지 설치 전용**, GNS3에 연결 안 함 |

**설계 포인트**

- ⭐ **R1 · R2는 192.168.40.0/24(내부망)와 10.8.0.0/24(VPN Pool)를 모른다** → remote-client는 **터널로만** 내부망 접근 가능 (4장 wan-router와 같은 원리)
- 각 VMnet의 **.1은 VMware 호스트 어댑터가 쓰니까** 장비엔 **.254** 사용
- VMware NAT(vmnet8) 대역이 실습 대역들과 겹치지 않게
- GNS3 VM 설정 → Network 탭에서 **"Allow GNS3 to override non custom VMware adapter" 해제** (NAT 어댑터 보호)
- 라우터: Dynamips(c7200 / c3600) + Slot 1에 Serial 모듈(c7200은 PA-4T+, c3600은 NM-4T) → Fa0/0, S1/0. 이름이 다르면 `show ip interface brief` 로 확인
- 💡 자원이 부족하면 4장 left-vpn · right-vpn VM 재활용 가능 (`sudo systemctl disable --now strongswan-starter` 하고 netplan만 바꾸기)

---

## 🔬 8. 실습: Router · netplan · OpenVPN · 인증서

### 8-1. Cisco Router

```text
! R1
hostname R1
interface FastEthernet0/0
 description TO-CLIENT-LAN
 ip address 192.168.20.254 255.255.255.0
 no shutdown
interface Serial1/0
 description TO-R2
 ip address 10.1.12.1 255.255.255.0
 clock rate 64000
 no shutdown
ip route 192.168.30.0 255.255.255.0 10.1.12.2

! R2
hostname R2
interface Serial1/0
 ip address 10.1.12.2 255.255.255.0
 no shutdown
interface FastEthernet0/0
 description TO-VPN-SERVER
 ip address 192.168.30.254 255.255.255.0
 no shutdown
ip route 192.168.20.0 255.255.255.0 10.1.12.1
```

| 설정 | 의미 |
|---|---|
| `clock rate 64000` | Serial **DCE 쪽**에서 동기 클럭 제공. `show controllers serial 1/0` 으로 DCE 확인, **한쪽만**. Dynamips는 없어도 되는 경우 많음 |
| `ip route 192.168.30.0 ... 10.1.12.2` | R1 → VPN 서버 WAN 경로 |
| `ip route 192.168.20.0 ... 10.1.12.1` | R2 → Client망 복귀 경로 |

- Serial 캡슐화는 기본값(**HDLC**) 그대로
- ⚠️ 192.168.40.0/24와 10.8.0.0/24 라우트는 **넣지 않는다**. `show ip route` 에 그 둘이 **없는 게 정상**

> 💡 10월 네트워크 과목의 **Static Route**, **Serial · HDLC · clock rate** 복습이 그대로 나온다.

### 8-2. Ubuntu netplan (`/etc/netplan/01-vpn-lab.yaml`)

**vpn-server**

```yaml
network:
  version: 2
  ethernets:
    ens33:
      dhcp4: true                     # NAT, 패키지 설치용 (Default Route)
    ens34:                            # WAN
      addresses: [192.168.30.10/24]
      routes:
        - to: 192.168.20.0/24
          via: 192.168.30.254
    ens35:                            # LAN
      addresses: [192.168.40.254/24]
```

**internal-client**: ens34 `192.168.40.10/24` + **`routes: - to: 10.8.0.0/24 via 192.168.40.254`** ← 반환 경로!

**remote-client**: ens34 `192.168.20.10/24` + `routes: - to: 192.168.30.0/24 via 192.168.20.254`

> ⭐ 세 VM 모두 **Default Route는 ens33(NAT)** 에 있다 → 실습 대역은 Default가 아니라 **개별 Route**로 라우터를 가리켜야 한다.

| VM | 추가 Route | 없으면 생기는 증상 |
|---|---|---|
| remote-client | `192.168.30.0/24 via 192.168.20.254` | VPN 서버로 가는 패킷이 NAT로 나가서 **접속 실패** |
| vpn-server | `192.168.20.0/24 via 192.168.30.254` | OpenVPN 응답이 NAT로 나가서 **Handshake 실패** |
| internal-client | `10.8.0.0/24 via 192.168.40.254` | 터널은 붙는데 **내부 서비스 응답 실패** |

```bash
sudo chmod 600 /etc/netplan/01-vpn-lab.yaml   # 권한 경고 방지 (오늘 netplan 실습 때 그 경고!)
sudo netplan apply
ip -br address
```

**VPN 전 확인 (출발점 확인)**

```bash
# remote-client
ping -c 2 192.168.30.10           # ✅ R1·R2 거쳐 VPN 서버 도달
tracepath -n 192.168.30.10        # 192.168.20.254 → 10.1.12.2 → 192.168.30.10
ping -c 2 -W 2 192.168.40.10      # ❌ 100% loss 가 정상 (아직 내부망 갈 길 없음)
ip route get 192.168.40.10        # → NAT(ens33)로 나가려 함

# internal-client
ip route get 10.8.0.2             # → via 192.168.40.254 dev ens34 나와야 함
```

### 8-3. OpenVPN · Easy-RSA 설치와 인증서 발급 (vpn-server) ⭐

```bash
sudo apt update
sudo apt install -y openvpn easy-rsa openssh-server    # ssh는 Profile을 scp로 넘기려고

make-cadir ~/easy-rsa && cd ~/easy-rsa
./easyrsa init-pki                                      # pki/ 구조 생성
EASYRSA_BATCH=1 EASYRSA_REQ_CN="Lab-VPN-CA" ./easyrsa build-ca nopass

# Server 인증서
EASYRSA_BATCH=1 ./easyrsa gen-req vpn-server nopass
EASYRSA_BATCH=1 ./easyrsa sign-req server vpn-server

# Client 인증서 (사용자마다 하나씩)
EASYRSA_BATCH=1 ./easyrsa gen-req student1 nopass
EASYRSA_BATCH=1 ./easyrsa sign-req client student1

# CRL + tls-crypt Key
./easyrsa gen-crl
openvpn --genkey secret tls-crypt.key
chmod 600 tls-crypt.key
```

| Easy-RSA | 3장 OpenSSL로 하면 | 결과 |
|---|---|---|
| `init-pki` | 폴더 만들기 | `pki/` |
| `build-ca` | `genpkey` + `req -x509` | `pki/ca.crt`, `pki/private/ca.key` |
| `gen-req 이름` | `genpkey` + `req -new` (CSR) | `pki/reqs/이름.req`, `pki/private/이름.key` |
| `sign-req server/client 이름` | `x509 -req -CA ...` + EKU 설정 | `pki/issued/이름.crt` |
| `gen-crl` | `openssl ca -gencrl` | `pki/crl.pem` |

- `sign-req **server**` / `**client**` 로 서명하면 인증서에 **Server 인증 / Client 인증 용도(EKU)** 가 기록됨 (3장 9절 Key Usage)
- `EASYRSA_BATCH=1` = 질문 없이 진행, `nopass` = 개인키 암호 생략 (**실습 편의용**)
- ⚠️ **`ca.key`는 어디에도 복사하지 않는다** (3장 "Root CA 키는 금고에")

| 파일 | 어디로 | 권한 |
|---|---|---|
| `ca.crt` | 서버 + 모든 Client | 644 (공개 OK) |
| `ca.key` | **CA에만** | 600, 복사 금지 |
| `vpn-server.crt` / `.key` | 서버 | 644 / **600** |
| `student1.crt` / `.key` | student1 단말의 `.ovpn` 안 | `.ovpn` 전체 **600** |
| `crl.pem` | 서버 | 644 |
| `tls-crypt.key` | 서버 + 모든 Client | **600** |

### 8-4. OpenVPN 서버 구성

```bash
cd ~/easy-rsa
sudo install -m 644 pki/ca.crt                 /etc/openvpn/server/
sudo install -m 644 pki/issued/vpn-server.crt  /etc/openvpn/server/
sudo install -m 600 pki/private/vpn-server.key /etc/openvpn/server/
sudo install -m 644 pki/crl.pem                /etc/openvpn/server/
sudo install -m 600 tls-crypt.key              /etc/openvpn/server/
```

> 💡 `install -m 600` = **복사 + 권한 설정을 한 번에**. `cp` 후 `chmod` 하는 사이에 잠깐 권한이 열려 있는 틈을 없앤다.

**`/etc/openvpn/server/server.conf`**

```text
port 1194
proto udp
dev tun
topology subnet

server 10.8.0.0 255.255.255.0
push "route 192.168.40.0 255.255.255.0"

ca ca.crt
cert vpn-server.crt
key vpn-server.key
crl-verify crl.pem
dh none
tls-crypt tls-crypt.key
tls-version-min 1.2
remote-cert-tls client

data-ciphers AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305
keepalive 10 120
persist-key
persist-tun
user nobody
group nogroup
verb 3
```

| 설정 | 의미 |
|---|---|
| `dev tun` / `topology subnet` | L3 TUN, Client마다 Pool에서 IP 하나 |
| `server 10.8.0.0 255.255.255.0` | **VPN Pool**, 서버는 10.8.0.1 |
| `push "route ..."` | Client에 내부망 라우트 전달 → **Split Tunnel** |
| `crl-verify crl.pem` | **폐기된 Client 인증서 차단** |
| `dh none` | 고전 DH 파라미터 파일 안 씀 → **ECDH**로 Key 교환 (3장 Forward Secrecy) |
| `tls-crypt` | Control Channel 추가 보호 |
| `tls-version-min 1.2` | TLS 1.2 미만 거부 |
| `remote-cert-tls client` | **Client 용도 인증서만** 허용 (서버 인증서로 Client인 척 못 함) |
| `data-ciphers` | Data Channel에 허용할 **AEAD** 목록 (3장 4절) |
| `keepalive 10 120` | 10초마다 확인, 120초 응답 없으면 끊김 처리 (4장 DPD와 비슷) |
| `user nobody` / `group nogroup` | 시작 후 **낮은 권한으로** 실행 (털려도 피해 최소화) |

- 접속 상태 파일은 systemd 유닛이 `/run/openvpn-server/status-server.log` 에 자동 기록

### 8-5. IP Forwarding · 방화벽 · 시작

```bash
echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-openvpn.conf
sudo sysctl --system

sudo ufw status
sudo ufw allow 1194/udp                          # VPN 접속 허용 (INPUT)
sudo ufw route allow in on tun0 out on ens35     # tun0 → 내부망 전달 허용 (FORWARD)

sudo systemctl enable --now openvpn-server@server
systemctl is-active openvpn-server@server
sudo ss -unlp | grep 1194
ip -br address show tun0                         # 10.8.0.1/24 보이면 OK
sudo journalctl -u openvpn-server@server -n 30 --no-pager   # 실패 시
```

> 💡 4장 14-3절 **INPUT vs FORWARD** 그대로: `allow 1194/udp` 는 서버 **자신**에 오는 것(INPUT), `route allow` 는 서버를 **통과**하는 것(FORWARD). 둘 다 필요.

> 🔬 `openvpn-server@server` 의 `@server` = 템플릿 유닛 인스턴스 → `/etc/openvpn/server/server.conf` 를 읽는다. `@abc` 면 `abc.conf`.

---

## 🔬 9. 실습: 접속 · 검증 · 인증서 폐기

### 9-1. Client Profile(`.ovpn`) 만들기 (vpn-server)

`~/easy-rsa/student1-base.conf`

```text
client
dev tun
proto udp
remote 192.168.30.10 1194
nobind
persist-key
persist-tun
remote-cert-tls server
verify-x509-name vpn-server name
data-ciphers AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305
verb 3
```

- `remote-cert-tls server` + `verify-x509-name vpn-server name` = 접속한 상대가 **진짜 그 VPN 서버인지** 확인 (3장 "Hostname 검증 안 하면 MITM" 과 같은 이유)

인증서와 Key를 **파일 하나에 인라인**으로:

```bash
cd ~/easy-rsa
{
  cat student1-base.conf
  echo '<ca>';        cat pki/ca.crt;                                  echo '</ca>'
  echo '<cert>';      sed -ne '/BEGIN CERTIFICATE/,$p' pki/issued/student1.crt; echo '</cert>'
  echo '<key>';       cat pki/private/student1.key;                    echo '</key>'
  echo '<tls-crypt>'; cat tls-crypt.key;                               echo '</tls-crypt>'
} > student1.ovpn
chmod 600 student1.ovpn
```

- `{ ... } > 파일` = 중괄호 안 명령들의 출력을 **한 파일로** (2장 리다이렉션 응용)
- `sed -ne '/BEGIN CERTIFICATE/,$p'` = 인증서 파일 앞의 사람이 읽는 설명 부분은 빼고 **BEGIN 줄부터 끝까지만** 출력
- ⚠️ `.ovpn` 안에 **Client 개인키**가 들어 있다 → 화면 출력 · 공유 폴더 · 메신저 · **Git 커밋 금지** (위키 README 규칙 ".pem 커밋 금지"와 같은 급)

### 9-2. 접속 (remote-client)

```bash
sudo apt install -y openvpn
scp 사용자@192.168.30.10:~/easy-rsa/student1.ovpn ~/
chmod 600 ~/student1.ovpn
sudo openvpn --config ~/student1.ovpn      # "Initialization Sequence Completed" 나오면 연결됨, 이 터미널은 그대로

# 다른 터미널
ip -br address show tun0                   # 10.8.0.x
ip route get 192.168.40.10                 # → dev tun0 이면 Split Tunnel 정상
```

> 💡 Windows / Mac이면 MobaXterm으로 `scp` 하거나 **OpenVPN Connect** 앱에 `.ovpn` 을 import

### 9-3. 내부 서비스 접근 검증

```bash
# internal-client: 테스트 웹서버
mkdir -p ~/vpn-web && cd ~/vpn-web
echo 'Remote Access VPN OK' > index.html
python3 -m http.server 8080 --bind 192.168.40.10

# remote-client
curl http://192.168.40.10:8080/            # → Remote Access VPN OK

# vpn-server: 접속 상태와 구간별 패킷
sudo cat /run/openvpn-server/status-server.log
sudo tcpdump -ni ens34 udp port 1194        # WAN: 암호화된 UDP 1194만
sudo tcpdump -ni tun0 host 192.168.40.10    # tun0: 복호화된 HTTP
```

| 확인 위치 | 보이는 것 |
|---|---|
| **ens34 (WAN)** | 암호화된 **UDP 1194**. HTTP 내용 ❌ |
| **tun0** | 복호화된 **10.8.0.x ↔ 192.168.40.10 HTTP** |

### 9-4. 인터넷 구간(R1–R2 Serial) Wireshark 캡처 ⭐

GNS3에서 R1–R2 링크 우클릭 → **Start capture** → Data Link Type **HDLC** → remote-client에서 curl 다시

| Display Filter | 결과 |
|---|---|
| `udp.port == 1194` | 192.168.20.10 ↔ 192.168.30.10 OpenVPN 패킷 **보임** |
| `http` | **아무것도 없음** |
| `ip.addr == 192.168.40.10` | **아무것도 없음** — 내부 주소는 암호화된 Payload 안에만 |

→ 인터넷 구간 관찰자에게는 "누가 VPN 서버랑 UDP 1194로 뭔가 주고받는다"까지만 보인다. **진짜 목적지와 HTTP 내용은 안 보임** (3장 19절 "TLS가 숨기는 것 / 못 숨기는 것"과 같은 관점)

### 9-5. 인증서 폐기 (퇴사 · 분실 시나리오) ⭐

```bash
cd ~/easy-rsa
EASYRSA_BATCH=1 ./easyrsa revoke student1
./easyrsa gen-crl
sudo install -m 644 pki/crl.pem /etc/openvpn/server/

sudo systemctl restart openvpn-server@server     # 즉시 끊으려면 (⚠️ 다른 사용자도 전부 끊김)
sudo journalctl -u openvpn-server@server -n 30 --no-pager
```

- `crl-verify` 는 **TLS 협상마다 CRL을 다시 읽어서**, 재시작 안 해도 **새 접속부터** 차단됨
- 이미 붙어 있는 student1 세션은 **다음 재협상(기본 1시간)까지 유지**될 수 있음 → 즉시 차단이 필요하면 재시작 (대신 전원 끊김)
- 같은 Profile로 다시 접속하면 **거부**되어야 정상
- 계속 쓸 사람이면 폐기한 걸 되살리지 말고 **새 인증서 + 새 Profile** 발급

> 🍼 사원증 분실 신고 = revoke, 경비실에 "분실 사원증 목록" 갱신 = gen-crl + 서버에 복사. 경비원은 **사람이 새로 들어올 때마다** 목록을 확인하니까 이미 안에 있는 사람은 다음 확인 때까지 못 잡는다.

---

## 🟢 10. IPsec(4장) vs OpenVPN(5장) 비교

| 항목 | 4장 strongSwan IPsec | 5장 OpenVPN |
|---|---|---|
| 용도 | Site-to-Site | Remote Access |
| 계층 / 방식 | 커널 L3 (XFRM) | 사용자 공간 프로세스 + TUN |
| 협상 | **IKE** (UDP 500/4500) | **TLS Control Channel** |
| 데이터 | **ESP** (IP Proto 50 / UDP 4500) | **Data Channel** (UDP 1194, 대안 TCP 443) |
| 인증 | PSK (또는 인증서) | **Client 인증서** (+ 계정 · MFA) |
| 인터페이스 | 없음 (Policy-Based, Table 220) | **tun0** |
| Client 주소 | 원래 내부 서브넷 | **VPN Pool** (10.8.0.0/24) |
| 보호 범위 지정 | `leftsubnet` / `rightsubnet` | `push "route ..."` |
| 차단 / 폐기 | PSK 교체 | **revoke + CRL** (한 명만) |
| 설정 파일 | `/etc/ipsec.conf`, `ipsec.secrets` | `/etc/openvpn/server/server.conf`, `.ovpn` |
| 상태 확인 | `ipsec statusall`, `ip xfrm state` | `status-server.log`, `ip -br a show tun0` |
| 공통 함정 | IP Forwarding · FORWARD · NAT 예외 · **반환 경로** | IP Forwarding · FORWARD · **반환 경로** · DNS |

---

## 🔬 11. 장애 분석과 운영 원칙

### 11-1. 6단계 순서

| 단계 | 확인 | 명령 |
|---|---|---|
| 1 | Client → Server WAN 연결 (R1 · R2 경유) | `ping 192.168.30.10` · `tracepath -n 192.168.30.10` · R1/R2 `show ip route` |
| 2 | Server 프로세스 · 포트 | `systemctl is-active openvpn-server@server` · `ss -unlp \| grep 1194` |
| 3 | TLS 인증 | Client 출력 · `journalctl -u openvpn-server@server` |
| 4 | 터널 주소 · 라우트 | `ip -br address show tun0` · `ip route get 192.168.40.10` |
| 5 | Forwarding · 방화벽 | `sysctl net.ipv4.ip_forward` · `sudo ufw status` |
| 6 | **반환 경로** | internal-client에서 `ip route get 10.8.0.2` → via 192.168.40.254 |

### 11-2. 자주 보는 오류

| 증상 · 메시지 | 확인할 것 |
|---|---|
| **certificate verify failed** | CA 불일치 · 인증서 만료 · **시스템 시간** |
| **certificate revoked** | CRL에 등록된 인증서 (의도한 거면 정상) |
| **VERIFY X509NAME ERROR** | `verify-x509-name` 과 서버 인증서 이름 불일치 |
| **tls-crypt unwrap error** | 서버와 Profile의 **tls-crypt Key 불일치** |
| 연결은 되는데 내부 접근 실패 | Route Push · IP Forwarding · 방화벽(FORWARD) · **internal-client 반환 경로** |
| IP는 되는데 이름이 안 됨 | DNS 배포(`dhcp-option DNS`) · 내부 DNS 접근 |

> ⚠️ **인증서 검증을 끄는 방식으로 해결하지 않는다** (3장 `curl -k` 금지와 같은 원칙)

### 11-3. 운영 원칙

- 인증서 + **사용자 계정 + MFA**
- VPN 사용자에게 내부망 **전체가 아니라 필요한 서버 · 포트만**
- 인증서는 **사용자마다** 발급, 퇴사 · 분실 시 **즉시 폐기 + CRL 배포**
- ⚠️ **CRL에도 유효기간이 있다** (Easy-RSA 기본 **180일**, `EASYRSA_CRL_DAYS`). CRL이 만료되면 `crl-verify` 때문에 **모든 사용자 접속이 거부**된다 → 만료 전에 `gen-crl` 로 갱신 · 배포하고 **만료일 모니터링**
- **CA 개인키는 VPN 서버와 분리된 곳**에 보관
- 접속 사용자 · 시각 · 출발지 IP · 할당 IP를 **중앙 로그**로 수집

> 💡 3장 20절 "인증서 만료 사전 관리"의 CRL 버전. 실무에서 "어느 날 갑자기 전 직원 VPN 안 됨" 사고의 단골 원인이 바로 **CRL 만료**다.

---

## 🔬 12. AWS Client VPN 실습

> 강의 자료 하위 페이지 내용. **AWS가 관리해 주는 OpenVPN 기반 Remote Access VPN**. 위에서 직접 만든 vpn-server 역할을 AWS가 대신한다.

```text
사용자 PC (AWS VPN Client)
   │  인터넷
   ▼
Client VPN Endpoint  ── 서버 인증서는 ACM에 등록
   │  Target Network Association
   ▼
VPC Subnet ──▶ Private Subnet EC2
```

### 12-1. 흐름

1. Easy-RSA로 **CA · 서버 · 클라이언트 인증서** 생성
2. **ACM**(Certificate Manager)에 **서버 인증서 Import**
3. **Client VPN Endpoint** 생성
4. **Target Network Association** (서브넷 연결)
5. **Authorization Rule** (접근 허용 대역)
6. **보안 그룹** 설정
7. 클라이언트 구성 파일(`.ovpn`) 다운로드 → **`<cert>` · `<key>` 채우기**
8. AWS VPN Client로 접속 → Private EC2에 ping / ssh

### 12-2. 인증서 만들기 (Easy-RSA 한 방 명령)

```bash
sudo apt-get install -y easy-rsa
sudo mkdir -p /etc/openvpn/easy-rsa
sudo cp -r /usr/share/easy-rsa/* /etc/openvpn/easy-rsa/
cd /etc/openvpn/easy-rsa
./easyrsa init-pki
./easyrsa build-ca nopass
./easyrsa build-server-full server1.kyt nopass     # gen-req + sign-req server 를 한 번에
./easyrsa build-client-full client1.kyt nopass     # gen-req + sign-req client 를 한 번에
```

Windows는 EasyRSA zip 풀고 `EasyRSA-Start.bat` 실행 후 같은 명령 (AWS 공식 문서 "상호 인증" 페이지 참고)

| 파일 | 역할 | 사용 위치 |
|---|---|---|
| `ca.crt` | CA 인증서 | ACM의 **Certificate chain**, `.ovpn` 의 `<ca>` |
| `ca.key` | CA 개인키 | ❌ **외부 제공 금지** |
| `server1.kyt.crt` | 서버 인증서 | ACM의 **Certificate body** |
| `server1.kyt.key` | 서버 개인키 | ACM의 **Certificate private key** |
| `client1.kyt.crt` | 클라이언트 인증서 | `.ovpn` 의 `<cert>` |
| `client1.kyt.key` | 클라이언트 개인키 | `.ovpn` 의 `<key>` |

### 12-3. Client VPN Endpoint 주요 설정

| 설정 | 값 / 의미 |
|---|---|
| **Client IPv4 CIDR** | 예: `10.250.0.0/22` — VPN 사용자에게 줄 **가상 IP 대역** (= 위의 VPN Pool). ⚠️ **VPC CIDR이 아니다**, VPC · 온프레미스 · 다른 VPN과 **겹치면 안 됨** |
| Server certificate ARN | ACM에 올린 서버 인증서 |
| Authentication | **Mutual authentication** (클라이언트도 인증서 제출) |
| **Split-tunnel** | 활성화 → VPC로 가는 것만 VPN, 나머지는 집 인터넷 |
| Transport | UDP (오버헤드 적음) / TCP |
| Port | 1194 / 443 (방화벽 환경 따라) |

### 12-4. ⭐ 헷갈리는 세 가지

| 설정 | 역할 | 🍼 비유 |
|---|---|---|
| **Target Network Association** | 엔드포인트를 **어느 VPC · 서브넷**에 붙일지 (길 연결) | 회사 어느 건물 입구에 출입문을 낼지 |
| **Authorization Rule** | **어떤 목적지 대역**에 접근 허용할지 (예: `10.10.0.0/16`, 모든 사용자) | 출입 카드로 들어갈 수 있는 층 |
| **Security Group** (EC2) | EC2가 **VPN Client CIDR에서 오는** 트래픽을 받을지 | 각 사무실 문의 잠금 |

→ 셋 다 맞아야 접속된다. **"VPN 붙었는데 EC2 접속 안 됨"의 대부분은 보안 그룹** → EC2 SG에 Source를 **Client CIDR(`10.250.0.0/22`)** 로 SSH(22) · ICMP · HTTP(80) 허용

> 💡 OpenVPN 실습과 대응: Client CIDR = `server 10.8.0.0`, Authorization Rule ≈ `push "route"` + 방화벽, Target Network Association ≈ vpn-server의 ens35(LAN) 연결, EC2 보안 그룹 = internal-client 방화벽. **AWS는 반환 경로를 VPC가 알아서 처리**해 준다는 게 차이.

### 12-5. `.ovpn` 수정

다운로드한 `downloaded-client-config.ovpn` 은 `<ca>` 는 들어 있지만 **`<cert>` · `<key>` 가 비어 있다** → client1의 인증서 · 키 내용을 붙여 넣기

- **BEGIN / END 줄까지** 포함
- 줄바꿈 깨지지 않게 (VS Code 같은 편집기 사용)
- 다른 클라이언트 것과 **섞지 않기**
- 엔드포인트 주소에 `remote-random-hostname` 이 붙는 건 AWS가 DNS 캐시를 피하려고 랜덤 접두어를 붙이는 것

> ⚠️ 완성된 `.ovpn` 에는 **개인키**가 들어 있다. 이 위키에 실제 엔드포인트 ID · 인증서 · 키 내용을 붙이지 않는다.

### 12-6. 확인

```bash
# Windows
ipconfig
route print
ping 10.10.2.100            # Private EC2 예시
ssh ubuntu@10.10.2.100

# Ubuntu
ip addr && ip route
```

> 💡 **DevOps 포인트**: 사내 개발자가 Private Subnet의 DB · 서버에 접속하는 표준 방법 중 하나. Bastion Host(점프 서버), SSM Session Manager와 비교해서 알아 두면 면접에서 좋다. 비용은 **엔드포인트 연결 시간 + 접속 시간** 과금이라 실습 후 **엔드포인트 삭제** 필수!

---

## 13. 🧠 자기 점검 문제

**Q1.** Site-to-Site VPN과 Remote Access VPN을 연결 대상 · 인증 단위 · Client 주소 기준으로 비교하라.
<details><summary>정답</summary>

Site-to-Site: 네트워크 ↔ 네트워크, Gateway 인증, 기존 내부 서브넷 주소. Remote Access: **단말 ↔ 네트워크**, **사용자 · 단말 인증**, **VPN Pool에서 IP 할당**.
</details>

**Q2.** 제품 이름이 "SSL VPN"이다. 무엇을 확인해야 하나?
<details><summary>정답</summary>

SSL은 안전하지 않은 옛 프로토콜이고 실제로는 대부분 TLS를 쓴다. 이름이 아니라 **실제 지원 TLS 버전**(1.2 이상)과 암호 설정을 확인한다.
</details>

**Q3.** OpenVPN의 Control Channel과 Data Channel은 각각 무슨 일을 하나? 4장 IPsec에서 각각 무엇에 대응하나?
<details><summary>정답</summary>

Control Channel = **TLS로 인증서 검증 + Key 협상** (≈ IKE). Data Channel = 협상된 Key로 **실제 IP 패킷 암호화** (≈ ESP).
</details>

**Q4.** tls-crypt Key가 있으면 Client 인증서 없이 접속할 수 있나?
<details><summary>정답</summary>

없다. tls-crypt는 Control Channel을 한 번 더 감싸서 **Key 없는 접속을 조기에 차단**하는 추가 보호일 뿐, **사용자 인증은 Client 인증서**가 한다.
</details>

**Q5.** TUN과 TAP의 차이는? Remote Access VPN에 보통 무엇을 쓰나?
<details><summary>정답</summary>

TUN은 **L3 IP 패킷**, TAP은 **L2 이더넷 프레임**을 처리한다. Remote Access는 보통 **TUN**.
</details>

**Q6.** Split Tunnel과 Full Tunnel을 OpenVPN 설정으로 각각 쓰고, 장단점 하나씩.
<details><summary>정답</summary>

Split = `push "route 192.168.40.0 255.255.255.0"` (내부망만 VPN, 서버 부하 작음 / 단말이 내외부 동시 연결). Full = `push "redirect-gateway def1"` (모든 트래픽 VPN, 중앙 방화벽 · 로깅 / 서버에 NAT · DNS · 회선 필요).
</details>

**Q7.** 터널은 연결됐고 tun0에 10.8.0.2도 있는데 internal-client 웹서버에 접속이 안 된다. internal-client에 Default Route는 NAT(ens33)에 있다. 원인과 해결은?
<details><summary>정답</summary>

**반환 경로 없음**. 응답이 10.8.0.2로 가야 하는데 Default Route인 NAT 쪽으로 나간다. internal-client에 **`10.8.0.0/24 via 192.168.40.254`** 라우트를 추가(또는 vpn-server에서 MASQUERADE).
</details>

**Q8.** 이 실습에서 R1 · R2에 192.168.40.0/24와 10.8.0.0/24 라우트를 넣지 않는 이유는?
<details><summary>정답</summary>

인터넷 라우터처럼 내부망을 모르게 해야 remote-client가 **오직 VPN 터널로만** 내부망에 갈 수 있다. 그래야 VPN이 실제로 동작하는지 검증된다.
</details>

**Q9.** `sign-req server` 와 `sign-req client` 는 무엇이 다른가? 서버 설정 `remote-cert-tls client` 는 왜 필요한가?
<details><summary>정답</summary>

인증서에 **Server 인증 / Client 인증 용도(EKU)** 가 각각 기록된다. `remote-cert-tls client` 는 **Client 용도 인증서만** 받아서, 다른 용도 인증서로 Client인 척하는 걸 막는다.
</details>

**Q10.** student1 인증서를 revoke하고 CRL을 갱신 · 복사했다. 서비스 재시작 없이 무슨 일이 생기나?
<details><summary>정답</summary>

`crl-verify` 가 TLS 협상마다 CRL을 다시 읽어서 **새 접속은 거부**된다. 하지만 **이미 연결된 세션은 다음 재협상(기본 1시간)까지 유지**될 수 있다. 즉시 차단하려면 재시작(다른 사용자도 끊김).
</details>

**Q11.** 어느 날 모든 직원의 OpenVPN 접속이 한꺼번에 거부됐다. 인증서는 다 유효하다. 무엇을 의심하나?
<details><summary>정답</summary>

**CRL 만료**. Easy-RSA 기본 CRL 유효기간은 180일이고, 만료되면 `crl-verify` 때문에 전원 거부된다. `gen-crl` 로 갱신 · 배포하고 만료일을 모니터링한다.
</details>

**Q12.** R1–R2 구간에서 Wireshark로 `http`, `ip.addr == 192.168.40.10` 필터를 걸면 무엇이 보이나? 이유는?
<details><summary>정답</summary>

**아무것도 안 보인다.** 인터넷 구간에는 192.168.20.10 ↔ 192.168.30.10 **UDP 1194**만 보이고, 실제 목적지 주소와 HTTP는 **암호화된 Payload 안**에 있다.
</details>

**Q13.** AWS Client VPN에서 Target Network Association과 Authorization Rule의 차이는?
<details><summary>정답</summary>

Target Network Association = 엔드포인트를 **어느 VPC · 서브넷에 연결**할지(길 연결). Authorization Rule = 사용자가 **어떤 목적지 대역에 접근 가능**한지(허용). 둘은 다른 역할이고 둘 다 필요하다.
</details>

**Q14.** AWS Client VPN 연결은 성공했는데 Private EC2에 SSH가 안 된다. 가장 먼저 볼 것은?
<details><summary>정답</summary>

EC2 **보안 그룹**에 Source가 **Client CIDR(예: 10.250.0.0/22)** 인 SSH(22) 규칙이 있는지. 그다음 Authorization Rule 대역.
</details>

**Q15.** AWS Client VPN의 Client IPv4 CIDR을 VPC CIDR과 같은 대역으로 잡으면?
<details><summary>정답</summary>

안 된다. Client CIDR은 **VPN 사용자용 가상 IP 대역**이라 VPC · 온프레미스 · 다른 VPN과 **겹치면 라우팅 충돌**이 난다.
</details>

## 14. 명령어 치트시트

| 목적 | 명령 |
|---|---|
| 설치 (서버) | `sudo apt install -y openvpn easy-rsa openssh-server` |
| PKI 시작 | `make-cadir ~/easy-rsa && cd ~/easy-rsa && ./easyrsa init-pki` |
| CA 생성 | `./easyrsa build-ca nopass` |
| 인증서 발급 (2단계) | `./easyrsa gen-req 이름 nopass` → `./easyrsa sign-req server\|client 이름` |
| 인증서 발급 (한 번에) | `./easyrsa build-server-full 이름 nopass` / `build-client-full 이름 nopass` |
| CRL | `./easyrsa gen-crl` |
| 폐기 | `./easyrsa revoke 이름` → `gen-crl` → `crl.pem` 재배포 |
| tls-crypt Key | `openvpn --genkey secret tls-crypt.key` |
| 복사 + 권한 | `sudo install -m 600 파일 /etc/openvpn/server/` |
| 서버 시작 | `sudo systemctl enable --now openvpn-server@server` |
| 서버 로그 | `sudo journalctl -u openvpn-server@server -n 30 --no-pager` |
| 접속 상태 | `sudo cat /run/openvpn-server/status-server.log` |
| 포트 확인 | `sudo ss -unlp \| grep 1194` |
| 터널 주소 | `ip -br address show tun0` |
| Client 접속 | `sudo openvpn --config student1.ovpn` |
| 경로 확인 | `ip route get 192.168.40.10` · `ip route get 10.8.0.2` |
| UFW | `sudo ufw allow 1194/udp` · `sudo ufw route allow in on tun0 out on ens35` |
| 캡처 | `sudo tcpdump -ni ens34 udp port 1194` · `sudo tcpdump -ni tun0 host 192.168.40.10` |
| Cisco | `show ip interface brief` · `show ip route` · `show controllers serial 1/0` |

## 15. 📄 한 장 요약

- **Remote Access VPN** = 사용자 단말 ↔ 내부망. 사용자 · 단말을 **먼저 인증**, 접속 후에도 **최소 권한**
- "SSL VPN" = 이름일 뿐, 실제는 **TLS**. 지원 버전 확인
- OpenVPN 기본 **UDP 1194** (막히면 TCP 443, 단 TCP over TCP 성능 저하)
- **tun0**(L3) 가상 인터페이스 / **Control Channel**(TLS, ≈IKE) + **Data Channel**(AEAD, ≈ESP) / **tls-crypt** = 조기 차단, 사용자 인증 아님
- 인증: **Client 인증서**(사람마다) + 계정 + **MFA**
- **Split** = `push "route ..."` (내부망만) / **Full** = `push "redirect-gateway def1"` (전부)
- **VPN Pool**(10.8.0.0/24)은 내부망 · 집 네트워크와 겹치지 않게
- ⭐ **반환 경로**: 내부 서버에 `10.8.0.0/24 → VPN 서버` 라우트 (없으면 터널은 붙는데 응답 증발)
- Easy-RSA: `init-pki` → `build-ca` → `gen-req` + `sign-req server/client` → `gen-crl`. **`ca.key`는 절대 복사 금지**
- 서버 보안 옵션: `crl-verify` · `tls-crypt` · `tls-version-min 1.2` · `remote-cert-tls client` · `data-ciphers`(AEAD) · `user nobody`
- Client: `remote-cert-tls server` + `verify-x509-name` 으로 **진짜 서버인지** 확인
- `.ovpn` = 설정 + CA + 내 인증서 + **내 개인키** + tls-crypt → **600, 공유 · 커밋 금지**
- 폐기: `revoke` → `gen-crl` → 배포. 새 접속부터 차단, 기존 세션은 재협상까지 유지 가능. **CRL도 만료됨(180일)**
- 인터넷 구간 캡처엔 **UDP 1194만**, 목적지 · HTTP는 안 보임
- AWS Client VPN: **ACM**에 서버 인증서, **Client CIDR**(VPC와 안 겹치게), **Target Network Association**(길) ≠ **Authorization Rule**(허용), 안 되면 **EC2 보안 그룹**부터

## 📎 강의 자료 5장 체크 포인트

- [ ] Remote Access VPN 개요 · SSL/TLS VPN
- [ ] OpenVPN 구조 (TUN/TAP · Control/Data Channel · tls-crypt)
- [ ] 인증 방식 · Split/Full Tunnel · VPN Pool과 반환 경로
- [ ] GNS3 실습 환경 · Cisco R1/R2 · netplan (실습 1)
- [ ] Easy-RSA CA · 인증서 · CRL · tls-crypt (실습 2)
- [ ] server.conf · Forwarding · UFW · 서비스 시작 (실습 3)
- [ ] .ovpn Profile 생성 · 접속 (실습 4)
- [ ] 내부 서비스 접근 · tcpdump · Serial 구간 Wireshark (실습 5)
- [ ] 인증서 폐기 (실습 6)
- [ ] 장애 분석 · 운영 고려사항
- [ ] AWS Client VPN 실습 (하위 페이지)

## 16. 배운 점 / 경력기술서용 메모

**배운 점**

- 3장에서 OpenSSL로 손으로 했던 CA · CSR · 서명 과정을 Easy-RSA가 명령 몇 개로 감싸 준다는 걸 알았다. 원리를 먼저 배워서 Easy-RSA 명령이 뭘 하는지 보인다.
- 4장 IPsec과 구조가 같다: 협상 채널(IKE ↔ TLS Control) + 데이터 채널(ESP ↔ Data Channel). 그리고 둘 다 결국 **반환 경로 · Forwarding · FORWARD 방화벽**에서 막힌다.
- CRL 만료로 전원 접속 불가가 될 수 있다는 점은 운영에서 꼭 모니터링해야 할 항목.
- 📝 실습 후 채우기:

**경력기술서용 메모 (내 역할 / 결과 / 수치)**

- 📝 실습 후 채우기: (예: GNS3 + Ubuntu로 OpenVPN 인증서 기반 Remote Access VPN 구축(Easy-RSA PKI, Split Tunnel, CRL 기반 사용자 폐기), Serial 구간 캡처로 내부 주소 · HTTP 은닉 검증 / AWS Client VPN 상호 인증 구성으로 Private EC2 접근)
