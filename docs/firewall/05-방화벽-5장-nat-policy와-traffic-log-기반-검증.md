# 🔥 [AI 이용한 강력 방화벽 · 5장] NAT Policy와 Traffic Log 기반 검증 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 **5장**. 네트워크 보안 10장(Cisco NAT/PAT)을 **Palo Alto NAT Policy**로 다시 하는 장입니다. 핵심은 **NAT Rule과 Security Rule이 서로 다른 기준(변환 전/후)을 쓴다**는 점입니다.
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다(강의 슬라이드 제외). 💡 표시는 네트워크 보안 10장과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | NAT Policy(Original/Translated Packet) · Source NAT(DIPP · Static IP · Dynamic IP) · Destination NAT · Port Translation · No-NAT · test nat-policy-match · Session(c2s/s2c) · Traffic Log NAT 필드 · Proxy ARP · clear session · tcpdump |
| ✍️ 한 줄 요약 | NAT Policy는 **"어떻게 바꿀지"**, Security Policy는 **"허용할지"** — **둘 다 필요**. NAT Rule은 **변환 전(Original) 패킷** 기준, Security Rule은 **주소는 변환 전(Pre-NAT), Zone은 변환 후(Post-NAT)**. ⭐ **DNAT용 Security Rule = 목적지 주소는 공개 주소, 목적지 Zone은 실제 서버 Zone**. 검증은 **Traffic Log의 NAT Source/Destination 필드 + 양쪽 Capture** |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [04-방화벽-4장-security-policy와-rulebase-설계.md](./04-방화벽-4장-security-policy와-rulebase-설계.md) · [../network-security/10-보안-10장-nat-pat와-경계-네트워크.md](../network-security/10-보안-10장-nat-pat와-경계-네트워크.md) (NAT ≠ 방화벽 · Inside Local/Global) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 회사 대표번호(10장) 시스템을 Palo Alto 교환기로 다시 만드는 것. 다만 여기 교환기는 **번호 바꾸는 직원(NAT Policy)** 과 **통화 허가 직원(Security Policy)** 이 따로 있다. 번호 바꾸는 직원은 **"손님이 원래 건 번호"** 를 보고 일하고, 허가 직원은 **"원래 건 번호 + 실제로 연결될 부서"** 를 보고 판단한다. 이 차이를 헷갈리면 "번호는 바꿨는데 허가가 안 나는" 상황이 생긴다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 6(SNAT 검증) → 8(DNAT 검증) → 문제
- 🔬 **2회독**: 5(SNAT 구성) → 7(DNAT 구성) → 9(순서 · Routing · ARP) → 10(장애)

## 🎯 학습 목표 체크리스트

- [ ] NAT가 접근제어 · 암호화가 아님을 설명할 수 있다 (10장 복습)
- [ ] Source NAT · Destination NAT · Static IP · Dynamic IP · **DIPP**를 구분할 수 있다
- [ ] NAT Rule의 **Original Packet / Translated Packet**을 설명할 수 있다
- [ ] ⭐ **SNAT · DNAT에서 NAT Rule과 Security Rule의 Zone · 주소 기준**을 표로 쓸 수 있다
- [ ] `test nat-policy-match` · `test security-policy-match` 로 사전 검증할 수 있다
- [ ] Traffic Log에서 **NAT Source IP · NAT Destination IP**를 찾아 변환을 증명할 수 있다
- [ ] NAT Rule 순서(No-NAT 예외 위), NAT ≠ Route, DNAT 공개 주소 도달(Proxy ARP · Host Route)을 설명할 수 있다

---

## 🟢 1. 실습 환경

| Interface | IP | Zone | 역할 |
|---|---|---|---|
| Management | 192.168.56.10/24 | — | 관리 |
| ethernet1/1 | **10.0.0.2/24** | Z-UNTRUST | 외부 |
| ethernet1/2 | 192.168.10.1/24 | Z-TRUST | 내부 Gateway |
| ethernet1/3 | 192.168.20.1/24 | Z-DMZ | DMZ Gateway |

| Host | IP | 용도 |
|---|---|---|
| TRUST-CLIENT | 192.168.10.10 | 내부 사용자 |
| DMZ-WEB | 192.168.20.10 | 공개 웹서버 (GW 192.168.20.1) |
| **OUTSIDE-HOST** (새로 추가, 컨테이너) | **10.0.0.10** | 외부 Client · 외부 Test 서버 |
| UPSTREAM (3장 외부 VPCS) | 10.0.0.1 | 외부 방향 |

- 토폴로지: e1/1 ↔ **GNS3 Ethernet Switch** ↔ UPSTREAM + OUTSIDE-HOST
- **추가 객체**: `H-OUTSIDE 10.0.0.10/32` · `H-PUBLIC-WEB 10.0.0.100/32` (외부에 공개할 **가상 주소**)
- 10.0.0.0/24는 공인 주소가 아니라 **실습용 사설 주소**(실제는 할당받은 공인 · 클라우드 주소)

> 💡 네트워크 보안 10장 Lab(203.0.113.x)과 같은 구조. OUTSIDE-HOST에 **사설망 반환 Route를 안 넣는 것**도 같은 원리(실제 인터넷처럼).

---

## 🟢 2. NAT의 역할과 한계 (10장 복습)

**NAT** = 방화벽을 지나는 패킷의 **Source IP · Destination IP · Port**를 바꾸는 것. 목적: 사설 주소 Host의 외부 통신, **PAT**(여러 Host가 한 주소 공유), **Port Forwarding**, 망 통합 시 중복 주소 임시 변환, 파트너에게 내부 주소 숨기기

### ⭐ NAT는 접근제어가 아니다

Palo Alto에선 **두 판단이 모두** 필요:

1. **NAT Policy** → 주소 · 포트를 **어떻게 바꿀지**
2. **Security Policy** → 세션을 **허용할지**

→ NAT Rule이 있다고 자동 허용 ❌ (10장 "NAT ≠ 방화벽")

### NAT가 제공하지 않는 것

**암호화 ❌** (주소만 바꿀 뿐 내용은 그대로) → 필요한 건 TLS · TLS Decryption · **VPN** · 사용자/단말 인증

---

## 🟢 3. NAT 유형

| 유형 | 변환 | 예 | 용도 |
|---|---|---|---|
| **Source NAT** | **출발지** | 192.168.10.10:51000 → **10.0.0.2:32001** | 내부 → 외부 |
| **Destination NAT** | **목적지** | → 10.0.0.100:80 를 **192.168.20.10:80**으로 | 외부 → 공개 서버 |
| **Static IP** (SNAT) | 1:1 고정 | 192.168.10.50 ↔ 10.0.0.50 | 서버 · 파트너 고정 주소 |
| **Dynamic IP** | Pool에서 동적 | 동시 변환 수 = Pool 주소 수 | (10장 Dynamic NAT) |
| **Dynamic IP and Port (DIPP)** ⭐ | 주소 + **Source Port** | 여러 Host → 10.0.0.2:포트 | **PAT · Overload, 사용자 인터넷** |
| Destination Port Translation | 목적지 포트 | 공개 8080 → 내부 80 | Port Forwarding |

> 💡 Cisco ↔ Palo Alto 용어: `overload` = **DIPP**, `ip nat inside source static` = **Static IP / DNAT**

---

## 🟢 4. NAT Rulebase 구성과 ⭐⭐ 두 Policy의 기준 차이

### 4-1. NAT Rule 구성

| 영역 | 내용 | 기준 |
|---|---|---|
| **Original Packet** | Source Zone · **Destination Zone** · Destination Interface · **Service** · Source · Destination Address | **변환 전** 패킷 |
| **Translated Packet** | Source Translation · Destination Translation · Translated Port | 실제로 바꿀 값 |

- **NAT Rulebase도 위에서 아래로 First Match** → 예외(No-NAT · 특정 Static)를 넓은 DIPP보다 **위에**
- **Service** = **변환 전 목적지 포트** (8080 → 80이면 Original Service는 **TCP 8080**)

### 4-2. ⭐⭐ NAT Rule vs Security Rule 기준 (시험 · 실무 최빈출)

**Source NAT (Trust → 외부)** — 직관적

| 항목 | NAT Rule | Security Rule |
|---|---|---|
| From Zone | Z-TRUST | Z-TRUST |
| To Zone | Z-UNTRUST | Z-UNTRUST |
| Source Address | 원본 N-TRUST | 원본 N-TRUST |
| Destination | 원본 외부 주소 | 원본 외부 주소 |

**Destination NAT (외부 → 공개 주소 → DMZ)** — 헷갈리는 곳

| 항목 | **NAT Rule** | **Security Rule** |
|---|---|---|
| From Zone | Z-UNTRUST | Z-UNTRUST |
| **To Zone** | **Z-UNTRUST** (원본 목적지 10.0.0.100의 Route 기준 → e1/1) | **Z-DMZ** (변환 후 실제 서버의 Route 기준) |
| **Destination Address** | **10.0.0.100** (원본 공개 주소) | **10.0.0.100** (원본 공개 주소) |
| 변환 목적지 | Translated에 192.168.20.10 | Rule 조건에 **안 넣음** |

> ⭐ **외우기**: "**DNAT용 Security Rule의 Destination Address는 원본 공개 주소, Destination Zone은 변환된 실제 서버의 Zone**" → 흔히 **Pre-NAT IP, Post-NAT Zone**이라고 부른다

- ❌ Security Rule 목적지에 192.168.20.10 입력 → 일치 안 함 → interzone-default Deny
- ❌ NAT Rule To Zone을 Z-DMZ로 입력 → 원본 패킷 기준과 안 맞아 NAT 안 걸림

> 🍼 손님(외부)이 **회사 대표번호(10.0.0.100)** 로 전화했다. 교환원(NAT)은 "대표번호로 걸려 온 전화"(원본 기준)라 보고 웹팀 내선으로 돌려 준다. 허가 담당(Security)은 "대표번호로 걸었고, **연결될 곳은 웹팀 층(DMZ)**"으로 허가증을 확인한다.

> 💡 Cisco(10장)에선 Outside ACL이 NAT 전에 검사돼서 목적지를 **Global 주소**로 썼다 — 같은 "Pre-NAT 주소" 개념.

---

## 🔬 5. Source NAT(DIPP) 구성

### 5-1. 준비 — NAT 전 기준 만들기

```bash
# OUTSIDE-HOST
python3 -m http.server 80 --bind 10.0.0.10 > /tmp/http80.log 2>&1 &
ss -lntp | grep ':80'
curl --max-time 5 http://10.0.0.10/       # 서버 자체 OK
ip route get 192.168.10.10                  # 경로 없음 (반환 Route 안 넣음)
```

**Security Rule을 먼저** 만들어 둔다 (NAT 효과만 비교하려고)

```text
configure
set address H-OUTSIDE ip-netmask 10.0.0.10/32
set rulebase security rules ALLOW-TRUST-to-UNTRUST-WEB from Z-TRUST to Z-UNTRUST
set rulebase security rules ALLOW-TRUST-to-UNTRUST-WEB source N-TRUST destination H-OUTSIDE
set rulebase security rules ALLOW-TRUST-to-UNTRUST-WEB application any service SVC-TCP-80
set rulebase security rules ALLOW-TRUST-to-UNTRUST-WEB action allow log-end yes
commit
exit
```

(실제 CLI는 항목마다 한 줄씩 `set rulebase security rules ... from Z-TRUST` 형태로 입력)

**NAT 전 결과**: TRUST-CLIENT `curl http://10.0.0.10/` → **실패**, OUTSIDE-HOST tcpdump엔 **Source 192.168.10.10 SYN만** 보이고 응답 못 함 (사설망 반환 경로 없음) — 10장 "NAT 전 기준선"과 같음

### 5-2. NAT Rule (Policies > NAT)

| Original Packet | 값 |
|---|---|
| Source Zone | Z-TRUST |
| Destination Zone | **Z-UNTRUST** |
| Destination Interface | ethernet1/1 (또는 any) |
| Service | any |
| Source Address | N-TRUST |
| Destination Address | any |

| Translated Packet | 값 |
|---|---|
| Translation Type | **Dynamic IP And Port** |
| Address Type | **Interface Address** |
| Interface | **ethernet1/1** (10.0.0.2) |
| Destination Translation | 없음 |

```text
configure
set rulebase nat rules SNAT-TRUST-to-UNTRUST from Z-TRUST
set rulebase nat rules SNAT-TRUST-to-UNTRUST to Z-UNTRUST
set rulebase nat rules SNAT-TRUST-to-UNTRUST source N-TRUST
set rulebase nat rules SNAT-TRUST-to-UNTRUST destination any
set rulebase nat rules SNAT-TRUST-to-UNTRUST service any
set rulebase nat rules SNAT-TRUST-to-UNTRUST source-translation dynamic-ip-and-port interface-address interface ethernet1/1
run show config diff
commit
exit
```

> 💡 Cisco `ip nat inside source list 10 interface g0/1 overload` 와 같은 일.

### 5-3. 사전 검증

```text
test security-policy-match from Z-TRUST to Z-UNTRUST source 192.168.10.10 destination 10.0.0.10 protocol 6 destination-port 80
!  → ALLOW-TRUST-to-UNTRUST-WEB
test nat-policy-match from Z-TRUST to Z-UNTRUST source 192.168.10.10 destination 10.0.0.10 protocol 6 destination-port 80
!  → SNAT-TRUST-to-UNTRUST
```

⚠️ 한계: 서버 프로세스 · Host 방화벽 · **반환 Route** · ARP · 실제 패킷 도착은 증명 못 함 (4장과 같음)

---

## 🟢 6. Source NAT 검증 ⭐

```bash
# TRUST-CLIENT
curl -v --connect-timeout 3 http://10.0.0.10/      # ✅ 이제 성공
# OUTSIDE-HOST
tcpdump -ni any 'tcp port 80'
#  10.0.0.2.<변환포트> > 10.0.0.10.80        ← 192.168.10.10이 아니라 방화벽 외부 주소!
```

| Capture 지점 | Source | Destination |
|---|---|---|
| Trust 쪽 (변환 전) | 192.168.10.10 | 10.0.0.10 |
| **Untrust 쪽 (변환 후)** | **10.0.0.2** | 10.0.0.10 |

→ 외부에 192.168.10.10이 보이면 NAT 미적용 **또는 캡처 위치가 Trust 쪽** (네트워크 보안 6장 "캡처 위치")

**DIPP 포트 변환**: `192.168.10.10:51000 → 10.0.0.2:31001`, `192.168.10.20:51000 → 10.0.0.2:31002` (포트로 세션 구분)

### Traffic Log (Monitor > Logs > Traffic)

⚠️ **NAT Rule은 Traffic Log를 만들지 않는다.** 일치한 **Security Rule의 Logging**이 켜져 있어야 로그가 생긴다

```text
( addr.src in 192.168.10.10 ) and ( addr.dst in 10.0.0.10 )
( rule eq 'ALLOW-TRUST-to-UNTRUST-WEB' )
```

| Field | 예상 |
|---|---|
| Source / Destination | 192.168.10.10 / 10.0.0.10 (**원본**) |
| **NAT Source IP** | **10.0.0.2** |
| NAT Source Port | 동적 할당 |
| NAT Destination IP | 변환 없음 |
| Zone | Z-TRUST → Z-UNTRUST |
| Rule / Action | ALLOW-TRUST-to-UNTRUST-WEB / allow |

Log at Session End만 켰으면 **세션이 끝나야** 로그가 보인다

---

## 🔬 7. Destination NAT 구성

### 7-1. 설계

외부 OUTSIDE-HOST가 **공개 주소 10.0.0.100:80**으로 접속 → DMZ-WEB **192.168.20.10:80**

**DMZ-WEB 준비**: 웹 서버 실행(`--bind 0.0.0.0`), `curl 127.0.0.1` · `curl 192.168.20.10` 성공, **Default Gateway = 192.168.20.1** (반환 경로!)

**공개 주소가 방화벽에 도달하는 조건** ⭐ — 외부가 10.0.0.100 패킷을 e1/1로 보내야 한다

- OUTSIDE-HOST에 **Host Route** `10.0.0.100/32 via 10.0.0.2` (필수 실습 방식, 경로 명확)
- Upstream Router가 10.0.0.100/32 → 10.0.0.2
- PAN-OS가 같은 인터페이스 서브넷의 DNAT 공개 주소에 **Proxy ARP**로 응답할 수도 있음 (10.0.0.100은 e1/1의 10.0.0.0/24 안)
- 클라우드에선 Secondary Private IP · 공인 IP Mapping 검토

> 💡 Cisco Static NAT의 **NAT Alias(ARP 대신 응답)** 와 같은 개념 (10장 11절).

### 7-2. NAT Rule

| Original Packet | 값 |
|---|---|
| Source Zone | Z-UNTRUST |
| **Destination Zone** | **Z-UNTRUST** ⭐ (원본 목적지 기준) |
| Service | SVC-TCP-80 |
| Source | H-OUTSIDE (또는 any) |
| **Destination** | **H-PUBLIC-WEB (10.0.0.100)** |

| Translated Packet | 값 |
|---|---|
| Destination Translation Address | **192.168.20.10** |
| Translated Port | 80 |
| Source Translation | 없음 |

```text
configure
set address H-PUBLIC-WEB ip-netmask 10.0.0.100/32
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB from Z-UNTRUST
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB to Z-UNTRUST
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB source H-OUTSIDE
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB destination H-PUBLIC-WEB
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB service SVC-TCP-80
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB destination-translation translated-address 192.168.20.10
set rulebase nat rules DNAT-UNTRUST-to-DMZ-WEB destination-translation translated-port 80
exit
```

### 7-3. DNAT용 Security Rule ⭐⭐

| 항목 | 값 |
|---|---|
| Name | ALLOW-UNTRUST-to-DMZ-WEB |
| Source Zone | Z-UNTRUST |
| **Destination Zone** | **Z-DMZ** (변환 후) |
| Source | H-OUTSIDE |
| **Destination Address** | **H-PUBLIC-WEB (10.0.0.100)** (변환 전) |
| Service | SVC-TCP-80 |
| Action | allow, log-end |

```text
test security-policy-match from Z-UNTRUST to Z-DMZ source 10.0.0.10 destination 10.0.0.100 protocol 6 destination-port 80
!  → ALLOW-UNTRUST-to-DMZ-WEB
```

❌ 흔한 잘못된 Test: `destination 192.168.20.10` 으로 입력

**Commit 전 체크**: Object 존재 / SNAT Rule이 예외 아래 / **DNAT NAT Rule To = Z-UNTRUST** / **DNAT Security Rule To = Z-DMZ** / **DNAT Security Destination = H-PUBLIC-WEB** / 모든 Allow에 Logging

---

## 🟢 8. Destination NAT 검증

```bash
# OUTSIDE-HOST
curl -v --connect-timeout 3 http://10.0.0.100/       # ✅ DMZ-WEB 응답
# DMZ-WEB
tcpdump -ni any 'host 10.0.0.10 and tcp port 80'
#  10.0.0.10.<포트> > 192.168.20.10.80     ← 목적지가 실제 주소로 변환, 출발지는 그대로(SNAT 안 했으니)
```

| Capture | Source | Destination |
|---|---|---|
| 외부 (OUTSIDE-HOST) | 10.0.0.10 | **10.0.0.100** |
| DMZ (DMZ-WEB) | 10.0.0.10 | **192.168.20.10** |

**Traffic Log** — 로그 한 줄로 전체 흐름 증명

| Field | 예상 |
|---|---|
| Source / **Destination** | 10.0.0.10 / **10.0.0.100** (원본) |
| NAT Source IP | 변환 없음 |
| **NAT Destination IP** | **192.168.20.10** |
| Zone | **Z-UNTRUST → Z-DMZ** |
| Rule | ALLOW-UNTRUST-to-DMZ-WEB |
| NAT Destination Port | 80 |

→ ① 외부가 공개 주소로 접속 ② 실제 DMZ 주소로 변환 ③ Untrust → DMZ로 전달 ④ Security Rule이 허용 ⑤ **양방향 Byte**로 서버 응답 확인

### NAT Rule Hit Count (Policies > NAT)

| 상태 | 해석 |
|---|---|
| Hit 증가 | NAT 조건과 일치한 패킷 있음 |
| **NAT Hit 있음 + Security Deny 로그** | NAT는 맞았는데 **Security가 차단** |
| NAT Hit 없음 + 패킷은 들어옴 | Zone · Address · Service · **Rule 순서** 확인 |

---

## 🔬 9. 순서 · Routing · ARP · 기존 세션

### 9-1. NAT Rule 순서와 No-NAT

| ❌ | ✅ |
|---|---|
| 1. SNAT-TRUST-to-UNTRUST (넓은 DIPP) → 2. NO-NAT-PARTNER | **1. NO-NAT-PARTNER** (예외) → 2. SNAT-TRUST-to-UNTRUST |

→ 파트너 트래픽도 1번 DIPP에 먼저 걸려 버림. **No-NAT Rule** = 넓은 NAT에 안 걸리도록 **예외를 먼저** 정의

> 💡 네트워크 보안 10장 **VPN NAT Exemption**(Cisco NAT ACL deny)과 같은 목적.

### 9-2. NAT ≠ Route

NAT Rule은 Route를 만들지 않는다. 필요한 경로: 원본 패킷이 방화벽에 도달 / **변환 후 목적지로 가는 경로** / 서버 응답이 방화벽으로 / 방화벽 → 원래 Client

- **SNAT의 반환 경로**: 외부 서버는 방화벽 외부 주소(10.0.0.2)로 응답 → 외부가 사설망 Route를 **몰라도 됨** (그래서 SNAT 후 성공)
- **DNAT의 반환 경로**: DMZ-WEB의 **Default Gateway가 192.168.20.1이어야**. 다른 Gateway로 응답하면 방화벽 세션 · 역변환을 안 거치는 **비대칭 경로** (10장 비대칭 Routing)

### 9-3. ARP

SYN 자체가 방화벽에 안 오면 **NAT Rule보다 L2 · Routing 먼저**: `ip neigh show` · `arp -n` · `tcpdump -ni any arp`

### 9-4. 기존 세션

NAT · Security를 바꿔도 **기존 세션은 이전 처리 정보 유지** → 새 세션으로 검증. curl을 다시 실행해도 Keepalive · 연결 재사용이 있을 수 있으니 프로세스 재실행

```text
show session all filter source 192.168.10.10 destination 10.0.0.10
clear session all filter source 192.168.10.10 destination 10.0.0.10      ! Lab에서만, 대상 정확히 지정
```

---

## 🔬 10. NAT 장애 분석 8단계

| 단계 | 질문 | 확인 |
|---|---|---|
| 1 | 패킷이 방화벽에 **도착**하나 | Client IP · Gateway, GNS3 Link, ARP, Ingress Capture |
| 2 | **Route**가 있나 | `show routing route` · `fib-lookup` |
| 3 | **NAT Rule**이 일치하나 | `test nat-policy-match` · NAT Hit Count · Original 조건 · 순서 |
| 4 | **Zone** 판단이 맞나 | NAT Rule(원본) vs Security Rule(변환 후 Zone) |
| 5 | **Security Rule**이 허용하나 | `test security-policy-match` · Zone · Address · App · Service · 순서 · Default Deny |
| 6 | **서버가 응답**하나 | Listener · Host 방화벽 · 서버 IP · Gateway |
| 7 | 응답이 **같은 방화벽으로** 오나 | Default Gateway · Static Route · 비대칭 · 중간 ACL |
| 8 | **Log와 Capture가 같은 사실**을 보이나 | NAT 필드 · Session **c2s/s2c** Counter · Ingress/Egress 주소 차이 · End Reason |

### 대표 장애

| 장애 | 증상 | 복구 |
|---|---|---|
| **SNAT Rule To Zone 오류** | 외부에 192.168.10.10이 보이거나 응답 없음, **NAT Hit 안 오름** | To Zone을 Z-UNTRUST로, 새 세션 |
| ⭐ **DNAT Security 목적지 오류** | DNAT는 일치, Security는 interzone-default/Deny | Security Destination을 **10.0.0.100**으로 |
| DNAT NAT Rule To Zone을 Z-DMZ로 | NAT Hit 없음 | NAT Rule To = **Z-UNTRUST** |
| **DMZ 서버 Gateway 오류** | DMZ-WEB에 SYN 도착, SYN-ACK 보냄, Client는 못 받음 | Gateway 192.168.20.1, `ip route get 10.0.0.10` |
| **Service 포트 불일치** | 80은 되는데 8080은 NAT 불일치 | NAT Original Service · Security Service · 실제 Listener · Translated Port |
| **기존 세션** | 고쳤는데 옛 Rule · 변환이 보임 | 새 연결 / 대상 세션만 삭제 |

### 종합 실습 포인트

| Test | 결과 |
|---|---|
| Trust → Outside HTTP | ✅, 외부 캡처 Source **10.0.0.2** |
| Outside → Public HTTP (10.0.0.100) | ✅, DMZ 캡처 Destination **192.168.20.10** |
| Outside → Public **SSH(22)** | ❌ — 단, **TCP 80 DNAT와 불일치**해서 실패한 것이지 **DMZ 정책 차단 증거가 아님** ⚠️ |
| ALLOW-UNTRUST-to-DMZ-WEB를 **Deny로 바꾸고** HTTP | ❌ + 그 Rule의 **차단 로그** → **NAT가 있어도 Security가 막을 수 있음** 증명 → 다시 Allow로 복구 |

> 🍼 마지막 실험 = 교환원(NAT)은 여전히 대표번호를 웹팀으로 돌려 주는데, 허가 담당(Security)이 "오늘은 연결 금지"라고 하면 통화가 안 된다.

---

## 🟢 11. NAT 운영 원칙

- 외부 공개 Rule의 Source를 **any로 열기 전에** 실제 이용 범위 검토 (파트너 · 관리자 · 기관 Prefix로 제한)
- **공개 포트 최소화**: 관리 SSH · DB · 관리 Web UI를 DNAT로 인터넷 공개 ❌ (10장 SSH Port Forwarding 위험)
- **DNAT 웹도 Allow로 끝내지 않기** → Vulnerability · Antivirus · Anti-Spyware · **WildFire** Profile (1장 허용 ≠ 안전)
- **로그 보존**: 원본 · 변환 Source/Destination · 원본/변환 Port · Rule · Action · App · 시작/종료 · Byte · End Reason (10장 "외부 서버 로그엔 NAT 후 주소만")
- **변경 관리**: 변경 번호, Candidate 검토, **NAT와 Security 동시 검토**, Rollback, 양방향 Test, 임시 Rule 만료일
- 백업: `save config to baseline-05-nat-policy.xml`

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **NAT Policy** | 주소 · 포트를 **어떻게** 바꿀지 정하는 규칙 |
| **Original Packet / Translated Packet** | 변환 전 조건 / 바꿀 값 |
| **Source NAT / Destination NAT** | 출발지 변환(내부 → 외부) / 목적지 변환(공개 주소 → 실제 서버) |
| **DIPP (Dynamic IP and Port)** | 주소 + 포트를 바꿔 여러 Host가 한 주소 공유 (= PAT · Overload) |
| **Static IP / Dynamic IP** | 1:1 고정 / Pool에서 동적 |
| **Interface Address** | 변환 주소로 방화벽 인터페이스 IP를 쓰는 것 |
| **Pre-NAT / Post-NAT** | 변환 전 / 변환 후 (DNAT Security = Pre-NAT 주소 + Post-NAT Zone) |
| **No-NAT Rule** | 특정 트래픽을 넓은 NAT에서 빼는 예외 규칙 |
| **H-PUBLIC-WEB** | 외부에 공개하는 가상 주소 객체 (10.0.0.100) |
| **Proxy ARP** | 방화벽이 공개 주소 대신 ARP에 응답해 패킷을 끌어오는 것 |
| **test nat-policy-match** | 조건을 넣어 어느 NAT Rule에 걸릴지 미리 보기 |
| **NAT Source/Destination IP (Log)** | Traffic Log에서 변환 후 주소를 보여 주는 필드 |
| **c2s / s2c** | 세션의 클라이언트 → 서버 / 서버 → 클라이언트 카운터 |

## 🧠 자기 점검 문제

**Q1.** NAT Rule만 만들고 Security Rule을 안 만들면 통신이 되나?
<details><summary>정답</summary>

안 된다. NAT Policy는 **어떻게 바꿀지**, Security Policy는 **허용할지**를 정한다. 둘 다 필요하다.
</details>

**Q2.** 사용자망 여러 대가 방화벽 외부 주소 하나로 인터넷에 나가게 하는 Translation Type은?
<details><summary>정답</summary>

**Dynamic IP and Port (DIPP)** — Address Type은 Interface Address(ethernet1/1).
</details>

**Q3.** 외부 10.0.0.10이 공개 주소 10.0.0.100:80으로 접속해 DMZ 192.168.20.10:80으로 가는 DNAT에서, **NAT Rule**의 To Zone과 Destination, **Security Rule**의 To Zone과 Destination은?
<details><summary>정답</summary>

NAT Rule: To **Z-UNTRUST**, Destination **10.0.0.100**. Security Rule: To **Z-DMZ**, Destination **10.0.0.100**. (Pre-NAT 주소 + Post-NAT Zone)
</details>

**Q4.** DNAT용 Security Rule의 Destination에 192.168.20.10을 넣었다. 어떤 증상이 나오나?
<details><summary>정답</summary>

DNAT Rule은 일치하지만 Security Rule이 일치하지 않아 **interzone-default 또는 다른 Deny**에 걸려 차단된다.
</details>

**Q5.** NAT Rule은 왜 Traffic Log를 만들지 않나? 로그를 보려면?
<details><summary>정답</summary>

로그는 **Security Rule의 Logging 설정**으로 생성된다. 일치한 Security Rule에 Log at Session End를 켜야 한다.
</details>

**Q6.** SNAT가 적용됐는지 Traffic Log와 Capture로 증명하는 방법은?
<details><summary>정답</summary>

Log의 **NAT Source IP = 10.0.0.2**, 외부(OUTSIDE-HOST) 캡처의 Source가 **10.0.0.2**(Trust 쪽 캡처는 192.168.10.10).
</details>

**Q7.** 넓은 SNAT Rule 아래에 특정 파트너용 No-NAT Rule을 두면?
<details><summary>정답</summary>

NAT도 **First Match**라 파트너 트래픽이 위의 SNAT에 먼저 걸려 예외가 적용되지 않는다. No-NAT를 **위로**.
</details>

**Q8.** DMZ-WEB에 SYN이 도착하고 SYN-ACK도 보냈는데 외부 Client가 응답을 못 받는다. 가장 의심되는 것은?
<details><summary>정답</summary>

DMZ-WEB의 **Default Gateway가 192.168.20.1이 아니어서** 응답이 방화벽을 안 거치는 **비대칭 경로**.
</details>

**Q9.** 외부에서 10.0.0.100:22로 접속이 실패했다. "DMZ로 가는 SSH를 Security Policy가 막았다"는 증거인가?
<details><summary>정답</summary>

아니다. DNAT Rule은 **TCP 80만** 변환하므로 22는 DNAT와 **불일치**해서 실패한 것이다. 정책 차단을 증명하려면 HTTP Rule을 Deny로 바꿔 **그 Rule의 차단 로그**를 확인한다.
</details>

**Q10.** NAT는 암호화를 제공하나? 내부 주소를 숨기면 안전한가?
<details><summary>정답</summary>

아니다. NAT는 주소만 바꾸고 내용은 그대로다. 보호하려면 TLS · VPN · 인증 · Security Profile이 필요하다.
</details>

## 📄 한 장 요약

- **NAT Policy(어떻게 바꿀지) + Security Policy(허용할지) 둘 다 필요**. NAT ≠ 접근제어 ≠ 암호화
- 유형: SNAT · DNAT · Static IP · Dynamic IP · **DIPP(=PAT)** · Port Translation
- NAT Rule = **Original Packet(변환 전 조건) + Translated Packet**, **First Match**, Service = 변환 전 포트
- SNAT: NAT · Security 모두 **Trust → Untrust, 원본 주소**
- ⭐ **DNAT: NAT Rule To = Z-UNTRUST(원본 경로), Security Rule To = Z-DMZ(변환 후), 둘 다 Destination = 공개 주소 10.0.0.100** → **Pre-NAT IP · Post-NAT Zone**
- 사전 검증: `test nat-policy-match` + `test security-policy-match` (한계 있음)
- 증명: **Traffic Log NAT Source/Destination IP** + **양쪽 Capture**(SNAT 외부엔 10.0.0.2, DNAT DMZ엔 192.168.20.10)
- **NAT Rule은 로그를 안 만듦** → Security Rule Logging
- NAT Hit 있음 + Security Deny 로그 = **Security가 막음**
- **No-NAT 예외는 위로**. **NAT ≠ Route**: DNAT 서버 Gateway = 방화벽(비대칭 방지)
- DNAT 공개 주소 도달: Host Route · Upstream Route · **Proxy ARP**
- 바꿨는데 그대로 → **기존 세션**(`clear session ... filter`, Lab만)
- 장애 8단계: 도착 → Route → NAT Rule → Zone → Security → 서버 응답 → 귀환 → Log/Capture 일치
- 운영: 공개 Source 제한 · 포트 최소화 · **DNAT에도 Security Profile** · 로그 보존 · NAT+Security 동시 검토
