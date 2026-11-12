# 🔥 [AI 이용한 강력 방화벽 · 2장] GNS3 기반 Palo Alto VM-Series 초기 구축 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 **2장**. 1장에서 개념을 봤다면, 이번엔 **GNS3에 PA-VM을 올리고 관리 접속(CLI · Web UI)까지 만드는** 단계입니다.
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다(강의 슬라이드 제외). 💡 표시는 앞 과목 · 내 환경(VMware · GNS3 VM · netplan)과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | GNS3 GUI/Server · GNS3 VM · VMware Workstation · QEMU/KVM · qcow2 · Appliance Template · Host-Only Network(VMnet) · GNS3 Cloud · PAN-OS CLI(configure · set · commit · run show config diff · revert config) · Web UI · Config Snapshot |
| ✍️ 한 줄 요약 | PA-VM은 **Windows → VMware → GNS3 VM → QEMU/KVM** 위에서 돈다. **Adapter 0 = Management**, Adapter 1~3 = ethernet1/1~1/3. 관리망은 **Host-Only**로 격리하고, 초기 설정(Hostname · Mgmt IP · DNS · NTP · 시간대 · 암호)을 **Console에서** 하고 **Commit**한다. **"녹색 노드 ≠ 로그인 가능 ≠ Web UI 준비 ≠ Commit 성공 ≠ 데이터 통신 성공"** — 단계별로 확인한다 |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md](./01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md) · [../network-security/05-보안-5장-ssl-tls-기반-원격접속-vpn.md](../network-security/05-보안-5장-ssl-tls-기반-원격접속-vpn.md) (GNS3 · VMnet) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 새 방화벽 장비를 **박스에서 꺼내 전원 넣고, 관리용 랜선 꽂고, 관리자 비밀번호 바꾸고, 관리 IP 주는** 날이다. 다만 진짜 장비가 아니라 **가상 장비를 가상 장비 안에서** 돌리니까(러시아 인형처럼 겹겹이), 어느 층에서 문제가 났는지 구분하는 게 핵심이다.

- 🟢 **1회독**: 1 → 3 → 4 → 5 → 6 → 7 → 문제
- 🔬 **2회독**: 2 → 8(Template) → 9(장애 분석)

## 🎯 학습 목표 체크리스트

- [ ] Windows · VMware · GNS3 VM · QEMU · PA-VM 계층을 설명하고 장애 위치를 구분할 수 있다
- [ ] qcow2 · Copy-On-Write · Overlay의 의미와 주의사항을 말할 수 있다
- [ ] PA-VM 표준 자원(4 vCPU · 10240MB · NIC 4개)과 메모리 계산법을 설명할 수 있다
- [ ] **Adapter 0 = Management**, Adapter 1~3 = ethernet1/1~1/3 매핑과 검증 방법을 설명할 수 있다
- [ ] 관리망을 Host-Only로 격리하고 GNS3 Cloud로 연결할 수 있다
- [ ] 부팅 준비 상태를 **단계별로** 판단할 수 있다
- [ ] CLI로 Hostname · Mgmt IP · DNS · 시간대 · NTP를 설정하고 **Commit**할 수 있다
- [ ] `commit` · `save config` · Export의 차이를 말할 수 있다

---

## 🔬 1. 가상화 계층 구조 ⭐

| 계층 | 구성요소 | 역할 |
|---|---|---|
| 물리 | i7 · **32GB** · SSD | 전체 자원 |
| Host OS | **Windows 11** | VMware · GNS3 GUI 실행 |
| 가상화 | **VMware Workstation** | GNS3 VM 실행 |
| GNS3 실행 서버 | **GNS3 VM** | QEMU/KVM Appliance 실행 · 가상 Link |
| 보안 장비 | **Palo Alto VM-Series** | PAN-OS |
| End Host | VPCS · 경량 Linux | 통신 · 정책 검증 |

- ⚠️ PA-VM은 Windows 프로세스가 아니라 **GNS3 VM 안의 QEMU/KVM VM**
- **GNS3 GUI** = 토폴로지 그리는 화면 / **GNS3 Server**(Local 또는 GNS3 VM) = 실제 실행. 무거운 PA-VM은 **GNS3 VM에서**

**장애 위치 구분**

| 증상 | 의심 계층 |
|---|---|
| PA-VM이 아예 안 켜짐 | **GNS3 VM이 꺼짐**, GUI ↔ VM 버전 불일치 |
| 엄청 느림 · 안 켜짐 | **중첩 가상화(KVM 가속) 꺼짐** → Software Emulation (BIOS VT-x, Hyper-V · VBS 설정) |
| Console은 열리는데 Web UI만 안 됨 | Management IP · 가상 Link · 관리 서비스 |

> 🍼 러시아 인형: 노트북 안에 VMware, 그 안에 GNS3 VM, 그 안에 Palo Alto. 바깥 인형이 안 열리면 안쪽은 볼 수도 없다.

> 💡 오늘 VMware 화면 상단에 있던 **"GNS3 VM" 탭**이 바로 2번째 층.

---

## 🟢 2. qcow2 이미지

**qcow2** = **QEMU Copy-On-Write version 2** 가상 디스크 형식 (OS · 파일시스템 · 소프트웨어가 들어 있음)

| `pa-vm-kvm-10.2.3.qcow2` | 의미 |
|---|---|
| `pa-vm` | Palo Alto VM-Series |
| `kvm` | KVM/QEMU용 |
| `10.2.3` | PAN-OS 버전 |
| `qcow2` | QEMU 디스크 형식 |

**Copy-On-Write** = 원본은 그대로 두고 **변경분만 Overlay 디스크**에 기록 → 저장 공간 절약

⚠️ 주의: **원본 이미지를 옮기거나 지우면** 기존 프로젝트 실행 불가 / 같은 Template이어도 **노드마다 Overlay가 따로** / 프로젝트 Export 시 Base Image 포함 여부 / **손상된 Overlay를 원본인 줄 알고 배포 금지**

⚠️ **이미지 사용 권한**: Palo Alto 라이선스 · 배포 조건을 따른다. 정당하게 받은 이미지를 승인된 교육 환경에서만, **공개 파일 공유 사이트 이미지 ❌**

> 🍼 Copy-On-Write = 교과서(원본)에 직접 안 쓰고 **투명 필름(Overlay)** 을 덮어 거기에 필기. 교과서를 잃어버리면 필름만으론 못 본다.

---

## 🟢 3. PA-VM 자원 설정

| 항목 | 수업 기준 | 설명 |
|---|---|---|
| **vCPU** | **4** | PAN-OS 프로세스 · 트래픽 처리 |
| **Memory** | **10240MB (10GB)** | 10.2.3 부팅 확인값 (모든 장 통일) |
| Disk | 기존 qcow2 | 임의 축소 ❌ |
| **NIC** | Management 포함 **최소 4개** | 관리 · Untrust · Trust · DMZ |
| Console | **Telnet** | 초기 CLI |

- ⚠️ 10GB는 **이 이미지가 실습에서 부팅된 값**이지 모든 운영 환경의 최소 요구사항이 아님

**메모리 계산** ⭐ (헷갈리기 쉬움)

| 구성 | 메모리 |
|---|---|
| Windows + 기본 프로그램 | 약 6~10GB |
| **GNS3 VM** | 최대 **16GB** |
| PA-VM | **GNS3 VM 16GB 안에서** 10GB |
| Linux 컨테이너 1~3대 | 각 256~512MB |

→ PA-VM 10GB는 **GNS3 VM 16GB에 포함**된다. Windows에서 10GB가 **또 빠지는 게 아니다**. 남는 약 6GB로 GNS3 VM 자체 + 컨테이너

**동시 실행 제한**: 안 쓰는 VM · 컨테이너 종료, **Palo Alto와 pfSense 동시 상시 실행 ❌**

---

## 🔬 4. GNS3 Appliance Template

**방법 1 — Marketplace Appliance**: File > New template → Install an appliance → Palo Alto/PA-VM → 실행 서버 **GNS3 VM** → 10.2.3 이미지 지정 → **MD5/SHA 검사**로 이미지 확인 → 설치

**방법 2 — 수동 QEMU Template**: Edit > Preferences > QEMU VMs > New → GNS3 VM 서버 → 이름 → **10240MB** → qemu-system-x86_64 → Console **Telnet** → qcow2 연결 → **vCPU 4** → NIC 수 · 타입

**이름 규칙**: `PA-VM-PANOS-10.2.3-10G` (제품 · 버전 · 메모리) → 학생마다 다르면 잘못된 이미지 · 메모리 설정 구분이 어려움

> 💡 네트워크 보안 8장 "이미지 Hash로 무결성 확인", 3장 SHA-256이 여기서 MD5/SHA 검사로.

---

## 🟢 5. NIC 번호 ↔ PAN-OS 인터페이스 매핑 ⭐⭐

| GNS3 Adapter | PAN-OS | 용도 |
|---|---|---|
| **Adapter 0** | **Management** | Web UI · SSH · 업데이트 · 관리 통신 |
| Adapter 1 | **ethernet1/1** | 주로 **Untrust**(외부) |
| Adapter 2 | **ethernet1/2** | 주로 **Trust**(내부) |
| Adapter 3 | **ethernet1/3** | **DMZ** · 서버망 |

⚠️ 일반 기준일 뿐 Template · 이미지에 따라 다를 수 있다 → **실제로 검증**

**검증 순서**: VM 종료 → **Adapter 0만** 관리망에 연결 → 부팅 · Console 로그인 → Mgmt IP 설정 → Host PC에서 Ping · HTTPS 확인 → Adapter 1을 VPCS/스위치에 연결 → PAN-OS에서 `show interface` 로 Link 확인 → 하나씩 반복

**흔한 실수**: 데이터 인터페이스(ethernet1/1)에 연결한 Cloud로 **관리 접속을 시도**

| 설정 위치 (Web UI) | 대상 |
|---|---|
| **Device > Setup > Interfaces** | **Management** 인터페이스 |
| **Network > Interfaces** | **데이터** 인터페이스 |

> 🍼 Adapter 0은 **관리자 전용 뒷문**, 1~3은 **손님용 정문 · 내부 통로 · 로비 문**. 뒷문 열쇠로 정문을 열려고 하면 안 된다.

---

## 🟢 6. 관리망 연결 ⭐

**목표**: Windows의 브라우저 · SSH가 PA Management에 접근 + **인터넷에서 Management 직접 접근 불가**

| 방식 | 특징 | 주의 |
|---|---|---|
| **VMware Host-Only** ✅ | Host PC와 Lab VM만 통신 | **실습 관리망 권장** |
| GNS3 Cloud + VMnet | 특정 VMnet을 GNS3에 연결 | 올바른 VMnet 어댑터 선택 |
| GNS3 NAT Node | 외부 통신 간단 | Host → Inbound 관리 경로 별도 확인 |
| Bridged | 실제 LAN 연결 | ⚠️ 관리 인터페이스가 **외부 LAN에 노출** |

**예시 주소**

| 장치 | 인터페이스 | 주소 |
|---|---|---|
| Windows Host | VMware Host-Only 어댑터 | **192.168.56.1/24** |
| Palo Alto | Management | **192.168.56.10/24** |

**구성 절차 (요약)**

1. VMware Virtual Network Editor에서 **VMnet2 = Host-Only**, Host 어댑터 연결 ON, **DHCP OFF**
2. Windows의 VMnet2 어댑터 = **192.168.56.1/24**, Gateway · DNS **비움**
3. GNS3 VM에 **NIC 추가 → Custom VMnet2**, MAC 기록
4. GNS3 VM Shell에서 `ip -br link` 로 **그 MAC의 인터페이스 이름** 찾기 (eth2라고 **단정 ❌**)
5. GNS3 프로젝트에 **Cloud**(서버 = GNS3 VM) → 그 인터페이스 추가
6. Cloud ↔ PA **Adapter 0** 연결
7. Mgmt IP 설정 후 Windows에서 HTTPS 확인

- ⚠️ Host-Only엔 외부 Gateway가 없어서 **Default Gateway를 넣어도 인터넷 안 됨**. Windows 192.168.56.1은 **Router가 아니다** → 외부 DNS · NTP · 업데이트 경로 없음

> 💡 네트워크 보안 7장 Metasploitable 격리망(Host-Only, DHCP OFF)과 같은 원리. **관리 인터페이스 = 가장 보호해야 할 곳**(1장 관리망 "매우 높음").

---

## 🟢 7. 부팅 · 로그인 · CLI 초기 설정

### 7-1. 준비 상태는 단계별로 다르다 ⭐⭐

| 상태 | 의미 |
|---|---|
| GNS3 노드 **녹색** | QEMU 프로세스 실행 중 |
| Console에 부팅 메시지 | Guest OS 시작 중 |
| `PA-VM login:` | Console 인증 가능 |
| CLI 로그인 성공 | 관리 CLI 프로세스 동작 |
| **Web UI 접속** | HTTPS 관리 서비스 준비 |
| **Commit 성공** | 설정 관리 프로세스 정상 |
| **데이터 통신 성공** | Interface · Zone · Routing · Policy 정상 |

→ `login:` 이 보여도 **Web UI는 아직**일 수 있다. 몇 분 더 기다리기. 부팅 · **Commit 중 강제 종료 ❌**(파일시스템 · 설정 손상)

### 7-2. 초기 로그인

```text
PA-VM login: admin
Password: admin        ! 새 이미지 기준. 이전에 바꿨으면 바꾼 암호
```

기본 암호가 안 맞는 이유: 이전에 변경 / 남의 Overlay 재사용 / 기존 프로젝트 디스크 재사용 / 클라우드 이미지는 다른 인증 / **키보드 배열 · Caps Lock**

### 7-3. CLI 기본 흐름

```text
admin@PA-VM> configure                       ! > → #
admin@PA-VM# set ...                         ! Candidate 변경
admin@PA-VM# run show config diff            ! Candidate vs Running 차이 (Config Mode에서 run)
admin@PA-VM# commit                          ! 검증 + Running에 적용
admin@PA-VM# revert config                   ! ⚠️ 미Commit 변경 전부 취소 (남의 변경도!)
admin@PA-VM# exit
```

- `commit` 은 **단순 저장이 아니라** 참조 관계 · 문법 검증 후 적용 → 오류면 실패
- `commit` 해도 **모드는 안 바뀐다**. Commit 전엔 다른 블록으로 가도 Candidate 유지

### 7-4. 관리자 암호 변경

```text
configure
set mgt-config users admin password        ! 새 암호 입력 · 확인
commit
exit
```

암호를 잊어버리면 Lab에선 **새 이미지로 재배치**가 빠를 수 있음 (운영 장비 Password Recovery는 서비스 중단 · 공식 절차 · 승인)

### 7-5. Management 설정 ⭐

| 항목 | 값 |
|---|---|
| Hostname | PA-VM-01 |
| Mgmt IP / Mask | **192.168.56.10 / 255.255.255.0** |
| Default Gateway | 192.168.56.1 |
| DNS | 8.8.8.8 / 1.1.1.1 |
| Time Zone | **Asia/Seoul** |

```text
configure
set deviceconfig system hostname PA-VM-01
set deviceconfig system type static
set deviceconfig system ip-address 192.168.56.10
set deviceconfig system netmask 255.255.255.0
set deviceconfig system default-gateway 192.168.56.1
set deviceconfig system dns-setting servers primary 8.8.8.8
set deviceconfig system dns-setting servers secondary 1.1.1.1
set deviceconfig system timezone Asia/Seoul
set deviceconfig system ntp-servers primary-ntp-server ntp-server-address time.google.com
show deviceconfig system
run show config diff
commit
exit
```

- `deviceconfig system` = 장비 전체 시스템 설정 영역, `type static` = 고정 IP
- ⚠️ Mgmt IP를 잘못 Commit하면 원격 접속이 끊김 → **Console을 확보한 상태에서** 초기 설정 (네트워크 보안 4장 "netplan try", 10장 "Console 등 별도 관리 경로")
- **시간대 · NTP**가 중요한 이유: 학생 PC · PA · Linux · 분석 서버 시간대가 다르면 사건 순서를 잘못 판단. 시간 오차는 **로그 분석 · 인증서 유효기간 · 외부 인증 · ELK 상관분석**에 영향 (네트워크 보안 3장 · 10장 NTP)
- 교육망에서 외부 DNS · NTP가 막혔으면 **내부 NTP 서버 IP**

> 💡 오늘 Ubuntu에서 netplan으로 IP 바꾼 것의 Palo Alto 버전. 차이: netplan은 `apply`, PAN-OS는 **`commit`**.

---

## 🟢 8. 검증 · Web UI · 백업

### 8-1. CLI 검증

| 명령 | 확인 |
|---|---|
| `show system info` | hostname · **ip-address** · model · serial · **sw-version** · app/av-version |
| `ping host 192.168.56.1` | Gateway (Mgmt Plane에서) |
| `ping host time.google.com` | **IP Ping 성공 + 이름 실패 = DNS** (네트워크 A1장과 같음) |
| `show clock` | 시간 · 시간대 |
| `show jobs all` / `show jobs id <job-id>` | Commit Job — **FIN만 보지 말고 Result 성공 · Warning · Error** |
| `show system resources` / `software status` | CPU · 메모리 · 프로세스 |

⚠️ **Ping 실패해도 HTTPS 성공 가능, Ping 성공해도 HTTPS 서비스 미준비 가능** → 한 테스트로 전체 판단 ❌ (네트워크 보안 9장 "ping ≠ 서비스")

### 8-2. Web UI

브라우저에서 `https://192.168.56.10` → 자체 서명 인증서 경고(실습 IP 맞는지 확인 후 진행, 운영은 신뢰 인증서)

| Tab | 용도 |
|---|---|
| Dashboard | 시스템 상태 · Widget |
| **ACC** | Application Command Center, 트래픽 요약 |
| **Monitor** | **Traffic · Threat · URL · System Log** |
| **Policies** | **Security · NAT** · Decryption |
| **Objects** | Address · Service · Application Group · **Profile** |
| **Network** | **Interface · Zone · Virtual Router** · VPN |
| **Device** | 시스템 · 관리자 · 인증 · Update |

- License 경고가 있어도 기본 네트워크 · 정책 학습은 가능. **메뉴 보임 ≠ 라이선스 활성**
- Management 설정 위치: **Device > Setup > Management / Interfaces / Services**
- 관리 보안: Management를 **Bridged 인터넷망에 연결 ❌**, 기본 암호 변경, 허용 서비스 · Source 최소화

### 8-3. Commit 결과 해석

| 결과 | 의미 | 조치 |
|---|---|---|
| **Success** | Running에 적용 | **기능 검증** 수행 |
| Success with Warning | 적용됐지만 주의 | Warning 검토 |
| **Failed** | 검증 · 적용 실패 | Error 원인 수정 후 재시도 |

⚠️ **Commit Success ≠ 통신 성공**. 설정 구조가 유효하다는 뜻일 뿐 → 실제 패킷이 기대한 경로 · 정책으로 처리되는지 별도 검증 (네트워크 보안 4장 "터널 UP ≠ 통신 정상"과 같은 교훈)

공동 방화벽에서는 **다른 관리자의 Candidate 변경이 같이 Commit**되지 않는지 확인

### 8-4. 백업 ⭐

| 작업 | 목적 |
|---|---|
| `commit` | Candidate → **Running 적용** |
| `save config to baseline-02-initial-management.xml` | Candidate를 **이름 있는 Snapshot**으로 (장비 내부) |
| **Export** | 설정 XML을 **Host PC로** 내려받아 보관 |

- 내부 Snapshot은 **가상 디스크가 손상되면 같이 잃음** → Export도
- ⚠️ 설정 파일엔 **민감정보** 포함 → **공개 저장소(이 위키 포함) 업로드 ❌**

**기준 상태 기록 예**

```text
Hostname        : PA-VM-01
PAN-OS          : 10.2.3
Management IP   : 192.168.56.10/24
Gateway         : 192.168.56.1
Web UI / CLI    : Success
Commit          : Success
Memory / vCPU   : 10240MB / 4
```

---

## 🔬 9. 초기 구축 장애 분석

| 증상 | 확인 순서 |
|---|---|
| **노드가 안 켜짐** | GNS3 VM 실행? → GUI ↔ VM 연결 → 이미지 등록 → GNS3 VM 가용 메모리 · 디스크 → 중첩 가상화 · KVM → 다른 PA 노드가 자원 점유? |
| **Console 검은 화면** | 부팅 시간 더 필요 / Console Type / 자원 부족 / 디스크 인터페이스 · 이미지 연결 / KVM 가속 → **노드 삭제 전에 GNS3 Server 로그 · CPU** |
| **login은 되는데 암호 틀림** | 사용자 admin? → Caps Lock · 키보드 → 새 이미지인지 → Overlay 재사용? |
| **Ping은 되는데 Web UI 안 열림** | **https** 맞나 → TCP 443 → Web 관리 프로세스 → 브라우저 Proxy → 인증서 경고 뒤 Continue |
| **Mgmt IP 변경 후 끊김** | 정상일 수 있음 → Console에서 `show system info` → Host가 같은 서브넷? → ARP 캐시 · 브라우저 주소 → IP 충돌 |
| **Commit 실패** | `show jobs id` 의 Error → 누락된 참조 → `show config diff` → 오타 |

```powershell
Test-NetConnection 192.168.56.10 -Port 443     # Windows PowerShell: TcpTestSucceeded : True 인데 브라우저만 실패 → Proxy · TLS 경고 · 캐시
```

> 💡 네트워크 보안 6장 `nc -vz` 의 Windows 버전.

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **GNS3 GUI / GNS3 Server** | 토폴로지 그리는 화면 / 실제로 장비를 실행하는 엔진 |
| **GNS3 VM** | VMware 안에서 돌아가는 GNS3 실행 서버 (PA-VM이 여기서 돎) |
| **QEMU / KVM** | 가상머신 실행 프로그램 / 리눅스 하드웨어 가속 기능 |
| **중첩 가상화** | 가상머신 안에서 또 가상머신을 돌리는 것 (VT-x 필요) |
| **qcow2** | QEMU Copy-On-Write v2 가상 디스크 형식 |
| **Overlay Disk** | 원본은 두고 변경분만 기록하는 디스크 (투명 필름) |
| **Appliance Template** | GNS3에 장비를 등록해 둔 틀 (이미지 · CPU · 메모리 · NIC) |
| **Adapter 0 / Management** | PA-VM의 첫 번째 NIC = 관리 전용 인터페이스 |
| **ethernet1/x** | 데이터(사용자 트래픽) 인터페이스 |
| **Host-Only Network** | Host PC와 VM만 통신하는 격리망 |
| **GNS3 Cloud** | GNS3 토폴로지를 외부(VMnet 등)와 잇는 노드 |
| **set / commit / revert config** | Candidate 변경 / 적용 / 미적용 변경 전부 취소 |
| **run show config diff** | Candidate와 Running 차이 보기 |
| **save config / Export** | 장비 안 Snapshot 저장 / PC로 설정 파일 내려받기 |
| **ACC** | Application Command Center, 앱별 트래픽 요약 화면 |

## 🧠 자기 점검 문제

**Q1.** PA-VM Console은 열리는데 Web UI가 안 열린다. 어느 계층을 의심하나?
<details><summary>정답</summary>

QEMU · PAN-OS는 떠 있으니 **Management IP · 가상 Link(Cloud · VMnet) · 관리 서비스 준비 상태**를 의심한다. 부팅 직후면 더 기다린다.
</details>

**Q2.** PA-VM에 10GB를 주면 Windows 메모리에서 GNS3 VM 16GB와 별도로 10GB가 더 필요한가?
<details><summary>정답</summary>

아니다. PA-VM 10GB는 **GNS3 VM 16GB 안에서** 쓰인다. 남는 약 6GB로 GNS3 VM 자체와 컨테이너를 돌린다.
</details>

**Q3.** GNS3 Adapter 0과 Adapter 1은 PAN-OS에서 각각 무엇인가? Web UI에서 설정 위치는?
<details><summary>정답</summary>

Adapter 0 = **Management**(Device > Setup > Interfaces), Adapter 1 = **ethernet1/1** 데이터 인터페이스(Network > Interfaces).
</details>

**Q4.** 관리망으로 Bridged 대신 Host-Only를 권장하는 이유는?
<details><summary>정답</summary>

Host PC와 Lab VM만 통신하게 **격리**돼서 관리 인터페이스가 외부 LAN · 인터넷에 노출되지 않고 재현성이 높다.
</details>

**Q5.** `PA-VM login:` 이 보이면 Web UI도 바로 쓸 수 있나?
<details><summary>정답</summary>

아니다. 녹색 노드 → 부팅 메시지 → login → CLI 로그인 → **Web UI 준비** → Commit → 데이터 통신은 **각각 다른 단계**다. login 후 프로세스 상태를 확인하고 기다린다.
</details>

**Q6.** `set deviceconfig system ip-address ...` 를 입력했는데 IP가 안 바뀐다. 왜인가? 차이를 보는 명령은?
<details><summary>정답</summary>

**Commit을 안 해서** Candidate에만 있다. `run show config diff` 로 Candidate와 Running 차이를 확인하고 `commit` 한다.
</details>

**Q7.** `ping host 8.8.8.8` 은 되는데 `ping host time.google.com` 이 실패한다. 원인은?
<details><summary>정답</summary>

**DNS** 설정 또는 DNS 경로 문제.
</details>

**Q8.** Commit 결과가 Success였다. 이제 통신이 된다고 봐도 되나?
<details><summary>정답</summary>

아니다. 설정 구조가 유효하다는 뜻일 뿐, 실제 패킷이 기대한 경로 · 정책으로 처리되는지 **트래픽과 로그로 별도 검증**해야 한다.
</details>

**Q9.** `commit` · `save config to` · Export의 차이는?
<details><summary>정답</summary>

commit = Candidate를 Running에 **적용**, save config = Candidate를 장비 안에 **이름 있는 Snapshot**으로 저장, Export = 설정 파일을 **Host PC로 내려받아** 보관(디스크 손상 대비, 민감정보 주의).
</details>

**Q10.** 시간대 · NTP를 맞춰야 하는 이유 3가지.
<details><summary>정답</summary>

로그 사건 순서 분석, **인증서 유효기간 판단**, 외부 인증 연계, ELK 등 다른 로그와 상관분석.
</details>

## 📄 한 장 요약

- 계층: **Windows → VMware → GNS3 VM → QEMU/KVM → PA-VM**. 안 켜지면 GNS3 VM · 중첩 가상화부터
- **qcow2** = Copy-On-Write, Overlay에 변경분. 원본 이동 · 삭제 금지, 정당한 이미지만
- 자원: **4 vCPU · 10240MB · NIC 4개 · Telnet Console**. PA 10GB는 **GNS3 VM 16GB 안에**
- Template 이름 `PA-VM-PANOS-10.2.3-10G`, MD5/SHA 확인
- ⭐ **Adapter 0 = Management**, 1 = ethernet1/1(Untrust), 2 = 1/2(Trust), 3 = 1/3(DMZ) → 실제 검증
- 관리망 = **Host-Only(VMnet2, DHCP OFF)** + GNS3 Cloud → Adapter 0. Bridged ❌
- 준비 단계: 녹색 ≠ login ≠ CLI ≠ **Web UI** ≠ **Commit** ≠ **데이터 통신**
- 초기 계정 admin/admin(새 이미지) → **즉시 변경**
- `configure` → `set deviceconfig system ...` → `run show config diff` → **`commit`**. `revert config` 주의
- Mgmt 설정은 **Console에서** (IP 바꾸면 세션 끊김)
- 시간대 **Asia/Seoul** + NTP → 로그 · 인증서 · 상관분석
- 검증: `show system info` · `ping host` · `show clock` · **`show jobs` Result**
- **Commit Success ≠ 통신 성공**
- 백업: commit(적용) ≠ save config(내부 Snapshot) ≠ Export(PC 보관, 공개 금지)
