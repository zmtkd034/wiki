# 📒 [네트워크 보안 · 강의 6장] Wireshark와 tcpdump 패킷 분석 — 공부 노트

> ⚠️ **과목 구분**: 2026-11월 시작한 "네트워크 보안" 과목의 **6장**입니다. 3~5장에서 "암호화하면 WAN에선 안 보이고 LAN에선 보인다"를 계속 확인했는데, 이번 장은 그 **패킷을 보는 도구와 읽는 법** 자체를 배웁니다.
>
> 강의 자료 6장을 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 원문을 옮기지 않고, 비전공자도 읽을 수 있게 비유 · 비교표 위주로 정리했습니다. 💡 표시는 앞 장과 내 실습 환경(Kali · Ubuntu-SVR · MobaXterm)을 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-04 |
| 🗂️ 분류 | Network Security |
| 🛠️ 사용 기술 | Wireshark · tcpdump · TShark · BPF(Capture Filter) · Display Filter · Ethernet/ARP · IPv4/ICMP · TCP(Header · Flag · 상태 · Handshake · RST · 재전송) · UDP/DNS · HTTP · TLS · ss · iptables · nmap · MobaXterm X11 Forwarding |
| ✍️ 한 줄 요약 | 설정과 로그는 "이렇게 동작해야 한다", **패킷은 "실제로 이렇게 지나갔다"** 를 보여준다. 단, **어디서 캡처했는지**에 따라 보이는 게 다르고, 패킷 하나로 원인을 **단정하지 않는다** |
| 🔗 강의 자료 | [Notion · 6장](https://narrow-theater-918.notion.site/6-Wireshark-tcpdump-58cb92d6e7ac8313aa4601179970ec65) |
| 🔗 함께 보기 | [04-보안-4장-ipsec과-site-to-site-vpn.md](./04-보안-4장-ipsec과-site-to-site-vpn.md) (tcpdump로 ESP 확인) · [05-보안-5장-ssl-tls-기반-원격접속-vpn.md](./05-보안-5장-ssl-tls-기반-원격접속-vpn.md) (Serial 구간 Wireshark) · [03-보안-3장-암호화와-pki-및-tls-기초.md](./03-보안-3장-암호화와-pki-및-tls-기초.md) (TLS가 숨기는 것) · [../network/](../network/) (OSI · TCP/IP) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 네트워크 패킷 캡처는 **고속도로 CCTV**다. 설정 파일(교통 규칙)과 로그(톨게이트 기록)만으로는 "그 차가 진짜 지나갔는지, 어디서 막혔는지"를 모를 때, CCTV 영상(패킷)을 돌려 본다. 하지만 CCTV는 **카메라가 달린 지점만** 찍고, 차 안(암호화된 내용)은 못 본다. 그리고 "차가 갑자기 멈췄다" 한 장면만 보고 사고라고 단정하지 않는다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 9(TCP 핵심) → 10(RST 3종 비교) → 17(문제)
- 🔬 **2회독**: 6~8(도구 사용법) → 11~14(UDP·DNS·HTTP·TLS·Scan) → 15~16(이상 징후 · 장애 분석)
- 📖 단어가 막히면 맨 아래 **[📖 이 장 용어 사전](#-이-장-용어-사전)** 먼저

## 📑 목차

1. [패킷 캡처가 필요한 이유와 한계](#-1-패킷-캡처가-필요한-이유와-한계)
2. [합법성과 개인정보](#-2-합법성과-개인정보)
3. [캡처 위치에 따라 보이는 것](#-3-캡처-위치에-따라-보이는-것)
4. [캡슐화 — 패킷을 읽는 순서](#-4-캡슐화--패킷을-읽는-순서)
5. [Capture Filter vs Display Filter](#-5-capture-filter-vs-display-filter)
6. [실습 환경과 준비](#-6-실습-환경과-준비)
7. [tcpdump · TShark 사용법](#-7-tcpdump--tshark-사용법)
8. [Wireshark 사용법](#-8-wireshark-사용법)
9. [Ethernet · ARP · IPv4 · ICMP](#-9-ethernet--arp--ipv4--icmp)
10. [TCP — Header · Flag · 상태 · Handshake](#-10-tcp--header--flag--상태--handshake)
11. [TCP 종료와 RST, 닫힌 Port · DROP · REJECT](#-11-tcp-종료와-rst-닫힌-port--drop--reject)
12. [Sequence · Window · 재전송](#-12-sequence--window--재전송)
13. [UDP · DNS · HTTP · TLS](#-13-udp--dns--http--tls)
14. [Scan 패킷 관찰](#-14-scan-패킷-관찰)
15. [정상 vs 이상 트래픽, Statistics](#-15-정상-vs-이상-트래픽-statistics)
16. [여러 지점 비교와 장애 분석 절차](#-16-여러-지점-비교와-장애-분석-절차)
17. [자기 점검 문제](#17--자기-점검-문제)
18. [Filter · 명령어 치트시트](#18-filter--명령어-치트시트)
19. [한 장 요약](#19--한-장-요약)

## 🎯 학습 목표 체크리스트

- [ ] Ethernet Frame → IPv4 Packet → TCP/UDP Segment → Application Data 포함 관계를 설명할 수 있다
- [ ] Capture Filter(BPF)와 Display Filter를 구분해 쓸 수 있다
- [ ] tcpdump · TShark · Wireshark로 필요한 패킷만 수집 · 표시할 수 있다
- [ ] ARP · ICMP · TCP · UDP · DNS · HTTP · TLS의 주요 필드를 패킷에서 찾을 수 있다
- [ ] TCP 상태(LISTEN · SYN-SENT · ESTAB · TIME-WAIT 등)를 `ss` 로 확인하고 패킷과 연결할 수 있다
- [ ] 같은 요청을 **정상 / 닫힌 Port / DROP / REJECT** 로 캡처해 차이를 설명할 수 있다
- [ ] 분석 결과를 **관찰 사실 / 해석 / 추가 검증**으로 나눠 기록할 수 있다

---

## 🟢 1. 패킷 캡처가 필요한 이유와 한계

**설정은 맞는데 실제로는 안 될 때** 패킷을 본다.

- 방화벽 규칙은 허용인데 패킷이 도착 안 함
- VPN 터널은 UP인데 앱 연결 실패 (4장 · 5장에서 많이 본 상황!)
- DNS 설정은 정상인데 엉뚱한 서버가 응답
- 포트는 LISTEN인데 Client는 Timeout
- 사용자는 느리다는데 서버 CPU는 멀쩡

| 👀 패킷으로 알 수 있는 것 | 🙈 패킷만으로는 어려운 것 |
|---|---|
| 출발지 · 목적지 MAC, VLAN Tag | **암호화된** 애플리케이션 내용 |
| 출발지 · 목적지 IP, TCP/UDP Port | 서버 코드 내부 처리 과정 |
| TCP Flag, Sequence, Window | **캡처 지점을 지나지 않은** 트래픽 |
| 프로토콜 오류, 응답 코드 | 사용자 신원 · 업무 맥락 |
| 패킷 크기 · 시각 | 캡처 **시작 전** 사건 |
| 재전송 · 중복 ACK · Reset | **다른 구간**에서 생긴 손실 |
| 평문 프로토콜 내용, TLS Handshake 메타데이터 | |

→ 패킷은 **시스템 로그 · 앱 로그 · 메트릭 · 설정**과 같이 본다.

> ⚠️ 분석 시작 전에 **"어디서, 언제, 어떤 트래픽을 수집했나"** 부터 기록한다.

---

## 🟢 2. 합법성과 개인정보

패킷에는 **계정 · 쿠키 · 토큰 · DNS 질의 · 내부 주소 · 업무 데이터**가 들어 있다.

- **승인**: 승인자, 대상 시스템 · 네트워크 · 인터페이스, 시작 · 종료 시간, 필요한 프로토콜 · 호스트, Payload 포함 여부, 파일 접근권한, 보관기간 · 폐기 방법
- **최소 수집**: 필요한 Host · Port만 필터, 짧게, 필요하면 패킷 길이(Snapshot Length) · 순환 파일 크기 제한
- **평문 프로토콜 위험**: HTTP · Telnet · FTP는 비밀번호가 그대로 보임 → 강의 화면 · 티켓 · 메신저 · **공개 저장소에 PCAP 올리지 않기**
- **원본은 읽기 전용**, 분석은 복사본으로. 원본 **Hash** 기록 (`sha256sum capture.pcapng`)

> ⚠️ Hash는 **변조 여부 확인용**이지 내용을 보호하지 않는다 (3장 6절). 접근권한 · 암호화 저장은 따로.

> 💡 **이 위키에도 PCAP 파일은 커밋하지 않는다** (README 규칙과 같은 맥락).

---

## 🟢 3. 캡처 위치에 따라 보이는 것

### 캡처 위치 종류

| 위치 | 장점 | 한계 |
|---|---|---|
| **End Host** (Client · Server) | 쉽고, `ss` · Host 방화벽과 비교 좋음 | NIC Offloading 때문에 크기 · Checksum이 실제와 다르게 보일 수 있음, 다른 Host 간 트래픽 안 보임, 침해된 Host 결과는 못 믿음 |
| **Gateway · Router** | 네트워크 사이 트래픽, NAT · VPN 전후 비교 | **어느 인터페이스(안/밖)** 인지 반드시 구분 |
| **Switch SPAN** | 특정 포트 · VLAN을 미러 포트로 복제 | 미러 포트 용량 넘으면 Drop, 순서 · 타이밍 왜곡 가능 |
| **Network TAP** | 물리 링크 복제 전용 장비, 안정적 | 설치 위치 · 비용 |
| **클라우드 · 가상화** | VM NIC, 가상 스위치, Container veth, Cloud Traffic Mirroring | 지점마다 보이는 계층 · 주소가 다름 |

### ⭐ 같은 통신, 다른 모습 (3 · 4 · 5장 총정리)

| 구간 | 안쪽에서 보이는 것 | 바깥쪽에서 보이는 것 |
|---|---|---|
| NAT | 변환 **전** 사설 주소 · Port | 변환 **후** 공인 주소 · Port |
| Site-to-Site VPN (4장) | Gateway LAN의 **원래 내부 IP 패킷** | WAN의 **ESP / UDP 4500** |
| Remote Access VPN (5장) | Client **tun0**의 내부 목적지 패킷 | 물리 NIC의 VPN 서버행 **UDP 1194** |
| Reverse Proxy | Proxy ↔ 백엔드 서버 주소 | Client ↔ Proxy 주소 |

**캡처할 때마다 기록할 것**: 장비 · 인터페이스 · 위치(WAN/LAN) · 주소 · 시간(+타임존) · 필터 · 목적

### Promiscuous Mode

- 평소 NIC는 **내 MAC · Broadcast · 가입한 Multicast**만 OS에 넘김
- Promiscuous Mode = NIC가 받은 **모든 Frame**을 캡처 프로그램에 넘김 (tcpdump는 기본 ON, `-p` 로 끔)
- ⚠️ 하지만 **스위치가 다른 포트의 Unicast를 내 포트로 안 보내면 못 본다** → 남의 트래픽 보려면 SPAN · TAP · Gateway 캡처 · 가상 스위치 Mirror

> 🍼 귀를 크게 연다고(Promiscuous) 옆방 대화가 들리는 게 아니다. 스위치가 문을 닫아 두면 내 방으로 온 소리만 들린다.

### PCAP vs PCAPNG

| | PCAP | PCAPNG |
|---|---|---|
| 특징 | 전통 형식, 거의 모든 도구 지원 | 여러 인터페이스 · 주석 · 메타데이터 저장 |
| 기본 사용 | **tcpdump** | **Wireshark · dumpcap** |

확장자만 믿지 말고 `file capture.pcapng` · `capinfos capture.pcapng` (시작 · 종료 시각, 패킷 수, 인터페이스 등) 로 확인 (3장 12절 "확장자 믿지 말기"와 같은 원칙)

---

## 🟢 4. 캡슐화 — 패킷을 읽는 순서

상위 데이터에 아래 계층 헤더를 덧붙이는 것 = **Encapsulation**, 받는 쪽이 벗기는 것 = **Decapsulation**

```text
┌──────────── Ethernet Frame ─────────────────────────────────┐
│ Eth Header │┌────────── IPv4 Packet ──────────────────────┐│ FCS │
│ (MAC)      ││ IP Header │┌──── TCP Segment ─────────────┐││     │
│            ││ (IP, TTL) ││ TCP Header │ HTTP 데이터     │││     │
│            ││           ││ (Port,Flag)│ (GET / ...)     │││     │
│            ││           │└──────────────────────────────┘││     │
│            │└─────────────────────────────────────────────┘│     │
└─────────────────────────────────────────────────────────────┘
```

| 계층 | 주요 식별 정보 | 분석 질문 |
|---|---|---|
| Ethernet | 출발지/목적지 **MAC**, EtherType | 같은 링크에서 **누구에게** 전달하나 |
| IPv4 | 출발지/목적지 **IP**, TTL, Protocol | 어느 **Host**로 가나 |
| TCP/UDP | 출발지/목적지 **Port** | 어느 **앱(소켓)** 으로 가나 |
| HTTP/DNS/TLS | Method, QNAME, Handshake | 어떤 **서비스 요청**인가 |

Wireshark Packet Details에서 **Frame → Ethernet II → IPv4 → TCP → HTTP** 순서로 펼친다.

> 🍼 택배 상자 안에 상자 안에 상자. 바깥 상자(Ethernet)는 동네 배달용 주소, 중간 상자(IP)는 도시 간 주소, 안쪽 상자(TCP Port)는 "몇 호실 누구", 맨 안(HTTP)이 실제 물건.

> 💡 10월 네트워크 과목의 OSI 7계층 / TCP/IP 4계층이 여기서 **실물로** 보인다.

---

## 🟢 5. Capture Filter vs Display Filter

⭐⭐ **이 장에서 제일 많이 헷갈리는 것**

| 구분 | **Capture Filter** | **Display Filter** |
|---|---|---|
| 적용 시점 | 캡처 **전 · 중** | 캡처 **후** |
| 목적 | **저장할** 패킷 제한 | **볼** 패킷 선택 |
| 문법 | libpcap **BPF** | Wireshark 전용 |
| 어디서 | `tcpdump`, `tshark -f`, Wireshark 캡처 입력란 | `tshark -Y`, Wireshark 필터 바 |
| 제외한 패킷 | **복구 불가** (애초에 안 저장) | 원본엔 남아 있음 |
| 예시 | `host 192.168.80.200 and tcp port 8080` | `ip.addr == 192.168.80.200 and tcp.port == 8080` |

> ⚠️ 흔한 실수: Capture 입력란에 `ip.addr == ...` 를 넣거나, Display 바에 `host ...` 를 넣으면 **문법 오류**

> 🍼 Capture Filter = CCTV를 **특정 차선만 녹화**하게 설정 (나머지는 영원히 없음). Display Filter = 녹화된 영상에서 **빨간 차만 골라 보기** (다른 차도 영상엔 남아 있음).

### Capture Filter (BPF) 예시

| Filter | 의미 |
|---|---|
| `host 192.168.80.200` | 출발지 또는 목적지가 Ubuntu |
| `src host 192.168.80.100` / `dst host ...` | 보낸 쪽 / 받는 쪽 지정 |
| `net 192.168.80.0/24` | 해당 서브넷 |
| `tcp port 8080` · `udp port 53` · `tcp dst port 443` | 포트 |
| `arp` · `icmp` · `tcp` · `udp` | 프로토콜 |
| `ip proto 50` | ESP (4장!) |
| `not port 22` | SSH 제외 |
| `tcp[tcpflags] & tcp-syn != 0` | SYN 비트 켜진 TCP (SYN-ACK 포함) |
| `tcp[tcpflags] & tcp-rst != 0` | RST |
| `tcp[tcpflags] & (tcp-syn\|tcp-ack) == tcp-syn` | ACK 없이 **SYN만** = 초기 연결 요청 |

여러 조건: `host 192.168.80.200 and (tcp port 8080 or tcp port 22)` — **괄호로 의도 명확히**, 쉘이 건드리지 않게 **작은따옴표로 감싸기**

### Display Filter 예시

| 분류 | 예시 |
|---|---|
| 프로토콜 | `arp` `icmp` `tcp` `udp` `dns` `http` `tls` |
| IP | `ip.addr == 192.168.80.200` (출발/목적 중 하나), `ip.src == ...`, `ip.dst == ...` |
| Port | `tcp.port == 8080`, `tcp.dstport == 443`, `udp.port == 53` |
| 논리 | `dns or http`, `not arp` |
| 값 집합 | `tcp.port in {22, 80, 443, 8080}` |
| 문자열 | `http.request.method == "GET"`, `dns.qry.name contains "example"` |
| 크기 | `frame.len > 1500` |
| TCP Flag | `tcp.flags.syn == 1 and tcp.flags.ack == 0`, `tcp.flags.reset == 1` |

---

## 🔬 6. 실습 환경과 준비

| 장비 | OS | IP | 역할 |
|---|---|---|---|
| client | **Kali Linux** | 192.168.80.100/24 | 트래픽 생성(curl · ping · dig) + 캡처 · 분석(tcpdump · TShark · Wireshark) |
| server | **Ubuntu Server 24.04** | 192.168.80.200/24 | Python HTTP 서버(TCP 8080), 두 번째 캡처 지점 |
| NAT GW | VMware **VMnet8** | 환경에서 확인 | 패키지 설치 · DNS · 외부 HTTPS |
| router | (선택) | | 다른 서브넷 경유 · TTL 감소 관찰 |

- 두 VM 모두 **VMnet8(NAT)**, 같은 192.168.80.0/24 → 서로 통신할 땐 NAT GW 안 거침
- VMnet8 Gateway(.1 / .2)와 DHCP 범위는 환경마다 다름 → **.100 · .200이 DHCP Pool · 호스트 주소 · GW와 겹치지 않는지** 확인
- IP 고정: Kali는 NetworkManager(`nmcli connection show`), Ubuntu는 **netplan** (설정 파일 이름 확인 없이 덮어쓰지 않기)

> 💡 **내 환경 메모**: 오늘 Ubuntu-SVR은 192.168.30.200으로 잡았는데, 이 장 실습은 192.168.80.x(VMnet8) 기준이다. 실습 전에 netplan으로 192.168.80.200에 맞추거나, 아래 명령의 IP를 내 주소로 바꿔서 하면 된다.

### 6-1. 연결 확인

```bash
ip -br addr && ip route
ping -c 4 192.168.80.200          # Kali → Ubuntu
ip route get 192.168.80.200       # via 없이 dev만 나오면 같은 서브넷 직접 연결
```

실패하면: NIC 연결(VMnet8) → 서브넷 마스크 → IP 중복 → Host 방화벽 순서

### 6-2. 도구 설치

```bash
# Kali
sudo apt update
sudo apt install -y wireshark tshark tcpdump curl dnsutils nmap netcat-openbsd iptables

# Ubuntu Server
sudo apt update
sudo apt install -y tcpdump tshark curl dnsutils python3 iptables
```

- Ubuntu Server엔 GUI가 없음 → 기본은 **서버에서 PCAP 저장 → Kali로 복사 → Wireshark로 열기**
- tshark 설치 중 "일반 사용자 캡처 허용?" → 이 실습은 **No**, sudo로 수집

### 6-3. 인터페이스 변수 `IFACE`

인터페이스 이름(eth0, ens33, enp0s3…)이 환경마다 달라서, 상대 IP로 가는 인터페이스를 자동으로 뽑아 변수에 넣는다. **터미널 새로 열 때마다 다시 설정.**

```bash
# Kali에서 (상대: Ubuntu)
IFACE=$(ip route get 192.168.80.200 | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
echo "$IFACE"
```

`ip route get` 결과에서 `dev` 다음 단어(인터페이스 이름)만 꺼내는 것 (2장 파이프 · awk 응용)

### 6-4. 실습 웹서버 (Ubuntu)

```bash
mkdir -p ~/packet-web && printf 'Packet analysis lab\n' > ~/packet-web/index.html
cd ~/packet-web && python3 -m http.server 8080 --bind 0.0.0.0   # 이 터미널은 계속 켜 둠

# 다른 터미널 (Ubuntu)
ss -lntp | grep ':8080'
# Kali
curl -v http://192.168.80.200:8080/
```

UFW 때문에 막히면 (승인된 Lab에서만): `sudo ufw allow from 192.168.80.100 to any port 8080 proto tcp`

### 6-5. 캡처 순서 (습관으로!)

1. 인터페이스 · 필터 확인
2. 캡처 시작
3. **시작 시각 기록**
4. **테스트 트래픽 하나만** 생성
5. 캡처 종료
6. 테스트 명령과 결과 기록

여러 테스트를 한 캡처에 섞으면 흐름 구분 불가. 파일은 `/tmp/ch6-목적.pcap` 형식.

---

## 🔬 7. tcpdump · TShark 사용법

### 7-1. tcpdump 기본

```bash
sudo tcpdump -D                                              # 캡처 가능 인터페이스 (번호 말고 이름 쓰기)
sudo tcpdump -nn -i "$IFACE" -c 10 'host 192.168.80.200'     # 10개 잡고 종료
```

| 옵션 | 의미 |
|---|---|
| `-i "$IFACE"` | 인터페이스 |
| `-nn` | IP → 도메인, Port → 서비스 이름 **변환 안 함** (처음엔 숫자로 분석!) |
| `-c 10` | 10개 수집 후 종료 |
| `-e` | **MAC** 등 Link Layer 정보 출력 |
| `-v` / `-vv` / `-vvv` | 자세히 (TTL, ID, 길이 등) |
| `-s 0` | 패킷 자르지 않고 전체 (요즘 기본값) |
| `-X` / `-xx` | Hex + ASCII 출력 (평문 HTTP 내용 노출 주의) / 이더넷 헤더부터 Hex |
| `-w 파일` / `-r 파일` | **저장** (화면 출력 없음이 정상) / 저장 파일 **읽기** (sudo 불필요) |
| `-C 20 -W 3` | 약 20MB마다 파일 전환, 3개 **순환** (오래된 것 덮어씀) |
| `-p` | Promiscuous 끔 |
| `-tt` | Unix 타임스탬프 (여러 지점 시각 비교용) |
| `-S` | 절대 Sequence 번호 |

### 7-2. 출력 한 줄 읽기 ⭐

```text
11:20:00.100000 IP 192.168.80.100.51432 > 192.168.80.200.8080: Flags [S], seq 1203384011, win 64240, options [mss 1460,sackOK,TS val 1 ecr 0,nop,wscale 7], length 0
```

| 부분 | 의미 |
|---|---|
| `11:20:00.100000` | 캡처 시각 |
| `192.168.80.100.51432` | 보낸 IP + **임시(Ephemeral) 출발지 Port** |
| `>` | 왼쪽 → 오른쪽 방향 |
| `192.168.80.200.8080` | 받는 IP + 서비스 Port |
| `Flags [S]` | TCP Flag (**S**=SYN, **.**=ACK, **P**=PSH, **F**=FIN, **R**=RST) |
| `seq`, `win` | Sequence 번호, 수신 Window |
| `options [...]` | MSS · SACK · Timestamp · Window Scale |
| `length 0` | TCP **Payload** 길이 |

**조합 읽기**: `[S.]` = SYN-ACK, `[P.]` = 데이터 + ACK, `[F.]` = FIN-ACK, `[R.]` = RST-ACK

### 7-3. 저장 · 읽기 · 권한

```bash
# 터미널 A
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-http.pcap 'host 192.168.80.200 and tcp port 8080'
# 터미널 B
curl -v http://192.168.80.200:8080/
# A에서 Ctrl+C → captured / received by filter / dropped by kernel 수 확인

tcpdump -nn -r /tmp/ch6-http.pcap
tcpdump -nn -r /tmp/ch6-http.pcap 'tcp[tcpflags] & tcp-syn != 0'   # 저장된 것 중 골라 보기

sudo chown "$USER:$USER" /tmp/ch6-http.pcap   # sudo로 만들면 root 소유
chmod 600 /tmp/ch6-http.pcap                  # 나만 읽기
sha256sum /tmp/ch6-http.pcap                  # 무결성 기록
```

> 💡 `dropped by kernel` 이 0이 아니면 캡처가 **패킷을 놓친 것** → 나중에 "재전송처럼 보이는" 착시의 원인 (12절)

### 7-4. TShark (Wireshark의 CLI 버전)

tcpdump = 수집 + 간단 헤더 확인 / **TShark = Wireshark 해석기(Dissector)로 필드 추출 · 통계**

```bash
sudo tshark -i "$IFACE" -f 'host 192.168.80.200 and tcp port 8080' -Y 'http.request'
#                        └ -f: Capture Filter(BPF)           └ -Y: Display Filter

# PCAP에서 원하는 필드만 뽑기
tshark -r /tmp/ch6-http.pcap -Y 'http.request' -T fields \
  -e frame.number -e ip.src -e ip.dst -e tcp.dstport -e http.request.method -e http.request.uri
#  → 4  192.168.80.100  192.168.80.200  8080  GET  /

# 재전송 · RST 찾기 (없으면 빈 출력 = 정상일 수 있음)
tshark -r /tmp/ch6-http.pcap -Y 'tcp.analysis.retransmission or tcp.flags.reset == 1' \
  -T fields -e frame.number -e ip.src -e ip.dst -e _ws.col.Info

tshark -r /tmp/ch6-http.pcap -q -z io,phs      # 프로토콜 계층 통계
tshark -r /tmp/ch6-http.pcap -q -z conv,tcp    # TCP 대화 통계
```

> ⚠️ `-Y 'http.request'` 만 출력하면 SYN이 안 보이지만, **TCP 연결이 없었다는 뜻은 아니다** (화면에 안 보일 뿐)

> 💡 DevOps 관점: TShark `-T fields` 출력은 스크립트 · 로그 파이프라인에 넘기기 좋다.

### 7-5. 오류 해결

| 증상 | 확인 |
|---|---|
| No such device | `IFACE` 값, `ip -br addr` |
| Permission denied | 캡처는 sudo, 파일은 소유자 · 권한 |
| 0 packets captured | 인터페이스 · 대상 주소 · 필터 · **트래픽 생성 순서** |
| curl: (7) Failed to connect | 웹서버 실행 여부, `ss -lntp`, UFW |
| `http.request` 결과 없음 | 포트가 8080 맞나, 파일 맞나, 평문 HTTP/1.x인가 |

---

## 🔬 8. Wireshark 사용법

### 8-1. 일반 사용자 캡처 권한 (Kali)

```bash
sudo dpkg-reconfigure wireshark-common      # "non-superusers capture?" → Yes
sudo usermod -aG wireshark "$USER"          # 로그아웃 후 재로그인해야 적용
id                                          # wireshark 그룹 확인
getcap /usr/bin/dumpcap                     # cap_net_admin,cap_net_raw 보이면 OK
```

> ⚠️ **Wireshark GUI 전체를 root(sudo)로 실행하지 않는다.** 캡처 권한은 **dumpcap에만** 주고, 분석 화면은 일반 사용자로. (5장 OpenVPN `user nobody` 와 같은 **최소 권한** 원칙)

### 8-2. Ubuntu Server에서 Wireshark 창 띄우기 — MobaXterm X11 Forwarding (선택)

```bash
sudo apt install -y wireshark xauth         # xauth: X11 Forwarding 인증용
sudo dpkg-reconfigure wireshark-common
sudo usermod -aG wireshark "$USER"
# MobaXterm 세션 끊고 다시 접속 후
echo $DISPLAY                               # localhost:10.0 같은 값이면 동작 중
wireshark &
```

- 서버 `/etc/ssh/sshd_config` 의 `X11Forwarding yes`(기본값) 확인
- `sudo wireshark` ❌ (root GUI + X 인증 정보 전달 안 돼서 창이 안 뜰 수도)

> 💡 오늘 MobaXterm SSH 세션 설정 화면에 있던 **"X11-Forwarding" 체크박스**가 바로 이것! 체크돼 있으면 서버 GUI 프로그램 창이 내 Windows 화면에 뜬다.

> ⚠️ **SSH 트래픽 폭주 주의**: MobaXterm으로 접속한 NIC를 캡처하면 Wireshark 화면 데이터가 SSH(22)로 오가고 → 그게 또 캡처되고 → 화면 갱신 → … 무한 증가. Capture Filter에 **`not port 22`** 를 넣거나 `host 192.168.80.100 and tcp port 8080` 처럼 좁히기. 아니면 `tcpdump -w` 로 저장한 뒤 파일을 연다.

### 8-3. 화면 구성

| 영역 | 내용 |
|---|---|
| **Packet List** | 패킷 한 줄 요약: No. · Time · Source · Destination · Protocol · Length · Info |
| **Packet Details** | 선택한 패킷의 계층 트리: Frame → Ethernet → IPv4 → TCP/UDP → App |
| **Packet Bytes** | 원본 바이트 Hex + Text. Details에서 필드 클릭하면 해당 바이트 강조 |
| Status Bar | 전체 / 표시 중 패킷 수, Drop, Profile |

- **Name Resolution**(MAC · IP · Port → 이름)은 읽기 쉽지만 DNS 질의가 추가로 생기고 숫자가 헷갈릴 수 있음 → **처음엔 숫자로**
- 유용한 기능: 우클릭 → **Follow → TCP Stream** (13절), **Statistics** · **Expert Information** (15절)

---

## 🔬 9. Ethernet · ARP · IPv4 · ICMP

### 9-1. Ethernet Frame

| 필드 | 크기 | 설명 |
|---|---|---|
| Destination MAC | 6B | 받을 NIC. `ff:ff:ff:ff:ff:ff` = Broadcast |
| Source MAC | 6B | 보낸 NIC. 앞 3B = 제조사(OUI). **VMware VM은 보통 `00:0c:29` / `00:50:56`** |
| EtherType | 2B | 안에 든 프로토콜: **`0x0800` IPv4, `0x0806` ARP, `0x86dd` IPv6, `0x8100` VLAN Tag** |
| Payload | 46~1500B | 46B보다 짧으면 Padding |
| FCS | 4B | CRC-32. NIC가 검사 후 대부분 **제거** → 캡처에 안 보여도 정상 |

- Ethernet 헤더 14B + MTU 1500 = 일반 캡처 최대 **1514B**. 이보다 크면 Offloading(16절)이나 Jumbo Frame 의심
- 다른 서브넷으로 보낼 땐 **IP 목적지 = 최종 Host**, **MAC 목적지 = Default Gateway**. 라우터 지날 때마다 Ethernet 헤더는 새로 만들어지고 IP는 그대로
- 802.1Q VLAN: Trunk 구간에서 4B Tag 추가 (`vlan.id`). Access 포트 · VM 내부에선 이미 제거돼서 안 보임 (10월 VLAN · Trunk 복습)

### 9-2. ARP ⭐

같은 링크에서 **IP → MAC** 알아내기. Request는 **Broadcast**, Reply는 보통 **Unicast**.

```bash
# Kali 터미널 A: 캐시 지우고 캡처
ip neigh show 192.168.80.200
sudo ip neigh del 192.168.80.200 dev "$IFACE"       # 승인된 Lab에서만
sudo tcpdump -nne -i "$IFACE" -w /tmp/ch6-arp.pcap 'arp or icmp'
# Kali 터미널 B
ping -c 1 192.168.80.200
```

```text
00:0c:29:aa:aa:aa > ff:ff:ff:ff:ff:ff, ARP, length 42: Request who-has 192.168.80.200 tell 192.168.80.100
00:0c:29:bb:bb:bb > 00:0c:29:aa:aa:aa, ARP, length 60: Reply 192.168.80.200 is-at 00:0c:29:bb:bb:bb
```

| | Request | Reply |
|---|---|---|
| Ethernet 목적지 | `ff:ff:ff:ff:ff:ff` | 요청자 MAC |
| Opcode | **1** | **2** |

- 🔬 Request 42B / Reply 60B 차이: ARP 메시지 28B + 헤더 14B = 42B. 내가 보낸 건 NIC가 Padding 붙이기 **전**에 캡처돼서 42B, 받은 건 Padding 18B 붙어서 60B (+FCS 4B = 최소 프레임 64B)
- **이상 징후**: 짧은 시간에 **같은 IP를 다른 MAC이 주장** → Gateway 이중화 전환 · VM 이동 · NIC 교체 · 중복 IP · **ARP Spoofing** 등. **Gratuitous ARP**(요청 없이 보내는 ARP)는 HA 전환 · VM 이동에서 정상적으로도 나옴 → **한 번의 Reply로 공격 단정 ❌**
- Filter: `arp`, `arp.opcode == 1`, `arp.duplicate-address-detected`

> 🍼 ARP = 단톡방에 "192.168.80.200 누구세요?" (Broadcast) → 본인만 "저예요, 제 MAC은 bb:bb" (Unicast 답장). ARP Spoofing = 남이 "저예요!" 하고 거짓 답장.

### 9-3. IPv4 Header 핵심 필드

| 필드 | 의미 | Wireshark |
|---|---|---|
| Version / IHL | 4 / 헤더 길이(×4B, 보통 5 = 20B) | `ip.hdr_len` |
| Total Length | IP 헤더 + 데이터 전체 길이 | `ip.len` |
| Identification | 조각 재조립용 ID | `ip.id` |
| Flags (DF · MF) / Fragment Offset | 쪼개기 금지 / 조각 더 있음 / 조각 위치 | `ip.flags.df` |
| **TTL** | 남은 홉 수, 라우터마다 **-1**. 0이면 버리고 ICMP Time Exceeded. **Linux 64, Windows 128** | `ip.ttl` |
| **Protocol** | **1 ICMP, 6 TCP, 17 UDP, 50 ESP** ("Port 50" 아님!) | `ip.proto` |
| Header Checksum | IP 헤더만 검사, 라우터가 TTL 줄일 때마다 재계산 | `ip.checksum` |
| Source / Destination | 송신 / **최종** 수신 Host | `ip.src` `ip.dst` |

> 💡 길이 계산 연습: ping Echo Request → IP Total Length 84 = IP 헤더 20 + ICMP 헤더 8 + 데이터 56, Frame = 84 + 14 = 98B

### 9-4. ICMP

| Type | Code | 의미 |
|---|---|---|
| 8 | 0 | Echo Request (ping 보냄) |
| 0 | 0 | Echo Reply (ping 응답) |
| 3 | 3 | **Port Unreachable** (UDP 닫힌 포트, REJECT) |
| 3 | 4 | **Fragmentation Needed** (4장 MTU 문제!) |
| 11 | 0 | **Time Exceeded** (TTL 소진, traceroute 원리) |

```bash
sudo tcpdump -nn -v -i "$IFACE" 'icmp and host 192.168.80.200'   # 터미널 A
ping -c 3 192.168.80.200                                          # 터미널 B
```

- Request와 Reply의 **id · seq가 짝**
- Ubuntu Reply의 **TTL 64** = 라우터 안 거침 (같은 서브넷에선 TTL 1로 보내도 Time Exceeded 안 생김 → 라우터가 있어야 관찰 가능)
- ICMP 오류 메시지는 장비 정책상 **안 만들거나 차단될 수 있음**

---

## 🟢 10. TCP — Header · Flag · 상태 · Handshake

### 10-1. TCP Header 핵심 필드

| 필드 | 크기 | 의미 | Wireshark |
|---|---|---|---|
| Source / Dest Port | 16bit 각 | Client는 보통 **Ephemeral Port**, Server는 서비스 Port | `tcp.srcport` `tcp.dstport` |
| **Sequence Number** | 32bit | 이 Segment 데이터 **첫 바이트 번호**. SYN에서는 초기값 **ISN** | `tcp.seq`(상대) `tcp.seq_raw`(실제) |
| **Ack Number** | 32bit | **다음에 받고 싶은** 바이트 번호 (ACK Flag 있을 때만 유효) | `tcp.ack` |
| Data Offset | 4bit | TCP 헤더 길이(×4B). 최소 20B, 최대 60B | `tcp.hdr_len` |
| Flags | | CWR · ECE · URG · **ACK · PSH · RST · SYN · FIN** | `tcp.flags` |
| **Window** | 16bit | 수신자가 더 받을 수 있는 양 (Window Scale 적용 전 값) | `tcp.window_size_value` |
| Checksum | 16bit | 의사 헤더(IP 등) + TCP 헤더 + 데이터 검사 | `tcp.checksum` |
| Options | 0~40B | MSS · Window Scale · SACK · Timestamp | `tcp.options` |

- ⚠️ **TCP 헤더엔 Payload 길이 필드가 없다** → IP Total Length − IP 헤더 − TCP 헤더로 계산 (Wireshark `tcp.len`)
- 🔬 `tcpdump -nn -xx -r 파일` 로 SYN 패킷을 Hex로 찍어서 오프셋별로 MAC · IP · Port · Seq · Flag를 직접 읽어 보는 실습이 있다 (Wireshark에선 Details 필드 클릭 → Bytes 강조로 확인)

### 10-2. TCP Flag ⭐

| Flag | 의미 | 분석 질문 |
|---|---|---|
| **SYN** | 연결 시작, 초기 Seq 동기화 | **누가 먼저** 연결을 요청했나 |
| **ACK** | 상대 데이터 받았음 | 다음에 어떤 바이트를 기다리나 |
| **FIN** | 한 방향 송신 종료 | 정상 종료인가, **누가 먼저** 닫았나 |
| **RST** | 연결 **즉시** 종료 · 거부 | 닫힌 포트? 앱? **중간 장비**? 누가 보냈나 |
| PSH | 받은 데이터 바로 앱에 넘기라는 힌트 | 단독으로 이상 아님 |
| URG | Urgent Pointer 유효 | 거의 안 씀 |

| 조합 | tcpdump | 값 | Display Filter |
|---|---|---|---|
| SYN | `[S]` | 0x002 | `tcp.flags == 0x002` |
| SYN-ACK | `[S.]` | 0x012 | `tcp.flags == 0x012` |
| ACK | `[.]` | 0x010 | `tcp.flags == 0x010` |
| PSH-ACK | `[P.]` | 0x018 | `tcp.flags == 0x018` |
| FIN-ACK | `[F.]` | 0x011 | `tcp.flags == 0x011` |
| RST / RST-ACK | `[R]` / `[R.]` | 0x004 / 0x014 | `tcp.flags == 0x004` |

비트 값: FIN 0x01 · SYN 0x02 · RST 0x04 · PSH 0x08 · ACK 0x10 → 조합은 **더한 값**

> ⚠️ `tcp.flags == 0x002` 는 **SYN만**, `tcp.flags.syn == 1` 은 **SYN-ACK까지 포함**

### 10-3. TCP Option (SYN · SYN-ACK에서 협상)

| Option | 의미 |
|---|---|
| **MSS** | 받을 수 있는 최대 TCP Payload (보통 **1460** = MTU 1500 − IP 20 − TCP 20) |
| **Window Scale** | Window 값에 곱할 2의 거듭제곱 (7이면 ×128) |
| SACK Permitted / SACK | 받은 구간만 알려서 **빠진 부분만** 재전송 |
| Timestamps | RTT 측정, 오래된 Segment 구분 |
| NOP | 4바이트 정렬용 채움 |

양쪽이 **모두** 보낸 Option만 적용. SYN의 TCP 헤더는 보통 40B, 이후엔 Timestamp 때문에 32B.

### 📝 MTU와 MSS — 수업 필기 정리 ⭐

> 수업 시간에 판서로 정리한 내용 + 보충.

**MTU (Maximum Transmission Unit)** = 한 번에 보낼 수 있는 **L3 패킷(IP 헤더 포함)의 최대 크기**. 링크 종류마다 다르다.

| 링크 | MTU | 비고 |
|---|---|---|
| **Ethernet** | **1500 byte** | 가장 기본 |
| **Wi-Fi (802.11)** | **약 2300 byte** (규격상 2304) | 🔬 다만 무선 AP가 유선 Ethernet과 연결되니까 실제 무선 NIC도 보통 **1500으로 맞춰서** 쓴다. 내 PC 값은 `ip link` 로 확인 |

**TCP는 상위(애플리케이션)에서 받은 데이터를 잘게 자른다 = Segmentation**

- 자르는 기준 = **MSS (Maximum Segment Size)** = TCP Segment 하나에 담을 수 있는 **최대 Payload(데이터) 크기**
- MSS는 **MTU를 기준으로** 정해진다

```text
MSS = MTU − L3 헤더(IPv4 20byte) − L4 헤더(TCP 20byte)
    = 1500 − 20 − 20
    = 1460 byte
```

```text
|←──────────────────── MTU 1500 ─────────────────────→|
┌─────────────┬─────────────┬──────────────────────────┐
│ IPv4 헤더 20 │ TCP 헤더 20 │      데이터 (MSS 1460)     │
└─────────────┴─────────────┴──────────────────────────┘
+ Ethernet 헤더 14 를 앞에 붙이면 캡처에서 보이는 프레임 = 1514 byte
```

> 🍼 MTU = 택배 상자 최대 크기, MSS = 그 상자에 **실제 물건**을 넣을 수 있는 공간. 상자 안에 송장(IP 헤더)과 포장재(TCP 헤더)가 들어가니까 물건 공간은 그만큼 작다.

**예시**: 웹서버가 4000 byte 응답을 보내면 → 1460 + 1460 + 1080 = **TCP Segment 3개**

**🔬 보충 — 수업 내용과 이어지는 것들**

- **MSS는 3-Way Handshake에서 서로 알려 준다**: SYN · SYN-ACK의 `options [mss 1460, ...]` (10-5절 캡처에서 확인). 양쪽 중 **작은 값** 기준으로 보낸다
- 1460은 **TCP 옵션이 없을 때** 기준. Timestamp 옵션(12B)이 붙으면 실제로 한 Segment에 담기는 데이터는 1448B
- **Segmentation(TCP, L4) ≠ Fragmentation(IP, L3)**

| | Segmentation | Fragmentation |
|---|---|---|
| 누가 | **TCP** (L4) | **IP** (L3) |
| 기준 | **MSS** | **MTU** |
| 언제 | 보내기 전에 미리 알맞게 자름 | 경로 중 더 작은 MTU를 만나 IP 패킷을 쪼갬 |
| 비고 | 정상 동작 | 성능 저하. **DF** 비트가 켜져 있으면 쪼개지 않고 버림 → ICMP **Type 3 Code 4** (Fragmentation Needed) |

- 🔬 **VPN과 연결 (4장 · 5장)**: IPsec ESP · OpenVPN · GRE는 헤더를 더 붙이니까 **실제로 쓸 수 있는 MTU가 1500보다 작아진다** → MSS도 줄여야 함. 안 그러면 "작은 ping은 되는데 큰 파일 전송은 멈춤" 증상 (4장 14-4절). 해결: 게이트웨이에서 **MSS Clamping** (`iptables -t mangle -A FORWARD -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu`), 그리고 ICMP 3/4를 막지 않기 (Path MTU Discovery)
- UDP는 Segmentation을 안 한다 → 크면 IP Fragmentation으로 감

**확인 명령**

```bash
ip link show "$IFACE" | grep -o 'mtu [0-9]*'     # 내 인터페이스 MTU → mtu 1500
sudo tcpdump -nn -i "$IFACE" -c 2 'tcp[tcpflags] & tcp-syn != 0'   # SYN의 options [mss 1460] 확인

# MTU 경계 테스트: 데이터 1472 + ICMP 헤더 8 + IP 헤더 20 = 1500
ping -c 2 -M do -s 1472 192.168.80.200          # ✅ 성공
ping -c 2 -M do -s 1473 192.168.80.200          # ❌ "message too long" (1501 > MTU)
```

Wireshark: `tcp.options.mss_val` (협상된 MSS), `frame.len > 1514` (Offloading · Jumbo Frame 의심)

### 10-4. TCP 연결 상태 ⭐

| 상태 | 위치 | 의미 |
|---|---|---|
| **LISTEN** | Server | SYN 기다림 |
| SYN-SENT | Client | SYN 보내고 SYN-ACK 기다림 |
| **SYN-RECV** | Server | SYN-ACK 보내고 마지막 ACK 기다림 (**Half-open**) |
| **ESTAB** | 양쪽 | 연결 성립 |
| FIN-WAIT-1 / 2 | 먼저 닫는 쪽 | FIN 보냄 / ACK 받고 상대 FIN 기다림 |
| **CLOSE-WAIT** | 나중에 닫는 쪽 | 상대 FIN 받음, **앱이 close() 하길 기다림** |
| LAST-ACK | 나중에 닫는 쪽 | 내 FIN 보내고 마지막 ACK 기다림 |
| **TIME-WAIT** | **먼저 닫은 쪽** | 늦게 오는 패킷 대비 대기 (Linux **60초**) |

```text
Client                                   Server
CLOSED                                   LISTEN
SYN-SENT     ---- SYN ---------------->
             <--- SYN-ACK ------------   SYN-RECV
ESTAB        ---- ACK ---------------->  ESTAB
             <    Data / ACK          >
             <--- FIN ----------------   FIN-WAIT-1   (Server가 먼저 닫는 경우)
CLOSE-WAIT   ---- ACK ---------------->  FIN-WAIT-2
LAST-ACK     ---- FIN ---------------->
             <--- ACK ----------------   TIME-WAIT → (60초 후) CLOSED
```

```bash
ss -tan '( sport = :8080 )'                      # Ubuntu: 8080 소켓 상태
nc 192.168.80.200 8080                           # Kali: 연결만 맺고 대기 → 양쪽 ESTAB 확인
ss -tan state time-wait '( dport = :8080 )'      # nc 종료 후 Kali: 먼저 닫은 쪽에 TIME-WAIT
ss -tan state syn-recv                           # SYN-RECV 대량 = SYN Flood 의심
```

- **TIME-WAIT 많음** = 짧은 연결 많이 처리하는 서버에선 **흔한 정상**
- ⚠️ **CLOSE-WAIT가 계속 쌓임** = 앱이 소켓을 안 닫는 **버그** 의심 (DevOps 장애 단골!)
- SYN을 받고 SYN-RECV인데 Client가 ACK 대신 **RST** → 연결 안 됨 = 7장 **SYN Scan(Half-open Scan)** 원리

> 🍼 TIME-WAIT = 전화 끊고 나서 "혹시 마지막 말 늦게 들릴까 봐" 잠깐 수화기 들고 있는 것. CLOSE-WAIT가 쌓이는 건 상대가 "끊을게요" 했는데 내 쪽 앱이 수화기를 안 내려놓는 것.

### 10-5. 3-Way Handshake ⭐

```bash
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-tcp.pcap 'host 192.168.80.200 and tcp port 8080'   # A
curl -v http://192.168.80.200:8080/                                                        # B
tcpdump -nn -r /tmp/ch6-tcp.pcap
```

```text
.100.51432 > .200.8080: Flags [S],  seq 1203384011, win 64240, options [mss 1460,...,wscale 7], length 0
.200.8080 > .100.51432: Flags [S.], seq 2843010776, ack 1203384012, ...                          length 0
.100.51432 > .200.8080: Flags [.],  ack 1, win 502, length 0
.100.51432 > .200.8080: Flags [P.], seq 1:84, ack 1, length 83: HTTP: GET / HTTP/1.1
.200.8080 > .100.51432: Flags [.],  ack 84, length 0
.200.8080 > .100.51432: Flags [P.], seq 1:156, ack 84, length 155: HTTP: HTTP/1.0 200 OK
.200.8080 > .100.51432: Flags [F.], seq 176, ack 84, length 0
...
```

| 순서 | 방향 | Flag | 확인 |
|---|---|---|---|
| 1 | Kali → Ubuntu | **SYN** | 임시 출발지 Port, 목적지 8080, **ISN**, MSS · Window Scale · SACK |
| 2 | Ubuntu → Kali | **SYN-ACK** | 서버 ISN, **ack = Client ISN + 1** |
| 3 | Kali → Ubuntu | **ACK** | **ack = Server ISN + 1** → ESTAB |

- tcpdump · Wireshark는 이후 **상대 번호**(`ack 1`, `seq 1:84`)로 표시 → 실제 값은 `tcpdump -S` / `tcp.seq_raw`
- Filter: `tcp.flags.syn == 1 and tcp.flags.ack == 0` (초기 SYN), `tcp.stream eq 0` (첫 번째 TCP 연결만)

> 🍼 3-Way Handshake = "여보세요?(SYN)" → "네, 들려요. 제 말도 들리세요?(SYN-ACK)" → "네, 들려요(ACK)". 서로 상대 목소리가 들린다는 걸 확인해야 대화 시작.

---

## 🟢 11. TCP 종료와 RST, 닫힌 Port · DROP · REJECT

### 11-1. 정상 종료 (FIN)

각 방향은 **따로** 닫힌다. 먼저 닫는 쪽(Active Close)이 FIN → 상대 ACK → 상대 FIN → 마지막 ACK → **먼저 닫은 쪽이 TIME-WAIT**. ACK와 FIN이 합쳐지면(`[F.]`) 3개로 끝나기도.

- Python `http.server` 는 HTTP/1.0이라 응답 후 **서버가 먼저 닫음** → TIME-WAIT가 **Ubuntu**에 남음
- FIN도 Sequence를 **1 소비** (그래서 ack가 176이 아니라 177)

### 11-2. RST는 누가 보내나 ⭐

| 상황 | RST 보내는 쪽 | 모습 |
|---|---|---|
| **닫힌 Port**로 SYN | 목적지 Host의 **커널** | SYN → `[R.]` |
| 없는 연결에 패킷 도착 | 받은 Host 커널 | `[R]` |
| 앱 강제 종료 | 해당 Host | 연결 도중 `[R.]` |
| SYN Scan에서 열린 포트의 SYN-ACK 받음 | 보통 **Scanner 쪽 커널** | SYN → SYN-ACK → `[R]` |
| 방화벽 · IPS · 로드밸런서 정책 | **중간 장비** (양쪽 주소로 위장 가능) | 예상 못한 위치의 RST |

> ⚠️ LISTEN 중인 프로세스가 없으면 **앱이 아니라 커널**이 RST → 닫힌 포트 RST는 **앱 로그에 안 남는다**

### 11-3. ⭐⭐ 실습: 같은 요청, 네 가지 결과

```bash
# Kali 터미널 A
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-rst.pcap 'host 192.168.80.200 and (tcp port 8081 or icmp)'

# ① 닫힌 Port (8081엔 서비스 없음) — Kali 터미널 B
curl -v --connect-timeout 5 http://192.168.80.200:8081/

# ② DROP — Ubuntu
sudo iptables -I INPUT -p tcp --dport 8081 -j DROP
# ③ REJECT — Ubuntu (DROP 지우고)
sudo iptables -D INPUT -p tcp --dport 8081 -j DROP
sudo iptables -I INPUT -p tcp --dport 8081 -j REJECT
# 끝나면 반드시 정리!
sudo iptables -D INPUT -p tcp --dport 8081 -j REJECT
sudo iptables -S INPUT
```

| 조건 | 패킷 | curl 결과 |
|---|---|---|
| **닫힌 Port** | SYN → **RST-ACK** | `(7)` **즉시** 실패 |
| **DROP** | **SYN 재전송** (같은 출발 Port · 같은 Seq, 약 1초 · 2초 간격), 응답 없음 | `(28)` **Timeout** |
| **REJECT** (기본) | SYN → **ICMP Port Unreachable** | `(7)` 즉시 실패 |
| REJECT `--reject-with tcp-reset` | SYN → RST | `(7)` 즉시 실패 (닫힌 포트와 구분 어려움) |

> 🍼 닫힌 Port = 초인종 누르니 "아무도 안 살아요" 즉답. DROP = 초인종 눌러도 **아무 반응 없음** (계속 다시 눌러 봄 → 결국 포기). REJECT = 경비원이 "출입 금지입니다" 쪽지를 줌.

> 💡 **보안 관점**: DROP은 스캐너에게 아무 정보도 안 줘서 느리게 만든다. REJECT는 정상 사용자에게 빨리 실패를 알려 준다. 운영에서 둘 중 뭘 쓸지는 정책 선택. (10월 ACL · 방화벽과 연결)

> ⚠️ **RST만 보고 "서버가 보냈다" 단정 ❌**. 서버 `ss -lnt`, 방화벽 규칙 · 로그, **양쪽 캡처**로 교차 확인

- RST의 정상 원인: 닫힌 포트, 앱 즉시 종료, 로드밸런서 Health Check, Idle 세션 정리, Client 취소
- 이상 가능성: 대량 포트 스캔, 중간 장비 세션 리셋, 앱 크래시, 비정상 연결 반복

---

## 🔬 12. Sequence · Window · 재전송

### 12-1. Sequence · Ack

- **다음 Seq = 현재 Seq + Payload 길이** (SYN · FIN은 1)
- 예: GET 요청 `seq 1:84`(83바이트) 뒤 서버 `ack 84` = "83바이트까지 받았고 84번째 기다려요"

### 12-2. Window

- 수신자가 **ACK 없이 더 받을 수 있는 양**
- Window Scale 협상 후엔 헤더 값 × 2^Scale. 예: `win 502` × 128(Scale 7) ≈ 64KB
- Wireshark: `tcp.window_size_value`(헤더 값) vs `tcp.window_size`(계산된 실제 값)

### 12-3. Ephemeral Port와 4-Tuple

```bash
sysctl net.ipv4.ip_local_port_range      # 32768  60999
```

curl할 때마다 출발지 Port가 바뀌고 `tcp.stream` 번호도 증가. **TCP 연결 하나 = (출발 IP, 출발 Port, 목적 IP, 목적 Port) 4-Tuple**

### 12-4. TTL · Window · MSS로 보는 Host 특성

| 값 | Linux 기본 | 의미 |
|---|---|---|
| IPv4 TTL | **64** (Windows 128) | 받은 TTL과 초기값 차이로 경유 라우터 수 추정 |
| SYN Window | 64240 | MSS 1460 × 44 |
| MSS | 1460 | MTU 1500 − 40 |
| Window Scale | 7 | ×128 |

→ 이 조합이 OS마다 달라서 **7장 Nmap OS 탐지(`-O`)** 의 근거가 된다 (설정으로 바꿀 수 있으니 **추정**일 뿐)

### 12-5. 재전송 · 중복 ACK · Zero Window

```text
tcp.analysis.retransmission
tcp.analysis.fast_retransmission
tcp.analysis.duplicate_ack
tcp.analysis.out_of_order
tcp.analysis.zero_window
tcp.analysis.window_full
```

- **재전송**: ACK를 제때 못 받거나(RTO) 중복 ACK 3개로 손실 추정 → 다시 보냄. 원인: 실제 손실, 혼잡, Wi-Fi 품질, 인터페이스 Drop, **MTU**, ACK 경로 손실, 순서 뒤바뀜, **캡처 누락**
- **Zero Window**: 수신 버퍼 꽉 참 → 네트워크가 아니라 **수신 앱 · CPU · 메모리 · 디스크** 문제일 수 있음

> ⚠️ `tcp.analysis.*` 는 **캡처된 패킷 기준으로 Wireshark가 계산한 것**. 캡처가 패킷을 놓치면 **실제론 멀쩡한데 재전송처럼 보인다** → 캡처 Drop 카운터, 양쪽 동시 캡처, `ip -s link show "$IFACE"`, 로그로 교차 확인

---

## 🟢 13. UDP · DNS · HTTP · TLS

### 13-1. UDP

헤더 **8B 고정**: Source Port · Dest Port · Length · Checksum. 연결 · ACK · 재전송 · 상태 **없음**.

| 항목 | TCP | UDP |
|---|---|---|
| 헤더 | 20~60B 가변 | **8B 고정** |
| 연결 설정 | 3-Way Handshake | 없음 |
| 순서 · 재전송 | 보장 | 없음 (앱 책임) |
| 흐름 제어 | Window | 없음 |
| Payload 길이 | 헤더에 없음 | Length 필드에 있음 |
| **닫힌 Port 응답** | **RST** | **ICMP Port Unreachable** (Type 3 Code 3) |
| 대표 | HTTP · SSH · TLS | **DNS · DHCP · NTP · SNMP · QUIC** · OpenVPN(5장) |

> 🍼 TCP = 등기우편 (도착 확인, 분실 시 재발송). UDP = 일반 엽서 (빠르지만 도착 보장 없음).

### 13-2. DNS ⭐

메시지 구성: Transaction ID, Flags, Question / Answer / Authority / Additional. 레코드: **A**(IPv4) · AAAA(IPv6) · CNAME(별칭) · MX(메일) · NS(네임서버)

```bash
cat /etc/resolv.conf                               # Kali: nameserver 확인
# (Ubuntu는 127.0.0.53 스텁이라 resolvectl status 의 Current DNS Server로 확인)
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-dns.pcap 'port 53'   # A
dig @<DNS_서버_IP> example.com A                               # B
dig @<DNS_서버_IP> no-such-name.example.com A
tcpdump -nn -r /tmp/ch6-dns.pcap
```

```text
.100.45210 > 192.168.80.2.53: 31544+ [1au] A  example.com. (52)
192.168.80.2.53 > .100.45210: 31544 2/0/1 A 23.x.x.x, A 23.x.x.x (72)
.100.39127 > 192.168.80.2.53: 6290+ [1au] A  no-such-name.example.com. (65)
192.168.80.2.53 > .100.39127: 6290 NXDomain 0/1/1 (120)
```

- Query와 Response의 **Transaction ID가 같고**, 출발 · 목적 Port가 뒤바뀜
- 길이 계산: DNS 52B + UDP 8 = 60, + IP 20 = 80, + Eth 14 = 94B

| RCODE | 의미 |
|---|---|
| 0 | NoError |
| 2 | Server Failure |
| **3** | **NXDOMAIN** (이름 없음) |
| 5 | Refused |

- 큰 응답(Truncated) · DNSSEC · Zone Transfer는 **TCP 53**
- Filter: `dns`, `dns.flags.response == 0`(질의), `dns.qry.name == "example.com"`, `dns.flags.rcode != 0`
- **이상 징후**: **NXDOMAIN 급증**(오타, 잘못된 Search Domain, 악성코드 **DGA**, DNS Tunneling 가능성), 아주 긴 Query Name(CDN · DKIM도 길어서 길이만으론 단정 ❌), 특정 Client 반복 질의, 응답 IP 변경(CDN · 로드밸런싱이면 정상)

### 13-3. HTTP와 Follow TCP Stream

```text
GET / HTTP/1.1
Host: 192.168.80.200:8080
User-Agent: curl/8.x
Accept: */*

HTTP/1.0 200 OK
Server: SimpleHTTP/0.6 Python/3.12.3
Content-type: text/html
Content-Length: 20
```

- Filter: `http.request`, `http.request.method == "GET"`, `http.response`, `http.response.code >= 400`
- ⭐ **HTTP 404 ≠ TCP 연결 실패**. 404는 TCP 연결이 **성공한 뒤** 앱이 보낸 응답

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://192.168.80.200:8080/no-such-file    # → 404
```

- **Follow → TCP Stream** (우클릭): 한 연결의 양방향 데이터를 순서대로 재구성. 필터 바에 `tcp.stream eq N` 자동 적용
- ⚠️ 평문 HTTP는 **비밀번호 · 토큰 · 쿠키가 그대로** 보임 → 화면 공유 · 스크린샷 주의. TLS는 키 없이 Follow해도 **암호문 바이트만**

### 13-4. HTTPS · TLS — 보이는 것 vs 안 보이는 것 (3장 복습)

| 정보 | TLS 1.2 | TLS 1.3 |
|---|---|---|
| IP · Port · 크기 · 타이밍 | 보임 | 보임 |
| ClientHello **SNI** | 보임 | 보임 (ECH 쓰면 숨김) |
| 협상된 버전 · Cipher | 보임 | 보임 |
| **서버 인증서** | **보임** | **안 보임** (ServerHello 이후 암호화) |
| HTTP Method · URI · Header · Status | 안 보임 | 안 보임 |

```bash
OUT_IF=$(ip route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
sudo tcpdump -nn -i "$OUT_IF" -w /tmp/ch6-tls.pcap 'tcp port 443'
curl -sI https://example.com/                     # TLS 1.3
curl -sI --tls-max 1.2 https://example.com/       # TLS 1.2
```

| Display Filter | 의미 |
|---|---|
| `tls.handshake.type == 1` | ClientHello |
| `tls.handshake.type == 2` | ServerHello |
| `tls.handshake.type == 11` | **Certificate** (TLS 1.2 연결에서만 보여야 함) |
| `tls.record.content_type == 23` | Application Data |
| `tls.alert_message` | TLS Alert (TCP RST와 구분) |

TLS 1.3 인증서는 캡처 대신 Client에서 `openssl s_client -connect example.com:443 -servername example.com` 로 확인 (3장 17절)

> ⚠️ 암호화는 내용을 숨기지만 **트래픽 양 · 대상 IP · 타이밍 · 크기 패턴**까지 숨기진 않는다

---

## 🔬 14. Scan 패킷 관찰

> Nmap 사용법은 **7장**. 여기선 스캔이 **패킷으로 어떻게 보이는지**만. ⚠️ **승인된 Lab 대상에만** 실행

```bash
# Ubuntu(타깃)에서 캡처
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-scan-target.pcap 'host 192.168.80.100 and tcp'
# Kali
sudo nmap -sS -p 22,80,443,8080,8081 192.168.80.200     # SYN Scan
nmap -sT -p 22,80,443,8080,8081 192.168.80.200          # Connect Scan
# 파일 가져오기
sudo chown "$USER:$USER" /tmp/ch6-scan-target.pcap       # Ubuntu
scp 사용자@192.168.80.200:/tmp/ch6-scan-target.pcap /tmp/  # Kali
```

| Port 상태 | SYN Scan (`-sS`) | Connect Scan (`-sT`) |
|---|---|---|
| **열림** (8080) | SYN → SYN-ACK → **RST** | SYN → SYN-ACK → **ACK** → RST (Handshake 완료 후 끊음) |
| 닫힘 (8081 등) | SYN → RST-ACK | SYN → RST-ACK |

- 같은 Source가 **짧은 시간에 여러 포트로 SYN**
- SYN Scan 열린 포트의 마지막 RST는 Nmap이 아니라 **Kali 커널**이 보냄 (자기가 연 소켓이 아니니까)
- Connect Scan은 앱까지 연결이 가서 **웹서버 로그에 흔적**이 남을 수 있음
- ⚠️ 여러 포트 SYN은 **모니터링 · Health Check · 승인된 자산 스캔**에서도 생김 → 승인된 스캐너 주소 · 점검 일정과 비교

---

## 🔬 15. 정상 vs 이상 트래픽, Statistics

### 15-1. Baseline이 먼저

같은 패턴도 환경에 따라 의미가 다르다. 백업 전송, 정기 취약점 스캔, 로드밸런서 Health Check, Service Discovery, Container Probe는 **정상**일 수 있다. → 평소 **빈도 · Source · 시간대(Baseline)** 를 알아야 이상을 판단할 수 있다.

| 확인 요소 | 질문 |
|---|---|
| Source | 승인된 Host인가 |
| Destination | 평소 접근하는 서비스인가 |
| Port | 승인된 Port인가 |
| 빈도 | 기준선보다 **급증**했나 |
| 시간 | 업무 시간 · 정기 작업 시간인가 |
| 성공 여부 | **SYN만 반복**되나 |
| Payload | 프로토콜 규격에 맞나 |
| 결과 | 4xx · 5xx · RST · NXDOMAIN이 **증가**하나 |

> 보안 분석은 **패킷 한 개**보다 **시간에 따른 반복성과 여러 이벤트의 관계**가 중요

### 15-2. 반복 SYN · RST

| 패턴 | 가능성 |
|---|---|
| **같은 4-Tuple · 같은 Seq**의 SYN 반복 | SYN **재전송** → 응답 없음 · DROP · **반환 경로 오류** |
| 한 Source → **여러 Port** | **포트 스캔** |
| 여러 Source → 한 서비스 | Flash Crowd(갑자기 몰림) · 부하 테스트 · 분산 스캔 · **SYN Flood** |
| 서버에 **SYN-RECV 다수** | 마지막 ACK가 안 옴 → SYN Flood 의심 (`ss -tan state syn-recv`) |

**RST 출처 구분**: Client RST(사용자 취소 · 앱 강제 종료) / Server RST(닫힌 포트 · 정책 · 없는 세션) / **중간 장비 RST**(방화벽 · IPS가 양쪽 주소로 위장 가능 → **TTL · IP ID · MAC**이 실제 Host의 다른 패킷과 다른지, 양쪽 캡처에서 RST가 **처음 나타나는 위치** 비교)

### 15-3. HTTP 오류

| 범위 | 의미 |
|---|---|
| **4xx** | 요청 · 인증 · 권한 · 리소스 문제 (클라이언트 쪽) |
| **5xx** | 서버 · 백엔드 처리 문제 |

- **반복 404**: 깨진 링크, 배포 누락, 자동 경로 탐색, **취약점 스캐너** → User-Agent · Source · URI 분포 · 빈도 · 웹 로그
- 긴 URI도 정상 API에서 흔함 → 길이만으로 공격 판단 ❌
- HTTPS는 키나 엔드포인트 로그 없이 URI · Status 못 봄 → **로드밸런서 · 앱 로그** 같이

### 15-4. Wireshark Statistics · Expert Information

| 메뉴 | 확인 |
|---|---|
| Statistics → **Protocol Hierarchy** | 프로토콜 비율 · 바이트 |
| Statistics → **Endpoints** | MAC · IP · TCP · UDP 엔드포인트별 패킷 · 바이트 |
| Statistics → **Conversations** | 두 엔드포인트 사이 패킷 · 바이트 · 시작 · 지속시간 (스캔이면 "한 Source가 여러 Port와 짧은 대화") |
| Statistics → **I/O Graphs** | 시간에 따른 패킷 · 바이트 변화 |
| Statistics → **Flow Graph** | 패킷 순서 화살표 (Handshake · FIN · RST 흐름 비교에 최고) |
| Analyze → **Expert Information** | Error · Warning · Note: Retransmission, Duplicate ACK, Zero Window, Previous Segment Not Captured, Malformed |

> ⚠️ Expert Information은 **분석 시작점이지 판정이 아니다** (캡처 손실 · Offloading · 순서 · 해석기 한계로도 뜸)

---

## 🔬 16. 여러 지점 비교와 장애 분석 절차

### 16-1. Checksum 오류와 Offloading

송신 Host에서 캡처하면 **TCP/IP Checksum Incorrect**가 많이 보일 수 있다 → OS가 캡처하는 시점엔 **NIC가 아직 Checksum을 계산 안 했기 때문** (Checksum Offloading). 1514B보다 큰 프레임도 같은 이유(TSO/GSO)일 수 있다.

```bash
sudo ethtool -k "$IFACE" | grep -i checksum
```

같은 패킷을 **상대 Host에서 캡처했을 때 정상**이면 로컬 Offloading 영향. 설정 바꾸기 전에 다른 지점 캡처 · Wireshark Checksum 검증 설정(기본 꺼짐)부터 확인.

### 16-2. 양쪽 동시 캡처

공통 기준: **시스템 시간 동기화**(`timedatectl`), 같은 테스트 1번, 같은 필터, 짧게, 위치 기록

```bash
# Ubuntu
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-server.pcap 'host 192.168.80.100 and tcp port 8080'
# Kali 터미널 A
sudo tcpdump -nn -i "$IFACE" -w /tmp/ch6-client.pcap 'host 192.168.80.200 and tcp port 8080'
# Kali 터미널 B: curl 한 번 → 양쪽 종료 → 서버 파일 scp로 가져오기
tcpdump -nn -tt -r /tmp/ch6-client.pcap
tcpdump -nn -tt -r /tmp/ch6-server.pcap
```

| 관찰 | 의미 |
|---|---|
| 같은 SYN이 양쪽에 있고 Seq 같음 | 중간에서 변형 없음 |
| Client 송신 시각 vs Server 수신 시각 | 구간 지연 추정 (시간 동기화 전제) |
| 송신 측 파일에서만 Checksum 경고 | Offloading |
| Client에 SYN, **Server에 없음** | 중간 네트워크 · 방화벽 손실/차단 |
| Server가 SYN-ACK 보냄, **Client에 없음** | **반환 경로** · 중간 방화벽 |
| NAT 구간 | 주소 · Port는 바뀌지만 Payload · TCP Seq로 같은 흐름 연결 |
| VPN 구간 | LAN 내부 패킷 수 · 시각과 WAN의 ESP · UDP 4500 시각 비교 (4장) |

### 16-3. ⭐ 장애 분석 7단계

1. **현상 정의**: 예) "192.168.80.100 → 192.168.80.200 TCP 8080 연결 시 10초 후 Timeout"
2. **캡처 위치 결정**: Client → Server → Gateway · 방화벽 순, 가능하면 양쪽 동시
3. **Capture Filter**: `host 192.168.80.100 and host 192.168.80.200 and tcp port 8080`
4. **테스트 한 번**: `curl --connect-timeout 10 -v http://192.168.80.200:8080/`
5. **결과 분류** (아래 표)
6. **교차 확인**: 서버 LISTEN(`ss -lnt`) · 양쪽 캡처 · 방화벽 로그
7. **기록**: **관찰 사실 / 해석 / 추가 검증** 분리

| 관찰 | 우선 확인 |
|---|---|
| Client에서 **SYN 없음** | 앱 · 라우트 · 로컬 방화벽 |
| Client SYN 있음, Server 없음 | 중간 네트워크 · 방화벽 |
| Server SYN 받음, **응답 없음** | Host 방화벽 **DROP** · 자원 |
| Server가 **RST** | LISTEN 여부(닫힌 포트), REJECT tcp-reset |
| **ICMP Port Unreachable** | 방화벽 **REJECT** |
| Server SYN-ACK 보냄, Client 없음 | **반환 라우트** · 중간 방화벽 |
| Handshake 성공, HTTP 없음 | Client 앱 · TLS/HTTP |
| HTTP 요청 있음, 응답 없음 | 서버 앱 |
| **HTTP 4xx · 5xx** | **앱 수준** 오류 (네트워크는 정상) |
| 재전송 증가 | 손실 · 지연 · **캡처 손실** |

> 💡 4장 IPsec 9단계, 5장 OpenVPN 6단계와 같은 사고방식: **패킷이 어디까지 갔는지 증거로 한 단계씩 좁힌다.** 여러 설정을 동시에 바꾸지 않는다.

### 16-4. 캡처 파일 정리와 보고

```text
20260917-102000-client-ens33-http-timeout.pcapng     ← 시각-장비-인터페이스-목적
20260917-102000-server-ens33-http-timeout.pcapng
```

```bash
sha256sum *.pcap* > SHA256SUMS.txt
```

분석 기록: 캡처 위치 · 인터페이스 · 필터 · 타임존, 테스트 명령과 결과, 관련 패킷 번호, **관찰 / 해석 / 추가 확인**, 민감정보 포함 여부

- Wireshark 패킷 번호는 **그 파일 안에서만** 의미 (Merge · 일부 Export하면 바뀜)
- 필요한 패킷만 Export하면 공유 범위는 줄지만 맥락이 사라짐 → **원본은 보호해서 보관**

> 💡 DevOps · SRE의 **장애 보고서(Postmortem)** 작성법과 똑같다: 타임라인, 증거, 원인 가설, 검증, 재발 방지.

---

## 📖 이 장 용어 사전

> 비전공자용. 본문에서 막히면 여기서 찾기.

| 용어 | 쉬운 설명 |
|---|---|
| **패킷 캡처** | 네트워크를 지나가는 데이터를 녹화하는 것 (CCTV) |
| **Capture Point** | 녹화한 장비 · 인터페이스 위치 (CCTV 설치 지점) |
| **Frame / Packet / Segment** | 계층별 데이터 단위 이름: Ethernet은 Frame, IP는 Packet, TCP는 Segment (UDP는 Datagram) |
| **Encapsulation** | 데이터에 계층별 헤더(주소표)를 겹겹이 붙이는 것 (상자 안에 상자) |
| **MAC 주소** | NIC(랜카드)마다 붙은 고유 주소, 같은 동네(링크) 안 배달용 |
| **OUI** | MAC 앞 3바이트, 제조사 번호 |
| **ARP** | "이 IP 쓰는 사람 MAC 주소 뭐예요?" 묻는 프로토콜 |
| **Gratuitous ARP** | 안 물어봤는데 "제 IP는 이 MAC이에요" 알리는 ARP |
| **ARP Spoofing** | 거짓 ARP 답장으로 남의 트래픽을 가로채는 공격 |
| **TTL** | 패킷 수명. 라우터 지날 때마다 1씩 줄고 0이면 버려짐 |
| **ICMP** | 네트워크 상태 · 오류 알림용 (ping, Unreachable, Time Exceeded) |
| **Port** | 한 컴퓨터 안에서 어느 프로그램으로 갈지 정하는 번호 (아파트 호수) |
| **Ephemeral Port** | Client가 연결마다 자동으로 고르는 임시 출발 Port |
| **4-Tuple** | 출발 IP · 출발 Port · 목적 IP · 목적 Port. TCP 연결 하나를 구분하는 이름표 |
| **TCP Flag** | TCP 헤더의 스위치 비트: SYN(시작) · ACK(확인) · FIN(종료) · RST(강제 끊기) |
| **3-Way Handshake** | SYN → SYN-ACK → ACK, TCP 연결 맺기 인사 |
| **ISN** | 연결 시작할 때 랜덤으로 정하는 첫 Sequence 번호 |
| **Sequence / Ack 번호** | "이건 몇 번째 바이트" / "다음엔 몇 번째 바이트 주세요" |
| **Window** | ACK 없이 더 받을 수 있는 양 (내 받은편지함 남은 공간) |
| **MSS** | TCP 한 조각에 담을 수 있는 최대 데이터 크기 (보통 1460) |
| **MTU** | 한 번에 보낼 수 있는 최대 IP 패킷 크기 (보통 1500) |
| **Half-open** | SYN-ACK까지만 오가고 마지막 ACK가 없는 반쯤 열린 연결 |
| **TIME-WAIT / CLOSE-WAIT** | 먼저 끊은 쪽의 대기 상태 / 상대는 끊었는데 내 앱이 아직 안 끊은 상태 |
| **재전송** | 확인 응답이 안 와서 같은 데이터를 다시 보내는 것 |
| **Duplicate ACK** | 같은 Ack 번호가 반복 = "아직 그 다음 거 못 받았어요" |
| **Zero Window** | "받은편지함 꽉 찼어요, 잠깐 멈춰요" |
| **DROP / REJECT** | 방화벽이 패킷을 조용히 버림 / 거부한다고 알려 줌 |
| **UDP** | 연결 · 확인 없이 바로 보내는 프로토콜 (엽서) |
| **DNS / NXDOMAIN** | 도메인 → IP 바꿔 주는 전화번호부 / "그런 이름 없어요" 응답 |
| **DGA** | 악성코드가 접속할 도메인을 자동으로 마구 만들어 내는 방식 (NXDOMAIN 급증 원인) |
| **SNI** | TLS 시작 때 "나 이 도메인 가요"라고 알려 주는 필드 (평문) |
| **Promiscuous Mode** | NIC가 자기 앞이 아닌 프레임도 캡처 프로그램에 넘기는 모드 |
| **SPAN / TAP** | 스위치 포트 미러링 기능 / 링크를 복제하는 전용 장비 |
| **PCAP / PCAPNG** | 캡처 파일 형식 (tcpdump 기본 / Wireshark 기본) |
| **BPF** | Capture Filter 문법 (`host`, `tcp port` …) |
| **Dissector** | Wireshark가 프로토콜 필드를 해석하는 부품 |
| **TCP Stream** | 한 TCP 연결에 속한 양방향 패킷 묶음 |
| **Baseline** | 평소 정상 트래픽의 기준 (주소 · 프로토콜 · 빈도 · 시간대) |
| **Checksum Offloading** | Checksum 계산을 NIC가 대신 해 주는 기능 (송신 측 캡처에서 오류처럼 보이는 원인) |
| **Snapshot Length** | 패킷당 저장할 최대 바이트 수 |
| **Expert Information** | Wireshark가 찾아 준 오류 · 경고 모음 (판정 아님) |

---

## 17. 🧠 자기 점검 문제

**Q1.** Capture Filter와 Display Filter의 차이 3가지와, 각각 `192.168.80.200` 을 고르는 예시를 써라.
<details><summary>정답</summary>

Capture는 **캡처 전/중**, **저장할** 패킷 제한, **BPF** 문법이고 제외한 건 복구 불가 → `host 192.168.80.200`. Display는 **캡처 후**, **볼** 패킷 선택, Wireshark 문법, 원본엔 남음 → `ip.addr == 192.168.80.200`.
</details>

**Q2.** Promiscuous Mode를 켰는데도 같은 스위치의 다른 PC 간 트래픽이 안 보인다. 왜이고, 어떻게 봐야 하나?
<details><summary>정답</summary>

스위치가 다른 포트의 Unicast 프레임을 내 포트로 **보내지 않기** 때문. **SPAN(포트 미러링)**, **TAP**, **Gateway 캡처**, 가상 스위치 Mirror를 써야 한다.
</details>

**Q3.** tcpdump 출력 `Flags [S.]`, `[P.]`, `[F.]`, `[R.]` 은 각각 무엇인가?
<details><summary>정답</summary>

SYN-ACK, PSH-ACK(데이터 + 확인), FIN-ACK, RST-ACK.
</details>

**Q4.** 3-Way Handshake 세 패킷의 Flag와, 두 번째 패킷의 ack 값은 어떻게 정해지나?
<details><summary>정답</summary>

SYN → SYN-ACK → ACK. SYN-ACK의 ack = **Client ISN + 1** (SYN이 Sequence 1을 소비).
</details>

**Q5.** 같은 curl 요청이 ① 닫힌 포트 ② DROP ③ REJECT(기본) 일 때 패킷과 curl 결과가 어떻게 다른가?
<details><summary>정답</summary>

① SYN → **RST-ACK**, 즉시 실패 (7). ② **SYN 재전송**만 있고 응답 없음, **Timeout** (28). ③ SYN → **ICMP Port Unreachable**, 즉시 실패 (7).
</details>

**Q6.** 닫힌 포트로 SYN이 왔을 때 RST를 보내는 건 앱인가 커널인가? 그래서 무엇에 주의해야 하나?
<details><summary>정답</summary>

**커널**. LISTEN 중인 프로세스가 없으니까. 그래서 닫힌 포트 RST는 **앱 로그에 안 남는다**.
</details>

**Q7.** 서버에 CLOSE-WAIT 상태 소켓이 계속 쌓인다. 무엇을 의심하나? TIME-WAIT가 많은 건?
<details><summary>정답</summary>

CLOSE-WAIT 누적 = 상대는 FIN을 보냈는데 **앱이 소켓을 close() 안 하는 버그**. TIME-WAIT 많음 = 짧은 연결을 많이 처리하는 서버에서 **흔한 정상**.
</details>

**Q8.** SYN Scan과 Connect Scan이 열린 포트에서 각각 어떻게 보이나?
<details><summary>정답</summary>

SYN Scan: SYN → SYN-ACK → **RST** (Handshake 미완성, Scanner 커널이 RST). Connect Scan: SYN → SYN-ACK → **ACK** → RST (Handshake 완료 후 끊음, 앱 로그에 흔적 가능).
</details>

**Q9.** UDP 닫힌 포트와 TCP 닫힌 포트의 응답 차이는?
<details><summary>정답</summary>

TCP는 **RST**, UDP는 **ICMP Port Unreachable**(Type 3, Code 3)이 돌아올 수 있다.
</details>

**Q10.** HTTP 404는 네트워크 장애인가?
<details><summary>정답</summary>

아니다. TCP 연결이 **성공한 뒤** 앱이 보낸 응답이다. 네트워크는 정상이고 **앱 수준** 문제(리소스 없음).
</details>

**Q11.** TLS 1.2와 1.3 캡처에서 서버 인증서가 보이는지 차이는? 1.3에선 인증서를 어떻게 확인하나?
<details><summary>정답</summary>

1.2는 Certificate 메시지가 **평문**이라 보이고, 1.3은 ServerHello 이후 **암호화**돼서 안 보인다. 1.3은 Client에서 `openssl s_client -connect 호스트:443 -servername 호스트` 로 확인.
</details>

**Q12.** Wireshark에 Retransmission이 잔뜩 표시됐다. 바로 네트워크 손실이라고 결론 내도 되나?
<details><summary>정답</summary>

안 된다. `tcp.analysis` 는 캡처된 패킷 기준 계산이라 **캡처가 패킷을 놓쳐도** 재전송처럼 보인다. tcpdump의 **dropped by kernel**, 양쪽 동시 캡처, 인터페이스 Drop 카운터, 로그로 교차 확인.
</details>

**Q13.** 송신 Host에서 캡처한 파일에 Checksum Incorrect가 많다. 원인과 확인 방법은?
<details><summary>정답</summary>

**Checksum Offloading** — 캡처 시점엔 NIC가 아직 Checksum을 계산 안 했다. **상대 Host에서 캡처**했을 때 정상이면 로컬 Offloading 영향. `ethtool -k` 로 설정 확인.
</details>

**Q14.** Client 캡처엔 SYN이 있는데 Server 캡처엔 없다. 반대로 Server는 SYN-ACK를 보냈는데 Client엔 없다. 각각 무엇을 의심하나?
<details><summary>정답</summary>

전자: **중간 네트워크 · 방화벽**에서 손실/차단. 후자: **반환 경로**(라우트) · 중간 방화벽.
</details>

**Q15.** MobaXterm으로 서버에 SSH 접속해서 그 NIC를 Wireshark로 캡처했더니 패킷이 폭증한다. 왜이고 어떻게 막나?
<details><summary>정답</summary>

Wireshark 화면 데이터가 X11 Forwarding으로 **SSH(22)를 타고** 오가고, 그게 다시 캡처돼 화면 갱신을 일으키는 **되먹임**. Capture Filter에 `not port 22` 를 넣거나 대상을 좁히고, 아니면 `tcpdump -w` 로 저장 후 파일을 연다.
</details>

**Q16.** Ethernet MTU가 1500일 때 MSS는 얼마이고 어떻게 계산하나? Segmentation과 Fragmentation은 무엇이 다른가?
<details><summary>정답</summary>

MSS = 1500 − IPv4 헤더 20 − TCP 헤더 20 = **1460 byte**. Segmentation은 **TCP(L4)** 가 **MSS** 기준으로 보내기 전에 데이터를 자르는 것이고, Fragmentation은 **IP(L3)** 가 경로의 **MTU**보다 큰 패킷을 쪼개는 것이다 (DF가 켜져 있으면 쪼개지 않고 버리고 ICMP 3/4를 보냄).
</details>

## 18. Filter · 명령어 치트시트

### Filter 대응표

| 목적 | Capture Filter (tcpdump · `-f`) | Display Filter (Wireshark · `-Y`) |
|---|---|---|
| 특정 Host | `host 192.168.80.200` | `ip.addr == 192.168.80.200` |
| 특정 Source | `src host 192.168.80.100` | `ip.src == 192.168.80.100` |
| 네트워크 | `net 192.168.80.0/24` | `ip.addr == 192.168.80.0/24` |
| ARP | `arp` | `arp`, `arp.opcode == 1` |
| ICMP | `icmp` | `icmp`, `icmp.type == 8` |
| DNS | `port 53` | `dns`, `dns.flags.rcode != 0` |
| 실습 HTTP | `tcp port 8080` | `tcp.port == 8080`, `http.request` |
| HTTPS | `tcp port 443` | `tls.handshake` |
| 초기 SYN | `tcp[tcpflags] & (tcp-syn\|tcp-ack) == tcp-syn` | `tcp.flags.syn == 1 and tcp.flags.ack == 0` |
| SYN-ACK | `tcp[tcpflags] & (tcp-syn\|tcp-ack) == (tcp-syn\|tcp-ack)` | `tcp.flags.syn == 1 and tcp.flags.ack == 1` |
| RST | `tcp[tcpflags] & tcp-rst != 0` | `tcp.flags.reset == 1` |
| FIN | `tcp[tcpflags] & tcp-fin != 0` | `tcp.flags.fin == 1` |
| 재전송 | (불가) | `tcp.analysis.retransmission` |
| 중복 ACK | (불가) | `tcp.analysis.duplicate_ack` |
| HTTP 오류 | (불가) | `http.response.code >= 400` |
| IKE · ESP (4장) | `udp port 500 or udp port 4500`, `ip proto 50` | `isakmp`, `esp` |
| SSH 제외 | `not port 22` | `not tcp.port == 22` |
| 큰 패킷 | `greater 1500` | `frame.len > 1500` |

`tcp.analysis.*` 처럼 Wireshark가 **계산하는** 필드는 Capture Filter로 못 쓴다.

### 명령어

| 목적 | 명령 |
|---|---|
| 인터페이스 변수 | `IFACE=$(ip route get 대상IP \| awk '...')` (6-3절) |
| 인터페이스 목록 | `sudo tcpdump -D` · `sudo tshark -D` |
| 기본 캡처 | `sudo tcpdump -nn -i "$IFACE" 'host 192.168.80.200'` |
| MAC 포함 | `sudo tcpdump -nne -i "$IFACE" arp` |
| 저장 / 읽기 | `sudo tcpdump -nn -i "$IFACE" -w /tmp/x.pcap 'tcp port 8080'` / `tcpdump -nn -r /tmp/x.pcap` |
| 순환 저장 | `sudo tcpdump -i "$IFACE" -C 20 -W 3 -w /tmp/ring.pcap` |
| Hex 보기 | `tcpdump -nn -xx -c 1 -r /tmp/x.pcap` |
| TShark 캡처 | `sudo tshark -i "$IFACE" -f 'tcp port 8080' -Y 'http.request'` |
| TShark 필드 추출 | `tshark -r x.pcap -Y 'http.request' -T fields -e http.request.uri` |
| TShark 통계 | `tshark -r x.pcap -q -z conv,tcp` · `-z io,phs` |
| 파일 정보 · Hash | `capinfos x.pcapng` · `file x.pcapng` · `sha256sum x.pcapng` |
| LISTEN 소켓 | `ss -lntp` |
| TCP 상태 | `ss -tan '( sport = :8080 )'` · `ss -tan state time-wait` · `ss -tan state syn-recv` |
| Ephemeral 범위 · 기본 TTL | `sysctl net.ipv4.ip_local_port_range` · `sysctl net.ipv4.ip_default_ttl` |
| ARP 캐시 | `ip neigh show` · `sudo ip neigh del IP dev "$IFACE"` |
| 실습 차단 / 정리 | `sudo iptables -I INPUT -p tcp --dport 8081 -j DROP` / `sudo iptables -D ...` · `sudo iptables -S INPUT` |
| NIC 카운터 · Offloading | `ip -s link show "$IFACE"` · `sudo ethtool -k "$IFACE"` |
| Wireshark 권한 | `sudo dpkg-reconfigure wireshark-common` · `sudo usermod -aG wireshark "$USER"` · `getcap /usr/bin/dumpcap` |
| HTTP 상태코드만 | `curl -s -o /dev/null -w '%{http_code}\n' URL` |

## 19. 📄 한 장 요약

- 패킷 = **"실제로 지나간 것"**. 단, **캡처 지점**을 지난 것만, **암호화된 내용**은 못 봄 → 로그 · 메트릭 · 설정과 **같이**
- 캡처 전 **승인 · 최소 수집**, PCAP은 민감정보 → 공개 금지, 원본 보존 + **Hash**
- **어디서** 캡처했나: Host · Gateway · SPAN · TAP · 클라우드. NAT/VPN **안쪽 vs 바깥쪽**이 다르게 보임. Promiscuous만으로 남의 Unicast는 못 봄
- 읽는 순서: **Ethernet(MAC) → IPv4(IP, TTL) → TCP/UDP(Port) → App**
- ⭐ **Capture Filter = BPF, 저장 전 제한(`host`)** / **Display Filter = Wireshark, 저장 후 선택(`ip.addr ==`)**
- tcpdump: `-nn` · `-i "$IFACE"` · `-c` · `-e` · `-w` / `-r` · `-C -W`. Flag: `[S]` `[S.]` `[.]` `[P.]` `[F.]` `[R]`
- TShark: `-f`(BPF) + `-Y`(Display) + `-T fields -e` + `-z conv,tcp`
- Wireshark GUI는 **root로 실행 ❌**, dumpcap에만 권한. MobaXterm X11 캡처 시 `not port 22`
- ARP: Request Broadcast(opcode 1) / Reply Unicast(2). 같은 IP에 다른 MAC → 확인 필요(단정 ❌)
- IPv4: **TTL**(Linux 64 · Win 128), **Protocol**(1 ICMP · 6 TCP · 17 UDP · 50 ESP). ICMP 8/0 ping, 3/3 Port Unreachable, 3/4 Frag Needed, 11 Time Exceeded
- TCP: **SYN → SYN-ACK → ACK**, ack = 상대 ISN + 1. 상태: LISTEN · SYN-RECV · ESTAB · **CLOSE-WAIT(앱 버그)** · **TIME-WAIT(먼저 닫은 쪽, 정상)**
- ⭐ **닫힌 포트 = RST(커널, 즉시)**, **DROP = SYN 재전송 → Timeout**, **REJECT = ICMP Unreachable(즉시)**
- MSS 1460, Window Scale, 4-Tuple, Ephemeral Port. TTL · Window · MSS 조합 → OS 추정(7장)
- 재전송 · Zero Window 표시는 **캡처 손실 · Offloading 착시** 가능 → 교차 확인
- UDP 8B, 닫힌 포트엔 ICMP. DNS: Transaction ID 짝, **NXDOMAIN(3)** 급증 주의, 큰 응답은 TCP 53
- HTTP 404 = 연결 성공 후 앱 오류. Follow TCP Stream = 평문 다 보임. TLS 1.3은 **인증서도 암호화**, SNI · IP · 크기 · 타이밍은 보임
- Scan: 한 Source → 여러 Port SYN. SYN Scan 열린 포트 = SYN/SYN-ACK/RST, Connect = ACK까지
- **Baseline** 없이 이상 판단 ❌. Statistics(Conversations · Flow Graph), Expert Info는 **시작점**
- 장애 분석: **현상 정의 → 위치 → 필터 → 테스트 1번 → 분류 → 교차 확인 → 관찰/해석/검증 기록**

## 📎 강의 자료 6장 체크 포인트

- [ ] 실습 환경 (Kali · Ubuntu · VMnet8 · IFACE · 웹서버)
- [ ] 캡처 필요성 · 합법성 · 캡처 위치 · Promiscuous · PCAP/PCAPNG
- [ ] Wireshark 설치 · 권한 · X11 Forwarding · 화면 구성
- [ ] Capture Filter vs Display Filter
- [ ] tcpdump · TShark 사용법
- [ ] 캡슐화 · Ethernet · ARP (실습)
- [ ] IPv4 · ICMP (실습)
- [ ] TCP Header · Flag · Option · Hex 읽기 (실습)
- [ ] TCP 상태 · Handshake · 종료 · RST · 닫힌 포트/DROP/REJECT (실습)
- [ ] Sequence · Window · Host 특성 · 재전송
- [ ] UDP · DNS · HTTP · Follow TCP Stream · TLS (실습)
- [ ] Scan 패킷 · 정상/이상 · 반복 SYN/RST · HTTP 오류
- [ ] Statistics · Expert Info · Offloading · 여러 지점 비교
- [ ] 장애 분석 절차 · 캡처 파일 보고

## 20. 배운 점 / 경력기술서용 메모

**배운 점**

- 4장(WAN엔 ESP, LAN엔 평문) · 5장(Serial 구간엔 UDP 1194만) 에서 "캡처 위치에 따라 보이는 게 다르다"를 이미 봤는데, 이 장에서 그걸 **원칙**으로 정리했다.
- 닫힌 포트 / DROP / REJECT가 패킷 모양으로 완전히 구분된다는 게 인상적. 장애 났을 때 "연결 안 됨" 하나로 뭉뚱그리지 않고 RST인지 Timeout인지부터 보면 원인이 반으로 줄어든다.
- MobaXterm 세션 설정의 X11-Forwarding 체크박스가 뭔지 이제 안다.
- 📝 실습 후 채우기:

**경력기술서용 메모 (내 역할 / 결과 / 수치)**

- 📝 실습 후 채우기: (예: tcpdump · TShark · Wireshark로 TCP Handshake · 종료 · RST 패턴 분석, 닫힌 포트/DROP/REJECT 3종 차이를 패킷으로 재현 · 문서화, Client/Server 동시 캡처로 장애 구간 판별 절차 정리)
