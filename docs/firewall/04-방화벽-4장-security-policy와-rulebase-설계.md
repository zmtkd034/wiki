# 🔥 [AI 이용한 강력 방화벽 · 4장] Security Policy와 Rulebase 설계 — 공부 노트

> ⚠️ **과목 구분**: "AI 이용한 강력 방화벽" 과목 **4장**. 3장에서 길(Route)은 만들었지만 Zone 간 통신은 다 막혀 있었다. 이번 장은 **"누가 어디로 무엇을 해도 되는지"** 를 Security Policy로 정합니다.
>
> 강의 자료를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다(강의 슬라이드 제외). 💡 표시는 네트워크 보안 과목(9장 ACL · 11장 Traffic Matrix)과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Firewall (Palo Alto NGFW) |
| 🛠️ 사용 기술 | Security Policy · Rulebase · First Match · intrazone/interzone-default · Allow/Deny/Drop/Reset · Address Object · Service Object · application-default · Log at Session Start/End · test security-policy-match · show session · Traffic Log · Session End Reason · Hit Count · GNS3 Docker 컨테이너(lab-linux) |
| ✍️ 한 줄 요약 | Security Policy는 **새 세션의 첫 패킷**을 **위에서 아래로 First Match**로 평가한다. 정책은 **Traffic Matrix → Object → Rule** 순서로 만들고, **구체적 Allow를 넓은 Deny보다 위에** 두고, 끝엔 **이름 있는 명시적 Deny**로 기록을 남긴다. 검증은 **Match Test + 실제 트래픽 + Session Table + Traffic Log(Rule · Action · End Reason) + Hit Count**를 같이 본다 |
| 🔗 강의 자료 | [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7) |
| 🔗 함께 보기 | [03-방화벽-3장-security-zone-virtual-router와-기본-네트워크-구성.md](./03-방화벽-3장-security-zone-virtual-router와-기본-네트워크-구성.md) · [../network-security/09-보안-9장-acl-기반-네트워크-접근제어.md](../network-security/09-보안-9장-acl-기반-네트워크-접근제어.md) (첫 일치 · 암묵적 차단) · [../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md](../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md) (Traffic Matrix) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 3장에서 건물에 문과 길 안내판은 다 달았다. 이번엔 경비원에게 **출입 명단(Rulebase)** 을 준다. 경비원은 명단을 **위에서부터** 읽다가 **처음 맞는 줄**대로 처리한다. 그래서 "사무실 사람 로비 출입 금지"가 맨 위에 있으면, 아래에 "단, 홍길동은 로비 카페 이용 가능"을 써 놔도 홍길동은 못 들어간다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 7 → 문제
- 🔬 **2회독**: 6(Object · Rule CLI) → 8(검증) → 9(순서 오류 재현) → 10(장애)

## 🎯 학습 목표 체크리스트

- [ ] 트래픽이 방화벽을 통과하기 위한 조건 7가지를 순서대로 말할 수 있다
- [ ] Source/Destination Zone이 어떻게 결정되는지 설명할 수 있다
- [ ] Rule 조건(Zone · Address · User · Application · Service)과 **application-default**를 설명할 수 있다
- [ ] Allow · Deny · Drop · Reset의 차이를 말할 수 있다
- [ ] **First Match** 때문에 생기는 순서 오류를 예측하고 고칠 수 있다
- [ ] Traffic Matrix를 Address/Service Object와 Rule로 변환할 수 있다
- [ ] `test security-policy-match` 의 쓰임과 한계를 설명할 수 있다
- [ ] Traffic Log의 Rule · Action · Session End Reason, Session Table의 Byte로 원인을 좁힐 수 있다

---

## 🟢 1. Security Policy의 역할

### 1-1. 통과 조건 7가지 ⭐

1. Ingress 인터페이스 정상
2. **Source Zone** 결정
3. 목적지 **Route** 존재
4. **Destination Zone** 결정
5. **Security Policy가 세션 허용**
6. 상대 Host가 요청을 받고 응답
7. **응답이 방화벽으로 돌아옴**

→ Route가 있어도 Policy가 막을 수 있고, Policy가 허용해도 서버가 안 돌면 실패

### 1-2. 세션 단위 정책

- **새 세션의 첫 패킷** 기준으로 평가 → 허용되면 Session Table 등록 → 응답은 기존 세션으로 처리 (1장 Stateful)
- 세션에 붙는 정보: Zone · IP · Port · Protocol · 사용자 · **Application** · **일치한 Rule** · Action · Security Profile · Packet/Byte · 종료 이유

| 방향 | 예 | 통제 |
|---|---|---|
| Trust → Untrust | 사용자 인터넷 | 필요한 앱만 |
| Trust → DMZ | 내부 관리 · 업무 | 사용자 · 서비스 제한 |
| Untrust → DMZ | 외부 공개 웹 | 공개 서비스만 |
| DMZ → Trust | DMZ 서버의 내부 DB | **최소 Source · 포트** |
| Untrust → Trust | 외부 직접 접근 | **차단** |

> 💡 네트워크 보안 11장 Zone 간 기본 정책표 그대로.

---

## 🟢 2. Rule 조건

| 조건 | 의미 | 이 장 |
|---|---|---|
| **Source Zone** | **Ingress 인터페이스**의 Zone | Z-TRUST |
| Source Address | 출발지 IP · Address Object · Group | H-TRUST-CLIENT |
| Source User | User-ID 사용자 · 그룹 | any (7장) |
| **Destination Zone** | 목적지 **Route Lookup 결과의 Egress 인터페이스** Zone | Z-DMZ |
| Destination Address | 원래 목적지 (/32 Object) | H-DMZ-WEB |
| **Application** | App-ID 결과 | any / ping (6장에서 개선) |
| **Service** | TCP/UDP **목적지 포트** | SVC-TCP-80 |

```text
192.168.20.10 → Connected Route 192.168.20.0/24 → ethernet1/3 → Z-DMZ   (Destination Zone 결정)
```

(NAT가 있으면 판단 시점이 달라짐 → 5장)

### Service 설정 ⭐

| 설정 | 의미 |
|---|---|
| any | 모든 TCP/UDP 포트 |
| **application-default** | 식별된 앱의 **표준 포트에서만** 허용 (예: web-browsing은 80) |
| Service Object | 지정 프로토콜 · 목적지 포트 |

| 구분 | Service | Application |
|---|---|---|
| 기준 | TCP/UDP **포트** | **App-ID** 분석 결과 |
| 예 | TCP 80 | web-browsing |
| 한계 | 같은 포트를 다른 앱이 쓸 수 있음 | 식별에 여러 패킷 필요 |

### Action ⭐

| Action | 동작 |
|---|---|
| **Allow** | 허용 |
| **Deny** | 차단 (앱별 기본 차단 동작) |
| **Drop** | **조용히 버림** |
| Reset Client / Server / Both | 클라이언트 / 서버 / 양쪽에 RST |

- Drop은 공격자에게 정보를 안 주지만 **장애 분석 · 사용자 경험**도 고려 (네트워크 보안 6장 DROP = Timeout, REJECT = 즉시 실패)
- 초기 학습은 Allow · Deny 중심

---

## 🟢 3. Rulebase 평가 — First Match ⭐⭐

**위에서 아래로**, 모든 조건이 맞는 **첫 Rule의 Action**을 적용하고 **아래는 안 본다**

```text
1. 세부 허용 Rule
2. 다른 세부 허용 Rule
3. 명시적 차단 Rule
4. Default Rule (intrazone-default · interzone-default)
```

**❌ 문제 순서**

| 순서 | Rule | 조건 | Action |
|---|---|---|---|
| 1 | DENY-TRUST-DMZ | Trust → DMZ 전부 | Deny |
| 2 | ALLOW-TRUST-WEB | Trust → DMZ Web TCP 80 | Allow |

→ 웹도 1번에 먼저 걸려 **2번에 도달 못 함**

**✅ 올바른 순서**: 1. ALLOW-TRUST-WEB (필요한 웹) → 2. DENY-TRUST-DMZ (나머지)

- 일반적으로 **구체적 Rule 위, 넓은 Rule 아래**
- 단, Prefix 길이만 보고 기계적으로 올리지 말고 **정책 의도**로 판단

> 💡 네트워크 보안 9장 ACL "첫 일치" 문제(Q5)와 완전히 같은 원리. 7장 Docker DOCKER Chain도 같은 이유.

---

## 🟢 4. Default Rule과 명시적 Deny

| Default Rule | 대상 | 기본 동작 |
|---|---|---|
| **intrazone-default** | 같은 Zone 안 | **Allow** |
| **interzone-default** | Zone 사이 | **Deny** |

- Rulebase **맨 아래**, **삭제 불가**. 일부 속성 · Logging은 **Override** 가능
- ⚠️ 기본 차단에만 의존하면 **왜 막았는지 · 로그가 남는지** 불명확 → 주요 방향엔 **이름 있는 명시적 Deny**

```text
DENY-TRUST-to-DMZ-REST
DENY-UNTRUST-to-TRUST
DENY-DMZ-to-TRUST-REST
```

**명시적 Deny의 장점**: 정책 의도 명확, 로그에서 **어떤 Rule이 막았는지** 바로 보임, 특정 트래픽 **Hit Count** 따로 확인, 넓은 Deny와 구분

> 💡 네트워크 보안 9장 실습에서 "90 deny ip any any"를 일부러 쓴 것과 같은 이유 (카운터로 확인).

---

## 🔬 5. 실습 환경 — Docker 컨테이너로 교체

3장 VPCS는 Ping만 됐으니, 4장부터는 HTTP · SSH 테스트를 위해 **GNS3 Docker 컨테이너**로 바꾼다 (주소 · Gateway는 같음)

| 3장 VPCS | 4장 이후 컨테이너 | IP | Gateway | 연결 |
|---|---|---|---|---|
| TRUST-PC | **TRUST-CLIENT** | 192.168.10.10/24 | 192.168.10.1 | ethernet1/2 |
| DMZ-SERVER | **DMZ-WEB** | 192.168.20.10/24 | 192.168.20.1 | ethernet1/3 |
| (5장 추가) | OUTSIDE-HOST | 10.0.0.10/24 | 5장 | ethernet1/1 쪽 |

**이미지 준비 (강사 1회, GNS3 VM Shell)**: `ubuntu:22.04` 기반 `lab-linux:1.0` — iproute2 · ping · curl · netcat · tcpdump · dnsutils · nmap · openssh · python3 · openssl 포함, `student` 계정

**컨테이너 주의사항**

- **root로 실행**(sudo 생략 가능), **systemd 없음** → `systemctl` ❌, SSH는 `/usr/sbin/sshd` 직접
- 주소 고정: 노드 우클릭 **Edit config**(`auto eth0 / iface eth0 inet static ...`) → 재시작해도 유지
- GNS3 VM 메모리 공유 → PA 10GB와 함께 **컨테이너 3대 이내**
- Console 창을 여러 개 열어도 **같은 터미널** → 서버 · tcpdump는 `&` 로 백그라운드

```bash
# DMZ-WEB
mkdir -p ~/web /run/sshd
printf 'Palo Alto DMZ web test\n' > ~/web/index.html
ssh-keygen -A                    # SSH Host Key 생성 (서버 신원, 사용자 공개키와 다름 — 3장 PKI)
python3 -m http.server 80 --bind 0.0.0.0 --directory ~/web > /tmp/http80.log 2>&1 &
/usr/sbin/sshd
ss -lntp                          # 22 · 80 Listen
curl --max-time 5 http://127.0.0.1/       # ⭐ 서버 자체 테스트 먼저
jobs ; pkill -f http.server       # 백그라운드 목록 / 종료

# TRUST-CLIENT (Edit config 안 했을 때)
ip addr add 192.168.10.10/24 dev eth0
ip link set eth0 up
ip route replace default via 192.168.10.1
```

> ⚠️ 서버 자체 테스트가 실패하면 **방화벽 정책을 고치기 전에** 웹 서버 프로세스 · 로컬 방화벽부터 (네트워크 보안 9장 "적용 전 정상 확인")

> 💡 7장 Port 필기: 80은 특권 포트 → 컨테이너는 root라 바로 열림.

---

## 🟢 6. Traffic Matrix → Object → Rule ⭐

### 6-1. 요구사항 → Matrix

1. TRUST-CLIENT → DMZ-WEB **HTTP 허용**
2. TRUST-CLIENT → DMZ-WEB **Ping 허용**
3. TRUST-CLIENT → DMZ-WEB **SSH 차단**
4. Trust → DMZ **나머지 차단 + 기록**
5. DMZ → Trust **새 연결 불허**

| Src Zone | Source | Dst Zone | Destination | App | Service | Action |
|---|---|---|---|---|---|---|
| Z-TRUST | TRUST-CLIENT | Z-DMZ | DMZ-WEB | ping | application-default | Allow |
| Z-TRUST | TRUST-CLIENT | Z-DMZ | DMZ-WEB | any | TCP 80 | Allow |
| Z-TRUST | TRUST-CLIENT | Z-DMZ | DMZ-WEB | any | TCP 22 | **Deny** |
| Z-TRUST | N-TRUST | Z-DMZ | any | any | any | **Deny** |

### 6-2. Address Object

| 접두어 | 의미 |
|---|---|
| **H-** | 단일 Host |
| **N-** | Network |
| R- | IP Range |
| FQDN- | 도메인 |

```text
configure
set address H-TRUST-CLIENT ip-netmask 192.168.10.10/32
set address H-DMZ-WEB      ip-netmask 192.168.20.10/32
set address N-TRUST        ip-netmask 192.168.10.0/24
set address N-DMZ          ip-netmask 192.168.20.0/24
set service SVC-TCP-80 protocol tcp port 80
set service SVC-TCP-22 protocol tcp port 22
exit
```

- Web UI: `Objects > Addresses` / `Objects > Services`
- Rule마다 숫자 IP를 반복하지 말고 **의미 있는 Object** → 주소 바뀌면 Object 하나만 수정
- Service는 **목적지 포트** 기준. 클라이언트 Source Port는 임시 포트라 보통 제한 ❌ (7장 Port 필기)

> 💡 Terraform의 변수 · 모듈처럼 **이름으로 재사용**하는 습관.

### 6-3. Rule 생성 (CLI)

```text
configure
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB from Z-TRUST
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB to Z-DMZ
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB source H-TRUST-CLIENT
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB destination H-DMZ-WEB
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB application any
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB service SVC-TCP-80
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB action allow
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB log-end yes
set rulebase security rules ALLOW-TRUST-to-DMZ-WEB description "Trust client to DMZ web TCP 80"

! ALLOW-TRUST-to-DMZ-PING : application ping, service application-default, action allow
! DENY-TRUST-to-DMZ-SSH   : service SVC-TCP-22, action deny, log-end yes
! DENY-TRUST-to-DMZ-REST  : source N-TRUST, destination any, application any, service any, action deny, log-end yes

move rulebase security rules ALLOW-TRUST-to-DMZ-WEB before DENY-TRUST-to-DMZ-REST
show rulebase security rules
run show config diff
commit
exit
```

**최종 Rulebase 순서**

| 순서 | Rule | Action |
|---|---|---|
| 1 | ALLOW-TRUST-to-DMZ-WEB | Allow |
| 2 | ALLOW-TRUST-to-DMZ-PING | Allow |
| 3 | DENY-TRUST-to-DMZ-SSH | Deny |
| 4 | DENY-TRUST-to-DMZ-REST | Deny |
| 하단 | intrazone-default | (기본) |
| 하단 | interzone-default | (기본) |

**Commit 전 체크**: Zone 철자 / Source · Destination **뒤바뀜** / /32 Host Object / HTTP Rule이 TCP 80 / **Allow가 넓은 Deny보다 위** / Logging 설정. Object 이름을 잘못 참조하면 **Commit 실패**

### 6-4. Log at Session Start vs End

| 설정 | 기록 시점 | 특징 |
|---|---|---|
| Log at Session Start | 세션 시작 | 빨리 확인, 하지만 최종 Byte · 종료 이유 부족 |
| **Log at Session End** ✅ | 세션 종료 | **최종 Application · Byte · 종료 이유** 확인 |

→ 일반 허용 Rule은 **Log at Session End** 기본. 분석 중엔 Start도 켤 수 있지만 로그 양 ↑

---

## 🔬 7. 검증 ⭐

### 7-1. Policy Match 사전 검증

```text
test security-policy-match from Z-TRUST to Z-DMZ source 192.168.10.10 destination 192.168.20.10 protocol 6 destination-port 80
!  → ALLOW-TRUST-to-DMZ-WEB
test security-policy-match from Z-TRUST to Z-DMZ source 192.168.10.10 destination 192.168.20.10 protocol 6 destination-port 22
!  → DENY-TRUST-to-DMZ-SSH
test security-policy-match from Z-TRUST to Z-DMZ source 192.168.10.10 destination 192.168.20.10 protocol 6 destination-port 3306
!  → DENY-TRUST-to-DMZ-REST
```

`protocol 6` = TCP (6장 IP 프로토콜 번호: 1 ICMP · 6 TCP · 17 UDP)

⚠️ **Match Test의 한계** — 입력한 조건으로 "어느 Rule에 걸릴지"만 보여 준다. 증명 못 하는 것: GNS3 케이블 정상, 서버 Listen, **반환 경로**, Host 방화벽, 실제 App-ID 결과, NAT → **실제 트래픽 테스트와 같이**

> 💡 3장 `test routing fib-lookup`(어디로 가나)의 정책 버전(허용되나). 9장 ACL에서 matches를 본 것과 같은 목적.

### 7-2. 실제 트래픽

```bash
# TRUST-CLIENT
ping -c 4 192.168.20.10                                  # ✅
curl -v --connect-timeout 3 http://192.168.20.10/       # ✅ Connected ... HTTP/1.0 200 OK
nc -vz -w 3 192.168.20.10 22                             # ❌ (SSH Deny)
nc -vz -w 3 192.168.20.10 3306                           # ❌ (REST Deny)
```

⚠️ 3306은 서버에 서비스가 없어도 실패한다 → **Traffic Log의 Rule**을 봐야 정책 차단인지 판단 가능

### 7-3. Session Table

```text
show session all filter source 192.168.10.10 destination 192.168.20.10
show session id <session-id>
```

Source · Destination(원래 IP/Port) · **Source/Destination Zone** · **Rule** · **Application** · State · **Bytes** · Start Time

**Byte 해석** ⭐: 클라이언트 → 서버만 늘고 **서버 → 클라이언트가 0** → 서버 Listen ❌ / 로컬 방화벽 / **서버 Default Gateway** 틀림 / 반환 경로가 다른 장비로 / 서버가 응답 안 함 (1장 Session Table 활용과 같음)

⚠️ **기존 세션의 영향**: 정책을 바꿔도 **기존 세션이 남아 있으면 변경 전 결과**가 계속 보임 → 그 테스트 세션만 끊고 재연결 (운영에서 전체 세션 무분별 삭제 ❌)

### 7-4. Traffic Log ⭐

**Monitor > Logs > Traffic** — Receive Time · Start Time · Source/Destination · **Zone** · **Application** · Port · **Action** · **Rule** · Bytes · Packets · **Session End Reason**

| Session End Reason | 해석 |
|---|---|
| **tcp-fin** | 정상 FIN 종료 |
| tcp-rst-from-client | 클라이언트가 RST |
| **tcp-rst-from-server** | 서버가 RST (닫힌 포트일 수도) |
| **aged-out** | Timeout까지 활동 없음 (응답 없음 의심) |
| **policy-deny** | **정책이 차단** |

→ 종료 이유 하나로 원인 확정 ❌. Packet · Byte · Action · 서버 상태와 함께

```text
show log traffic direction equal backward      ! 최근 로그부터 (필터는 ? 로 확인)
```

> 💡 네트워크 보안 6장 "RST vs Timeout"이 여기선 **End Reason 컬럼**으로 바로 보인다.

### 7-5. Hit Count

Rule에 트래픽이 일치한 적이 있는지 보는 지표 → **Hit Count 0**인 Rule은 안 쓰이는 Rule일 수 있음(삭제 전 업무 소유자 · 사용 기간 확인). PAN-OS 기능에 따라 **Rule Usage · Policy Optimizer**도 활용

---

## 🔬 8. 순서 오류 재현 ⭐

1. **DENY-TRUST-to-DMZ-REST를 HTTP Allow 위로** 이동 → Commit
2. `test security-policy-match ... destination-port 80` → **넓은 Deny**가 나옴
3. `curl` → 실패, Traffic Log: **Rule = DENY-TRUST-to-DMZ-REST**, Action Deny, Port 80
4. HTTP Allow를 다시 위로 → Commit → **기존 테스트 세션 영향 제거** 후 재테스트

> ⭐ 교훈: **Rule이 존재하는지만 보면 안 되고 순서까지** 확인

---

## 🔬 9. 정책 장애 분석 6단계

| 단계 | 확인 |
|---|---|
| 1 | **Host 자체**: Client · Server `ip -br addr` · `ip route`, 서버 `ss -lntp` · `curl 127.0.0.1` |
| 2 | **Routing**: `show routing route` · `test routing fib-lookup` |
| 3 | **Policy Match**: `test security-policy-match ...` |
| 4 | **Session**: `show session all filter ...` (생성됐나 · Byte 양방향?) |
| 5 | **Traffic Log**: Rule · Action · App · Zone · Port · Packet/Byte · End Reason |
| 6 | **양쪽 Capture**: Client · Server `tcpdump` |

- 서버에 SYN은 왔는데 **SYN-ACK 없음** → 서버 서비스 · 로컬 방화벽
- 서버가 SYN-ACK를 보냈는데 **클라이언트에 없음** → 반환 경로 · 방화벽 세션

### 대표 오류

| 증상 | 원인 후보 |
|---|---|
| **Allow Rule이 있는데 차단** | 넓은 Deny가 위 / Zone 다름 / Object IP 다름 / 포트 다름 / Rule **Disabled** / **Commit 안 함** / **기존 세션** |
| **Hit Count가 안 오름** | 다른 경로 / Host Gateway 틀림 / **Source Zone 잘못 예상** / 위 Rule이 먼저 / 트래픽 자체 없음 |
| **Action Allow인데 HTTP 실패** | 웹 서버 안 돎 / 다른 포트 Listen / 서버 방화벽 / **반환 경로** |
| **Match Test는 Allow인데 실제는 Deny** | 실제 Source IP · Zone이 입력과 다름 / **App 식별 후 다른 Rule 재평가** / NAT로 Zone 판단 변경 / 기존 세션 / Protocol · Port 오입력 |

---

## 🟢 10. Rulebase 설계 원칙

- **최소 권한**: ❌ `Z-TRUST → Z-DMZ, any, any, any, allow` → ✅ `H-TRUST-CLIENT → H-DMZ-WEB, TCP 80, allow`
- **의미 있는 이름**: `ALLOW-TRUST-to-DMZ-WEB` · `DENY-TRUST-to-DMZ-SSH` (방향 + 목적)
- **Description · Tag**: 업무 목적 · 요청자 · 변경 번호 · **만료일** · 예외 사유 / Tag로 업무 · 환경 · 위험도 · 담당 분류
- **임시 Rule 만료**: 장애 대응용 넓은 임시 허용은 **만료일 · 제거 담당자**. `TEMP-ALLOW` 장기 유지 ❌
- **Logging**: 허용 · 차단 모두 필요한 로그 (빈번한 트래픽은 저장 비용 고려)
- **Security Profile**: Allow Rule에 연결해야 내부 검사 (1장 "허용 ≠ 안전")
- **정기 검토**: Hit Count · 마지막 사용 · 넓은 Rule · 만료 Rule

**백업**: `save config to baseline-04-security-policy.xml` (2장)

> 💡 네트워크 보안 11장 Traffic Matrix의 **Owner · Expiry**, 10장 "임시 Port Forwarding 만료일"과 같은 운영 원칙.

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **Security Policy / Rulebase** | 허용 · 차단 규칙 / 그 규칙들의 순서 있는 목록 |
| **First Match** | 위에서부터 처음 맞는 규칙 하나로 결정 |
| **intrazone-default / interzone-default** | 같은 Zone 안 기본 허용 / Zone 사이 기본 차단 (맨 아래, 삭제 불가) |
| **명시적 Deny** | 이름 붙여 직접 만든 차단 규칙 (로그 · Hit Count 확인 쉬움) |
| **Allow / Deny / Drop / Reset** | 허용 / 차단 / 조용히 버림 / RST 보내 끊기 |
| **Address Object** | IP에 이름 붙인 것 (H- 호스트, N- 네트워크) |
| **Service Object** | 프로토콜 + 목적지 포트에 이름 붙인 것 |
| **application-default** | 그 앱의 표준 포트에서만 허용 |
| **Log at Session End** | 세션이 끝날 때 최종 앱 · 바이트 · 종료 이유를 기록 |
| **test security-policy-match** | 조건을 넣어 어느 Rule에 걸릴지 미리 보기 |
| **Session End Reason** | 세션 종료 원인 (tcp-fin · rst · aged-out · policy-deny) |
| **Hit Count** | 그 Rule에 걸린 트래픽 횟수 |
| **Policy Optimizer** | 안 쓰는 Rule · 앱 사용 현황을 보여 주는 정책 정리 도구 |

## 🧠 자기 점검 문제

**Q1.** Route가 있는데도 통신이 안 될 수 있는 이유와, Policy가 허용해도 안 될 수 있는 이유를 하나씩.
<details><summary>정답</summary>

Route가 있어도 **Security Policy가 차단**할 수 있다. Policy가 허용해도 **서버가 안 돌거나 반환 경로가 없으면** 실패한다.
</details>

**Q2.** Destination Zone은 무엇을 기준으로 정해지나?
<details><summary>정답</summary>

목적지 IP의 **Route Lookup 결과 Egress 인터페이스**가 속한 Zone. (NAT가 있으면 시점이 달라짐 — 5장)
</details>

**Q3.** Service를 `application-default` 로 두면 어떤 의미인가?
<details><summary>정답</summary>

식별된 앱이 **그 앱의 표준 포트**를 쓸 때만 허용한다 (예: web-browsing은 80). 비표준 포트로 같은 앱을 쓰면 일치하지 않는다.
</details>

**Q4.** 1번 Rule이 "Trust → DMZ 전부 Deny", 2번이 "Trust → DMZ Web TCP 80 Allow"다. 웹 접속 결과와 해결책은?
<details><summary>정답</summary>

**First Match**로 1번에서 차단된다. 구체적 Allow(2번)를 넓은 Deny(1번) **위로** 옮긴다.
</details>

**Q5.** interzone-default가 이미 Deny인데 `DENY-TRUST-to-DMZ-REST` 같은 명시적 Deny를 만드는 이유는?
<details><summary>정답</summary>

정책 의도가 분명하고, **로그에서 어떤 Rule이 막았는지** 보이고, **Hit Count**를 따로 볼 수 있다. 기본 Rule은 로그 · 의도가 불명확할 수 있다.
</details>

**Q6.** Drop과 Reset의 차이와, Drop의 장단점은?
<details><summary>정답</summary>

Drop = 조용히 버림(상대는 Timeout), Reset = RST를 보내 즉시 끊음. Drop은 공격자에게 정보를 덜 주지만 **장애 분석 · 사용자 경험**이 나빠질 수 있다.
</details>

**Q7.** `test security-policy-match` 결과가 Allow였는데 실제로 실패했다. Match Test가 증명하지 못하는 것 3가지는?
<details><summary>정답</summary>

케이블 정상, 서버 Listen, **반환 경로**, Host 방화벽, 실제 App-ID 결과, NAT 중 3가지.
</details>

**Q8.** Session Table에서 클라이언트 → 서버 Byte만 늘고 서버 → 클라이언트 Byte가 0이다. 의심할 것은?
<details><summary>정답</summary>

서버 서비스가 Listen 안 함 / 서버 로컬 방화벽 / **서버 Default Gateway 오류** / 반환 경로가 다른 장비로 감 / 서버가 응답 안 함.
</details>

**Q9.** Traffic Log의 Session End Reason이 각각 policy-deny, aged-out, tcp-rst-from-server이면 무엇을 뜻하나?
<details><summary>정답</summary>

policy-deny = **정책 차단**, aged-out = **Timeout까지 활동 없음**(응답 없음 의심), tcp-rst-from-server = **서버가 RST**(닫힌 포트 등).
</details>

**Q10.** 정책을 고친 뒤 다시 테스트했는데 변경 전 결과가 그대로 나온다. 왜인가?
<details><summary>정답</summary>

**기존 세션**이 남아 변경 전 정책 결과로 처리되고 있다. 그 테스트 세션만 끊고 다시 연결한다.
</details>

## 📄 한 장 요약

- 통과 조건: Ingress → **Src Zone** → Route → **Dst Zone(Egress 인터페이스 Zone)** → **Policy 허용** → 서버 응답 → 응답 귀환
- 정책은 **새 세션의 첫 패킷**에 평가, 응답은 세션으로
- 조건: Zone · Address · User · **Application** · **Service**. **application-default** = 표준 포트에서만
- Action: Allow · Deny · **Drop**(조용히) · Reset
- ⭐ **위에서 아래로 First Match** → 구체적 Allow를 넓은 Deny 위에
- Default: **intrazone 허용 · interzone 차단**(맨 아래, 삭제 불가) → **명시적 Deny**로 의도 · 로그 · Hit Count
- 순서: **요구사항 → Traffic Matrix → Address/Service Object(H- · N- · SVC-) → Rule → Commit**
- 로그는 **Log at Session End** 기본
- 검증 5종: **test security-policy-match**(한계 있음) · 실제 트래픽 · **Session Table(양방향 Byte)** · **Traffic Log(Rule · Action · End Reason)** · Hit Count
- 정책 바꿨는데 그대로? → **기존 세션**
- 장애 6단계: Host → Routing → Match → Session → Log → Capture
- 설계: 최소 권한 · 의미 있는 이름 · Description · Tag · **임시 Rule 만료일** · Security Profile · 정기 검토
