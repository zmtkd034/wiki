# 🛡️ [AI 이용한 강력 방화벽 · 2부 9장] Security Profile 통합 실습 (URL · AV · DNS · VP) — 공부 노트

> ⚠️ **과목 구분**: 2부 **9장**. 8장 Security Policy는 **세션을 허용할지**만 정했다. 이번 장은 **허용된 세션 안을 검사하는 Security Profile**(1부 1장 "허용 ≠ 안전"의 실전)입니다.
>
> 강의 자료를 내 말로 정리한 복습 노트입니다(슬라이드 제외). 테스트는 **제조사 공식 테스트 URL · EICAR · 자기 DMZ 서버**만 대상으로 합니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🛠️ 사용 기술 | Security Profile Group(lab-spg) · URL Filtering · Antivirus(EICAR) · Anti-Spyware/DNS Security(Sinkhole) · WildFire · Vulnerability Protection · Clone → 적용 → Rollback · Threat/URL/WildFire Log |
| ✍️ 한 줄 요약 | Profile은 **허용 규칙에만** 의미가 있다. **원본을 고치지 말고 Clone → 적용 → 확인 → Rollback**. 운영은 **alert(관찰) → 탐지 확인 → reset-both(차단)** 순서. **탐지 없음 ≠ 기능 고장** — License · Content · 가시성(HTTPS · 경로)부터 |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |

## 🧭 한눈에 보기

> 🍼 Security Policy = 출입문 경비원("들어와도 됨"). Security Profile = 그 뒤의 **가방 검사대**(공항 X-ray). 검사대는 **들어온 사람(허용 세션)** 에게만 의미가 있다 — 문 앞에서 돌려보낸 사람(Deny)의 가방은 볼 게 없다.

---

## 1. lab-spg 구성과 로그 ⭐⭐

| Profile | 검사 대상 | 기본 설정 | 확인 로그 |
|---|---|---|---|
| **lab-url** (URL Filtering) | 접속 URL의 **Category** | malware · phishing · C2 · grayware **block**, 신규 도메인 · high-risk · unknown **alert** | **URL Filtering** |
| **lab-av** (Antivirus) | HTTP · SMTP · FTP로 오가는 **파일** | Decoder별 default (HTTP는 보통 reset-both) | **Threat (virus)** |
| **lab-as** (Anti-Spyware) | **C2 통신 · 스파이웨어 · 악성 도메인 DNS 질의** | critical · high reset-both, DNS 목록 **sinkhole** | **Threat (spyware)** |
| **lab-vp** (Vulnerability Protection) | **취약점 악용 시도** | critical · high reset-both | **Threat (vulnerability)** |
| **lab-wf** (WildFire) | **미확인 파일** | 모든 파일 Cloud 분석 | **WildFire Submissions** |

→ 5개를 **Profile Group lab-spg**로 묶어 허용 규칙(trust-to-dmz-web · trust-to-internet · dmz-to-internet-temp)에 연결

### Policy Deny ≠ Threat 탐지 ⭐

| 기록 | 뜻 |
|---|---|
| Traffic Log의 **dmz-to-trust-deny** Hit | 정책이 **세션 시작을 막음** |
| **Threat Log** | **허용된 세션 안에서** 무언가 탐지 |

→ Deny 규칙엔 Profile이 의미 없다(세션을 안 만드니까)

**시작 전**: 8장 A~D 통과 → **License**(TP · Advanced URL · DNS Security · WildFire) → **Dynamic Updates** 최신 → **Snapshot** before-ch9.xml

---

## 2. 실습 A — App-ID와 application-default (1부 6장 복습)

| 요청 | 결과 |
|---|---|
| `http://10.80.20.200/` (TCP 80) | ✅ 허용 — web-browsing 표준 포트 |
| `http://10.80.20.200:8080/` | ❌ trust-to-dmz-web 불일치(application-default) |
| example.com HTTP / HTTPS / `dig @8.8.8.8` | Traffic Log App: **web-browsing / ssl / dns** |

HTTPS는 복호화 안 하니 **ssl**로만 보일 수 있다

---

## 3. 실습 B — URL Filtering

| Action | 동작 | URL Log |
|---|---|---|
| **block** | 차단 + 차단 페이지(Response Page) | 남음 |
| **alert** | 허용 + 기록 | 남음 |
| **allow** | 허용 | ⚠️ **안 남음** |

→ 목록에 없는 Category는 allow → 일반 사이트 URL Log가 없는 건 **정상**

**공식 테스트 URL** (실제 악성 사이트 ❌)

| 테스트 | Category | Action |
|---|---|---|
| urlfiltering.paloaltonetworks.com/test-malware | malware | block-url |
| /test-phishing | phishing | block-url |
| /test-command-and-control | command-and-control | block-url |

- HTTPS도 복호화 없이 TLS Handshake의 **SNI**로 Host 이름 · Category는 식별. 단 **URL Path · 내용은 안 보임** (네트워크 보안 6장)
- 사본 Profile로 alert 범위를 넓혀 기록을 보고 → **Rollback**(lab-spg로 되돌리고 Commit)

---

## 4. 실습 C — Antivirus (EICAR)

**EICAR** = 백신 동작 확인용 **업계 공통 무해 테스트 문자열**. 실행 코드가 아니고, 모든 백신이 테스트 바이러스로 탐지하기로 약속됨

1. DMZ Web에 `/var/www/html/eicar.com` 생성 (`sudo tee` + `<<'EOF'` — 따옴표로 `$` · `\` 해석 방지)
2. Trust Client: `curl -v http://10.80.20.200/eicar.com`
3. 기대: 연결 **Reset** · 비정상 종료, **Threat Log (virus)**

---

## 5. 실습 D — Anti-Spyware와 DNS Security

### ⚠️ VPC DNS 우회

Ubuntu 기본 DNS = **VPC Resolver(10.80.0.2)** → **local 경로라 방화벽을 안 지남** → DNS Security를 보려면 **외부 DNS 직접 지정**: `dig @8.8.8.8 ...` (Trust → Internet 경로로 방화벽 통과)

> 💡 8장 "방화벽 우회"와 같은 함정이 DNS에서도.

### Sinkhole

악성 도메인 질의에 **진짜 IP 대신 가짜(Sinkhole) IP**로 응답 → 감염 PC가 C2에 못 붙고, 그 IP로 오는 연결을 보고 **감염 PC를 찾음**

| 단계 | 내용 |
|---|---|
| 기본 lab-as | Content 기반 목록(default-paloalto-dns)만 sinkhole → **DNS Security Cloud 판정은 안 남을 수 있음** |
| 사본 | lab-as → Clone **lab-as-dns** → DNS Policies에서 **C2 Domains · Malware Domains → sinkhole** → lab-spg-dns에 넣어 trust-to-internet 적용 → Commit |
| 테스트 | `dig @8.8.8.8 test-malware.testpanw.com` → Sinkhole IP + Threat Log |

> 🍼 Sinkhole = 범인이 전화하는 번호를 **경찰서로 착신 전환**. 전화한 사람이 공범(감염 PC)이다.

---

## 6. 실습 E — WildFire

- 공식 테스트 파일 API(요청마다 **Hash가 다른 무해 파일**)를 DMZ Nginx에 받아 두고(잠시 dmz-to-internet-temp Enable → 받고 → **다시 Disable**), Trust Client가 HTTP로 내려받음 — **실행하지 않고 즉시 삭제**
- `sha256sum` 으로 Hash를 구해 **WildFire Submissions 로그의 SHA-256**과 대조 (네트워크 보안 3장 해시)
- 이미 알려진 파일이면 **Antivirus가 먼저 끊을 수** 있음 → Threat Log virus / wildfire-virus 기록

---

## 7. 실습 F — Vulnerability Protection ⭐

| 용어 | 뜻 |
|---|---|
| Vulnerability | 악용 가능한 결함 |
| Exploit | 취약점을 이용하는 동작 |
| CVE / CVSS | 취약점 ID / 심각도 |
| **Threat Signature** | 공격 시도 탐지 패턴 (**Threat ID**) |

| Action | 동작 |
|---|---|
| **alert** | 기록만 |
| drop | 패킷 폐기 |
| **reset-client / reset-server / reset-both** | RST로 세션 종료 |
| default | Signature별 권장 동작 |

### 운영 순서: Monitor → Enforce → Rollback ⭐⭐

| 단계 | 할 일 |
|---|---|
| 1. **Monitor** | lab-vp → Clone **lab-vp-monitor**(전부 **alert**) → lab-spg-monitor → trust-to-dmz-web 적용. 정상 요청 200 확인 |
| 2. 비파괴 진단 | 자기 DMZ만: `sudo nmap -sS -sV -n -p 22,80,443 --reason` (네트워크 보안 7장) |
| 3. 테스트 요청 | 경로 탐색 형태 `--path-as-is '.../../../../etc/passwd'` (Nginx는 정적 파일만이라 영향 없음) → Threat Log의 Name · ID · **Severity** · Action(alert) · Rule · Session ID · **Content Version** |
| 4. **Enforce** | 탐지된 Severity만 **reset-both**로 사본(lab-vp-enforce) → 테스트 요청 **Reset**, 정상 요청 **200** (업무 영향 없음) |
| 5. **Rollback** | lab-spg로 되돌리고 Commit |

- **Exception**: 특정 Threat ID만 alert로 바꾸는 예외 → **위험 · 사유 · 만료일 기록** (함부로 쓰지 않기)
- Signature 일치가 없으면 Threat Log가 없을 수 있다 → **"조건에서 미탐지" + Content 버전 기록** (네트워크 보안 8장 "미탐 ≠ 안전")

> 💡 왜 바로 차단 안 하나? **오탐이 정상 업무를 막을 수 있어서** — 8장 취약점 진단 "Monitor 먼저"와 같은 원칙. DevOps 카나리 배포와도 같은 발상.

---

## 8. 장애 분석

| 증상 | 확인 순서 |
|---|---|
| URL Log 없음 | Traffic Log Rule → **lab-spg 연결** → Category Action이 **allow**인지 → License |
| 테스트 URL 차단 안 됨 | Advanced URL License → **Cloud 연결**(Device → Setup → Services) → Content |
| EICAR 미탐지 | **Antivirus Content** → Rule의 Group → lab-av http Action |
| DNS 이벤트 없음 | **`@8.8.8.8` 지정했나**(VPC Resolver 우회) → App dns → DNS Security License → 사본 적용 · Commit |
| WildFire 제출 없음 | HTTP/HTTPS 여부 → lab-wf 연결 → License → 파일 유형 |
| Vulnerability 미탐지 | Content → Group 적용 · Commit → **실제 방화벽 경유** → Signature 조건 |
| **정상 요청 차단** | Threat · URL Log Action → 사본으로 범위 축소 → Rollback |
| Profile은 있는데 동작 안 함 | **Rule에 Group이 연결됐나 · Commit했나** |

## 🧠 자기 점검

**Q1.** Deny 규칙에 Security Profile을 붙이면 의미가 있나?
<details><summary>정답</summary>없다. Deny는 세션을 만들지 않아 검사할 내용이 없다. Profile은 **허용 규칙**에 붙인다.</details>

**Q2.** Ubuntu에서 그냥 `dig example.com` 을 하면 DNS Security 로그가 안 남는 이유는?
<details><summary>정답</summary>기본 DNS가 **VPC Resolver**라 local 경로로 가서 방화벽을 안 지난다. `dig @8.8.8.8` 처럼 외부 DNS를 지정해야 한다.</details>

**Q3.** Sinkhole이란?
<details><summary>정답</summary>악성 도메인 질의에 **가짜 IP**로 응답해 C2 연결을 막고, 그 IP로 오는 연결로 **감염 PC를 식별**하는 방법.</details>

**Q4.** Vulnerability Protection을 운영에 적용하는 순서는?
<details><summary>정답</summary>**Clone → alert(Monitor)로 관찰 → 탐지 · 업무 영향 확인 → 필요한 Severity만 reset-both(Enforce) → 문제 시 Rollback**.</details>

**Q5.** URL Filtering에서 Action이 allow인 Category에 접속하면 URL Log가 남나?
<details><summary>정답</summary>남지 않는다. block · alert만 남는다.</details>

## 📄 한 장 요약

- **Policy = 허용 여부, Profile = 허용된 세션 안 검사**. Profile은 **허용 규칙에만**
- lab-spg = **url**(Category, URL Log) · **av**(파일, virus) · **as**(C2 · DNS, spyware) · **vp**(취약점 공격, vulnerability) · **wf**(미확인 파일, WildFire Submissions)
- **Policy Deny 로그 ≠ Threat 탐지 로그**
- URL: block/alert만 로그, allow는 로그 없음. HTTPS는 **SNI로 Host만**
- AV: **EICAR** 무해 테스트 문자열
- DNS: **VPC Resolver는 방화벽 우회** → `@8.8.8.8`. **Sinkhole** = 가짜 IP 응답 + 감염 PC 식별
- WildFire: Hash로 대조, 이미 알려진 파일은 AV가 먼저
- VP: **alert(Monitor) → reset-both(Enforce) → Rollback**, Exception은 사유 · 만료일
- 원본 수정 ❌ → **Clone · 적용 · 확인 · Rollback**, Snapshot
- **탐지 없음 ≠ 고장**: License · Content · Cloud · 경로 · HTTPS 가시성 · Group 연결 · Commit
