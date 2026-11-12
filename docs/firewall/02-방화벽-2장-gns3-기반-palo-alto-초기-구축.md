# 🔥 [AI 이용한 강력 방화벽 · 2장] GNS3 기반 Palo Alto VM-Series 초기 구축 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 2장. 1장에서 개념을 봤다면, 이번엔 **PAN-OS 10.2.3 VM을 GNS3에 올리고 관리 설정까지** 하는 장입니다. 강의 자료를 바탕으로 내 말로 풀어 쓴 복습용 노트입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | GNS3 · GNS3 VM · QEMU/KVM · qcow2(Copy-On-Write) · VMware Host-Only · PAN-OS CLI(set deviceconfig · commit · revert · show config diff · save config) · Web UI |
| ✍️ 한 줄 요약 | 구축은 **Windows → VMware → GNS3 VM → QEMU/KVM → PAN-OS** 여러 계층이라 장애 위치를 나눠 본다. **Adapter 0 = Management**, 이후 Adapter가 ethernet1/1부터. "부팅 메시지 → login 프롬프트 → CLI 로그인 → Web UI" 는 **서로 다른 준비 단계**. 관리 설정(IP · DNS · NTP · Time Zone)은 **Candidate에 쌓고 Commit**해야 반영, 끝나면 **기준 스냅샷 저장** |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [01-방화벽-1장-방화벽과-ngfw의-이해.md](./01-방화벽-1장-방화벽과-ngfw의-이해.md) · [../network-security/05-보안-5장-ssl-tls-기반-원격접속-vpn.md](../network-security/05-보안-5장-ssl-tls-기반-원격접속-vpn.md) (GNS3 실습) |

## 🧭 처음 읽는다면

> 🍼 **쉽게 말하면** — 새 경비 시스템(방화벽)을 건물에 **설치하는 날**이다. 아직 출입 규칙(정책)은 없고, 오늘은 ① 기계를 놓을 자리(GNS3)에 설치하고 ② 전원을 켜서 부팅이 끝났는지 단계별로 확인하고 ③ **관리실 전화번호(Management IP)** · 시계(NTP) · 비밀번호를 정하고 ④ 그 상태를 **사진으로 찍어 두는(백업)** 것까지.

## 📑 목차

1. [실습 환경의 계층 구조](#-1-실습-환경의-계층-구조)
2. [qcow2 이미지와 자원 설정](#-2-qcow2-이미지와-자원-설정)
3. [GNS3 Template과 NIC 매핑](#-3-gns3-template과-nic-매핑)
4. [관리망 연결과 최초 부팅](#-4-관리망-연결과-최초-부팅)
5. [PAN-OS CLI · Candidate · Commit](#-5-pan-os-cli--candidate--commit)
6. [관리자 암호 · Management 설정](#-6-관리자-암호--management-설정)
7. [검증 · Web UI · 백업](#-7-검증--web-ui--백업)
8. [초기 구축 장애 분석](#-8-초기-구축-장애-분석)
9. [자기 점검 문제](#9--자기-점검-문제)
10. [한 장 요약](#10--한-장-요약)

---

## 🟢 1. 실습 환경의 계층 구조 ⭐

```text
Windows 11 (Host)
 └ VMware Workstation
    └ GNS3 VM  ← GNS3 Server가 여기서 동작
       └ QEMU/KVM
          └ PAN-OS 10.2.3 (Palo Alto VM)
GNS3 GUI(Windows) ──제어──▶ GNS3 Server(GNS3 VM)
```

- **GNS3 GUI** = 화면(설계 · 조작), **GNS3 Server** = 실제로 노드를 실행
- **중첩 가상화**: VM(GNS3 VM) 안에서 또 VM(PAN-OS)을 돌림 → BIOS 가상화 · VMware "Virtualize Intel VT-x/EPT" · Windows Hyper-V · VBS 설정이 성능에 큰 영향
- ⭐ 계층이 다르니 **장애 위치를 구분**: GNS3 GUI 문제? GNS3 VM 자원? QEMU 실행? PAN-OS 설정?

## 🟢 2. qcow2 이미지와 자원 설정

- 이미지: `pa-vm-kvm-10.2.3.qcow2` (KVM용 PAN-OS 디스크)
- **qcow2** = QEMU 디스크 형식, **Copy-On-Write**: 원본 이미지는 그대로 두고 **변경분만 별도 Overlay**에 기록 → 원본 재사용 · 초기화 쉬움
- ⚠️ 이전에 쓴 Disk/Overlay에는 **바꾼 관리자 암호도 남아 있다** (그래서 "admin/admin이 안 먹는" 장애가 생김)
- 이미지는 **라이선스 · 사용 권한** 안에서만 사용, 외부 공유 ❌

| 구성 | 기준 |
|---|---|
| 노트북 | RAM **32GB** |
| GNS3 VM | vCPU 6 · **16GB** |
| Palo Alto VM | vCPU **4** · RAM **10GB** |
| 동시 실행 | **노드 수 제한** (메모리 부족 → 부팅 실패 · Web UI 느림) |

## 🔬 3. GNS3 Template과 NIC 매핑

- 등록: **Marketplace Appliance** 방식 또는 **수동 QEMU VM Template**
- Template 이름 규칙 예: `PA-VM-PANOS-10.2.3-10G` (버전 · 메모리를 이름에)

### NIC 매핑 ⭐

| GNS3 Adapter | PAN-OS 인터페이스 | 용도 |
|---|---|---|
| **Adapter 0** | **Management** | Web UI · SSH · 업데이트 |
| Adapter 1 | **ethernet1/1** | Untrust / 외부망 |
| Adapter 2 | **ethernet1/2** | Trust / 내부망 |
| Adapter 3 | ethernet1/3 | DMZ / Server망 |

⚠️ "보통 이렇다"일 뿐 **실제 Template에서 검증**한다. 관리 · 데이터 인터페이스를 혼동하면 "케이블은 꽂았는데 Web UI가 안 열림" / "데이터가 관리 포트로 감" 같은 장애

## 🟢 4. 관리망 연결과 최초 부팅

### 관리망 예시

| 장치 | 인터페이스 | 주소 |
|---|---|---|
| Windows Host | VMware **Host-Only** Adapter | **192.168.56.1/24** |
| Palo Alto | **Management** | **192.168.56.10/24** |
| Mgmt Gateway | (선택) | 192.168.56.1 또는 별도 Router |

- GNS3에선 **Cloud 노드**로 Host-Only 네트워크에 Management를 연결
- ⚠️ Host-Only엔 외부 Gateway가 없으면 Default Gateway를 넣어도 **인터넷(업데이트 · NTP · DNS)은 안 됨**. Web UI 로컬 접속만 필요하면 같은 서브넷이면 충분

### 부팅 준비 상태는 단계별로 다르다 ⭐

| 보이는 것 | 의미 |
|---|---|
| GNS3 Node가 **녹색** | QEMU 프로세스 실행 중 (OS는 아직) |
| Console에 부팅 메시지 | Guest OS 시작 중 |
| `PA-VM login:` | Console 인증 가능 |
| CLI 로그인 성공 | 관리 CLI 프로세스 동작 |
| **Web UI 접속 가능** | HTTPS 관리 서비스 준비 완료 |

→ 녹색 = 다 준비된 게 아니다. 부팅 직후엔 몇 분 기다린다

- 초기 로그인: **admin / admin** (첫 로그인 후 **변경 필수**)
- ⚠️ **강제 종료(Stop) 피하기** → 디스크 · 설정 DB 손상 가능. 끌 땐 `request shutdown system`

> 🍼 녹색 불 = 전원만 들어온 상태. 직원이 출근해 자리에 앉고(로그인), 창구를 열어야(Web UI) 업무 가능.

## 🟢 5. PAN-OS CLI · Candidate · Commit ⭐

```text
admin@PA-VM> configure                  ! Operational → Configuration
admin@PA-VM# set deviceconfig system ?  ! 자동완성 · 도움말 (Tab, ?)
admin@PA-VM# run show config diff       ! Candidate vs Running 차이 (Configuration 모드에서 Operational 명령은 run)
admin@PA-VM# commit                     ! Candidate → Running 반영
admin@PA-VM# revert config              ! 아직 Commit 안 한 변경 취소
admin@PA-VM# exit
```

| 명령 | 의미 |
|---|---|
| `configure` | 설정 모드 진입 |
| `set ...` | **Candidate**에 설정 추가 (아직 반영 ❌) |
| `run show config diff` | Commit 전 **무엇이 바뀌는지** 확인 |
| `commit` | Candidate → **Running** |
| `revert config` | Commit 전 변경 **취소** |

> 💡 Cisco는 명령 즉시 적용 + `copy run start` 로 저장. PAN-OS는 **Commit 전엔 반영 안 됨** → 실수해도 revert 가능

## 🟢 6. 관리자 암호 · Management 설정

```text
configure
set mgt-config users admin password            ! 관리자 암호 변경 (프롬프트로 입력)
set deviceconfig system hostname PA-VM-01
set deviceconfig system type static
set deviceconfig system ip-address 192.168.56.10
set deviceconfig system netmask 255.255.255.0
set deviceconfig system default-gateway 192.168.56.1
set deviceconfig system dns-setting servers primary 8.8.8.8
set deviceconfig system dns-setting servers secondary 1.1.1.1
set deviceconfig system timezone Asia/Seoul
set deviceconfig system ntp-servers primary-ntp-server ntp-server-address time.google.com
set deviceconfig system ntp-servers secondary-ntp-server ntp-server-address pool.ntp.org
show deviceconfig system                       ! Candidate 확인
run show config diff
commit
exit
```

- 암호: 길고 복잡하게, 문서 · 위키 · 화면에 평문 ❌ (보안 4장 PSK 원칙). 잊으면 초기화(Overlay 삭제 · 재배포)
- **NTP · Time Zone 중요**: 로그 시간이 틀리면 사고 분석 · 인증서 검증 실패 (보안 3 · 10장)
- ⚠️ Management IP를 바꾸고 Commit하면 **원격 접속이 끊김** → 새 주소로 재접속 (콘솔 준비)

## 🟢 7. 검증 · Web UI · 백업

### CLI 검증

```text
show system info                ! hostname PA-VM-01, ip-address 192.168.56.10, sw-version 10.2.3
show interface management
ping host 192.168.56.1          ! Gateway
ping host time.google.com       ! DNS 확인 (이름으로)
show clock                      ! 시간 · 타임존
show jobs all                   ! Commit Job 결과 (show jobs id <번호>)
show system resources / show system software status / show interface all
show log system direction equal backward   ! 최근 시스템 로그부터
```

### Web UI

- 브라우저 `https://192.168.56.10` → **자체 서명 인증서 경고**(NET::ERR_CERT_AUTHORITY_INVALID) — Lab에선 정상(보안 3장: 운영에선 신뢰된 인증서로 교체)
- 메뉴: **Dashboard · ACC · Monitor · Policies · Objects · Network · Device**
- Management 설정 위치: `Device > Setup > Management` / `Interfaces` / `Services`
- **관리 서비스 제한**: Management 인터페이스에서 HTTPS · SSH만, **Telnet · HTTP 끄기**, 허용 IP(Permitted IP) 제한

Windows에서 포트 확인: `Test-NetConnection 192.168.56.10 -Port 443`

### Commit 동작

- 왜 필요? 여러 변경을 **한 번에 검증 · 반영**, 실수 시 Commit 전 되돌리기
- Commit 전: `show config diff` 로 의도한 변경만 있는지
- 결과: **성공 / 경고(Warning) / 실패** → 실패면 메시지 읽고 Candidate 수정. 경고도 읽기
- Commit 중 재부팅 · 중복 Commit ❌

### 기준 백업 ⭐

```text
configure
save config to baseline-02-initial-management.xml    ! Named Configuration Snapshot
exit
```

- Web UI: `Device > Setup > Operations` → Save · **Export** named configuration snapshot (파일로 PC에 보관)
- 장마다 **baseline 스냅샷**을 남겨 두면 다음 실습이 꼬여도 그 시점으로 복구

**기준 상태 기록 예**: Hostname PA-VM-01 / PAN-OS 10.2.3 / Mgmt IP 192.168.56.10/24 / GW 192.168.56.1 / Web UI · CLI · Commit 성공 / Memory 사용률

## 🔬 8. 초기 구축 장애 분석

| 증상 | 확인 |
|---|---|
| Node가 시작 안 됨 | GNS3 VM 메모리 · vCPU, 중첩 가상화 설정, 이미지 경로 |
| Console이 검은 화면 | 부팅 시간 기다리기, Console 종류, 자원 부족 |
| `PA-VM login:` 은 뜨는데 **암호가 안 맞음** | 이전 Overlay에 **변경된 암호**가 남음 → 원래 암호 or 새 노드 |
| CLI는 되는데 **Web UI 안 열림** | 아직 관리 서비스 준비 중, Management IP · 서브넷 · Host-Only 연결, Adapter 0 매핑 |
| ping은 되는데 Web UI 안 열림 | HTTPS 서비스 허용 여부(Services), 브라우저 인증서 경고, **443 포트** (`Test-NetConnection`) |
| Mgmt IP 변경 후 접속 끊김 | **정상** — 새 IP로 접속, PC가 같은 서브넷인지 |
| Commit 실패 | 오류 메시지 · `show jobs id`, 잘못된 값 수정 |
| Web UI 매우 느림 | 메모리 · CPU 부족, 동시 노드 수, 부팅 직후 초기화 |

> 💡 보안 4 · 5장처럼 **아래 계층부터**: Host 자원 → GNS3 VM → QEMU → PAN-OS 프로세스 → 관리 서비스 → 브라우저

## 9. 🧠 자기 점검 문제

**Q1.** GNS3 노드가 녹색이면 Palo Alto를 바로 쓸 수 있나?
<details><summary>정답</summary>

아니다. 녹색 = QEMU 프로세스 실행일 뿐. 부팅 메시지 → login 프롬프트 → CLI 로그인 → **Web UI 준비**는 각각 다른 단계다.
</details>

**Q2.** GNS3 Template의 일반적인 Adapter 0과 Adapter 1의 PAN-OS 매핑은?
<details><summary>정답</summary>

Adapter 0 = **Management**, Adapter 1 = **ethernet1/1**(이후 1/2, 1/3 …). 실제 Template에서 검증해야 한다.
</details>

**Q3.** `set deviceconfig system ip-address ...` 를 입력했는데 Management IP가 안 바뀌었다. 왜인가?
<details><summary>정답</summary>

`set` 은 **Candidate**에만 들어간다. **`commit`** 해야 Running에 반영된다.
</details>

**Q4.** Commit 전에 무엇이 바뀌는지 확인하는 명령과, 변경을 취소하는 명령은?
<details><summary>정답</summary>

`run show config diff`(Configuration 모드) / `revert config`.
</details>

**Q5.** qcow2의 Copy-On-Write 때문에 생길 수 있는 "암호" 관련 장애는?
<details><summary>정답</summary>

이전에 쓴 Overlay에 **변경한 관리자 암호가 남아** 있어 기본 암호(admin)로 로그인이 안 될 수 있다.
</details>

**Q6.** Host-Only 관리망에서 Default Gateway를 넣었는데 NTP · 업데이트가 안 된다. 왜인가?
<details><summary>정답</summary>

Host-Only 네트워크엔 외부로 나가는 Gateway가 없어서 인터넷 통신이 안 된다. Web UI 로컬 접속만 가능.
</details>

**Q7.** Palo Alto VM을 끌 때 GNS3에서 강제 Stop 대신 무엇을 써야 하나?
<details><summary>정답</summary>

`request shutdown system`. 강제 종료는 디스크 · 설정 손상 위험.
</details>

**Q8.** 초기 관리 설정을 마친 뒤 해야 할 일과 명령은?
<details><summary>정답</summary>

기준 스냅샷 백업: `save config to baseline-02-initial-management.xml` (Web UI Device > Setup > Operations에서 Export도).
</details>

## 10. 📄 한 장 요약

- 계층: **Windows → VMware → GNS3 VM(Server) → QEMU/KVM → PAN-OS 10.2.3** — 장애 위치 구분
- 이미지 `pa-vm-kvm-10.2.3.qcow2`, **Copy-On-Write**(Overlay에 변경 · 암호 남음)
- 자원: 노트북 32GB, GNS3 VM 6 vCPU/16GB, **PA-VM 4 vCPU/10GB**, 동시 노드 제한
- **Adapter 0 = Management**, 1 = ethernet1/1(Untrust), 2 = 1/2(Trust), 3 = 1/3(DMZ) — 검증 필수
- 관리망: Host-Only **192.168.56.1** ↔ PA **192.168.56.10/24**
- 준비 단계: 녹색 ≠ 부팅 ≠ login ≠ CLI ≠ **Web UI**. 초기 admin/admin → 변경. 끌 땐 `request shutdown system`
- CLI: `configure` → `set`(Candidate) → `run show config diff` → **`commit`** / `revert config`
- 설정: hostname · static IP · DNS · **NTP · Asia/Seoul** → Commit
- 검증: `show system info` · `ping host` · `show clock` · `show jobs all` · `show log system`
- Web UI `https://192.168.56.10`(인증서 경고 정상), Device > Setup, 관리 서비스 최소화
- **baseline 스냅샷** 저장 · Export
