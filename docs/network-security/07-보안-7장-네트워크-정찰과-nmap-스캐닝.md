# 📕 [네트워크 보안 · 강의 7장] 네트워크 정찰과 Nmap 스캐닝 — 공부 노트

> ⚠️ **과목 구분**: 2026-11월 시작한 "네트워크 보안" 과목의 **7장**입니다. 6장에서 패킷을 **읽는** 법을 배웠다면, 이번 장은 직접 Probe를 **보내서** 어떤 Host · Port · Service가 열려 있는지 확인합니다.
>
> 강의 자료 7장을 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 원문을 옮기지 않고, 비유 · 비교표 위주로 정리했습니다. 💡 표시는 앞 장과 내 실습 환경(Kali · Ubuntu-SVR)을 연결한 부분입니다.
>
> 🚨 **이 장의 모든 스캔은 내가 소유했거나 명시적으로 승인받은 격리 Lab만 대상으로 한다.** 학원 · 회사 공용망, 다른 수강생 VM, 인터넷 임의 주소, 클라우드 Public IP는 허가 없이 스캔하지 않는다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-05 |
| 🗂️ 분류 | Network Security |
| 🛠️ 사용 기술 | Nmap 7.95 (Host Discovery · TCP Connect/SYN · UDP · -sV · -O · NSE · Timing · -oA) · tcpdump · ss · journalctl · UFW/iptables · Docker · Metasploitable2 · OWASP Juice Shop |
| ✍️ 한 줄 요약 | 정찰은 **"무엇이 존재하고 어디까지 노출됐나"** 를 확인하는 단계다. Nmap 결과는 **"이 Source, 이 경로에서 본 상태"** 이고 Version · OS는 **추정**이다. Open Port ≠ 취약점. 결과는 **ss · 로그 · 패킷으로 교차 검증**하고 사실과 판단을 나눠 기록한다 |
| 🔗 강의 자료 | [Notion · 7장](https://narrow-theater-918.notion.site/7-Nmap-730b92d6e7ac823e8c7481c9c3db0ffd) |
| 🔗 함께 보기 | [06-보안-6장-wireshark와-tcpdump-패킷-분석.md](./06-보안-6장-wireshark와-tcpdump-패킷-분석.md) (TCP Flag · RST · DROP/REJECT · Scan 패킷) · [00-용어집.md](./00-용어집.md) 9절 · [02-보안-2장-ubuntu-linux-기초.md](./02-보안-2장-ubuntu-linux-기초.md) (ss · journalctl) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 새로 맡은 건물의 **보안 점검**이다. 먼저 **허가증**(승인 범위)을 받고, 어떤 방에 사람이 있는지(Host Discovery), 각 방의 어떤 문이 열려 있는지(Port Scan), 문 뒤에 뭐가 있는지(Service · Version)를 확인한다. 문이 열려 있다고 바로 "도둑 든다"는 건 아니지만(Open ≠ 취약), **필요 없는 문은 닫고, 낡은 자물쇠는 바꿔야** 한다. 그리고 "경비실에서 본 것"과 "건물 밖에서 본 것"이 다를 수 있다(관찰 위치).

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 7(Port 상태) → 14(문제)
- 🔬 **2회독**: 6(Nmap 옵션 전체) → 8~11(실습 1~5) → 12(실습 6 미션) → 13
- 📖 단어가 막히면 맨 아래 **[📖 이 장 용어 사전](#-이-장-용어-사전)** 또는 [00-용어집.md](./00-용어집.md) 9절
- 💡 6장에서 "Scan 패킷이 어떻게 보이나"를 봤다면, 이번엔 그걸 **직접 만드는 쪽**이다

## 📑 목차

1. [정찰이란 무엇인가](#-1-정찰이란-무엇인가)
2. [Passive vs Active Reconnaissance](#-2-passive-vs-active-reconnaissance)
3. [허가와 안전한 Scan 원칙](#-3-허가와-안전한-scan-원칙)
4. [Host · Port · Service · Socket](#-4-host--port--service--socket)
5. [TCP · UDP Scan의 원리와 Port 상태](#-5-tcp--udp-scan의-원리와-port-상태)
6. [Nmap 옵션 총정리](#-6-nmap-옵션-총정리)
7. [실습 환경 준비](#-7-실습-환경-준비)
8. [실습 1: Scope 확인과 Host Discovery](#-8-실습-1-scope-확인과-host-discovery)
9. [실습 2 · 3: TCP Connect vs SYN, UDP Scan](#-9-실습-2--3-tcp-connect-vs-syn-udp-scan)
10. [실습 4: Service · Version · OS 교차 검증](#-10-실습-4-service--version--os-교차-검증)
11. [실습 5: Host Firewall 적용 전후 비교](#-11-실습-5-host-firewall-적용-전후-비교)
12. [실습 6: 취약 실습 환경 정찰 미션](#-12-실습-6-취약-실습-환경-정찰-미션)
13. [결과 기록 · 보고 원칙](#-13-결과-기록--보고-원칙)
- [📖 이 장 용어 사전](#-이-장-용어-사전)
14. [자기 점검 문제](#14--자기-점검-문제)
15. [명령어 치트시트](#15-명령어-치트시트)
16. [한 장 요약](#16--한-장-요약)

## 🎯 학습 목표 체크리스트

- [ ] 정찰(자산 · 노출 식별)과 취약점 진단의 차이를 말할 수 있다
- [ ] Passive와 Active Reconnaissance의 장단점을 비교할 수 있다
- [ ] 스캔 전 **승인 · Scope 검증(`-sL -n`)** 을 습관으로 한다
- [ ] Host Discovery(`-sn` · `-PR` · `-PE` · `-PS` · `-PA`)와 `-Pn` 의 의미를 구분할 수 있다
- [ ] **Connect Scan(`-sT`) vs SYN Scan(`-sS`)** 의 패킷 · 권한 · 로그 차이를 설명할 수 있다
- [ ] open · closed · filtered · open|filtered를 **`--reason`** 과 함께 해석할 수 있다
- [ ] UDP Scan이 느리고 open|filtered가 많은 이유를 설명할 수 있다
- [ ] `-sV` · `-O` 결과가 **추정**임을 알고 Target 내부 정보로 교차 검증할 수 있다
- [ ] `-oA` 로 저장하고 `diff -u` 로 변경 전후를 비교할 수 있다
- [ ] Docker가 UFW를 우회해 Port를 노출하는 함정을 설명할 수 있다

---

## 🟢 1. 정찰이란 무엇인가

**Network 정찰(Reconnaissance)** = 대상 환경 정보를 체계적으로 모으는 과정. **공격자만 하는 게 아니다.** 보안 담당자도 승인된 범위에서 **같은 방법**으로 자산 현황 · 방화벽 정책 · 노출 상태를 검증한다. 차이는 기술이 아니라 **권한 · 범위 · 목적 · 결과 처리**.

정찰로 답하려는 질문:

- 지금 살아 있는 Host는?
- 각 Host에서 접근 가능한 TCP · UDP Port는?
- Port 뒤에서 **실제로** 도는 Service는?
- Service Version · 설정이 **자산대장과 일치**하나?
- 방화벽이 **의도한 트래픽만** 허용하나?
- **승인 안 된** 장비 · Service가 있나?
- 지난 점검 이후 **변경**됐나?

### 공격 표면 (Attack Surface)

외부나 다른 보안 영역에서 **접근할 수 있는** 자산 · 인터페이스 · Service · 기능의 집합.

⚠️ **Port가 열렸다 ≠ 취약하다.** 다만 아래 조건이면 위험이 된다: 불필요한 Service, 오래된 Version, 기본 계정 · 약한 인증, 잘못된 접근제어, 암호화 안 된 프로토콜, 취약한 앱. → **Scan은 공격 표면을 찾는 시작점이지 취약점 확정이 아니다.**

### 자산 식별 vs 취약점 진단 ⭐

| | 자산 · Service 식별 (**7장**) | 취약점 진단 (**8장**) |
|---|---|---|
| 질문 | 무엇이 존재하고 노출됐나 | 어떤 취약점 · 위험이 있나 |
| 결과 | IP · Host · Port · Service · Version | CVE · 설정 오류 · 영향도 · 조치 |
| 검증 수준 | 네트워크 관찰 중심 | Version · 설정 · Patch · 재현 검증 |

> 💡 DevOps 관점: 클라우드에선 보안 그룹 · 로드밸런서 설정을 바꾼 뒤 **"실제로 뭐가 열렸나"를 밖에서 확인**하는 게 이 장의 내용이다. 설정 파일만 보고 "막았다"고 믿지 않는다(11 · 12절 Docker 함정).

---

## 🟢 2. Passive vs Active Reconnaissance

| | **Passive** | **Active** |
|---|---|---|
| 방법 | 대상에 Probe **안 보냄**. 기존 정보 · 트래픽 분석 | 대상에 패킷을 **직접 보내고** 응답 관찰 |
| 예시 | DNS · IPAM 조회, DHCP Lease, 스위치 MAC 테이블, 방화벽 · 프록시 로그, NetFlow · **VPC Flow Logs**, 기존 PCAP, 자산관리 DB, `tcpdump` 로 듣기만 | ICMP Echo, ARP Request, TCP SYN, TCP Connect, UDP Probe, Banner 요청 |
| 장점 | 운영 영향 작음, 흔적 없음 | **현재** 상태를 확실히 확인 |
| 단점 | 자료가 오래됐거나, **통신 안 하는 Host는 못 찾음** | 대상 · 네트워크에 **로그 · 부하** |

**두 방식을 같이 쓰면** 찾을 수 있는 것:

- 자산대장엔 있는데 **응답 안 하는** Host
- 네트워크엔 있는데 **자산대장에 없는** Host (Shadow IT)
- **승인 목록에 없는** Port
- 변경관리 없이 추가된 Service
- 방화벽 정책 vs **실제 노출** 차이

> 🍼 Passive = 건물 출입 기록부 · CCTV 녹화본 보기 (조용하지만 기록이 없는 방은 모름). Active = 직접 방마다 노크하기 (확실하지만 노크 소리가 남음).

---

## 🟢 3. 허가와 안전한 Scan 원칙

### 3-1. 명시적 승인 (문서로!)

승인한 책임자 · **Scanner Source 주소** · **Target IP/Network** · 허용 Port · Scan 방식 · **시작/종료 시간** · 예상 Packet Rate · **제외 장비** · 장애 시 중단 기준 · 결과 저장/폐기 방법

### 3-2. Scope를 먼저 검증 ⭐

CIDR **한 글자** 차이로 대상 수가 확 달라진다.

| CIDR | 주소 수 |
|---|---|
| /32 | 1 |
| /28 | 16 |
| /24 | 256 |
| /16 | 65,536 |
| /8 | 16,777,216 |

→ 실행 전에 **List Scan(`nmap -sL -n`)** 으로 대상 목록과 개수 확인 (6-1절)

### 3-3. 운영 영향 최소화

작은 범위 · 제한된 Port부터, 업무 Peak Time 피하기, **Legacy · OT · IoT 장비는 별도 취급**(약한 장비는 스캔에 멈추기도 함), Version 탐지 강도 · Timing은 **단계적으로**, 불필요한 NSE Script 금지, Scanner CPU · 대역폭 · Target 로그 모니터링, 이상하면 **즉시 중단**

### 3-4. 결과 보호

Scan 결과엔 내부 IP · Hostname · Version · 방화벽 정책이 들어 있다 → **공격자에게 지도**가 된다. 접근권한 · 보관기간 · 공유 범위 제한.

> 💡 **이 위키에도 실제 학원망 스캔 결과는 올리지 않는다.** 실습 예시 주소(192.168.80.x Lab)만.

---

## 🟢 4. Host · Port · Service · Socket

- **Host**: 하나 이상의 IP를 쓰는 장치. 한 장비에 IP가 여러 개일 수 있어서 **IP 하나 ≠ 물리 장비 하나**
- **Port**: TCP · UDP 각각 0~65535. 서버 프로세스는 특정 IP:Port에 **Bind**해서 기다림

| Port | 일반적인 Service |
|---|---|
| TCP 22 | SSH |
| TCP 53 / UDP 53 | DNS (Zone Transfer · 큰 응답) / DNS 일반 질의 |
| TCP 80 / 443 | HTTP / HTTPS |
| UDP 123 | NTP |
| UDP 161 | SNMP |
| TCP 3306 / 5432 | MySQL / PostgreSQL |

⚠️ **Port 번호만으로 Service를 확정할 수 없다.** HTTP를 8080에서 돌릴 수도, 다른 프로그램이 22를 쓸 수도 있다 (10절에서 직접 확인).

- **Socket**: 프로토콜 + Local IP + Local Port + 상태. 서버에서 `sudo ss -lntup` (l=Listening, n=숫자, t=TCP, u=UDP, p=Process)

### 📝 Port 번호 범위 — 수업 필기 정리 ⭐

> 수업 시간 판서 + 하나씩 설명.

```text
0 ~ 65535      : TCP · UDP Port 번호 전체 범위
1 ~ 65534      : (수업 필기) 실제로 쓰는 범위
1 ~ 1023       : Well Known Port   — 대표 서비스용, root(관리자)만 열 수 있음
1024 ~ 49151   : Registered Port   — 등록된 소프트웨어가 쓰는 포트
49152 ~ 65534  : Dynamic / Ephemeral Port — 클라이언트가 접속할 때 임시로 쓰는 포트
```

> 🍼 Port = 아파트(IP 주소) 안의 **호수**. 1~1023호는 관리사무소 · 경비실 같은 **공용 시설**(정해진 용도, 관리자만 배정), 1024~49151호는 **입점 상가**(이름 등록된 가게), 49152호 이후는 **방문객용 임시 주차칸**(손님이 올 때마다 빈 칸 아무거나).

**① 0 ~ 65535 — 전체 범위**

- TCP · UDP 헤더의 Port 필드가 **16bit**라서 2¹⁶ = 65,536개 (0~65535)
- TCP 22와 UDP 22는 **별개** (TCP · UDP가 각각 65,536개씩)

**② 1 ~ 65534 — 실제 사용 범위 (필기)**

- **Port 0은 예약**돼 있어서 서비스 포트로 안 쓴다. 프로그램이 "0번에 Bind"하면 OS가 **빈 포트를 자동으로 골라 주는** 의미로 쓰임
- 🔬 보충: 65535도 규격상 쓸 수 있는 번호라 IANA 표준 범위는 **1~65535**로 표기하는 경우가 많다. 필기의 65534와 헷갈리면 "0은 안 씀, 끝까지 거의 다 씀"으로 기억

**③ 1 ~ 1023 — Well Known Port (잘 알려진 포트)**

IANA가 대표 서비스에 미리 배정한 번호. Linux에선 **1024 미만 포트를 열려면 root 권한**이 필요하다(특권 포트, Privileged Port) → 일반 사용자가 아무 프로그램으로 "가짜 SSH(22)"를 띄우지 못하게 하려는 보호 장치.

| Port | Service | 설명 | 보안 메모 |
|---|---|---|---|
| **TCP 22** | **SSH** | 암호화된 원격 접속 · 파일 전송(scp/sftp) | 오늘 MobaXterm으로 접속한 그 포트. 키 인증 권장 |
| **TCP 23** | **Telnet** | 옛날 원격 접속 | ⚠️ **평문** — ID · 비밀번호가 그대로 보임 (2장 실습). SSH로 대체 |
| **TCP/UDP 53** | **DNS** | 도메인 → IP 변환. 일반 질의는 **UDP**, 큰 응답 · Zone Transfer는 **TCP** | 6장 13-2절 |
| **TCP 80** | **HTTP** | 웹 (평문) | 6장에서 Follow TCP Stream으로 내용 다 보임 |
| **TCP 110** | **POP3** | 메일 **받기** (서버에서 내려받고 보통 삭제) | 평문. 암호화 버전은 POP3S 995 |
| **TCP 143** | **IMAP** | 메일 **받기** (서버에 두고 여러 기기에서 동기화) | 평문. 암호화 버전은 IMAPS 993 |
| **TCP 443** | **HTTPS** | 웹 + TLS (3장) | 요즘 웹의 기본 |
| (참고) TCP 21 / 25 | FTP / SMTP | 파일 전송 / 메일 **보내기** | 평문 (7장 미션의 Metasploitable2에 다 열려 있었음) |

> ⚠️ "1024 미만 = root만" 은 Linux의 기본 동작이다. 요즘은 `CAP_NET_BIND_SERVICE` 권한이나 `net.ipv4.ip_unprivileged_port_start` 설정으로 일반 사용자에게 허용하기도 한다. 그래서 웹 개발 테스트 서버는 root 없이 쓰려고 **8080 · 8000 · 3000** 같은 1024 이상을 많이 쓴다 (7장 실습의 Python 8080, Juice Shop 3000).

**④ 1024 ~ 49151 — Registered Port (등록된 포트)**

특정 소프트웨어 회사 · 프로젝트가 IANA에 **"우리 이 번호 쓸게요"** 하고 등록한 번호. root가 아니어도 열 수 있다.

| Port | Service | 설명 |
|---|---|---|
| **TCP 3306** | **MySQL / MariaDB** | 오픈소스 DB |
| **TCP 1521** | **Oracle DB** (Listener) | 기업용 상용 DB |
| (참고) TCP 5432 | PostgreSQL | 오픈소스 DB |
| (참고) TCP 3389 | RDP | Windows 원격 데스크톱 |
| (참고) TCP 8080 | HTTP 대체 | 테스트 · 프록시 · Tomcat |
| (참고) UDP 1194 | OpenVPN | 5장 |

> ⚠️ 7장 12절 미션처럼 **DB 포트(3306 · 1521 · 5432)가 외부에 열려 있으면** 그 자체로 위험 신호 → 접근 Source를 앱 서버로만 제한. 클라우드에선 보안 그룹으로 DB 포트를 인터넷에 절대 열지 않는다.

> 💡 "등록"은 **권장 약속**일 뿐 강제가 아니다. 그래서 7장에서 본 것처럼 **Port 번호만으로 Service를 확정할 수 없다** (8080에 Python이, 1524에 bindshell이 있었던 것처럼).

**⑤ 49152 ~ 65534 — Dynamic / Ephemeral Port (동적 · 임시 포트)**

**클라이언트**가 서버에 접속할 때 OS가 **출발지 포트로 임시로 골라 쓰는** 번호. 연결이 끝나면 반납.

```text
내 PC 192.168.80.100:51432  ──(SYN)──▶  서버 192.168.80.200:8080
         └ Ephemeral Port (OS가 자동 선택)        └ 서비스 Port (고정)
```

- curl을 할 때마다 출발지 포트가 바뀌는 이유 (6장 12-3절 **4-Tuple**)
- 서버가 응답할 땐 목적지가 이 임시 포트가 된다 → 방화벽에서 **"응답 트래픽"** 을 허용하려면 이 범위를 생각해야 함 (Stateful 방화벽은 자동 처리, AWS **NACL**처럼 Stateless면 1024~65535 Outbound 허용 필요)
- 🔬 실제 범위는 **OS마다 다르다**

| OS | 기본 Ephemeral 범위 |
|---|---|
| IANA 권장 | 49152 ~ 65535 |
| **Linux** | **32768 ~ 60999** (6장에서 `sysctl` 로 확인한 값) |
| Windows (Vista 이후) | 49152 ~ 65535 |

**확인 명령**

```bash
sysctl net.ipv4.ip_local_port_range           # Linux Ephemeral 범위 → 32768 60999
sysctl net.ipv4.ip_unprivileged_port_start    # 이 번호 미만은 특권 포트 → 1024
grep -wE '22|23|53|80|110|143|443|3306|1521' /etc/services   # 포트 번호 ↔ 서비스 이름 표 (Nmap SERVICE 열도 이런 표 기반)
sudo ss -lntup                                # 지금 내 서버가 실제로 열고 있는 포트
python3 -m http.server 80                     # 일반 사용자로 실행 → PermissionError (특권 포트 확인 실험)
```

### Bind 주소 ⭐

| Bind 주소 | 의미 |
|---|---|
| `127.0.0.1:8080` | **그 Host 안에서만** 접근 가능 |
| `10.10.10.20:8080` | 지정한 인터페이스 주소로만 |
| `0.0.0.0:8080` | **모든 IPv4 인터페이스**에서 수신 |
| `[::]:8080` | 모든 IPv6 (설정에 따라 IPv4도) |

> ⚠️ 프로세스가 Listening 중이어도 **방화벽이 막으면 원격에선 안 보인다.** 반대로 `0.0.0.0` 에 Bind하고 방화벽이 없으면 **전 세계에 열린다.**

> 💡 DevOps 실무 팁: 개발용 DB · 관리 페이지는 `127.0.0.1` 에만 Bind. Docker도 `-p 127.0.0.1:3000:3000` 처럼 (12절).

---

## 🟢 5. TCP · UDP Scan의 원리와 Port 상태

> 패킷 수준 상세는 6장 10 · 11 · 14절. 여기선 **결과 해석**에 필요한 것만.

### 5-1. TCP

| Port | Scanner → Target | Target → Scanner |
|---|---|---|
| **open** | SYN | **SYN-ACK** |
| **closed** | SYN | **RST** |
| **filtered** | SYN | **응답 없음** 또는 ICMP Unreachable (방화벽) |

### 5-2. UDP

- 3-Way Handshake 없음. 열린 Service도 **엉뚱한 Probe엔 대답 안 할** 수 있음
- **closed** = ICMP Port Unreachable 돌아옴
- 응답 없음 = "열려 있는데 대답 안 함" vs "방화벽이 막음" 구분 불가 → **`open|filtered`** 자주 나옴
- **느린 이유**: 응답 없으면 Timeout · 재전송 기다림 + 장비가 ICMP 오류를 **Rate Limit** (Linux `net.ipv4.icmp_ratelimit` 기본 1000ms) → 필요한 UDP Port만

### 5-3. Nmap Port 상태 6가지 ⭐⭐

| 상태 | 의미 |
|---|---|
| **open** | 앱이 TCP 연결 · UDP 요청을 받을 수 있음 |
| **closed** | Host는 응답하지만 그 Port에 Listening Service 없음 |
| **filtered** | Packet Filter 때문에 open/closed 판단 불가 |
| unfiltered | 접근은 되지만 이 Scan(ACK Scan 등)으로 open/closed 판단 불가 |
| **open\|filtered** | open인지 filtered인지 구분 불가 (UDP에서 흔함) |
| closed\|filtered | closed인지 filtered인지 구분 불가 (드묾) |

### 5-4. 결과는 **관찰 위치**에 따라 달라진다 ⭐

같은 서버도 **서버 자신 · 같은 LAN · 다른 VLAN · VPN Client · 인터넷**에서 결과가 다르다. Scan 결과 = **"이 Source와 이 경로에서 관찰한 접근 가능 상태"**. 서버 전체의 절대 상태로 해석하지 않는다. (6장 3절 "캡처 위치"와 같은 원칙)

### 5-5. Nmap이 틀릴 수 있는 이유

방화벽 · IDS/IPS, NAT · 로드밸런서, Port Knocking, Rate Limit, Service 응답 지연, Proxy · Reverse Proxy, Source별 접근정책 → **서버 설정 · 로그로 교차 검증** 필수

---

## 🔬 6. Nmap 옵션 총정리

**Nmap** = Host Discovery · Port Scan · Service/Version 탐지 · OS 추정 · Script 실행 · 결과 저장을 하는 네트워크 탐색 도구. 결과는 **Probe에 대한 응답을 해석한 것**(= 추정).

```bash
sudo apt install -y nmap      # Ubuntu (Kali엔 기본 설치)
nmap --version                # Version · NSE · Library 확인
nmap --help ; man nmap        # 옵션은 Version · 권한에 따라 동작이 다를 수 있음
```

**권한**: 일반 사용자 = TCP Connect Scan 가능. **SYN Scan · OS 탐지 · 일부 Discovery** = Raw Packet 필요 → `sudo`. 필요한 명령에만 sudo, **쉘 전체를 root로 바꾸지 않기**.

**문법**: `nmap [Scan방식] [Port범위] [탐지옵션] [출력옵션] Target`

```bash
sudo nmap -sS -p 22,80,443 -sV --reason -oA scans/server1 192.168.80.200
```

### 6-1. Target 지정 · Scope 검증

| 목적 | 예시 |
|---|---|
| 단일 / 여러 IP | `nmap 192.168.80.200` / `nmap 192.168.80.200 192.168.80.201` |
| CIDR | `192.168.80.0/24` |
| Octet 범위 | `192.168.80.200-210` |
| 파일에서 | `-iL targets.txt` |
| 제외 | `--exclude 192.168.80.1,192.168.80.2` / `--excludefile exclude.txt` (Gateway · Storage · 프린터 · 민감 장비) |
| ⭐ **List Scan** | `nmap -sL -n 192.168.80.192/28` → 패킷 안 보내고 **대상 목록만**. 마지막 줄 "N IP addresses" 가 승인 범위와 같은지 |

- `-n` = Reverse DNS 안 함. List Scan도 기본으론 DNS 질의가 나가니까 `-n` 붙이기 (DNS 문제와 Scan 분리, 시간 단축)
- 변수 쓸 때 비었는지 먼저: `LAB_TARGET=192.168.80.200; printf '%s\n' "$LAB_TARGET"; nmap -sL -n "$LAB_TARGET"`

### 6-2. Host Discovery

| 옵션 | 동작 | 메모 |
|---|---|---|
| **`-sn`** | Port Scan 없이 **Host Discovery만** | |
| `-PR` | **ARP** Ping | 같은 LAN에서 가장 확실. 라우터 못 넘음 |
| `-PE` | ICMP Echo | ICMP 막히면 살아 있어도 **Down 판정** |
| `-PS22,80,443` | TCP **SYN** Probe | |
| `-PA80,443` | TCP **ACK** Probe | 방화벽 정책 따라 SYN과 결과가 다를 수 있음 |
| `-PU53,161` | UDP Probe | |
| `-PE -PS... -PA...` | 여러 Probe 결합 | 발견률 ↑, 패킷 · 로그도 ↑ |
| `--disable-arp-ping` | ARP 끄기 | 실습에서 ICMP 차단 효과를 보려고 |

### 6-3. `-Pn` ⭐

**Host Discovery를 생략**하고 무조건 Up으로 간주해서 Port Scan.

- 쓸 때: Host가 Discovery Probe를 다 막을 때, 자산대장으로 존재를 이미 확인했을 때, 특정 Host Port만 검증할 때
- ⚠️ 네트워크 **전체**에 `-Pn` → 없는 주소마다 Port Timeout을 기다려서 **엄청 느려짐**
- ⚠️ **`-Pn` 은 방화벽 우회 기능이 아니다.** Discovery만 건너뛸 뿐

### 6-4. Scan 방식

| 옵션 | 동작 | 권한 | 로그 |
|---|---|---|---|
| **`-sT`** Connect | OS `connect()` 로 **3-Way Handshake 완료** 후 끊음 | 일반 사용자 | 앱 로그에 Scanner 주소 **남기 쉬움** |
| **`-sS`** SYN (Half-open) | SYN만 보내고 응답 보고 **RST로 끊음** | sudo | 앱 로그엔 안 남을 수 있음. 하지만 **방화벽 · IDS · 패킷 캡처엔 그대로 보임** → "안 보이는 Scan" ❌ |
| `-sU` | UDP | sudo | |
| `-sS -sU -p T:22,80,U:53,161` | TCP · UDP 같이 | sudo | |

옵션 없이 `nmap 대상` 만 쓰면 권한에 따라 방식이 바뀐다 → 교육 · 보고서에선 **`-sT` / `-sS` 명시**

### 6-5. Port 범위

| 옵션 | 범위 |
|---|---|
| (기본) | 자주 쓰는 TCP 상위 1000개 |
| `-p 22,80,443` / `-p 1-1024` | 지정 / 연속 |
| **`-p-`** | **TCP 1~65535 전부** (Lab · 승인된 점검에서) |
| `-F` | 기본보다 적은 상위 Port (빠르지만 **비표준 Port Service 놓침**) |
| `--top-ports 100` | 빈도 상위 100 |

### 6-6. 탐지 옵션

| 옵션 | 기능 | 주의 |
|---|---|---|
| **`-sV`** | Service · Version 탐지 (Probe 응답 패턴) | **Banner 기반 추정**. 배포판 Patch 수준과 다를 수 있음 |
| `--version-light` / (기본 7) / `--version-all` / `--version-intensity 0~9` | 강도 2 / 7 / 9 / 지정 | 강할수록 Probe · 시간 ↑ |
| **`-O`** | OS 추정 (TCP/IP Stack 특성) | **Open + Closed Port가 같이 있어야** 정확. 방화벽 · NAT · 가상화로 오차. `--osscan-limit` = 조건 맞는 Host만 |
| `--traceroute` | 경로 확인 | |
| `-A` | `-O` + `-sV` + `-sC` + `--traceroute` 한 번에 | "공격"이라는 뜻은 아니지만 Probe · 로그 **많음** → 개별 옵션으로 명시하는 게 좋음 |
| **`-sC`** | NSE **default** 카테고리 Script | Script는 SYN보다 **앱과 더 깊게 통신**. 이름 · 카테고리 · 영향 확인 후 |
| `--script 'http-title,ftp-anon'` | 지정 Script | `nmap --script-help 이름` 으로 먼저 확인 |

> 💡 6장 12-4절 "TTL · Window · MSS 조합 → OS 추정"이 바로 `-O` 의 원리다.

### 6-7. Timing

| 옵션 | 이름 | 특징 |
|---|---|---|
| `-T0` / `-T1` | Paranoid / Sneaky | 매우 느림 |
| `-T2` | Polite | 부하 줄이기 |
| **`-T3`** | Normal | **기본값** |
| `-T4` | Aggressive | 안정적인 빠른 망에서 빠르게 (Lab) |
| `-T5` | Insane | 매우 빠름, **손실 · 오탐 ↑** |

⚠️ **빠를수록 정확한 게 아니다.** 손실 · Rate Limit 환경에서 너무 빠르면 응답을 놓쳐 **filtered로 잘못 판단**하거나 Target에 부하

### 6-8. 출력 제어 · 저장

| 옵션 | 기능 |
|---|---|
| **`--reason`** | **판단 근거** 표시 (`syn-ack`, `reset`, `no-response`, `arp-response`, `conn-refused`, `port-unreach`, `udp-response`) |
| `-v` / `-d` | 진행 정보 / Debug (매우 많음) |
| `--open` | open(가능성 있는) Port만 표시 |
| `-oN` (.nmap) | 사람이 읽는 형식. **`diff` 비교용** |
| `-oX` (.xml) | 프로그램 처리 · 자산 DB · 리포트 변환 |
| `-oG` (.gnmap) | grep용. 신규 자동화는 XML 우선 |
| **`-oA`** | 위 3개 다 (실습 기본) |

```bash
nmap -sT -sV -p 22,80,443,8080 -oA "scans/server1-$(date +%Y%m%d-%H%M%S)" 192.168.80.200   # 시각 넣어서 덮어쓰기 방지
```

### 6-9. 결과 비교 · Baseline

변경 전후 비교할 땐 **Source IP · Target · Port 범위 · Scan 방식 · -sV 설정 · Timing을 같게** 유지하고 `diff -u` (실행 시각 · 통계 줄도 차이로 나오니 Port 줄 중심으로)

| Host | 허용 Port | Service | 접근 Source |
|---|---|---|---|
| web01 | TCP 22 | SSH | 관리망 |
| web01 | TCP 80 / 443 | HTTP / HTTPS | 사용자망 |

→ Scan 결과 vs Baseline 차이를 **변경관리 기록**과 비교

---

## 🔬 7. 실습 환경 준비

| VM | 인터페이스 | IP | 역할 |
|---|---|---|---|
| **Kali** | eth0 | 192.168.80.100/24 | **Scanner** (nmap · curl · tcpdump) |
| **Ubuntu Server 24.04** | ens33 | 192.168.80.200/24 | **Target** (SSH · nginx · Test Service) |

- 둘 다 **VMnet8**. `.1`(VMware Host 어댑터) · `.2`(NAT GW)는 **Scan 대상 제외**
- ⚠️ 같은 VMnet8에 다른 수강생 VM이 있을 수 있으니 **CIDR 전체 스캔 금지**. 승인 대상은 **192.168.80.200 한 대**
- 역할 혼동 주의: **Ubuntu = 맞는 쪽(Target)**, **Kali = 보내는 쪽(Scanner)**

> 💡 **내 환경 메모**: 6장과 같은 192.168.80.x 기준. Ubuntu-SVR이 다른 대역이면 netplan으로 맞추거나 명령의 IP를 바꾼다.

```bash
# Kali
mkdir -p ~/nmap-lab/scans && cd ~/nmap-lab
echo '192.168.80.200' > targets.txt

# Ubuntu: 서비스 준비
sudo apt install -y openssh-server nginx
sudo systemctl enable --now ssh nginx
sudo ufw status                              # inactive로 시작 (11절에서 켬). 이미 active면 기존 Rule 기록
# Terminal 2: TCP 8080 테스트 웹서버
mkdir -p ~/scan-web && cd ~/scan-web && printf 'Nmap service detection lab\n' > index.html
python3 -m http.server 8080 --bind 0.0.0.0
# Terminal 3: UDP 9999 리스너 (9절)
nc -u -l 9999

# Ubuntu: Listening 확인 + 내부 테스트
sudo ss -lntup                               # 22 · 80 · 8080 tcp, 9999 udp, 127.0.0.53:53 udp
curl -I http://127.0.0.1/ ; curl -I http://127.0.0.1:8080/
```

> ⚠️ **내부에서 응답 안 하면 Scan 전에 Service부터 고친다.** 그래야 Nmap 결과를 해석할 수 있다.

UDP 53이 **`127.0.0.53` 에만 Bind**(systemd-resolved)된 것 기억 → 원격 Scan에선 closed로 나옴

---

## 🔬 8. 실습 1: Scope 확인과 Host Discovery

### 8-1. Passive로 후보 만들기 (Kali, 패킷 안 보냄)

```bash
ip neigh show dev eth0                                    # 최근 통신한 이웃
sudo timeout 60 tcpdump -ni eth0 'arp or port 67 or port 68 or port 5353'   # 듣기만
```

Ubuntu가 내보내는 ARP · DHCP · mDNS Broadcast로 후보(192.168.80.200)를 모으고 → 자산대장과 비교 → Active로 확인

### 8-2. List Scan으로 Scope 확인

```bash
nmap -sL -n -iL targets.txt                         # "1 IP address (0 hosts up)" ← 패킷 안 보내니 0 up이 정상
nmap -sL -n 192.168.80.192/28 | tail -n 1           # 16 IP addresses
nmap -sL -n 192.168.80.0/24  | tail -n 1            # 256 IP addresses  ← 실제 Scan은 안 함!
```

### 8-3. Host Discovery

```bash
sudo nmap -sn -n --reason 192.168.80.200
# Host is up, received arp-response (0.00030s latency).
# MAC Address: 00:0C:29:AB:CD:EF (VMware)
```

- 같은 LAN이라 **ARP**로 판단 (`received arp-response`). MAC 줄은 같은 Broadcast Domain일 때만
- Kali `ip neigh show 192.168.80.200` 의 MAC == Ubuntu `ip -br link show ens33` 의 MAC 인지 확인

### 8-4. ICMP 차단하면? ⭐

```bash
# Ubuntu: Echo Request만 임시 차단
sudo iptables -I INPUT -p icmp --icmp-type echo-request -j DROP

# Kali: ARP 끄고 ICMP로만
sudo nmap -sn -n -PE --disable-arp-ping --reason 192.168.80.200
#  → Host seems down ... try -Pn   (0 hosts up)
# TCP SYN Probe로
sudo nmap -sn -n -PS22,80 --disable-arp-ping --reason 192.168.80.200
#  → Host is up, received reset ttl 64

# Ubuntu: 원복
sudo iptables -D INPUT -p icmp --icmp-type echo-request -j DROP
```

→ **ICMP 하나 막았다고 살아 있는 Host가 Down으로 보인다.** 같은 LAN에선 ARP가 이걸 가려 줌. `received reset` = SYN에 RST가 왔다 = Host 존재 증거로 충분

```bash
sudo nmap -sn -n -iL targets.txt -oA scans/01-discovery    # .nmap .gnmap .xml 생성
```

---

## 🔬 9. 실습 2 · 3: TCP Connect vs SYN, UDP Scan

### 9-1. Connect Scan (일반 사용자)

```bash
nmap -sT -n --reason -p 22,80,443,8080 192.168.80.200
```

```text
PORT     STATE  SERVICE    REASON
22/tcp   open   ssh        syn-ack
80/tcp   open   http       syn-ack
443/tcp  closed https      conn-refused
8080/tcp open   http-proxy syn-ack
```

- **443**: Listening 프로세스 없음 → **커널이 RST** → Connect Scan은 `conn-refused` 로 표시 (6장 11-2절)
- **8080 http-proxy**는 Port 번호로 붙인 **이름일 뿐**, 실제 Service 아님 (10절에서 확인)

```bash
# Ubuntu: SSH 로그에 Scanner 흔적
sudo journalctl -u ssh --since '2 minutes ago' --no-pager
#  sshd[...]: Connection closed by 192.168.80.100 port 48716 [preauth]
```

### 9-2. SYN Scan (sudo)

```bash
sudo nmap -sS -n --reason -p 22,80,443,8080 192.168.80.200
```

| 비교 | `-sT` | `-sS` |
|---|---|---|
| 권한 | 일반 사용자 | **sudo** |
| closed 근거 | `conn-refused` | `reset ttl 64` |
| TTL 표시 | 없음 | 있음 (Linux 64) |
| SSH 로그 | **남음** | 보통 안 남음 |

### 9-3. 패킷으로 비교 ⭐ (6장 14절의 실제 버전)

```bash
# Ubuntu
sudo tcpdump -ni ens33 'host 192.168.80.100 and tcp and (port 22 or port 443)'
# Kali
sudo nmap -sS -n -p 22,443 192.168.80.200
nmap -sT -n -p 22 192.168.80.200
```

```text
[SYN Scan]
.100.61842 > .200.22:  Flags [S],  seq 2104567301, win 1024, options [mss 1460], length 0
.100.61842 > .200.443: Flags [S],  seq 2104567301, win 1024, options [mss 1460], length 0
.200.22  > .100.61842: Flags [S.], ...
.200.443 > .100.61842: Flags [R.], ...           ← 443 closed
.100.61842 > .200.22:  Flags [R],  ...           ← Kali 커널이 RST (Handshake 미완성)

[Connect Scan]
.100.48716 > .200.22: Flags [S],  ... win 64240, options [mss 1460,sackOK,TS ...,nop,wscale 7]
.200.22 > .100.48716: Flags [S.], ...
.100.48716 > .200.22: Flags [.],  ack 1           ← Handshake 완성
.100.48716 > .200.22: Flags [R.], seq 1, ack 1    ← 그다음 끊음
```

- 🔬 **Nmap SYN Probe의 특징**: `win 1024`, 옵션은 `mss 1460` 만, **같은 Source Port 재사용** → 일반 OS 연결(`win 64240` + SACK · TS · wscale)과 확 다름 → IDS가 알아보는 단서
- `-sS -p- -T3` 로 전체 TCP 65535 Port도 Lab에선 **약 3초**

> 💡 **Log가 없다 ≠ 탐지 안 됨.** SYN Scan은 앱 로그엔 안 남아도 방화벽 · IDS · tcpdump엔 다 보인다.

### 9-4. UDP Scan

```bash
sudo nmap -sU -n --reason -p 53,161,9999 192.168.80.200
```

```text
53/udp   closed        domain  port-unreach ttl 64     ← 127.0.0.53에만 Bind라 외부에선 closed
161/udp  closed        snmp    port-unreach ttl 64
9999/udp open|filtered unknown no-response            ← 실제론 열려 있지만 nc가 빈 Probe에 대답 안 함
```

```bash
# open|filtered 직접 확인 (Kali)
echo 'udp-check' | nc -u -w1 192.168.80.200 9999      # Ubuntu Terminal 3에 udp-check 출력되면 진짜 open
# 패킷 (Ubuntu)
sudo tcpdump -ni ens33 'host 192.168.80.100 and (udp or icmp)'
#  ICMP 192.168.80.200 udp port 53 unreachable
```

- **`-sV` 를 같이 쓰면** 프로토콜별 Probe를 보내서 open|filtered를 더 잘 구분
- **TCP 53 ≠ UDP 53** (별개의 Socket · 정책)
- 🔬 속도 비교: TCP 65535개 ≈ 3초 vs **UDP 200개 ≈ 190초** ← `sysctl net.ipv4.icmp_ratelimit` (1000ms) 때문에 Nmap이 속도를 늦춤

> ⚠️ **open|filtered를 open으로 단정 ❌.** 프로토콜 Probe나 서버 쪽 확인으로 검증.

---

## 🔬 10. 실습 4: Service · Version · OS 교차 검증

### 10-1. Version Detection

```bash
sudo nmap -sS -sV -n --reason -p 22,80,8080 -oA scans/03-services 192.168.80.200
```

```text
22/tcp   open  ssh   OpenSSH 9.6p1 Ubuntu 3ubuntu13.5 (Ubuntu Linux; protocol 2.0)
80/tcp   open  http  nginx 1.24.0 (Ubuntu)
8080/tcp open  http  SimpleHTTPServer 0.6 (Python 3.12.3)     ← 9절의 "http-proxy"가 사실은 Python 웹서버!
```

→ **Port 이름(SERVICE 열)만 보고 Service를 판단하지 않는다**

### 10-2. Target 내부 정보로 교차 검증 ⭐

```bash
# Ubuntu
ssh -V ; nginx -v ; python3 --version
dpkg -l openssh-server nginx | tail -n 2
```

| 항목 | Nmap 추정 | Ubuntu 실제 | 판단 |
|---|---|---|---|
| TCP 22 | OpenSSH 9.6p1 Ubuntu 3ubuntu13.5 | 1:9.6p1-3ubuntu13.5 | 일치 |
| TCP 80 | nginx 1.24.0 (Ubuntu) | **1.24.0-2ubuntu7.1** | Upstream Version은 일치, **배포판 Revision은 Banner에 없음** |
| TCP 8080 | SimpleHTTPServer 0.6 (Python 3.12.3) | Python 3.12.3 | 일치. **승인 기준에 없는 Test Service** |

> 🍼 Banner = 가게 간판. "nginx 1.24.0" 간판만 보고는 그 가게가 **최근 보수 공사(배포판 보안 패치 2ubuntu7.1)를 했는지** 알 수 없다. 그래서 간판 Version만으로 "취약하다" 판정 ❌ → **8장**에서 다룸

### 10-3. OS Detection

```bash
sudo nmap -O -n -p 22,80,443 192.168.80.200      # open(22,80) + closed(443) 같이 있어야 정확도 ↑
```

결과는 "Linux 4.X|5.X" 같은 **범위**. Fingerprint DB보다 최신 Kernel이면 실제와 어긋날 수 있다 → **"Linux 추정"** 으로만 기록

---

## 🔬 11. 실습 5: Host Firewall 적용 전후 비교

### 11-1. 적용 전 Baseline 저장

```bash
sudo nmap -sS -n --reason -p 22,80,443,8080 -oA scans/04-before-firewall 192.168.80.200
# 22 · 80 · 8080 open, 443 closed
```

### 11-2. UFW 적용 (Ubuntu, **VMware Console에서** — SSH 끊길 수 있음)

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from 192.168.80.100 to any port 22 proto tcp     # SSH는 Kali에서만
sudo ufw allow from 192.168.80.0/24 to any port 80 proto tcp    # HTTP는 같은 대역
sudo ufw logging on
sudo ufw enable
sudo ufw status numbered
```

8080 · UDP 9999는 허용 안 함 (Service는 **그대로 실행 중**)

### 11-3. 적용 후 Scan

```bash
sudo nmap -sS -n --reason -p 22,80,443,8080 -oA scans/05-after-firewall 192.168.80.200
sudo nmap -sU -n --reason -p 53,9999 192.168.80.200
```

| Port | 적용 전 | 적용 후 | 이유 |
|---|---|---|---|
| 22 | open | open | 허용 |
| 80 | open | open | 허용 |
| 443 | **closed** (reset) | **filtered** (no-response) | 원래 Service 없음 + 이제 RST 대신 **DROP** |
| 8080 | **open** | **filtered** | Service는 있는데 **Scanner 경로 차단** |
| UDP 53 | closed | **open\|filtered** | ICMP Unreachable도 안 나감 |

> 💡 6장 11-3절 "닫힌 포트 = RST, DROP = 무응답"이 Nmap 상태로는 **closed → filtered** 로 바뀌어 보인다.

### 11-4. Target 관점 비교 (Ubuntu)

```bash
sudo ss -lntp | grep ':8080'                    # 여전히 python3 LISTEN 중!
sudo journalctl -k --since '5 minutes ago' --no-pager | grep 'UFW BLOCK' | tail -n 2
#  [UFW BLOCK] IN=ens33 ... SRC=192.168.80.100 DST=192.168.80.200 ... PROTO=TCP SPT=45120 DPT=8080 WINDOW=1024 ... SYN
```

→ **내부(ss)에선 LISTEN, 외부(Nmap)에선 filtered.** 로그의 `WINDOW=1024` 는 9-3절 Nmap SYN Probe 특징 그대로

### 11-5. 결과 비교 · 기록 · 정리

```bash
diff -u scans/04-before-firewall.nmap scans/05-after-firewall.nmap
# -443/tcp  closed   https      reset ttl 64
# -8080/tcp open     http-proxy syn-ack ttl 64
# +443/tcp  filtered https      no-response
# +8080/tcp filtered http-proxy no-response
```

**기록 예시 (사실 / 판단 분리)** ⭐

```text
사실: 192.168.80.200 TCP 8080이 방화벽 적용 전 192.168.80.100에서 open으로 관찰됨.
      Nmap은 SimpleHTTPServer 0.6 (Python 3.12.3)로 탐지.
      Ubuntu ss에서 0.0.0.0:8080 python3 LISTEN 확인.
      UFW 적용 후 filtered, UFW BLOCK 로그에서 DPT=8080 차단 확인.
판단: 승인 기준에 없는 Test Service이므로 차단만으로 끝내지 않고 Service를 종료해야 함.
```

> ⚠️ **방화벽으로 막는 것 ≠ 해결.** 필요 없는 Service는 **종료**가 근본 조치 (Bind 주소 · 설정도 확인)

```bash
# 정리 (Ubuntu): Terminal 2 · 3 Ctrl+C 후
sudo ufw disable
sudo ufw --force reset                         # 원래 active였다면 reset 대신 추가한 Rule만 삭제
sudo ss -lntup | grep -E ':(8080|9999)'        # 출력 없으면 정리 완료
```

---

## 🔬 12. 실습 6: 취약 실습 환경 정찰 미션

> 🎬 **시나리오**: 회사가 다른 회사를 인수하면서 서버 두 대를 넘겨받았다. 자산대장엔 **IP만** 있다. 팀장: "내일 아침까지 두 서버 노출 현황과 **우선 확인 대상 Top 5** 보고해."

| 코드명 | 실체 | 주소 | 받은 정보 |
|---|---|---|---|
| **LEGACY** | Metasploitable2 (일부러 취약하게 만든 교육용 VM) | 192.168.90.10 | "오래된 사내 업무 서버, 뭐가 있는지 모름" |
| **SHOP** | Ubuntu의 OWASP Juice Shop (Docker) | 192.168.80.200:3000 | "신규 쇼핑몰, 개발팀이 Docker로 올렸음" |

| 미션 | 내용 | 배점 |
|---|---|---|
| 1 | LEGACY 열린 TCP Port 수 · UDP Service | 15 |
| 2 | LEGACY 주요 Service 제품 · Version | 20 |
| 3 | NSE로 Samba 정확한 Version · FTP 익명 로그인 | 20 |
| 4 | SHOP 숨겨진 Port · 경로, **Docker와 UFW 함정** | 25 |
| 5 | 정찰 보고서 + Top 5 | 20 |

### 12-1. 격리망 준비 ⚠️

Metasploitable2는 **일부러 뚫리게 만든 VM** → 절대 외부망 · NAT에 연결하지 않는다.

| 항목 | VMnet2 설정 |
|---|---|
| Type | **Host-only** |
| Subnet | 192.168.90.0/24 |
| Connect a host virtual adapter | **해제** (Host PC에서도 못 들어오게) |
| DHCP | 해제 |

| VM | 어댑터 | IP |
|---|---|---|
| Metasploitable2 | VMnet2 **하나만** | 192.168.90.10/24 |
| Kali | **어댑터 2 추가** → VMnet2 | 192.168.90.100/24 (eth1, **Gateway 없이**) |

```bash
# Kali
sudo nmcli con add type ethernet ifname eth1 con-name lab-isolated ipv4.method manual ipv4.addresses 192.168.90.100/24
sudo nmcli con up lab-isolated
ping -c 2 192.168.90.10

# Ubuntu (SHOP)
sudo apt install -y docker.io && sudo systemctl enable --now docker
sudo docker run -d --name juice-shop --restart unless-stopped -p 3000:3000 bkimminich/juice-shop
sudo docker ps                               # 0.0.0.0:3000->3000/tcp, 1분쯤 뒤 브라우저로 확인
```

> 💡 Docker 기본기는 DevOps 핵심 스킬. `-p 3000:3000` = 호스트 3000 → 컨테이너 3000 연결 (Port 매핑)

### 12-2. 미션 1 · 2: LEGACY 노출 현황과 연식

```bash
sudo nmap -sS -n -p- --reason -oA scans/m1-legacy-tcp 192.168.90.10
sudo nmap -sU -n --reason -p 53,111,137,2049 192.168.90.10       # 다 open (프로토콜 Probe에 응답하니까 open|filtered 아님)
sudo nmap -sS -sV -n --reason -p 21,22,23,25,80,139,445,1524,2121,3306,5432,5900,6667,8180 -oA scans/m2-legacy-services 192.168.90.10
```

- 열린 TCP Port가 **20개 이상** (Ubuntu 3개와 비교!)
- 원격 관리 가능 Port가 SSH 말고도 23(telnet) · 512~514(r-서비스) · 5900(VNC) · 6000(X11) …

| Port | Port 이름 (미션 1) | 실제 Service (미션 2) | 알게 된 점 |
|---|---|---|---|
| 1524 | ingreslock | **bindshell (root shell)** | 인증 없이 root Shell. 실제 환경이면 **이미 침해 흔적** → 사고 대응 시작. **정찰 단계에선 확인만, 접속 금지** |
| 2121 | ccproxy-ftp | ProFTPD 1.3.1 | 비표준 Port의 두 번째 FTP |
| 8180 | unknown | Apache Tomcat | 비표준 Port의 웹 관리 서버 |
| 445 | microsoft-ds | Samba | Windows 아니어도 SMB 제공 가능 |

- 연식 추정: OpenSSH 4.7p1 · Apache 2.2.8 · MySQL 5.0.51a + Banner의 **8ubuntu1 = Ubuntu 8.04** → 2008년 무렵 구축된 서버
- **평문 인증** Service: FTP(21 · 2121) · Telnet(23) · r-서비스(512~514) · VNC 등
- DB(3306 · 5432)가 외부에 열린 것 자체가 문제 (접근 Source 제한 필요)

### 12-3. 미션 3: 안전한 NSE로 정확도 높이기

```bash
nmap --script-help 'smb-os-discovery,ftp-anon,http-title'       # 먼저 뭘 하는 Script인지 확인
sudo nmap -sS -n -p 21,80,139,445,8180 --script 'smb-os-discovery,ftp-anon,http-title' 192.168.90.10
```

| 정보 | `-sV` | **NSE** |
|---|---|---|
| Samba Version | 3.X - 4.X | **3.0.20-Debian** |
| FTP | vsftpd 2.3.4 | **익명 로그인 허용** (code 230) |
| 8180 웹 | Tomcat/Coyote 1.1 | **Apache Tomcat/5.5** |
| 서버 시간대 | — | UTC-5 |

→ Banner만 보는 `-sV` 보다 **프로토콜로 직접 물어보는 NSE**가 정확하다. 익명 FTP에 업로드가 되는지 같은 추가 확인은 **8장에서 승인받고**

### 12-4. 미션 4: SHOP — 숨겨진 입구

개발팀: "쇼핑몰은 80번에서 돌아요." → 정말?

```bash
sudo nmap -sS -sV -n -p- --reason -oA scans/m4-shop-all 192.168.80.200
```

- 80 = nginx **기본 페이지**. 진짜 쇼핑몰은 **TCP 3000** (Nmap은 Port 이름으로 `ppp` 라고 추측, Fingerprint 안에 HTTP 응답이 보임)

```bash
sudo nmap -sS -n -p 3000 --script 'http-title,http-headers,http-robots.txt' 192.168.80.200
#  http-robots.txt: 1 disallowed entry → /ftp
#  http-title: OWASP Juice Shop
#  X-Recruiting: /#/jobs                     ← 비표준 Header도 정찰 단서
curl -s http://192.168.80.200:3000/ftp/ | grep -o 'title="[^"]*"' | head    # 공개된 목록만 확인
```

- **robots.txt의 역설**: "검색엔진에게 보여주지 마"라고 적은 경로를 **모두에게 알려 주는 꼴**
- `/ftp` 목록에 내부 문서 · 백업 파일 노출

### 12-5. ⭐⭐ 보너스: Docker가 UFW를 우회한다

```bash
# Ubuntu (Console에서): SSH만 허용
sudo ufw default deny incoming
sudo ufw allow from 192.168.80.100 to any port 22 proto tcp
sudo ufw --force enable

# Kali
sudo nmap -sS -n --reason -p 22,80,3000 192.168.80.200
```

```text
22/tcp   open     ssh   syn-ack ttl 64
80/tcp   filtered http  no-response
3000/tcp open     ppp   syn-ack ttl 63        ← 허용 안 했는데 open! TTL 63!
```

```bash
sudo iptables -L DOCKER -n
#  ACCEPT  tcp  --  0.0.0.0/0  172.17.0.2  tcp dpt:3000
```

- Docker는 `-p` 로 공개한 Port를 위해 **자체 iptables Rule(DOCKER Chain)을 UFW보다 앞에** 넣는다
- **TTL 63** = 패킷이 Host를 거쳐 **컨테이너로 한 번 더 라우팅**됐다는 단서 (64 − 1)
- 해결: **`-p 127.0.0.1:3000:3000`** 처럼 Bind 제한, 또는 `DOCKER-USER` Chain에 Rule, 리버스 프록시 뒤에 두기

> 🍼 건물 정문(UFW)은 잠갔는데, 입주 업체(Docker)가 **자기 전용 옆문을 따로 뚫어 놓은** 상황. 경비실 장부(UFW status)엔 안 나온다.

> 💡 **"방화벽 켜 뒀어요"라는 말을 믿지 말고 밖에서 Scan으로 실제 노출을 확인**하는 이유. DevOps에서 Docker · K8s NodePort · 클라우드 보안 그룹 모두 같은 교훈.

```bash
sudo ufw disable && sudo ufw --force reset
```

### 12-6. 미션 5: 보고서 (예시 일부)

| 대상 | 노출 | 근거 | 위험 | 조치 |
|---|---|---|---|---|
| LEGACY | TCP 1524 | bindshell 식별 (m2) | 인증 없는 root Shell, **침해 의심** | 즉시 격리 · 사고 대응 |
| LEGACY | TCP 21 | vsftpd 2.3.4, 익명 로그인 (m3) | 단종 Version, 익명 접근 | 8장 검증, 서비스 중지 검토 |
| LEGACY | TCP 3306 · 5432 | MySQL 5.0.51a · PostgreSQL 8.3 (m2) | DB 외부 노출, 단종 | 접근 Source 제한 |
| SHOP | TCP 3000 | `/ftp` 에 내부 문서 · 백업 (m4, curl) | 민감정보 노출 | 경로 제거, 웹 취약점 점검 |
| SHOP | TCP 3000 | UFW 활성인데 open (DOCKER Chain) | Host 방화벽 우회 | `-p 127.0.0.1:3000:3000` 등 바인딩 제한 |

**우선순위 기준**: 노출 범위 · **인증 여부** · 데이터 중요도. 그리고 "Scan만으로 취약하다 단정할 수 있는 것" vs "8장 검증이 필요한 것"을 구분

```bash
# 정리
sudo docker stop juice-shop && sudo docker rm juice-shop     # Ubuntu
sudo nmcli con down lab-isolated                             # Kali
# Metasploitable2: sudo halt.  결과 파일(m1~m4)은 8장 입력 자료로 보관
```

---

## 🟢 13. 결과 기록 · 보고 원칙

1. 결과는 **명령 · Nmap Version · Source · Scope · 시각**과 함께 저장 (`-oA` + 파일명에 시각)
2. 이전 **Baseline과 비교**해서 신규 Host · Port 찾기 (`diff -u`)
3. **사실과 판단을 분리** ("관찰됨" vs "~해야 함")
4. Version · OS는 **"추정"** 으로 표기, 확실하지 않으면 "확정" 금지
5. Nmap 결과를 **ss · curl · Package 정보 · 방화벽 로그 · tcpdump**로 교차 검증
6. 결과 파일 접근 · 보관 · 공유 범위 제한

> 💡 6장 16-4절 "관찰 사실 / 해석 / 추가 검증"과 같은 형식. 장애 보고서든 보안 점검 보고서든 **증거 기반**이 핵심.

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **정찰 (Reconnaissance)** | 대상 네트워크 · 시스템 정보를 모으는 것 (건물 점검 전 둘러보기) |
| **Passive / Active Recon** | 직접 건드리지 않고 기록만 보기 / 직접 노크하고 반응 보기 |
| **공격 표면 (Attack Surface)** | 밖에서 접근할 수 있는 문 · 창문 전부 |
| **Scope** | 승인받은 대상 · 시간 · 방식 · 제외 범위 (허가증에 적힌 범위) |
| **자산대장** | 회사가 가진 서버 · 장비 · 서비스 목록 |
| **Shadow IT** | 자산대장에 없는데 몰래(혹은 깜빡하고) 돌아가는 장비 · 서비스 |
| **Host Discovery** | 살아 있는 Host 찾기 (방에 사람 있나) |
| **Port Scan** | 각 Port가 열렸나 확인 (문이 열렸나) |
| **Probe** | 반응을 보려고 보내는 시험용 패킷 |
| **Bind** | 프로그램이 특정 IP:Port에 "여기서 기다릴게요" 자리 잡기 |
| **0.0.0.0 / 127.0.0.1** | 모든 인터페이스에서 받기 / 자기 자신 안에서만 받기 |
| **TCP Connect Scan (`-sT`)** | 3-Way Handshake를 끝까지 하고 끊는 스캔 (일반 권한, 앱 로그에 남음) |
| **SYN Scan (`-sS`, Half-open)** | SYN만 보내고 응답 보고 RST로 끊는 스캔 (sudo, 앱 로그엔 덜 남지만 IDS엔 보임) |
| **open / closed / filtered** | 받을 준비 됨 / Host는 있는데 그 문은 없음 / 방화벽 때문에 모름 |
| **open\|filtered** | 열렸는지 막혔는지 구분 안 됨 (UDP에서 흔함) |
| **`--reason`** | Nmap이 그렇게 판단한 근거 (`syn-ack`, `reset`, `no-response` …) |
| **`-Pn`** | "살아 있나 확인" 건너뛰고 바로 Port Scan. 방화벽 우회 아님 |
| **Banner** | Service가 접속하면 내미는 자기소개 문자열 (가게 간판) |
| **Service / Version Detection (`-sV`)** | 응답 패턴으로 무슨 프로그램 몇 버전인지 **추정** |
| **OS Detection (`-O`)** | TCP/IP 응답 습관으로 OS **추정** |
| **Fingerprint** | 응답 특징을 모은 지문. DB와 비교해서 추정 |
| **NSE** | Nmap Script Engine. Lua 스크립트로 프로토콜에 직접 물어보기 |
| **Timing (`-T0`~`-T5`)** | 스캔 속도 단계. 빠를수록 놓치고 부하 큼 |
| **Baseline** | 승인된 정상 노출 상태 기준표 |
| **False Positive / False Negative** | 문제 없는데 문제라고 함 (오탐) / 문제 있는데 못 찾음 (미탐) |
| **Metasploitable2** | 일부러 취약하게 만든 교육용 리눅스 VM (격리망에서만!) |
| **OWASP Juice Shop** | 일부러 취약하게 만든 교육용 쇼핑몰 웹앱 |
| **bindshell** | 접속하면 바로 Shell을 주는 Port. 정상 서버에 있으면 침해 흔적 |
| **robots.txt** | 검색엔진에게 "여긴 수집하지 마" 알리는 파일. 오히려 숨긴 경로를 알려 주기도 |
| **DOCKER Chain** | Docker가 자기 Port 공개용으로 만드는 iptables Rule 묶음 (UFW보다 먼저 적용됨) |

## 14. 🧠 자기 점검 문제

**Q1.** 정찰(자산 식별)과 취약점 진단의 차이를 질문 · 결과 기준으로 말하라.
<details><summary>정답</summary>

정찰은 "**무엇이 존재하고 노출됐나**"(IP · Port · Service · Version). 취약점 진단은 "**어떤 취약점 · 위험이 있나**"(CVE · 설정 오류 · 영향도 · 조치). Scan은 공격 표면을 찾는 시작점이지 취약점 확정이 아니다.
</details>

**Q2.** Passive와 Active Reconnaissance를 각각 예시 2개와 단점 하나씩.
<details><summary>정답</summary>

Passive: DNS · IPAM 조회, 방화벽 로그, VPC Flow Logs, tcpdump로 듣기 — **통신 안 하는 Host는 못 찾고 자료가 오래됐을 수 있음**. Active: ICMP Echo, TCP SYN Probe, Banner 요청 — **대상 · 네트워크에 로그 · 부하**.
</details>

**Q3.** 스캔 전에 `nmap -sL -n` 을 쓰는 이유는? `-n` 은 왜 붙이나?
<details><summary>정답</summary>

패킷을 보내지 않고 **대상 목록과 개수를 확인**해서 CIDR 실수(/24 vs /28 등)로 승인 범위 밖을 스캔하는 걸 막는다. `-n` 은 Reverse DNS 질의를 막아 DNS 트래픽 · 지연 없이 주소 범위만 확인하려고.
</details>

**Q4.** ICMP Echo만 막힌 서버를 `-PE` 로 Discovery하면 어떻게 되고, 어떻게 확인하나?
<details><summary>정답</summary>

살아 있는데 **Down으로 판정**된다. `-PS22,80`(TCP SYN Probe)로 다시 확인하면 `received reset` 으로 Up. 같은 LAN이면 ARP(`-PR`)가 이를 가려 준다. 또는 존재가 확실하면 `-Pn`.
</details>

**Q5.** `-Pn` 을 "방화벽 우회 옵션"이라고 하면 무엇이 틀렸나? 네트워크 전체에 쓰면 무슨 문제가?
<details><summary>정답</summary>

`-Pn` 은 **Host Discovery만 생략**하고 Up으로 간주할 뿐, 방화벽을 우회하지 않는다. 네트워크 전체에 쓰면 **없는 주소마다 Port Timeout**을 기다려서 매우 느려진다.
</details>

**Q6.** `-sT` 와 `-sS` 를 패킷 흐름 · 권한 · 로그 기준으로 비교하라.
<details><summary>정답</summary>

`-sT`: SYN → SYN-ACK → **ACK** → RST (Handshake 완료), 일반 사용자, **앱 로그에 남기 쉬움**. `-sS`: SYN → SYN-ACK → **RST** (Handshake 미완성), **sudo**, 앱 로그엔 덜 남지만 **방화벽 · IDS · 캡처엔 보인다**.
</details>

**Q7.** closed와 filtered의 차이를 응답 패킷으로 설명하라.
<details><summary>정답</summary>

closed = Host가 **RST**(TCP)나 ICMP Port Unreachable(UDP)로 "그 Port 없음"을 알려 줌. filtered = **응답 없음**(DROP)이나 ICMP 관리 차단으로 open/closed를 판단 못 함.
</details>

**Q8.** UDP Scan에서 open|filtered가 많고 느린 이유는?
<details><summary>정답</summary>

UDP엔 Handshake가 없고 열린 Service도 빈 Probe에 응답하지 않을 수 있어 "열림"과 "막힘"을 구분 못 한다. 응답이 없으면 Timeout · 재전송을 기다리고, 커널이 ICMP 오류를 **Rate Limit**(icmp_ratelimit 1000ms)해서 Nmap이 속도를 낮춘다.
</details>

**Q9.** Nmap이 8080을 `http-proxy` 로 표시했다. 그대로 보고해도 되나?
<details><summary>정답</summary>

안 된다. SERVICE 열은 **Port 번호로 붙인 이름**일 뿐이다. `-sV` 로 확인하면 실제로는 Python SimpleHTTPServer였다. 그리고 그것도 Target 내부(`ss`, 프로세스, 패키지)로 교차 검증한다.
</details>

**Q10.** Nmap이 "nginx 1.24.0"을 탐지했다. 이 Version으로 알려진 CVE가 있으니 취약하다고 판정해도 되나?
<details><summary>정답</summary>

안 된다. Banner엔 Upstream Version만 보이고 **배포판 보안 패치(Revision, 예: 2ubuntu7.1)** 는 안 보인다. 실제 패키지 정보로 확인해야 하고, 판정 방법은 8장 취약점 진단에서 다룬다.
</details>

**Q11.** UFW 적용 후 443이 closed → filtered로 바뀌었다. 왜인가?
<details><summary>정답</summary>

원래는 Service가 없어서 커널이 **RST**를 보냈지만(closed), UFW가 default deny로 SYN을 **DROP**하니 응답이 없어져 filtered로 보인다.
</details>

**Q12.** UFW로 SSH만 허용했는데 Docker 컨테이너의 3000번이 여전히 open이다. 원인 · 단서 · 해결은?
<details><summary>정답</summary>

Docker가 `-p` 로 공개한 Port를 위해 **DOCKER iptables Chain을 UFW보다 앞에** 넣기 때문. 단서: `iptables -L DOCKER -n` 의 ACCEPT, **TTL 63**(컨테이너로 한 번 더 라우팅). 해결: `-p 127.0.0.1:3000:3000` 같은 Bind 제한, DOCKER-USER Chain, 리버스 프록시.
</details>

**Q13.** Metasploitable2를 왜 Host-only · Host 어댑터 해제 · DHCP 해제한 격리망에 두나?
<details><summary>정답</summary>

일부러 취약하게 만든 VM이라 외부망이나 Host PC에서 접근 가능하면 **실제 공격 대상**이 될 수 있다. Kali만 접근할 수 있게 격리한다.
</details>

**Q14.** Metasploitable2 TCP 1524에서 bindshell이 식별됐다. 정찰 단계에서 어떻게 처리하나? 실제 운영 서버였다면?
<details><summary>정답</summary>

정찰 단계에선 **확인 · 기록만**, 접속하지 않는다. 운영 서버라면 인증 없는 root Shell이 열려 있다는 건 **이미 침해된 흔적**이므로 격리하고 사고 대응을 시작한다.
</details>

**Q15.** 방화벽 적용 전후 Scan 결과를 비교할 때 지켜야 할 조건과 기록 원칙은?
<details><summary>정답</summary>

Source IP · Target · Port 범위 · Scan 방식 · -sV 설정 · Timing을 **같게** 하고 `-oN` 결과를 `diff -u` 로 비교(Port 줄 중심). 기록은 **사실(관찰됨)과 판단(~해야 함)을 분리**하고 Version은 "추정"으로.
</details>

**Q16.** Port 번호 범위 세 구간(Well Known · Registered · Dynamic)과 각각의 대표 예시를 말하라. Linux에서 일반 사용자가 TCP 80에 서버를 띄우면 어떻게 되나?
<details><summary>정답</summary>

**1~1023 Well Known**(22 SSH · 23 Telnet · 53 DNS · 80 HTTP · 110 POP3 · 143 IMAP · 443 HTTPS), **1024~49151 Registered**(3306 MySQL · 1521 Oracle), **49152~ Dynamic/Ephemeral**(클라이언트가 접속할 때 임시로 쓰는 출발지 포트, Linux 실제 기본값은 32768~60999). 1024 미만은 **특권 포트**라 일반 사용자는 기본적으로 Bind 못 하고 Permission denied가 난다.
</details>

## 15. 명령어 치트시트

| 목적 | 명령 |
|---|---|
| Version · 도움말 | `nmap --version` · `nmap --help` · `man nmap` |
| **Scope 확인** | `nmap -sL -n Target` · `nmap -sL -n -iL targets.txt` |
| 제외 | `--exclude IP,IP` · `--excludefile 파일` |
| Host Discovery | `sudo nmap -sn Target` |
| ARP / ICMP / SYN / ACK / UDP Discovery | `-PR` / `-PE` / `-PS22,80,443` / `-PA80,443` / `-PU53,161` |
| Discovery 생략 | `sudo nmap -Pn -p 22,80 Target` |
| TCP Connect / SYN | `nmap -sT -p ... Target` / `sudo nmap -sS -p ... Target` |
| UDP | `sudo nmap -sU --reason -p 53,123,161 Target` |
| TCP + UDP | `sudo nmap -sS -sU -p T:22,80,U:53,161 Target` |
| 전체 / 빠른 / Top N | `-p-` / `-F` / `--top-ports 100` |
| Version | `sudo nmap -sS -sV Target` (`--version-light` / `--version-all`) |
| OS | `sudo nmap -O Target` (`--osscan-limit`) |
| 경로 | `--traceroute` |
| 기본 Script / 지정 | `-sC` / `--script 'http-title,ftp-anon'` · `nmap --script-help 이름` |
| 판단 근거 · DNS 끄기 | `--reason` · `-n` |
| Timing | `-T3` (기본) · `-T4` (Lab) |
| 저장 | `-oA scans/이름-$(date +%Y%m%d-%H%M%S)` (`-oN` `-oX` `-oG`) |
| 비교 | `diff -u old.nmap new.nmap` |
| **Target 쪽 검증** | `sudo ss -lntup` · `curl -I http://127.0.0.1:포트/` · `dpkg -l 패키지` · `journalctl -u ssh` |
| 방화벽 로그 | `sudo journalctl -k \| grep 'UFW BLOCK'` · `sudo iptables -L DOCKER -n` |
| 패킷 | `sudo tcpdump -ni ens33 'host 스캐너IP and tcp'` |

## 16. 📄 한 장 요약

- **정찰 = 무엇이 존재하고 어디까지 노출됐나**. 공격자 · 방어자 같은 기술, 차이는 **권한 · 범위 · 목적 · 결과 처리**
- **Open ≠ 취약**. Scan은 공격 표면 찾기의 시작, 취약점 판정은 8장
- Passive(기록 · 로그 · 듣기, 조용하지만 놓침) + Active(Probe, 확실하지만 흔적) **같이**
- 🚨 **승인 · Scope 먼저**. `nmap -sL -n` 으로 대상 수 확인. 공용망 · 남의 VM · Public IP 금지
- Bind 주소: `127.0.0.1`(내부만) vs `0.0.0.0`(전부). Listening이어도 방화벽 뒤면 안 보임
- TCP: SYN-ACK=**open**, RST=**closed**, 무응답=**filtered**. UDP: ICMP Unreachable=closed, 무응답=**open|filtered**
- 결과 = **"이 Source, 이 경로에서 본 상태"**. 위치마다 다름
- Discovery: `-sn`, LAN은 ARP가 확실. ICMP만 막혀도 Down 오판 → `-PS` 로 재확인. **`-Pn` = Discovery 생략, 우회 아님**
- **`-sT`** = Handshake 완료, 일반 권한, 앱 로그 남음 / **`-sS`** = SYN→RST, sudo, 로그 덜 남지만 **IDS엔 보임**
- UDP Scan은 느림(ICMP Rate Limit) → 필요한 Port만, `-sV` 로 구분 ↑
- SERVICE 열 = Port 이름. `-sV` · `-O` = **추정**. Banner엔 배포판 패치 Revision 없음 → Target 내부로 교차 검증
- NSE는 프로토콜로 직접 물어서 더 정확하지만 더 깊게 통신 → `--script-help` 확인 후
- Timing 빠름 ≠ 정확. 결과는 `-oA` + 시각, `diff -u` 로 Baseline 비교
- 방화벽 적용 후 **closed → filtered**. 차단은 임시 조치, **불필요 Service는 종료**
- ⭐ **Docker는 UFW를 우회**한다 (DOCKER Chain, TTL 63) → `-p 127.0.0.1:...` · 밖에서 Scan으로 확인
- 기록: **사실 / 판단 분리**, 추정은 "추정", 결과 파일은 민감정보

## 📎 강의 자료 7장 체크 포인트

- [ ] 정찰 목적 · 공격 표면 · 자산 식별 vs 취약점 진단
- [ ] Passive · Active Reconnaissance
- [ ] 허가 · Scope · 운영 영향 · 결과 보호
- [ ] Host · Port · Service · Socket · Bind 주소
- [ ] TCP · UDP Scan 원리, Port 상태
- [ ] Nmap 설치 · 문법 · Target 지정 · List Scan
- [ ] Host Discovery · `-Pn`
- [ ] Connect · SYN · UDP Scan, Port 범위
- [ ] Service/Version · OS · Traceroute · `-A` · NSE
- [ ] Timing · 출력 · 저장 · 결과 비교
- [ ] 실습 1: Scope · Discovery (ICMP 차단 비교)
- [ ] 실습 2: Connect vs SYN (로그 · 패킷)
- [ ] 실습 3: UDP Scan
- [ ] 실습 4: Version · OS 교차 검증
- [ ] 실습 5: UFW 적용 전후 비교
- [ ] 실습 6: Metasploitable2 · Juice Shop 정찰 미션 (Docker · UFW 함정)

## 17. 배운 점 / 경력기술서용 메모

**배운 점**

- 6장에서 수동적으로 "Scan 패킷이 이렇게 보인다"를 봤는데, 이번엔 직접 만들어 보니 Nmap SYN Probe가 `win 1024` · 같은 Source Port 같은 **티 나는 특징**이 있다는 걸 알았다. "SYN Scan은 안 들킨다"는 건 오해.
- **Docker가 UFW를 우회**하는 건 DevOps 실무에서 정말 중요한 함정. 설정 파일만 보지 말고 밖에서 확인해야 한다.
- 내부(`ss`)와 외부(Nmap) 관점이 다를 수 있고, 둘을 비교하는 게 진짜 점검.
- 📝 실습 후 채우기:

**경력기술서용 메모 (내 역할 / 결과 / 수치)**

- 📝 실습 후 채우기: (예: Nmap으로 격리 Lab 자산 정찰 수행 — Host Discovery, TCP/UDP Port · Service · OS 식별, 방화벽 적용 전후 노출 비교(diff), Docker의 UFW 우회 노출 발견 및 바인딩 제한 조치 제안, 정찰 보고서 · 우선 확인 대상 Top 5 작성)
