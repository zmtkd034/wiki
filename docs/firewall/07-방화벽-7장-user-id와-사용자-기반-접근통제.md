# 🔥 [AI 이용한 강력 방화벽 · 7장] User-ID와 사용자 기반 접근통제 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 **7장**. 6장에서 "**무슨 앱**"을 봤다면, 이번엔 "**누가**"를 정책에 넣습니다. App-ID + User-ID = "**어떤 사용자가 어떤 앱을 쓸 수 있나**".
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다(강의 슬라이드 제외). 💡 표시는 앞 장 · 네트워크 보안 과목과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | User-ID · IP-to-User Mapping · Group Mapping · Integrated/Windows User-ID Agent · GlobalProtect · Authentication Portal · Syslog · XML API · TS Agent · Enable User Identification(Zone) · known-user/unknown · LDAP Server Profile · show user ip-user-mapping · set user-id data |
| ✍️ 한 줄 요약 | IP는 **위치**지 **사람**이 아니다. User-ID는 **Source IP → 사용자 이름(IP-to-User Mapping) → 그룹(Group Mapping)** 을 연결해 정책 · 로그에 **Identity**를 더한다. User-ID는 **인증 자체가 아니라 다른 시스템의 인증 결과를 수집**하는 것. **사용자가 들어오는 Zone에 Enable User Identification**, **이름 형식 일치**, **Mapping 전에 NAT되지 않게**, DHCP · 공유 IP는 Timeout · TS Agent로 관리 |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [06-방화벽-6장-app-id와-application-기반-제어.md](./06-방화벽-6장-app-id와-application-기반-제어.md) · [05-방화벽-5장-nat-policy와-traffic-log-기반-검증.md](./05-방화벽-5장-nat-policy와-traffic-log-기반-검증.md) · [../network-security/05-보안-5장-ssl-tls-기반-원격접속-vpn.md](../network-security/05-보안-5장-ssl-tls-기반-원격접속-vpn.md) (VPN Pool · MFA) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 지금까지 경비원은 "**3층 12번 자리(IP)** 에 앉은 사람"을 기준으로 출입을 허락했다. 그런데 자리는 바뀌고(DHCP), 공용 자리(터미널 서버)는 여러 명이 쓴다. User-ID는 경비원에게 **"지금 12번 자리엔 앨리스가 앉아 있어"라는 출근 기록(Mapping)** 을 넘겨주는 시스템이다. 경비원이 직접 신분증을 검사하는 게 아니라 **인사팀(AD · VPN · 로그인 포털)의 출근 기록을 받아 쓴다**는 게 핵심.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 6(known/unknown) → 8(NAT · DHCP) → 문제
- 🔬 **2회독**: 5(실습) → 7(LDAP · Group) → 9(장애) → 10(운영)

## 🎯 학습 목표 체크리스트

- [ ] IP 기반 정책의 한계(DHCP · 이동 · 공유 IP)를 설명할 수 있다
- [ ] **IP-to-User Mapping과 Group Mapping**을 구분할 수 있다
- [ ] **User-ID ≠ 인증**: 다른 시스템의 인증 결과를 수집한다는 점을 설명할 수 있다
- [ ] Mapping 수집 방식 7가지와 적합한 환경을 말할 수 있다
- [ ] Zone에 User Identification을 켜고, 사용자 이름 형식을 맞출 수 있다
- [ ] Lab에서 수동 Mapping을 등록하고 사용자 기반 Rule을 검증할 수 있다
- [ ] **known-user · unknown**을 정책에 활용하고 주의점을 말할 수 있다
- [ ] NAT · DHCP · Terminal Server 환경의 Mapping 문제를 설명할 수 있다

---

## 🟢 1. IP 기반 정책의 한계

- **DHCP**: 사용자 IP가 바뀜
- **이동**: 유선 ↔ 무선 ↔ VPN으로 위치가 바뀜
- **공유 IP**: Terminal Server · Citrix/VDI · RDS · Proxy · **NAT Gateway 뒤** 여러 사용자가 한 IP

→ IP로만 관리하면 **사람이 아니라 장비 위치**에 권한을 주는 셈

| IP 기반 요구 | 사용자 기반 요구 |
|---|---|
| 192.168.10.10의 SSH 허용 | **lab\alice**의 SSH 허용 |
| 192.168.10.0/24의 웹 허용 | **lab\employees** 그룹의 웹 허용 |
| 관리망 Prefix의 원격관리 허용 | **lab\secops** 그룹의 원격관리 허용 |

⚠️ User-ID가 Zone · Destination · Application · Service를 **대체하는 게 아니라 Identity Context를 추가**하는 것

> 💡 1장 "포트 기반 한계 ② IP ≠ 사용자", 네트워크 보안 11장 Zero Trust "위치만으로 신뢰 ❌"의 구현.

---

## 🟢 2. User-ID의 핵심 구조 ⭐

**제공 기능**: 사용자별 앱 사용 가시성 · 사용자/그룹 기반 Security Policy · 사용자별 Traffic/Threat Log · 리포트 · 조사 · 이동하는 사용자의 권한 유지

```text
패킷 Source IP → IP-to-User Mapping 조회 → Username → Group Mapping 조회 → 사용자/그룹 Rule 평가 → Traffic Log에 Source User 기록
```

### 두 종류의 Mapping ⭐⭐

| Mapping | 연결 | 목적 |
|---|---|---|
| **IP-to-User** | `192.168.10.10 → lab\alice` | 패킷 ↔ 사용자 |
| **Group** | `lab\alice → lab\secops` | **그룹 기반** 정책 (LDAP 필요) |

→ IP-to-User만 있으면 **개별 사용자** 정책만 가능, 그룹 정책엔 Group Mapping 필요

### ⭐ User-ID는 인증 자체가 아니다

User-ID는 **이미 다른 시스템이 끝낸 인증 결과**(AD 로그인 로그, GlobalProtect 로그인 등)를 **수집**해서 IP와 이름을 잇는다. Authentication Portal은 방화벽이 로그인을 요구할 수 있지만 **User-ID 전체 = Authentication Portal ❌**

> 🍼 경비원(방화벽)이 직접 신분증을 검사하는 게 아니라, **인사팀 출근 기록(AD)** · **원격 출입 기록(VPN)** 을 받아서 "12번 자리 = 앨리스"를 아는 것.

---

## 🟢 3. Mapping 수집 방식 ⭐

| 방식 | 적합한 환경 | 주의 |
|---|---|---|
| **Integrated User-ID Agent** (PAN-OS 내장) | 소 · 중규모 AD, Syslog | 서비스 계정 권한 · 서버 접근 |
| **Windows User-ID Agent** (별도 서버) | Windows 중심, **여러 방화벽**에 Mapping 제공, 중앙집중 | Agent 서버 운영 · 인증서 |
| **GlobalProtect** | **원격 사용자** (VPN 주소 = 사용자) | Portal · Gateway 인증 · Client |
| **Authentication Portal** | **비도메인 · Linux · Guest · BYOD** | 사용자 경험 · 인증서 · Redirect |
| **Syslog** | WLAN · NAC · Proxy · Linux | Parser · 로그 신뢰성 |
| **XML API** | 커스텀 연동 | **API Credential** · Source 검증 |
| **TS Agent** | **다중 사용자 서버** | 사용자별 **Source Port 범위** 관리 |

> 💡 GlobalProtect = Palo Alto의 원격접속 VPN. 네트워크 보안 5장 OpenVPN에서 **VPN Pool 주소 = 사용자**였던 것과 같은 원리.

---

## 🟢 4. Zone 활성화와 사용자 이름 형식

### 4-1. Enable User Identification

User-ID는 **사용자 트래픽이 들어오는 Source Zone**에서 켠다 → TRUST-CLIENT가 e1/2로 들어오니 **Z-TRUST**

```text
configure
set zone Z-TRUST enable-user-identification yes
commit
exit
```

(Web UI: Network > Zones > Z-TRUST > Enable User Identification)

- ⚠️ **모든 Zone에 켜지 않기**: Untrust 전체에 켜면 신뢰할 수 없는 외부 주소에 불필요한 Mapping 처리 · 복잡도 ↑ → **내부망 · VPN Zone · 승인된 Segment** 중심
- **Include/Exclude Network**로 범위 세밀 조정

### 4-2. 이름 형식 정규화 ⭐

```text
LAB\alice   lab\alice   alice@lab.local   alice     ← 사람 눈엔 같지만 장비엔 다른 값일 수 있음
```

- 일반 형식: `domain\username` (`lab\alice`)
- **IP-to-User Mapping · LDAP Group Mapping · Security Rule**의 이름이 **일치**해야 함
- NetBIOS(`LAB`) · DNS(`lab.local`) · UPN 형식이 섞이면 **Domain Map**으로 정규화
- Rule에 직접 입력하기 전에 **실제 Mapping Table 문자열**을 그대로 확인

### 4-3. 상태 확인

```text
show user ip-user-mapping all                ! IP · Username · Mapping Source · Timeout
show user ip-user-mapping ip 192.168.10.10
show user group list
show user group name "lab\secops"
```

---

## 🔬 5. Lab 실습 — 수동 Mapping과 사용자 Rule

### 5-1. 환경

| 항목 | 값 |
|---|---|
| TRUST-CLIENT | 192.168.10.10 (GW .1) |
| DMZ-WEB | 192.168.20.10 (웹 80 · SSH 22) |
| Lab 사용자 | **lab\alice**, **lab\bob** |
| 그룹 예 | lab\secops |

AD 도메인 컨트롤러 없이 **CLI로 Mapping을 임시 등록** (LDAP Group은 선택 실습)

### 5-2. 수동 Mapping 등록 (User-ID Update Message)

```text
set user-id data '<uid-message><version>1.0</version><type>update</type><payload><login><entry name="lab\alice" ip="192.168.10.10" timeout="60"/></login></payload></uid-message>'
show user ip-user-mapping ip 192.168.10.10
```

| 요소 | 의미 |
|---|---|
| `type update` | Mapping 업데이트 |
| `login` / `logout` | 등록 / 제거 |
| `name` · `ip` | 사용자 · Source IP |
| `timeout` | 유지 시간(**분**) |

- ⚠️ 이 방식은 **Alice의 비밀번호를 검증하지 않는다** — "외부 시스템이 인증을 끝냈다고 가정"하고 Mapping만 전달하는 Lab. 운영에선 **승인된 인증 서버만 Mapping Source**로, 이벤트 로깅 · 감사
- 명령이 안 보이면 `set user-id data ?` 로 지원 여부 확인 → **대체: XML API**(Windows에서 `curl.exe -k` 로 keygen → API Key로 `type=user-id` 전송, `--data-urlencode "cmd@파일"`)
- ⚠️ **API Key = 관리자 암호와 같은 권한** → 화면 캡처 · 공유 문서 · **이 위키에 남기지 않기**

### 5-3. 사용자 기반 Web Rule

| 항목 | 값 |
|---|---|
| Name | **ALLOW-ALICE-to-DMZ-WEB** |
| Source Zone | Z-TRUST |
| **Source User** | **lab\alice** |
| Source Address | **H-TRUST-CLIENT** (Lab에선 같이) |
| Destination | Z-DMZ / H-DMZ-WEB |
| Application / Service | **web-browsing / application-default** (6장) |
| Action | allow, log start/end |

```text
configure
set rulebase security rules ALLOW-ALICE-to-DMZ-WEB from Z-TRUST to Z-DMZ source H-TRUST-CLIENT source-user "lab\alice" destination H-DMZ-WEB application web-browsing service application-default action allow log-end yes
commit
exit
```

- Source Address를 같이 쓰는 이유: 초기 Lab에서 **Mapping 오류의 영향 범위**를 줄이려고 (운영은 사용자망 Prefix · Zone 범위로 확장, 무조건 any ❌)
- 백슬래시 처리 오류가 나면 Web UI의 **Source User Selector** 사용

**Rule 순서** ⭐: 사용자 Rule을 **기존 넓은 IP · App-ID Rule보다 위**에 → 아래 Rule이 먼저 허용하면 사용자 Rule Hit가 안 오름 (**First Match**)

### 5-4. 검증

```bash
curl -v --connect-timeout 3 http://192.168.20.10/      # TRUST-CLIENT
```
```text
test security-policy-match from Z-TRUST to Z-DMZ source 192.168.10.10 source-user "lab\alice" destination 192.168.20.10 application web-browsing protocol 6 destination-port 80
!  → ALLOW-ALICE-to-DMZ-WEB
```

Traffic Log 필터 `( user.src eq 'lab\alice' )` → **Source User** · Source IP · Application · Rule · Action · Zone · Port · Bytes

### 5-5. Mapping이 없으면? (Logout)

```text
set user-id data '<uid-message><version>1.0</version><type>update</type><payload><logout><entry name="lab\alice" ip="192.168.10.10"/></logout></payload></uid-message>'
```

- **기존 세션은 이전 정책 정보 유지** → 대상 세션 정리 후 **새 연결**로 테스트 (4 · 5장과 같음)
- ⚠️ 그대로면 **아래의 기존 IP 기반 Allow(ALLOW-TRUST-to-DMZ-WEB-APPID 등)가 허용**해 버림 → 사용자 비교 실습 동안 기존 HTTP Allow를 **Disable**, **DENY-UNKNOWN-to-DMZ**(source-user **unknown**, deny) 추가

### 5-6. Alice vs Bob — 같은 IP, 다른 결과 ⭐

| 순서 | Mapping | 결과 |
|---|---|---|
| 1 | 192.168.10.10 → **lab\alice** | ✅ ALLOW-ALICE-to-DMZ-WEB |
| 2 | Alice Logout | ❌ DENY-UNKNOWN-to-DMZ |
| 3 | 192.168.10.10 → **lab\bob** | ❌ Alice 전용 Rule과 불일치 → Deny |

→ **DHCP 주소가 같아도 현재 사용자 Mapping에 따라 결과가 달라진다** (단, Mapping Source가 정확한 Login · Logout 이벤트를 줘야)

### 5-7. User-ID + App-ID

```text
누가     lab\alice
어디서   Z-TRUST
어디로   H-DMZ-WEB
무엇을   web-browsing / ssh
어떤 포트 application-default
어떻게   allow
```

Alice가 보안 운영자라면 **ALLOW-ALICE-to-DMZ-SSH**(source-user lab\alice, application **ssh**, application-default) → Alice는 SSH 가능, Bob은 불가

---

## 🟢 6. known-user · unknown ⭐

| 값 | 의미 | 활용 |
|---|---|---|
| **known-user** | Mapping이 **있는** 사용자 | 식별된 사용자에게만 웹 허용 |
| **unknown** | Source IP에 Mapping이 **없는** 트래픽 | 민감 자원 차단 · **Authentication Portal 유도** · 로그 · **Mapping 장애 탐지** |

| 순서 | Source User | App | Action | 목적 |
|---|---|---|---|---|
| 1 | lab\secops | ssh | Allow | 운영자 SSH |
| 2 | known-user | web-browsing | Allow | 식별 사용자 웹 |
| 3 | **unknown** | any | **Deny** | 미식별 차단 |
| 4 | any | any | Deny | 나머지 |

⚠️ **Mapping 수집이 고장 나면 정상 사용자도 unknown** → unknown을 즉시 전면 차단하기 전에 **Mapping Source 이중화 · 장애 대응 절차** 준비. 반대로 unknown을 무조건 허용하면 **User-ID 정책 우회** → **자원 민감도에 따라 단계적**으로

> 🍼 출근 기록 시스템이 고장 나면 진짜 직원도 "모르는 사람"이 된다. 그래서 "모르는 사람 전면 출입 금지"는 시스템 이중화부터 해 놓고.

---

## 🔬 7. LDAP · Group Mapping · Authentication Portal

### 7-1. LDAP Server Profile (Device > Server Profiles > LDAP)

방화벽은 이름만으론 그 사람이 어느 그룹인지 모른다 → **Directory(AD/LDAP)에서 조회**

| 항목 | 예 |
|---|---|
| Server / Port | 192.168.30.10 / **389(LDAP) · 636(LDAPS)** |
| Type | Active Directory |
| Base DN | DC=lab,DC=local |
| **Bind DN** | **전용 서비스 계정** |

- ⚠️ **TCP 389 단순 Bind를 평문 망에서 쓰지 않기** → **LDAPS · StartTLS + 인증서 검증** (네트워크 보안 3장)
- Bind 계정은 **Directory 읽기 권한만**, **Domain Admin ❌**
- 연결 전 `ping source ... host <ldap>`, Service Route · DNS 확인 (Mgmt vs Data 인터페이스 — 2 · 3장)

### 7-2. Group Mapping (Device > User Identification > Group Mapping Settings)

- User/Group Object Class · Name Attribute · Member Attribute 확인
- **Group Include List**: 정책에 필요한 그룹만 (`CN=secops,OU=Groups,...` · `CN=employees,...`)
- 확인: `show user group name "lab\secops"` → Alice가 구성원으로 보여야 그룹 Rule 일치
- Directory에서 멤버를 바꿔도 **Refresh Interval · Cache** 때문에 바로 반영 안 될 수 있음

### 7-3. Authentication Portal

**대상**: 도메인 로그인 이벤트를 못 모으는 **Linux · BYOD · Guest**

흐름: unknown 사용자 접근 → **Authentication Policy** 일치 → 로그인 페이지 Redirect → Credential 제출 → **Authentication Profile**로 검증 → 성공 시 **Mapping 생성** → 이후 사용자 기반 정책

보안: **신뢰 TLS 인증서**, 페이지 도메인 = 인증서 이름, 평문 비밀번호 ❌, **MFA**, Portal을 불필요한 Zone에 노출 ❌, Cookie · Timeout

---

## 🟢 8. NAT · DHCP · Terminal Server ⭐

### 8-1. User-ID와 NAT

```text
원본 Source 192.168.10.10 → User-ID Mapping lab\alice → Security Policy 평가 → Source NAT 10.0.0.2   ✅
```

⚠️ **방화벽 도달 전에 NAT되면**:

```text
alice 192.168.1.10 ┐
bob   192.168.1.20 ├→ NAT 172.16.1.10 → Palo Alto     ← 세 명이 한 IP로 보임 ❌
carol 192.168.1.30 ┘
```

→ Mapping 전 NAT 구조를 피하거나 **NAT 이전 지점에서 Identity 연계**

**클라우드(AWS VM-Series · Cloud NGFW)**: 방화벽 전에 SNAT되나? **LB · Proxy가 원본 Client IP 보존**? VPC Routing · **Appliance Mode로 대칭 경로**? Identity Source가 클라우드 사용자 ↔ IP를 잇나?

> 💡 네트워크 보안 10장 "외부 서버 로그엔 NAT 후 주소만"과 같은 문제가 **사용자 식별**에서 생긴다.

### 8-2. DHCP와 오래된 Mapping

Alice가 192.168.10.10을 반납했는데 **Logout 이벤트가 안 오면** → 다음 사용자 Bob 트래픽이 **Alice로 기록** ⚠️

| Timeout이 너무 길면 | 너무 짧으면 |
|---|---|
| **잘못된 Mapping**이 오래 남음 | 정상 세션 중 Mapping이 사라짐(unknown) |

**권장**: Login 이벤트 ↔ **IP Lease 시각** 비교, **Logout · Disconnect** 수집, Timeout 검토, 중복 IP 탐지, DHCP Lease 변경 후 Table 확인 (DHCP 로그는 보완 정보, 단독으로 인증 증명은 환경 따라)

> 💡 10장 NAT Timeout(너무 길면 고갈, 짧으면 끊김)과 같은 트레이드오프.

### 8-3. Terminal Server · 다중 사용자

모든 사용자가 **같은 Source IP** → IP 하나 = 사용자 하나 방식 불가 → **TS Agent**: 사용자별 **Source Port 범위** 할당

```text
같은 IP 192.168.50.10
alice → Source Port Range A
bob   → Source Port Range B
```

비Windows(Linux Jump Host · Proxy)는 XML API 등 별도 연계

> 💡 10장 PAT가 포트로 세션을 구분한 것과 같은 아이디어를 **사용자 구분**에 사용.

---

## 🔬 9. 장애 분석과 대표 장애

**단계**: ① Source Zone(Z-TRUST에서 들어오나 · **User Identification 켜졌나**) → ② **Mapping 있나**(`show user ip-user-mapping ip`) → ③ **이름 형식** 일치 → ④ **그룹 멤버십**(`show user group name`) → ⑤ Policy Match(`source-user` 포함) → ⑥ Rule 순서 · 기존 세션 → ⑦ Traffic Log의 **Source User · Rule**

| 장애 | 증상 | 복구 |
|---|---|---|
| **Zone에 User-ID 꺼짐** | Mapping Table엔 Alice가 있는데 **Log의 Source User가 비어 있음** · 사용자 Rule 불일치 | Z-TRUST Enable User Identification → Commit → 새 세션 |
| **이름 형식 불일치** | Mapping은 `lab\alice`, Rule엔 `alice@lab.local` | 실제 Mapping 이름 사용, Domain Map · LDAP Attribute 검토 |
| ⭐ **아래 넓은 Allow** | Alice Mapping을 지워도 **HTTP가 계속 허용** | Log에서 일치 Rule 확인 → 기존 Rule Disable · 범위 조정 |
| **Group Rule만 불일치** | 개인 Rule은 되는데 그룹 Rule만 X | LDAP 연결 · Bind 계정 · Base DN · Include List · Username Attribute · 실제 멤버십 |
| **Mapping Timeout 만료** | 처음엔 되다가 일정 시간 후 **unknown** | Login 이벤트 수집 · Refresh 확인, 환경에 맞는 Timeout (**과도하게 길게 ❌**) |
| **방화벽 앞 NAT** | 여러 사용자가 **한 IP · 한 사용자**로 보임 | 원본 IP 보존 경로, NAT 이전 Identity 연계, TS/Proxy 맞춤 Mapping |

---

## 🟢 10. 운영 설계 원칙

- **그룹 중심**: 개인보다 업무 Role 그룹(`secops` · `developers` · `hr-users` · `contractors`)
- **최소 권한**: ❌ `secops → any → any → allow` / ✅ `secops → DMZ 관리 대상 → ssh → application-default → allow`
- **unknown 처리**: 무조건 허용(우회) ❌ / 무조건 차단(장애 전파) ❌ → **자원 민감도별 단계적**
- **Mapping Source 이중화**: 여러 DC · Agent 이중화 · 연결 모니터링 · Syslog · GlobalProtect Gateway
- **변경 관리**: **그룹 멤버십 변경 = 네트워크 권한 변경** → 요청자 · 승인자 · 그룹 · 추가/제거 사용자 · 시각 · **만료일** · 검증 결과
- **서비스 계정 보안**: 개인 관리자 계정 ❌, **기능별 전용 계정**, 최소 권한(이벤트 로그 · Directory 읽기), Password Vault · 주기 교체 · Interactive Login 금지 · 실패 로그인 모니터링 · Lockout 영향, Agent 통신 **TLS · 인증서 검증 · 허용 IP 제한**
- **개인정보 보호**: Traffic Log의 **Username = 개인정보** → 최소 접근 권한, 장기 보존 ❌, **교육용 스크린샷의 사용자 이름 Masking**, 외부 공유 전 제거, SIEM 전송 암호화
- 백업: `save config to baseline-07-user-id.xml` (2장)

> 💡 AWS IAM에서 "사용자 말고 **그룹 · 역할**에 정책을 붙여라"와 완전히 같은 원칙.

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **User-ID** | Source IP를 사용자 · 그룹과 연결해 정책 · 로그에 쓰는 기능 |
| **IP-to-User Mapping** | "이 IP = 이 사용자" 연결표 |
| **Group Mapping** | "이 사용자 = 이 그룹" 연결 (LDAP 조회) |
| **Integrated / Windows User-ID Agent** | 방화벽 내장 / 별도 Windows 서버의 로그인 이벤트 수집기 |
| **GlobalProtect** | Palo Alto 원격접속 VPN (VPN 주소 = 사용자) |
| **Authentication Portal** | 미식별 사용자에게 방화벽이 로그인 페이지를 띄우는 방식 |
| **TS Agent** | 터미널 서버 사용자마다 Source Port 범위를 나눠 구분 |
| **XML API** | 외부 시스템이 방화벽에 Mapping을 보내는 API |
| **Enable User Identification** | Zone 단위로 User-ID를 켜는 설정 |
| **Domain Map** | LAB · lab.local · UPN 같은 이름 형식을 하나로 맞추는 설정 |
| **known-user / unknown** | Mapping 있는 사용자 / Mapping 없는 트래픽 |
| **LDAP / LDAPS** | 디렉터리 조회 프로토콜(389) / TLS 암호화 버전(636) |
| **Bind DN** | 방화벽이 LDAP 조회에 쓰는 계정 |
| **Group Include List** | 정책에 필요한 그룹만 가져오는 목록 |
| **Mapping Timeout** | Mapping 자동 삭제까지 시간 |

## 🧠 자기 점검 문제

**Q1.** IP 기반 정책이 사용자를 제대로 반영하지 못하는 환경 3가지는?
<details><summary>정답</summary>

DHCP(주소 변경), 유 · 무선 · VPN 이동, 공유 IP(Terminal Server · VDI · Proxy · NAT Gateway 뒤).
</details>

**Q2.** IP-to-User Mapping과 Group Mapping의 차이는?
<details><summary>정답</summary>

IP-to-User = IP ↔ 사용자(패킷을 사람과 연결), Group = 사용자 ↔ 디렉터리 그룹(그룹 기반 정책, LDAP 필요).
</details>

**Q3.** "User-ID가 사용자의 비밀번호를 검증한다"는 맞는가?
<details><summary>정답</summary>

틀리다. User-ID는 AD · GlobalProtect · Authentication Portal · Syslog · API 등이 만든 **인증 결과를 수집**해 IP와 이름을 잇는다. (Authentication Portal은 로그인을 요구할 수 있지만 User-ID 전체와 같지 않다)
</details>

**Q4.** Mapping Table엔 Alice가 보이는데 Traffic Log의 Source User가 비어 있다. 원인은?
<details><summary>정답</summary>

트래픽이 들어오는 **Source Zone(Z-TRUST)에 Enable User Identification이 꺼져** 있다.
</details>

**Q5.** Mapping은 lab\alice, Rule엔 alice@lab.local이 입력됐다. 결과와 해결은?
<details><summary>정답</summary>

이름이 달라 Rule과 **일치하지 않는다**. 실제 Mapping Table의 문자열을 쓰고, 필요하면 Domain Map으로 정규화한다.
</details>

**Q6.** Alice Mapping을 Logout했는데 HTTP가 계속 된다. 왜인가?
<details><summary>정답</summary>

**아래의 넓은 IP · App-ID 기반 Allow Rule**이 허용하거나, **기존 세션**이 남아 있다. Traffic Log의 일치 Rule을 확인하고 기존 Rule을 Disable · 새 세션으로 테스트한다.
</details>

**Q7.** 같은 IP 192.168.10.10을 Alice와 Bob이 차례로 쓸 때 정책 결과가 달라지는 이유와 전제 조건은?
<details><summary>정답</summary>

정책이 **현재 Mapping된 사용자** 기준으로 평가되기 때문. 전제: Mapping Source가 정확한 **Login · Logout 이벤트**를 줘야 한다.
</details>

**Q8.** unknown 사용자를 즉시 전면 차단하면 생길 수 있는 문제는?
<details><summary>정답</summary>

Mapping 수집이 고장 나면 **정상 사용자도 unknown**이 되어 업무 전체가 막힌다. Mapping Source 이중화와 장애 절차를 먼저 준비하고 자원 민감도에 따라 단계적으로 적용한다.
</details>

**Q9.** 여러 사용자가 방화벽 도착 전에 하나의 NAT 주소로 변환되면 어떤 문제가 생기나?
<details><summary>정답</summary>

방화벽이 모두 **한 IP · 한 사용자**로 보게 되어 개별 사용자를 구분할 수 없다. 원본 IP를 보존하거나 NAT 이전 지점에서 Identity를 연계해야 한다.
</details>

**Q10.** LDAP Group Mapping용 서비스 계정과 통신에 대해 지켜야 할 보안 원칙 3가지는?
<details><summary>정답</summary>

**전용 계정 · 읽기 권한만(Domain Admin ❌)**, Password Vault · 주기 교체 · Interactive Login 금지, **LDAPS · StartTLS + 인증서 검증**(389 평문 Bind ❌), 허용 IP 제한 중 3가지.
</details>

## 📄 한 장 요약

- **IP = 위치 ≠ 사람** (DHCP · 이동 · 공유 IP)
- User-ID: **Source IP → 사용자(IP-to-User) → 그룹(Group Mapping, LDAP)** → 정책 · 로그에 Identity
- ⭐ **User-ID ≠ 인증**: AD · GlobalProtect · Portal · Syslog · API의 **인증 결과를 수집**
- 수집 방식: Integrated Agent · Windows Agent · **GlobalProtect** · **Authentication Portal**(Linux · Guest) · Syslog · XML API · **TS Agent**(포트 범위)
- **사용자가 들어오는 Zone에만 Enable User Identification** (Untrust 전체 ❌)
- **이름 형식 일치**(lab\alice ≠ alice@lab.local) → Domain Map
- Lab: `set user-id data '<uid-message>...login...'` (비밀번호 검증 안 함) / 대체 XML API (**API Key 노출 금지**)
- Rule: **Source User + Source Address + App-ID + application-default**, 사용자 Rule을 **넓은 Rule 위에**
- **같은 IP, 다른 사용자 → 다른 결과** (Login/Logout 정확해야)
- **known-user / unknown**: unknown 전면 차단은 Mapping 이중화 후 단계적으로
- LDAP: **LDAPS**, 읽기 전용 Bind 계정, Group Include List, Refresh 지연
- ⚠️ **방화벽 앞 NAT = 사용자 구분 불가**, 클라우드는 원본 IP 보존 · 대칭 경로
- DHCP: Logout 누락 시 **다음 사람이 이전 사람으로 기록** → Timeout · Lease 연계
- 장애: Zone 활성화 → Mapping → 이름 → 그룹 → Match → 순서 · 기존 세션 → Log
- 운영: **그룹 중심 · 최소 권한 · 멤버십 변경 = 권한 변경 · 서비스 계정 최소 권한 · Username은 개인정보(Masking)**
