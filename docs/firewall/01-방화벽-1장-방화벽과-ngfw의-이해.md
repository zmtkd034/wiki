# 🔥 [AI 이용한 강력 방화벽 · 1장] 방화벽과 차세대 방화벽(NGFW)의 이해 — 공부 노트

> ⚠️ **과목 구분**: 중간평가 범위의 **"AI 이용한 강력 방화벽"** 과목 1장입니다. Palo Alto Networks VM-Series(PAN-OS 10.2.3)를 GNS3에 올려서 실습하는 과목이고, 네트워크 보안 과목(9장 ACL · 10장 NAT · 11장 DMZ)을 **실제 방화벽 제품으로** 옮기는 과정입니다.
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 💡 표시는 네트워크 보안 과목 노트와 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | Stateful Firewall · NGFW · PAN-OS 10.2.3 · VM-Series · App-ID · User-ID · Content-ID · Security Profile · Management/Data Plane · Candidate/Running Config · Commit · GNS3 |
| ✍️ 한 줄 요약 | 방화벽은 **신뢰 수준이 다른 영역 사이 통신을 정책으로 통제**한다. 포트 · IP만으론 요즘 앱 · 사용자 · 암호화 트래픽을 구분 못 해서, **NGFW는 애플리케이션(App-ID) · 사용자(User-ID) · 콘텐츠/위협(Content-ID)** 을 정책에 결합한다. **Allow ≠ 위협 검사**, AI는 탐지를 **보조**할 뿐 정책 책임을 대신하지 않는다 |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [../network-security/09-보안-9장-acl-기반-네트워크-접근제어.md](../network-security/09-보안-9장-acl-기반-네트워크-접근제어.md) (Stateless ACL) · [../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md](../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md) (Zone · Stateful Firewall) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 방화벽의 진화는 **건물 경비원의 진화**다. ① 옛날 경비원(패킷 필터)은 "몇 호실 가요?(포트)"만 물었다. ② 다음 경비원(상태 기반)은 "아까 들어간 사람이 나오는 거네"를 **기억**한다. ③ 요즘 경비원(NGFW)은 "**누구**(User-ID)신데, **무슨 일**(App-ID)로 가시고, **가방 안**(Content-ID)엔 뭐가 있죠?"까지 확인한다. 그리고 AI는 경비원 옆의 **수상한 사람 탐지 카메라** — 도움은 되지만 최종 판단과 출입 규칙은 사람이 정한다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 7 → 10(문제)
- 🔬 **2회독**: 6(PAN-OS 구조) → 8(실습 환경 · CLI) → 9(오해)

## 📑 목차

1. [방화벽이 필요한 이유와 한계](#-1-방화벽이-필요한-이유와-한계)
2. [방화벽의 발전 과정](#-2-방화벽의-발전-과정)
3. [상태 기반 검사(Stateful Inspection)](#-3-상태-기반-검사stateful-inspection)
4. [포트 기반 정책의 한계와 NGFW의 정책 문맥](#-4-포트-기반-정책의-한계와-ngfw의-정책-문맥)
5. [App-ID · User-ID · Content-ID와 Single-Pass](#-5-app-id--user-id--content-id와-single-pass)
6. [Palo Alto 방화벽의 핵심 구조](#-6-palo-alto-방화벽의-핵심-구조)
7. [AI · 머신러닝은 어디에 쓰이나](#-7-ai--머신러닝은-어디에-쓰이나)
8. [실습 환경과 PAN-OS CLI 기본](#-8-실습-환경과-pan-os-cli-기본)
9. [자주 하는 오해와 정책 원칙](#-9-자주-하는-오해와-정책-원칙)
10. [자기 점검 문제](#10--자기-점검-문제)
11. [한 장 요약](#11--한-장-요약)

---

## 🟢 1. 방화벽이 필요한 이유와 한계

네트워크를 연결하면 **정상 통신과 함께 공격 경로도 생긴다.** 방화벽 = **신뢰 수준이 다른 네트워크 영역 사이**(인터넷 ↔ 내부, 내부 ↔ DMZ)의 통신을 **정책에 따라** 허용 · 차단 · 기록하는 장비.

**방화벽이 해결 못 하는 것** ⚠️ (보안 11장 "DMZ가 못 하는 것"과 같은 이야기)
- 허용된 경로로 들어오는 공격, 앱 자체 취약점, 탈취된 계정, 패치 미적용, 방화벽을 **거치지 않는** 트래픽(같은 Zone 내부 등), 잘못 설계된 정책

---

## 🟢 2. 방화벽의 발전 과정 ⭐

| 세대 | 판단 기준 | 장점 | 한계 |
|---|---|---|---|
| **패킷 필터링** | IP · 포트 · 프로토콜 (패킷마다) | 빠름, 단순 | 응답 트래픽 · 세션 이해 ❌ (= 보안 9장 **Stateless ACL**) |
| **상태 기반(Stateful)** | + **세션 상태**(Session Table) | 응답 자동 허용, 위조 패킷 차단 | 포트 = 앱이라고 가정 |
| **애플리케이션 게이트웨이 / 프록시** | 앱 프로토콜 대신 중계 | 앱 수준 검사 | 느림, 프로토콜마다 프록시 필요 |
| **UTM** | 방화벽 + IPS + AV + URL 필터 **한 박스** | 중소규모에 편리 | 기능을 순서대로 거쳐 **성능 저하** |
| **NGFW (차세대)** | **앱 · 사용자 · 콘텐츠**를 정책에 결합, **Single-Pass** | 포트와 무관하게 앱 식별 | 라이선스 · 설계 · 운영 역량 필요 |

> 🍼 패킷 필터 = 호수만 묻는 경비원, Stateful = 들어간 사람을 기억하는 경비원, NGFW = 신분 · 목적 · 가방까지 보는 경비원.

---

## 🟢 3. 상태 기반 검사(Stateful Inspection)

- TCP 연결(3-Way Handshake → 데이터 → 종료)을 **세션**으로 추적 (보안 6장)
- **Session Table**: 출발지 · 목적지 IP · 포트 · 프로토콜 · 상태 · Zone 등을 기록 → **허용된 세션의 응답은 자동 통과**, 세션 없는 패킷(위조 ACK 등)은 차단
- **UDP · ICMP**는 연결 개념이 없어도 요청 · 응답 쌍을 **가상 세션 + Timeout**으로 추적
- 장점: 응답 규칙을 따로 쓸 필요 없음 (보안 9장 · 11장에서 `established` 로 고생한 것과 대비)
- 한계: **허용된 포트 안에서 무엇이 오가는지**는 모름 (TCP 443이면 다 웹이라고 믿음)

> 💡 보안 11장 6절 표의 Stateful Firewall이 바로 이것. AWS **Security Group**도 Stateful.

---

## 🟢 4. 포트 기반 정책의 한계와 NGFW의 정책 문맥

### 포트 기반의 한계 ⭐
1. **포트 ≠ 애플리케이션**: TCP 443 위엔 웹 · 메신저 · 파일 공유 · 터널링 · 악성 C2가 다 올라탈 수 있고, 앱이 **비표준 포트**를 쓰기도 함 → "443 허용 = 필요한 웹만 허용"이 **아니다**
2. **IP ≠ 사용자**: DHCP · VPN · 공용 PC 때문에 IP로 "누구"인지 알기 어려움
3. **암호화로 가시성 감소**: TLS 안의 내용은 복호화 없이 못 봄 (보안 3장 · 6장)

### NGFW가 정책에 결합하는 문맥

| 문맥 | 질문 | Palo Alto 기술 |
|---|---|---|
| **애플리케이션** | 무슨 앱인가? (포트와 무관) | **App-ID** |
| **사용자** | 누구인가? (IP가 아니라 계정 · 그룹) | **User-ID** |
| **콘텐츠 · 위협** | 내용에 위협 · 악성 파일 · 위험 URL이 있나? | **Content-ID** + Security Profile |

> ⚠️ **허용 정책(Allow)과 보안 검사는 별개다.** Security Policy에서 Allow만 하면 통과만 시킨다. 위협 검사를 하려면 그 규칙에 **Security Profile**(Antivirus · Anti-Spyware · Vulnerability Protection · URL Filtering · File Blocking · WildFire)을 **붙여야** 한다.

---

## 🟢 5. App-ID · User-ID · Content-ID와 Single-Pass

| 기술 | 하는 일 | 예 |
|---|---|---|
| **App-ID** | 트래픽 패턴 · 시그니처 · 프로토콜 해석으로 **앱 식별** (포트와 무관) | "TCP 443인데 실제론 web-browsing / ssl / youtube" |
| **User-ID** | IP ↔ **사용자 · 그룹** 매핑 (AD 로그인 이벤트, Captive Portal 등) | "10.10.10.10 = 영업팀 kim" |
| **Content-ID** | 허용된 트래픽 **안의 내용** 검사: 위협 · 바이러스 · 스파이웨어 · URL · 파일 · 데이터 | Security Profile로 동작 |

**세 기술의 관계**: "**누가**(User-ID) **무슨 앱으로**(App-ID) 통신하는데, **안에 위험한 게**(Content-ID) 있나?"를 한 정책에서 판단

### Single-Pass 처리
패킷을 **한 번만 해석**하고 그 결과로 App-ID · User-ID · Content-ID 검사를 **병렬로** 수행 → 기능마다 패킷을 다시 풀어 보는 UTM보다 **성능 저하가 적다**

> 🍼 UTM = 검사대 5개를 줄 서서 차례로 통과, Single-Pass = 가방을 한 번 열어 놓고 검사원 여러 명이 동시에 보기.

---

## 🟢 6. Palo Alto 방화벽의 핵심 구조

| 구성 | 역할 |
|---|---|
| **PAN-OS** | Palo Alto 방화벽 운영체제 (실습: **10.2.3**) |
| **VM-Series** | 가상머신 형태의 Palo Alto 방화벽 (GNS3 · VMware · AWS 등) |
| **Management Plane** | **설정 · 관리**: Web UI, CLI, 로그, 리포트, 콘텐츠 업데이트 |
| **Data Plane** | **실제 트래픽 전달 · 검사**: 라우팅, 세션, App-ID, 위협 검사 |

⚠️ Management 인터페이스(Web UI 접속)가 되는 것과 **데이터 인터페이스(ethernet1/x)로 사용자 트래픽이 흐르는 것은 별개**

### Candidate Configuration vs Running Configuration ⭐

| | Candidate | Running |
|---|---|---|
| 의미 | **편집 중인** 설정 (초안) | **실제로 동작 중인** 설정 |
| 반영 | 변경해도 바로 적용 ❌ | **Commit** 해야 Candidate → Running |

> 🍼 Candidate = 문서 편집기의 **저장 안 한 초안**, Commit = **저장 + 게시**. Cisco는 명령 즉시 적용(running-config)이라 이 차이가 시험 단골.

### Security Zone과 정책 방향
- 정책은 **출발 Zone → 목적 Zone** 으로 쓴다 (보안 11장 Zone 개념의 제품 구현)
- **Intrazone**(같은 Zone 안) vs **Interzone**(다른 Zone 사이) — 기본 동작은 3 · 4장에서 자세히
- Zone 설계 원칙: 신뢰 수준 · 역할별로 나누기 (Untrust · Trust · DMZ · Server …)

---

## 🔬 7. AI · 머신러닝은 어디에 쓰이나

| 규칙 기반 탐지 | ML 기반 탐지 |
|---|---|
| 알려진 시그니처 · 패턴과 **정확히 일치**해야 탐지 | 학습한 특징으로 **알려지지 않은 위협**도 **확률적으로** 추정 |
| 오탐 적고 설명 쉬움, 신종 공격엔 약함 | 신종 공격에 강함, **오탐 · 미탐**과 설명 어려움 |

**Palo Alto의 AI · ML 연계 (고급 구독 기능)**: Advanced Threat Prevention · **Advanced URL Filtering**(실시간 URL 분석) · **Advanced WildFire**(파일 샌드박스 분석) · **Advanced DNS Security**(악성 DNS 탐지) · 클라우드 위협 인텔리전스

⚠️ **"AI 방화벽" ≠ 관리자 판단을 완전히 대신**. 사람이 계속 할 일: 보호 자산 · 통신 요구사항 정의, 정책 · 프로파일 설계, **탐지 결과 검증**(확률적이라 오탐 · 미탐 가능 — AI 노트 혼동행렬, 보안 8장 오탐/미탐), 예외 승인, 사고 대응

> 💡 AI 기능 대부분은 **라이선스(구독)** 가 필요 → 로컬 GNS3 실습에선 기본 기능, **AWS VM-Series 과정**(2부)에서 확장

---

## 🔬 8. 실습 환경과 PAN-OS CLI 기본

### 표준 실습 환경

| 항목 | 기준 |
|---|---|
| Host | Windows 11, i7급(가상화 ON), RAM **32GB**, VMware Workstation |
| 에뮬레이터 | **GNS3 + GNS3 VM** (vCPU 6 · 16GB) |
| Palo Alto VM | vCPU **4** · RAM **10GB**, **PAN-OS 10.2.3** |
| Client · Server | **VPCS**(주소 · ping) · 경량 Linux 컨테이너(curl · ssh) |

- 10GB = **부팅 확인 기준**일 뿐 "항상 충분"이 아님
- 로컬 = 비용 없이 반복 · 스냅샷, **AWS** = 실제 VPC · Subnet · Route Table · ENI · Marketplace 라이선스 학습 (⚠️ 소프트웨어 + EC2 · EBS · 데이터 전송 **비용** → 실습 후 종료 철저)

### 인터페이스 역할

| PAN-OS 인터페이스 | GNS3 연결 | 역할 |
|---|---|---|
| **Management** | 관리망 / GNS3 Cloud | Web UI · SSH/CLI 관리 |
| **ethernet1/1** | 외부망 / GNS3 NAT | **Untrust** 데이터 트래픽 |
| **ethernet1/2** | 내부 Client망 | **Trust** 데이터 트래픽 |
| ethernet1/3 | 선택: Server/DMZ망 | DMZ · Server Zone |

데이터 인터페이스엔 각 서브넷의 **Gateway 주소** → **Layer 3 Interface + Security Zone + Virtual Router**에 연결 (3장)

### CLI 두 모드 ⭐

| 모드 | 프롬프트 | 용도 |
|---|---|---|
| **Operational** | `admin@PA-VM>` | 상태 조회 · ping · 로그 · 세션 |
| **Configuration** | `admin@PA-VM#` | 설정 생성 · 변경 (`configure` 로 진입, `exit` 로 나옴) |

> 💡 Cisco의 `>` / `#`(enable · configure terminal)와 비슷하지만, PAN-OS는 Configuration 변경이 **Commit 전까지 반영 안 됨**. Tab · `?` 로 자동완성 · 도움말

### 첫 상태 확인 (2장 구축 후)

```text
show system info            ! hostname, ip-address(Mgmt), default-gateway, model, serial, sw-version(10.2.3), app-version, av-version
show system resources       ! CPU · Memory · Process (top과 비슷). 부팅 직후엔 초기화 중일 수 있음
show system software status ! 프로세스 상태
show interface all          ! 인터페이스 상태
show session info           ! 세션 요약
show interface management   ! Management 연결
```

- app-version · av-version이 오래됐거나 비어 있으면 **라이선스 · 콘텐츠 업데이트** 상태 영향

---

## 🟢 9. 자주 하는 오해와 정책 원칙

| 오해 ❌ | 사실 ✅ |
|---|---|
| Web UI가 열리면 방화벽이 다 정상 | Management Plane만 확인한 것. **Data Plane · 인터페이스 · 정책**은 따로 |
| 인터페이스를 연결하면 자동으로 통신된다 | **IP · Zone · Virtual Router · Security Policy · Commit**이 다 필요 |
| TCP 443을 허용하면 필요한 웹만 허용된다 | 443 위의 **모든 앱**이 통과 → **App-ID**로 제한 |
| Allow를 선택하면 위협도 자동 검사된다 | **Security Profile을 붙여야** 검사 |
| 메뉴가 보이면 라이선스 기능도 다 동작 | 고급 기능은 **구독 라이선스** 필요 |
| AI가 정책을 자동으로 완성한다 | AI는 **탐지 보조**, 정책 책임은 관리자 |
| 10GB로 부팅됐으니 항상 충분 | 부팅 확인 기준일 뿐 |

### 보안 운영 정책 원칙 (보안 9 · 11장과 같다)
1. **기본 차단 + 명시적 허용** (Default Deny)
2. **구체적인 규칙을 위에** (첫 일치)
3. 규칙 **이름 · 설명**을 의미 있게 (Owner · 목적)
4. **로그를 포함해 검증** (Traffic Log로 증명 — 5장)

---

## 10. 🧠 자기 점검 문제

**Q1.** 패킷 필터링 방화벽과 상태 기반 방화벽의 차이는?
<details><summary>정답</summary>

패킷 필터는 **패킷마다** IP · 포트만 보고 판단(응답 규칙 따로 필요). 상태 기반은 **Session Table**로 세션을 추적해 허용된 세션의 응답은 자동 통과, 세션 없는 패킷은 차단.
</details>

**Q2.** "TCP 443만 허용하면 필요한 웹만 허용된다"가 틀린 이유는?
<details><summary>정답</summary>

443 위에 웹 외에도 메신저 · 파일 공유 · 터널링 · 악성 C2 등 **여러 앱**이 올라갈 수 있다. 포트 ≠ 앱 → **App-ID**로 앱 단위로 제한해야 한다.
</details>

**Q3.** App-ID · User-ID · Content-ID를 각각 한 줄로.
<details><summary>정답</summary>

App-ID = 포트와 무관하게 **앱 식별**, User-ID = IP를 **사용자 · 그룹**에 매핑, Content-ID = 허용된 트래픽 **내용의 위협 · 파일 · URL 검사**(Security Profile).
</details>

**Q4.** Security Policy에서 Allow만 설정하면 위협 검사가 되나?
<details><summary>정답</summary>

안 된다. Allow는 통과만 시킨다. 위협 검사는 그 규칙에 **Security Profile**(AV · Anti-Spyware · Vulnerability · URL · File Blocking · WildFire)을 붙여야 한다.
</details>

**Q5.** Management Plane과 Data Plane의 역할은?
<details><summary>정답</summary>

Management Plane = 설정 · 관리(Web UI · CLI · 로그 · 업데이트), Data Plane = 실제 트래픽 전달 · 세션 · App-ID · 위협 검사.
</details>

**Q6.** Candidate Configuration과 Running Configuration의 차이, 변경을 실제로 적용하는 작업은?
<details><summary>정답</summary>

Candidate = 편집 중인 설정, Running = 동작 중인 설정. **Commit**해야 Candidate가 Running에 반영된다.
</details>

**Q7.** Single-Pass 처리의 장점은?
<details><summary>정답</summary>

패킷을 한 번만 해석하고 App-ID · User-ID · Content-ID 검사를 병렬로 수행해, 기능마다 순서대로 검사하는 UTM보다 **성능 저하가 적다**.
</details>

**Q8.** 규칙 기반 탐지와 ML 기반 탐지의 차이, AI 탐지 결과를 그대로 믿으면 안 되는 이유는?
<details><summary>정답</summary>

규칙 기반 = 알려진 시그니처와 일치해야 탐지(신종에 약함), ML = 특징으로 신종도 **확률적**으로 추정. 확률적이라 **오탐 · 미탐**이 생기므로 관리자가 검증해야 한다.
</details>

**Q9.** PAN-OS CLI의 두 모드와 프롬프트는?
<details><summary>정답</summary>

Operational Mode(`admin@PA-VM>`, 상태 조회) · Configuration Mode(`admin@PA-VM#`, 설정 변경, `configure` 로 진입).
</details>

**Q10.** Web UI에 접속된다고 사용자 트래픽이 흐른다고 볼 수 있나?
<details><summary>정답</summary>

아니다. Web UI는 **Management 인터페이스**, 사용자 트래픽은 **ethernet1/x 데이터 인터페이스**로 흐르며 IP · Zone · Virtual Router · Security Policy · Commit이 따로 필요하다.
</details>

## 11. 📄 한 장 요약

- 방화벽 = 신뢰 수준이 다른 영역 사이 통신을 **정책으로 통제**. 허용된 경로 공격 · 앱 취약점 · 계정 탈취는 못 막음
- 진화: **패킷 필터**(Stateless) → **Stateful**(Session Table) → 프록시 → **UTM**(한 박스, 느림) → **NGFW**(앱 · 사용자 · 콘텐츠, Single-Pass)
- 포트 ≠ 앱, IP ≠ 사용자, 암호화 = 가시성 감소 → **App-ID · User-ID · Content-ID**
- ⭐ **Allow ≠ 위협 검사** → Security Profile을 붙여야
- PAN-OS: **Management Plane**(관리) / **Data Plane**(트래픽). **Candidate → Commit → Running**
- 정책은 **Zone → Zone**, Intrazone vs Interzone
- AI · ML = 신종 위협 **확률적 탐지 보조**(WildFire · Advanced URL · DNS Security · Threat Prevention), **정책 책임은 사람**, 고급 기능은 라이선스
- 실습: GNS3 + **PAN-OS 10.2.3**, 4 vCPU · 10GB, Mgmt / ethernet1/1 Untrust / 1/2 Trust / 1/3 DMZ
- CLI: Operational(>) · Configuration(#), `show system info` 등
- 원칙: 기본 차단 · 구체적 규칙 위 · 이름 · 설명 · **로그로 검증**
