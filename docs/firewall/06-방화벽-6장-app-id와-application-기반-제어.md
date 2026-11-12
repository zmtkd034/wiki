# 🔥 [AI 이용한 강력 방화벽 · 6장] App-ID와 Application 기반 제어 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 **6장**. 4장에서 **포트(TCP 80)** 로 만든 규칙을 이번엔 **앱(web-browsing)** 기준으로 바꿉니다. NGFW가 "차세대"인 핵심 이유.
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다(강의 슬라이드 제외). 💡 표시는 네트워크 보안 과목 · 1장과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | App-ID · Application Signature · Protocol Decoder · Heuristic · Application Shift · Application Object(Category · Risk · Characteristic) · Dependency · application-default · Application Group/Filter · incomplete · insufficient-data · unknown-tcp/udp · Content Update · Custom App / Application Override |
| ✍️ 한 줄 요약 | 포트는 앱을 설명하지 못한다(443 안에 SaaS · VPN · 원격 제어). **App-ID는 Signature · Decoder · Context · Behavior**로 앱을 식별하며 **첫 패킷에선 확정 못 하고 세션이 진행되며 구체화(Application Shift → 정책 재평가)**. Rule은 **Application + application-default**로 표준 포트에서만 허용. 전환은 **로그 관찰 → 분류 → Pilot → application-default → 기존 Rule 축소** 순서. **incomplete는 네트워크부터**, unknown은 추가 조사 |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [04-방화벽-4장-security-policy와-rulebase-설계.md](./04-방화벽-4장-security-policy와-rulebase-설계.md) · [01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md](./01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md) (포트 한계) · [../network-security/07-보안-7장-네트워크-정찰과-nmap-스캐닝.md](../network-security/07-보안-7장-네트워크-정찰과-nmap-스캐닝.md) (Port ≠ Service) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 옛날 경비원은 "**몇 번 문**으로 왔나"만 봤다. App-ID 경비원은 **대화를 조금 들어 보고** "아, 이 사람은 택배 기사(web-browsing)구나, 저 사람은 수리기사(ssh)구나"를 판단한다. 문 앞에서 첫마디("안녕하세요" = SYN)만으론 누군지 모르니까 **조금 지켜본 뒤 확정**하고, 확정된 직업이 출입 명단에 없으면 그때 내보낸다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 7(미확정 상태) → 문제
- 🔬 **2회독**: 6(실습) → 8(전환 절차) → 9(장애 · Custom App)

## 🎯 학습 목표 체크리스트

- [ ] 포트 기반 제어의 한계를 예로 설명할 수 있다
- [ ] App-ID의 식별 방법(Signature · Decoder · Heuristic)과 **App-ID ≠ 생성형 AI**를 설명할 수 있다
- [ ] **첫 패킷으로 앱을 확정할 수 없는 이유**와 Application Shift · 정책 재평가를 설명할 수 있다
- [ ] Application Object의 Category · Risk · Characteristic · Dependency를 읽을 수 있다
- [ ] Service **any vs application-default** 차이를 TCP 8080 예로 설명할 수 있다
- [ ] Application Group(정적)과 Filter(동적)를 구분할 수 있다
- [ ] incomplete · insufficient-data · unknown-tcp · unknown-udp 를 해석할 수 있다
- [ ] 포트 기반 Rule을 App-ID Rule로 **단계적으로 전환**하는 절차를 말할 수 있다

---

## 🟢 1. 포트 기반 방화벽의 한계

| 트래픽 | 포트로 예상 | 실제 가능성 |
|---|---|---|
| TCP 80 | HTTP 웹 | 웹 · 터널 · 프록시 · 임의 앱 |
| **TCP 443** | HTTPS | **업무 SaaS · 개인 클라우드 · VPN · 원격 제어 · 파일 공유** |
| TCP 22 | SSH | 관리 접속 · SCP · SFTP · **포트 포워딩** |
| UDP 53 | DNS | 정상 질의 · **DNS 터널** · 데이터 유출 |

- **비표준 포트**: HTTP를 8080에서 돌려도 프로토콜은 HTTP → 포트 정책은 8080을 따로 열어야, App-ID는 **web-browsing으로 식별**
- **포트 우회**: 공격 · 우회 앱이 흔히 열린 80 · 443을 씀
- **암호화**: TLS 내부는 Payload를 못 봄 → 먼저 `ssl` 로 식별, 더 세부는 Handshake 메타데이터 · SNI · 인증서 · **Decryption** 필요

> 💡 네트워크 보안 7장 "Nmap SERVICE 열은 포트 이름일 뿐"(8080 = http-proxy라고 나왔지만 실제는 Python 웹서버)의 방화벽 버전.

---

## 🟢 2. App-ID란 무엇인가

트래픽의 **실제 애플리케이션**을 식별 → 정책 허용/차단 · Threat Inspection · File Blocking · Data Filtering · QoS · 로그 · 리포트 · 사용 현황 분석에 쓰임

### ⚠️ App-ID ≠ 생성형 AI

| 영역 | 핵심 기술 |
|---|---|
| **App-ID** | **Signature · Decoder · Context · Heuristic** |
| Threat Prevention | Signature · 프로토콜 기반 공격 탐지 |
| Advanced Threat Prevention | Cloud · **Inline ML** 포함 |
| Advanced URL Filtering | URL Category + Inline ML |
| **생성형 AI 활용** | 로그 요약 · 정책 검토 · 사고 분석 **지원** |

→ "모든 App-ID 판정을 AI가 한다"는 **부정확한 표현** (과목 이름이 "AI 방화벽"이라도!)

### 식별 방법

| 방법 | 설명 |
|---|---|
| **Application Signature** | 프로토콜 구조 · 메시지 패턴 · 트랜잭션 특성 (단순 문자열 하나가 아니라 **Context 안의 패턴**) — 예: HTTP Method · Header 구조 → web-browsing |
| **Protocol Decoder** | 알려진 프로토콜을 해석해 그 위의 앱 · 동작 파악 |
| (암호화) | TLS 메타데이터 · 복호화 결과 |
| **Heuristic · Behavior** | 패킷 크기 · 방향 · 주기 · 메시지 순서 · 프로토콜 전환 패턴. **아무거나 추측하는 게 아님** → 특징이 부족하면 unknown |

---

## 🟢 3. 세션 진행과 앱 식별 ⭐⭐

### 3-1. 첫 패킷엔 앱 정보가 없다

TCP **SYN**엔 HTTP Method도 TLS Handshake도 없다 → 첫 패킷은 Zone · IP · Protocol · Port · 기존 세션으로 **초기 정책 판단** → 허용된 트래픽의 Payload · 동작을 보며 **앱을 구체화**

```text
TCP 세션 시작 → 앱 미확정 → TLS Handshake → ssl → 메타데이터/복호화 → 더 구체적 앱
```

### 3-2. Application Shift와 정책 재평가

분석하면서 앱이 **더 구체적으로 바뀌는 것**(web-browsing/ssl → 특정 앱) = **Application Shift** → 방화벽은 **새 앱이 현재 정책에서 허용되는지 다시 확인** → 최종 앱에 맞는 Rule이 없으면 **세션 중간에 차단**될 수 있다

> 🍼 처음엔 "택배 기사"인 줄 알고 들여보냈는데, 대화해 보니 "방문 판매원"이었다. 명단에 방문 판매원이 없으면 그때 내보낸다.

### 3-3. Application Dependency

일부 앱은 연결 초기에 **다른 앱을 먼저** 쓴다(예: 특정 웹앱 식별 전에 web-browsing · ssl). 최종 앱만 Rule에 넣고 **Dependency를 안 넣으면 식별 완료 전에 차단**

- Web UI가 Dependency를 추가하라고 경고할 수 있음 → **무조건 넓게 허용 ❌**: 어느 단계에서 필요한지, 같은 범위에서 허용해도 되는지, 같은 Rule vs **별도 Rule**(Hit Count · 로그 분리), Dependency가 불필요한 트래픽을 넓히지 않는지
- **Implicitly Used Application**은 Dependency와 **같은 뜻이라 단정 ❌** → Object 상세 · Content Version 확인

> 💡 4장 대표 오류 "Match Test는 Allow인데 실제는 Deny — **앱 식별 후 다른 Rule 재평가**"가 바로 이것.

---

## 🟢 4. Application Object 읽기

**Objects > Applications** (web-browsing · ssl · ssh · dns 검색)

| 속성 | 의미 |
|---|---|
| Category / Subcategory | 큰 분류(Business Systems · Collaboration) / 세부 용도 |
| Technology | Browser-Based · Client-Server · Network Protocol |
| **Risk** | 제품이 정한 상대 위험 단계 |
| **Standard Ports** | 일반 사용 포트 (application-default의 기준) |
| **Dependencies** | 필요한 다른 앱 |
| **Characteristics** | Transfers Files · **Tunnels Other Apps** · Used by Malware · Has Known Vulnerabilities · **Evasive** · Widely Used · Prone to Misuse |

⚠️ **Risk 높음 ≠ 악성** (원격 관리 · 파일 전송 · 우회 가능성 때문일 수 있음) → 업무 필요성 · 사용자/부서 · 데이터 민감도 · 노출 · Profile 적용 가능성 · **대체 앱** 함께 판단

---

## 🟢 5. Service 설정과 Group/Filter ⭐

### 5-1. any vs application-default ⭐⭐

| Service | 의미 | web-browsing 예 |
|---|---|---|
| **any** | 선택한 앱을 **모든 포트**에서 허용 가능 | TCP 80 **+ TCP 8080**도 허용 |
| **application-default** | 앱 정의의 **Standard Port에서만** | **TCP 80만** (8080 차단) |

| 앱 | 대표 Default Service |
|---|---|
| web-browsing | TCP 80 |
| ssl | TCP 443 |
| ssh | TCP 22 |
| dns | UDP/TCP 53 |

→ 정확한 포트는 장비의 Application Object에서 확인

> 🍼 application-default = "택배 기사는 **정문(80)** 으로만 들어와". any = "택배 기사면 **어느 문**이든 OK" → 뒷문(8080)으로 오는 택배 기사도 통과.

**운영 전환 주의**: 포트 Rule을 곧바로 application-default로 바꾸면 **비표준 포트 업무가 중단**될 수 있음 → 로그 수집 → 실제 앱 · 포트 확인 → 앱 · Dependency 정의 → 제한된 사용자 Test → 영향 확인 → 예외는 **업무 근거 + 만료일**

### 5-2. Application Group vs Filter

| | **Application Group** | **Application Filter** |
|---|---|---|
| 구성 | 관리자가 고른 App-ID **정적 목록** | Category · Risk · Characteristic **조건** |
| 새 앱 | **자동으로 안 들어옴** | Content Update로 새 앱이 조건에 맞으면 **자동 포함** |
| 예 | `APP-GRP-BASIC-INFRA` = dns · ping · ssl · web-browsing | Category collaboration + Risk 4~5 + transfers-files |

> 💡 Group = 이름 목록 명단, Filter = "위험도 4 이상 파일 전송 앱 전부" 같은 **조건 명단** (클라우드 보안 그룹의 Tag 기반 규칙과 비슷한 발상).

---

## 🔬 6. 실습 — 포트 Rule을 App-ID Rule로

### 6-1. 서버 준비 (DMZ-WEB)

```bash
python3 -m http.server 80   --bind 0.0.0.0 --directory ~/web > /tmp/http80.log 2>&1 &
python3 -m http.server 8080 --bind 192.168.20.10 > /tmp/http8080.log 2>&1 &   # 비표준 포트 HTTP
mkdir -p /run/sshd ; ssh-keygen -A ; pgrep -x sshd >/dev/null || /usr/sbin/sshd
ss -lntp                                     # 22 · 80 · 8080
```

TRUST-CLIENT 도구: curl · ssh · dig · ping (lab-linux:1.0 이미지, 실습망엔 인터넷 없음 → `apt install` 시도 ❌)

### 6-2. 기준선 — 기존 포트 Rule 로그 수집

```bash
for i in $(seq 1 5); do curl -s -o /dev/null http://192.168.20.10/; done
```

Traffic Log 필터 `( addr.src in 192.168.10.10 ) and ( addr.dst in 192.168.20.10 )` → **Application**(보통 web-browsing) · Rule · Zone · Port · Action · Bytes · End Reason

### 6-3. App-ID HTTP Rule

**기존 Rule을 바로 고치지 않는다** → 새 Rule을 **위에** 만들어 제한된 대상부터 테스트, 문제 시 새 Rule만 Disable

| 항목 | 값 |
|---|---|
| Name | **ALLOW-TRUST-to-DMZ-WEB-APPID** |
| Src/Dst Zone | Z-TRUST → Z-DMZ |
| Src/Dst | H-TRUST-CLIENT → H-DMZ-WEB |
| **Application** | **web-browsing** |
| **Service** | **application-default** |
| Action | allow, log-start(Lab) · log-end |

```text
configure
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB-APPID from Z-TRUST to Z-DMZ source H-TRUST-CLIENT destination H-DMZ-WEB application web-browsing service application-default action allow log-start yes log-end yes
move rulebase security rules ALLOW-TRUST-to-DMZ-WEB-APPID before ALLOW-TRUST-to-DMZ-WEB
commit
exit
```

| 순서 | Rule |
|---|---|
| 1 | **ALLOW-TRUST-to-DMZ-WEB-APPID** (새 App-ID) |
| 2 | ALLOW-TRUST-to-DMZ-WEB (기존 포트) |
| 3 | DENY-TRUST-to-DMZ-SSH |
| 4 | DENY-TRUST-to-DMZ-REST |

→ 기존 Rule이 위에 있으면 새 Rule Hit가 안 오름(**First Match**). TCP 80이 새 Rule로 허용되는 걸 확인한 뒤 **기존 포트 Rule은 Disable**

**검증**: `curl -v http://192.168.20.10/` → `show session all filter ...` · `show session id` → **Application = web-browsing**, Rule = ...-APPID, Port 80, **c2s · s2c Packet 둘 다 증가**

### 6-4. 비표준 포트 (TCP 8080) ⭐

```bash
curl -v --connect-timeout 3 http://192.168.20.10:8080/
```

- Service **application-default** → **차단돼야 함** (web-browsing의 Standard Port는 80)
- Lab에서 Service를 잠시 **any**로 → **8080도 허용** → 차이 확인 후 **반드시 application-default로 복구** (any 상태 방치 ❌)

### 6-5. SSH · DNS · Ping · HTTPS

| 대상 | Rule | 포인트 |
|---|---|---|
| **SSH** | **DENY-TRUST-to-DMZ-SSH-APPID**: application **ssh**, service application-default, deny | 포트(22)가 아니라 **앱 기준 차단** (4장 SVC-TCP-22와 비교) |
| Ping | application **ping**, application-default | 4장과 같음 |
| DNS | application **dns** | UDP 53이라고 **정상 DNS로 단정 ❌** → App-ID · DNS 로그 · 쿼리 형태 · 응답 코드 · 패턴 |
| **HTTPS** | 임시 Rule `TEMP-ALLOW-TRUST-to-DMZ-SSL`: application **ssl**, application-default (REST Deny 위, 실습 후 Disable) | 자체 서명 인증서 + `openssl s_server -accept 443 -www` → **ssl로만** 식별(세부 앱 X) |

```bash
# DMZ-WEB: Lab용 자체 서명 인증서 (네트워크 보안 3 · 8장)
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -keyout server.key -out server.crt -subj "/CN=192.168.20.10"
openssl s_server -accept 443 -cert server.crt -key server.key -www > /tmp/https443.log 2>&1 &
# TRUST-CLIENT
curl -vk https://192.168.20.10/
```

---

## 🟢 7. 미확정 Application 상태 ⭐⭐

| 상태 | 의미 | **먼저 확인할 것** |
|---|---|---|
| **incomplete** | 식별에 필요한 정상 세션 진행이 **안 됨** | **TCP Handshake 미완료** · 서버 SYN 무응답 · 중간/Host 방화벽 · Client 즉시 중단 → **네트워크 문제 먼저!** |
| **insufficient-data** | 일부 통신은 됐지만 **확정할 데이터 부족** | 세션이 너무 짧음 · 조기 종료 · 서버가 Banner/Payload 안 보냄 |
| **unknown-tcp** | TCP를 충분히 봤지만 **알려진 Signature와 불일치** | Custom App · 터널 · 비표준 프로토콜 · Content Version |
| **unknown-udp** | UDP를 알려진 앱으로 식별 못 함 | 패킷 수 · 방향 · Payload · 서버 응답 여부 |

> ⭐ **incomplete는 App-ID Signature 문제가 아니라 TCP Handshake · 서버 Listener · 반환 경로부터** 본다 (네트워크 보안 6장 3-Way Handshake).

**unknown-tcp 만들어 보기**

```bash
# DMZ-WEB
nc -lvnp 9000
# TRUST-CLIENT (임시 Rule TEMP-ALLOW-TRUST-to-DMZ-TCP9000: application any, service TCP 9000, 단일 Host, description "TEMP ...실습 후 Disable")
printf 'LAB-CUSTOM-PROTOCOL\nHELLO\nEND\n' | nc -nv 192.168.20.10 9000
```

→ Application을 any로 둔 이유 = unknown-tcp · insufficient-data도 허용해서 **식별 결과를 관찰**하려고 (대신 Source/Destination은 **단일 Host로 제한**)

### Packet Capture와 App-ID

| 증거 | 확인 |
|---|---|
| **Packet Capture** | 실제 프로토콜 교환 · 포트 · Handshake · RST · 재전송 (⚠️ **App-ID 이름은 PCAP에 없다**) |
| Session Table | 현재 App-ID · 정책 |
| **Traffic Log** | **최종** App-ID · Rule · Action · Byte |
| Server Log | 요청 처리 결과 |

`tcpdump -A` (ASCII Payload)는 인증정보가 보일 수 있으니 **승인된 Lab 트래픽에서만** (네트워크 보안 6장 2절)

---

## 🔬 8. Content Update와 단계적 전환

### 8-1. Applications and Threats Content Update

- **PAN-OS 버전(10.2.3) ≠ Applications Content 버전** (별개)
- **Device > Dynamic Updates**: 설치 · 최신 · Release Date · Download/Install 상태
- 업데이트는 **새 App-ID 추가 · 기존 식별 변경** 가능 → 운영 검토: Dynamic **Filter에 새 앱 포함**? Dependency 변화? 기존 트래픽이 **더 세분화**(ssl → 새 앱)돼서 차단? Rollback 패키지?
- Lab은 License · Support 없으면 업데이트 실패 → 현재 버전 기록 후 내장 App-ID로. **비공식 Content Package ❌**

### 8-2. 포트 Rule → App-ID Rule 전환 6단계 ⭐

| 단계 | 할 일 |
|---|---|
| 1. **가시성** | 기존 포트 Rule에 Log at Session End → 충분한 기간 **앱 · 포트 수집** |
| 2. **분류** | 업무 필수(Allow 후보) / 공통 기반(DNS · SSL, 범위 검토) / 조건부(파일 전송 · 원격 관리 → 사용자 · 목적지 제한) / 불필요(차단 후보) / **미확정(unknown → 조사)** |
| 3. **Pilot** | 특정 Test Client · 소규모 그룹에만 새 Rule |
| 4. **application-default** | 실제 업무가 표준 포트인지 확인 후 적용 |
| 5. **기존 Rule 축소** | 안정되면 `application any + custom service` Rule 범위 축소 · Disable |
| 6. **지속 Tuning** | 새 App-ID · Dependency 경고 · Unknown 조사 · Hit Count · Content Update 영향 · **예외 만료** |

> 💡 DevOps의 **카나리 배포**와 같은 발상: 일부에만 먼저 적용 → 관찰 → 확대.

---

## 🔬 9. 장애 분석과 Custom App

### 9-1. 대표 장애

| 증상 | 원인 · 조치 |
|---|---|
| 통신은 되는데 **새 App-ID Rule Hit가 안 오름**, 로그엔 기존 Rule 이름 | **기존 Rule이 위**(First Match) → App-ID Rule을 위로, 새 세션 |
| application-default로 바꾼 뒤 **TCP 8080 실패** | web-browsing Standard Port가 아님 → 서버를 80으로 / 업무상 필요할 때만 **비표준 포트 예외 Rule을 문서화** |
| **incomplete** | SYN-ACK 수신 · Listener · Host 방화벽 · **반환 Route** · Packet Counter (Signature보다 **네트워크 먼저**) |
| HTTPS가 **ssl로만** 보임 | **Decryption 미적용** · 메타데이터 부족 · Content 오래됨 · 단순 Test 서버 |
| 예상 앱 대신 **unknown-tcp** | Capture로 실제 프로토콜 · 서버가 표준 구현? · Content Version · Custom App 필요? |
| **Content Update 후 정책 영향** | ssl이던 트래픽이 새 App-ID로 세분화 → 그 앱이 Rule에 없어서 차단 |

### 9-2. Custom Application · Application Override

- **Custom App-ID가 필요한 경우**: 사내 독자 프로토콜, 표준 포트지만 기존 App-ID로 식별 안 되는 업무 앱, unknown을 명확히 분류해야 할 때
- **바로 만들지 않는 이유**: Signature를 잘못 쓰면 정상 트래픽 오분류 · 너무 넓게 일치 → 먼저 **충분한 PCAP · IP/Port · 메시지 구조 · 항상 존재하는 고유 패턴 · Context/Direction · 정상/비정상 비교**
- **Application Override**: 지정 조건 트래픽을 특정 앱으로 **강제 분류** → **일반 App-ID 검사를 우회**하는 영향 → **식별 문제를 숨기려고 쓰지 않기** (성능 · Threat Inspection · 가시성 영향 검토)

**장애 분석 순서**: 네트워크 연결(ip · route · ping) → 서버 Listener → Policy Match → Session(App · c2s/s2c) → Traffic Log(최종 App · Rule) → Capture

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **App-ID** | 포트가 아니라 실제 앱을 식별하는 기술 |
| **Application Signature** | 앱 고유의 프로토콜 · 메시지 패턴 |
| **Protocol Decoder** | 프로토콜을 해석해 그 위의 동작을 보는 해석기 |
| **Heuristic** | 패킷 크기 · 방향 · 순서 같은 행동 특징으로 분류 |
| **Application Shift** | 세션이 진행되며 앱이 더 구체적으로 바뀌는 것 → 정책 재평가 |
| **Dependency** | 그 앱이 동작 · 식별되려면 먼저 필요한 다른 앱 |
| **Risk / Characteristic** | 상대 위험 단계 / Evasive · Tunnels Other Apps · Transfers Files 같은 특성 |
| **Standard Port** | 앱이 보통 쓰는 포트 (application-default 기준) |
| **application-default** | 앱을 표준 포트에서만 허용 |
| **Application Group / Filter** | 고른 앱 목록(정적) / 조건으로 자동 포함(동적) |
| **incomplete** | 세션이 제대로 진행 안 됨 (Handshake 실패 등) |
| **insufficient-data** | 확정할 만큼 데이터가 부족 |
| **unknown-tcp / unknown-udp** | 알려진 앱과 일치하지 않는 TCP/UDP |
| **Content Update** | 새 App-ID · Signature 배포 (PAN-OS 버전과 별개) |
| **Custom Application** | 조직이 직접 만든 App-ID Signature |
| **Application Override** | 조건 트래픽을 특정 앱으로 강제 분류 (App-ID 검사 우회 영향) |

## 🧠 자기 점검 문제

**Q1.** TCP 443을 허용하면 HTTPS 웹만 허용한 것인가?
<details><summary>정답</summary>

아니다. 443엔 업무 SaaS · 개인 클라우드 · VPN · 원격 제어 · 파일 공유 등이 섞여 있다. 포트 ≠ 앱이라 App-ID가 필요하다.
</details>

**Q2.** "App-ID는 생성형 AI가 앱을 판정하는 기능이다"는 맞는가?
<details><summary>정답</summary>

틀리다. App-ID의 핵심은 **Signature · Protocol Decoder · Context · Heuristic**이다. ML은 Advanced Threat Prevention 같은 일부 고급 서비스에서 쓰이고, 생성형 AI는 로그 요약 · 정책 검토 지원에 쓰인다.
</details>

**Q3.** 왜 첫 TCP 패킷만으로 앱을 확정할 수 없나?
<details><summary>정답</summary>

SYN엔 HTTP Method · TLS Handshake 같은 앱 정보가 없다. 초기 정책 판단 후 허용된 트래픽의 Payload · 동작을 보며 구체화한다.
</details>

**Q4.** Application Shift가 일어나면 방화벽은 무엇을 하나? Dependency가 빠지면 어떻게 되나?
<details><summary>정답</summary>

새로 식별된 앱이 정책에서 허용되는지 **다시 확인**(재평가)한다. Dependency를 안 넣으면 최종 앱 식별 전에 세션이 **차단**될 수 있다.
</details>

**Q5.** web-browsing Rule의 Service가 any일 때와 application-default일 때 TCP 8080 HTTP 결과는?
<details><summary>정답</summary>

any = 8080에서도 web-browsing이면 **허용**, application-default = 표준 포트(80)가 아니므로 **차단**.
</details>

**Q6.** Application Group과 Application Filter의 차이는? Content Update 후 영향이 있는 쪽은?
<details><summary>정답</summary>

Group = 관리자가 고른 **정적** 목록, Filter = Category · Risk · Characteristic **조건**으로 동적 포함. 새 앱이 조건에 맞으면 **Filter**에 자동으로 들어가 정책 범위가 바뀔 수 있다.
</details>

**Q7.** Traffic Log에 Application이 incomplete로 찍혔다. 무엇부터 확인하나?
<details><summary>정답</summary>

App-ID가 아니라 **네트워크**: TCP 3-Way Handshake 완료 여부, 서버 Listener, Host 방화벽, **반환 경로**, Packet Counter.
</details>

**Q8.** insufficient-data와 unknown-tcp의 차이는?
<details><summary>정답</summary>

insufficient-data = 확정할 만큼 **데이터가 부족**(짧은 세션 · 조기 종료). unknown-tcp = 충분히 봤지만 **알려진 Signature와 불일치**(독자 프로토콜 · 터널 등).
</details>

**Q9.** 포트 기반 Rule을 App-ID Rule로 전환할 때 바로 application-default로 바꾸지 않는 이유와 올바른 순서는?
<details><summary>정답</summary>

비표준 포트 업무가 중단될 수 있다. **로그로 가시성 확보 → 앱 분류 → Pilot Rule → application-default 적용 → 기존 Rule 축소 → 지속 Tuning**.
</details>

**Q10.** 식별이 잘 안 되는 트래픽을 Application Override로 강제 분류하면 무엇이 문제인가?
<details><summary>정답</summary>

일반 App-ID 검사를 **우회**해서 Threat Inspection · 가시성에 영향을 주고, 식별 문제를 **숨기게** 된다. 먼저 PCAP 등 증거로 원인을 조사한다.
</details>

## 📄 한 장 요약

- **포트 ≠ 앱**: 443 안에 SaaS · VPN · 원격 제어, 비표준 포트 HTTP, 포트 우회, 암호화
- **App-ID = Signature · Protocol Decoder · Context · Heuristic** (⚠️ 생성형 AI 아님)
- **첫 패킷(SYN)엔 앱 정보 없음** → 세션 진행하며 구체화 → **Application Shift → 정책 재평가**
- **Dependency** 누락 = 식별 전 차단. 별도 Rule로 관리하면 Hit · 로그 분리
- Object: Category · **Risk(높음 ≠ 악성)** · Standard Port · Dependencies · **Characteristics**
- ⭐ **any = 모든 포트 / application-default = 표준 포트만** (web-browsing 8080 차단)
- Group(정적) vs **Filter(동적, Content Update로 자동 포함)**
- 실습: 새 App-ID Rule을 **기존 포트 Rule 위에** → 확인 후 기존 Disable. SSH도 **app ssh**로 차단. HTTPS는 Decryption 없으면 **ssl**
- 미확정: **incomplete(네트워크 먼저)** · insufficient-data(데이터 부족) · unknown-tcp/udp(조사)
- PCAP엔 App-ID 이름 없음 → **Capture + Session + Traffic Log + Server Log** 연결
- **PAN-OS 버전 ≠ Content 버전**. Content Update는 정책에 영향
- 전환 6단계: **가시성 → 분류 → Pilot → application-default → 기존 축소 → Tuning**
- Custom App은 증거 먼저, **Application Override로 문제 숨기기 ❌**
