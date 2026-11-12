# 📘 [네트워크 보안 · 강의 10장] NAT/PAT와 경계 네트워크 — 공부 노트

> ⚠️ **과목 구분**: 2026-11월 시작한 "네트워크 보안" 과목의 **10장**입니다. 9장 ACL(누가 지나가나)에 이어 이번엔 경계 라우터에서 **주소를 바꾸는(NAT/PAT)** 방법입니다. 4장(NAT 예외 · NAT-T) · 5장(VPN Pool 반환 경로) · 7장(Docker DNAT) · 9장(ACL)이 전부 여기서 만납니다.
>
> 강의 자료 10장을 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 원문을 옮기지 않고, 비유 · 비교표 위주로 정리했습니다. 💡 표시는 앞 장 · 내 환경 · DevOps(AWS)와 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-12 |
| 🗂️ 분류 | Network Security |
| 🛠️ 사용 기술 | Cisco IOS NAT (ip nat inside/outside · Static NAT · Dynamic NAT Pool · PAT Overload · Static PAT) · Extended ACL(established) · GNS3 · Ubuntu(python3 http.server · curl · tcpdump · ss) |
| ✍️ 한 줄 요약 | NAT는 경계에서 **IP 주소를**, PAT는 **IP + 포트를** 바꾼다. Translation Table로 응답을 원래 Host에 되돌린다. **NAT ≠ 방화벽** — 허용 정책은 ACL · Firewall로 따로. 통신이 되려면 **Inside/Outside 지정 · NAT ACL · Route · Outside ACL · 서버 Listen · 반환 경로**가 다 맞아야 하고, 검증은 **Translation Table + 양쪽 Capture**로 한다 |
| 🔗 강의 자료 | [Notion · 10장](https://narrow-theater-918.notion.site/10-NAT-PAT-24bb92d6e7ac8340b71b010438baa3dd) |
| 🔗 함께 보기 | [09-보안-9장-acl-기반-네트워크-접근제어.md](./09-보안-9장-acl-기반-네트워크-접근제어.md) (ACL · established) · [04-보안-4장-ipsec과-site-to-site-vpn.md](./04-보안-4장-ipsec과-site-to-site-vpn.md) (NAT 예외 · NAT-T · ACL 3종) · [07-보안-7장-네트워크-정찰과-nmap-스캐닝.md](./07-보안-7장-네트워크-정찰과-nmap-스캐닝.md) (Port 범위 · Docker) · [../network/](../network/) (10월 NAT) · [00-용어집.md](./00-용어집.md) 12절 |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 회사 **대표 전화번호**다. 직원 100명(내부 사설 IP)이 각자 내선번호를 갖고 있지만, 바깥에 전화를 걸면 상대방 화면엔 **회사 대표번호(공인 IP)** 만 뜬다. 교환기(NAT 라우터)는 "내선 101번이 지금 A사에 건 통화"를 **장부(Translation Table)** 에 적어 두었다가, A사가 다시 응답하면 장부를 보고 101번에 연결해 준다. 외부에서 아무나 대표번호로 전화해서 "직원 아무나 바꿔 줘"라고 하면 장부에 없으니 연결이 안 된다 — 이게 NAT가 **보안 장비처럼 보이는 이유**지만, 교환기의 원래 일은 **번호 바꾸기**일 뿐이다.

- 🟢 **1회독**: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8 → 20(문제)
- 🔬 **2회독**: 9 → 10~16(실습) → 17(장애 분석) → 18(장애 재현) → 19(운영 · 한계)
- 📖 단어가 막히면 맨 아래 **[📖 이 장 용어 사전](#-이-장-용어-사전)** 또는 [00-용어집.md](./00-용어집.md) 12절
- 💡 이 장의 목표는 "인터넷 되게 하기"가 아니라 **변환 전후 주소 · 포트를 예측하고 Translation Table과 Capture로 설명하는 것**

## 📑 목차

1. [공인 주소와 사설 주소](#-1-공인-주소와-사설-주소)
2. [경계 네트워크와 Inside · Outside](#-2-경계-네트워크와-inside--outside)
3. [NAT 동작 원리와 Translation Table](#-3-nat-동작-원리와-translation-table)
4. [NAT 주소 용어 4가지](#-4-nat-주소-용어-4가지)
5. [NAT 유형 비교 (Static · Dynamic · PAT · Static PAT · SNAT/DNAT)](#-5-nat-유형-비교)
6. [NAT ≠ 방화벽](#-6-nat--방화벽)
7. [NAT와 Routing · ACL](#-7-nat와-routing--acl)
8. [NAT와 VPN](#-8-nat와-vpn)
9. [실습 환경](#-9-실습-환경)
10. [경계 Router 기본 구성과 기준선](#-10-경계-router-기본-구성과-기준선)
11. [Static NAT](#-11-static-nat)
12. [Dynamic NAT](#-12-dynamic-nat)
13. [PAT Overload](#-13-pat-overload)
14. [Static PAT와 Port Forwarding](#-14-static-pat와-port-forwarding)
15. [Outside ACL로 공개 범위 제한](#-15-outside-acl로-공개-범위-제한)
16. [Capture와 상태 확인 명령](#-16-capture와-상태-확인-명령)
17. [Timeout과 장애 분석 5단계](#-17-timeout과-장애-분석-5단계)
18. [장애 재현 6종](#-18-장애-재현-6종)
19. [운영 · 한계 · IPv6 · 종합 실습](#-19-운영--한계--ipv6--종합-실습)
- [📖 이 장 용어 사전](#-이-장-용어-사전)
20. [자기 점검 문제](#20--자기-점검-문제)
21. [명령어 치트시트](#21-명령어-치트시트)
22. [한 장 요약](#22--한-장-요약)

## 🎯 학습 목표 체크리스트

- [ ] 사설 IPv4 3대역을 외우고, 왜 인터넷에 직접 못 나가는지 설명할 수 있다
- [ ] Inside / Outside가 **관리자가 지정하는 NAT 방향**임을 설명할 수 있다
- [ ] PAT에서 **변환 전 · 후 · 응답 · 역변환** 4단계 주소와 포트를 예측할 수 있다
- [ ] Inside Local · Inside Global · Outside Local · Outside Global을 구분할 수 있다
- [ ] Static NAT · Dynamic NAT · PAT · Static PAT의 차이와 용도를 말할 수 있다
- [ ] **NAT ACL의 permit/deny**와 **Interface ACL의 permit/deny** 의미 차이를 설명할 수 있다
- [ ] VPN 트래픽을 NAT에서 **제외(NAT Exemption)** 하는 이유를 설명할 수 있다
- [ ] `show ip nat translations` · `statistics` 와 양쪽 Capture로 변환을 증명할 수 있다
- [ ] NAT 장애를 **Gateway → Inside/Outside → NAT ACL → Translation → 외부 구간** 순서로 좁힐 수 있다

---

## 🟢 1. 공인 주소와 사설 주소

인터넷에서 패킷을 배달하려면 주소가 **전 세계에서 하나**여야 한다(전역 유일성). 공인 IPv4는 ISP · 클라우드에서 할당받는다. ⚠️ 공인 주소가 있다고 통신이 자동 허용되는 건 아니다 — Route · ACL · Firewall · 서비스 Listen이 다 맞아야 한다.

### 사설 IPv4 범위 ⭐ (시험 단골)

| 범위 | Prefix | 규모 | 대표 사용 |
|---|---|---|---|
| 10.0.0.0 ~ 10.255.255.255 | **10.0.0.0/8** | 매우 큼 | 대기업 · **클라우드 VPC** |
| 172.16.0.0 ~ 172.31.255.255 | **172.16.0.0/12** | 중간 | 부서망 · 데이터센터 |
| 192.168.0.0 ~ 192.168.255.255 | **192.168.0.0/16** | 작음 | 가정 · 소규모 Lab |

- 여러 조직이 **같은 사설 주소를 재사용** 가능
- ISP가 사설 주소 경로를 인터넷에 전달하지 않음 → **경계에서 NAT나 Proxy 필요**
- 조직끼리 VPN으로 연결할 때 **주소가 겹치면** 문제 (8절)
- ⚠️ 172.**32**.x.x는 사설이 아니다 (172.16~172.**31**까지만)

> 💡 내 VMware VMnet8(192.168.80.x) · 4장 Lab(10.10.x.x) · AWS VPC 기본(172.31.0.0/16) 다 사설 주소. 예시용 **203.0.113.0/24 · 198.51.100.0/24**는 문서 · 교육 전용(TEST-NET)이라 실습 "외부 주소"로 쓴다.

---

## 🟢 2. 경계 네트워크와 Inside · Outside

**경계 네트워크** = 신뢰 수준이 다른 망이 만나는 곳: 사내망 ↔ 인터넷, 서버망 ↔ 외부 서비스망, **DMZ ↔ 내부 업무망**, 본사 ↔ 협력사, 온프레미스 ↔ 클라우드. 경계 장비 = Router · L3 Switch · Firewall · VPN Gateway · **Cloud NAT Gateway**. 한 장비가 Routing · NAT · ACL · VPN을 다 해도 **기능의 목적은 구분**한다.

### Inside / Outside ⭐

```text
interface GigabitEthernet0/0
 description INSIDE-LAN
 ip address 10.10.10.1 255.255.255.0
 ip nat inside              ← 내부망 쪽
interface GigabitEthernet0/1
 description OUTSIDE-WAN
 ip address 203.0.113.2 255.255.255.0
 ip nat outside             ← 외부망 쪽
```

⚠️ Inside/Outside는 장비가 **자동으로 판단하는 게 아니라 관리자가 NAT 관점에서 지정**하는 방향이다. 하나라도 빠지면 변환이 안 일어난다 (18절 장애 1).

### 경계에서 같이 일하는 기능들

| 기능 | 목적 | 잘못되면 |
|---|---|---|
| Routing | 다음 Hop 결정 | 목적지 없음 · 반환 실패 |
| **NAT** | 주소 · 포트 변환 | 변환 안 됨 · 잘못된 변환 |
| ACL | 패킷 허용/차단 | 필요한 트래픽 차단 |
| Stateful Firewall | 세션 상태 추적 | 외부 시작 연결 · 반환 처리 오류 |
| VPN | 선택한 트래픽 암호화 | NAT된 트래픽이 Selector 불일치 |

→ NAT 문제는 **입력 인터페이스 → Route → NAT Rule → ACL → 출력 인터페이스 → 반환 Route** 순서로 본다.

---

## 🟢 3. NAT 동작 원리와 Translation Table

### PAT 4단계 ⭐⭐ (예측할 수 있어야 함)

내부 Client 10.10.10.10이 외부 웹서버 198.51.100.20:80에 접속, 경계 라우터 외부 주소 203.0.113.2

| 구간 | 출발지 | 목적지 |
|---|---|---|
| ① 변환 **전** (내부) | **10.10.10.10:49152** | 198.51.100.20:80 |
| ② 변환 **후** (외부로) | **203.0.113.2:30001** | 198.51.100.20:80 |
| ③ 외부 서버 **응답** | 198.51.100.20:80 | **203.0.113.2:30001** |
| ④ 내부 전달 전 **역변환** | 198.51.100.20:80 | **10.10.10.10:49152** |

- 라우터는 ③의 목적지 `203.0.113.2:30001` 을 **Translation Table**에서 찾아 원래 Client로 되돌린다
- 🔬 Cisco IOS PAT는 원래 출발지 포트가 **안 겹치면 그대로 유지**, 겹칠 때만 새 포트 할당 (위 표는 바뀌는 경우)

> 🍼 교환기 장부: "대표번호 30001번 회선 = 내선 101번(10.10.10.10)의 49152번 통화". A사 응답이 30001번으로 오면 장부 보고 101번에 연결.

### 헤더 변경

- IP 주소가 바뀌면 **IP Header Checksum** 재계산, 포트까지 바뀌면 **TCP/UDP Checksum**도 재계산 (6장 IP · TCP 헤더)
- ⚠️ 앱 Payload 안에 IP를 넣는 프로토콜(FTP 등)은 헤더만 바꾸면 깨질 수 있어 **ALG** 같은 보조 기능 필요 (19절)

### Entry 수명

- **Static** Entry = 관리자가 설정, **계속 존재**
- **Dynamic NAT · PAT** Entry = 트래픽이 생기면 만들어지고, 안 쓰면 **만료(Timeout)**

### NAT 상태 ≠ 방화벽 상태 ⚠️

| | NAT 상태 | Firewall 상태 |
|---|---|---|
| 추적 내용 | 어떤 내부 주소 · 포트가 어떤 외부 주소 · 포트로 **바뀌었나** | 연결 **방향 · 프로토콜 상태 · 정책 허용 여부** |

→ NAT Entry가 있다고 **보안 검사까지 된 게 아니다**

---

## 🟢 4. NAT 주소 용어 4가지 ⭐⭐

| 용어 | 의미 | 예 |
|---|---|---|
| **Inside Local** | 내부 Host가 **내부에서 쓰는 실제 주소** | 10.10.10.10 |
| **Inside Global** | 내부 Host를 **외부에서 보이는 주소** (변환된 주소) | 203.0.113.2 |
| **Outside Global** | 외부 Host가 **외부에서 쓰는 실제 주소** | 198.51.100.20 |
| **Outside Local** | 외부 Host가 **내부에서 보이는 주소** | 보통 198.51.100.20 (같음) |

**구분 요령**

- **Inside / Outside** = **누구의** 주소냐 (내 쪽 Host / 상대 Host)
- **Local / Global** = **어디서 본** 주소냐 (내부망에서 본 / 외부망에서 본)
- ⚠️ "Local = 사설, Global = 공인"으로 **외우면 예외에서 틀린다**. 기준은 "보는 위치"
- 일반 Source NAT에선 외부 Host 주소는 안 바꾸니 **Outside Local = Outside Global**

```text
Pro  Inside global         Inside local          Outside local          Outside global
tcp  203.0.113.2:30001     10.10.10.10:49152     198.51.100.20:80       198.51.100.20:80
```

→ "내부 Client 10.10.10.10:49152의 통신이 외부에선 203.0.113.2:30001에서 시작된 것으로 보이고, 상대는 198.51.100.20:80"

> 🍼 Inside Local = 내 **본명**, Inside Global = 밖에서 쓰는 내 **명함 이름**, Outside Global = 상대의 본명, Outside Local = 내가 **우리 회사 주소록에 저장한** 상대 이름(보통 본명 그대로).

---

## 🟢 5. NAT 유형 비교

| 유형 | 변환 관계 | 외부 주소 | 외부에서 시작한 연결 | 주요 용도 | 예 |
|---|---|---|---|---|---|
| **Static NAT** | **고정 1:1** (모든 포트) | 내부 Host마다 1개 | 정책 허용 시 가능 | 외부 공개 서버 | 10.10.20.10 ↔ 203.0.113.10 |
| **Dynamic NAT** | 동적 다대다 (Pool) | **Pool 크기만큼** | 보통 기존 Entry 필요 | 제한된 주소 Pool 공유 | → 203.0.113.110~112 중 하나 |
| **PAT (Overload)** | 동적 **다대일** (IP + 포트) | **매우 적음** (1개도 가능) | 기존 세션 응답 중심 | **사용자 인터넷 접속** | 여러 Client → 203.0.113.2:포트 |
| **Static PAT** (Port Forwarding) | **고정 포트 Mapping** | 주소 1개로 여러 서비스 | **지정 포트로 가능** | 특정 서비스 공개 | 203.0.113.2:**8080** → 10.10.20.10:**80** |

- **Static NAT**: 모든 포트를 같은 내부 Host로 → 서버 주소를 **계속 공개**하니 ACL · Firewall 필수. 특정 포트만 공개하려면 Static PAT
- **Dynamic NAT**: Pool이 다 차면 **새 Host는 변환 불가**(Pool 고갈). 요즘 사용자 인터넷 접속엔 잘 안 씀
- **PAT**: 집 공유기 · 회사 인터넷 · **AWS NAT Gateway**가 다 이 방식. 한계 = 포트 수 · 장비 세션 용량
- **Static PAT**: 외부에서 시작한 연결을 내부로 들여보내니 **노출 범위를 신중하게**. 관리용 SSH · DB 포트 인터넷 공개 ❌ → **VPN(5장) · Bastion · Source 제한**

> 🍼 Static NAT = 직원 한 명에게 **전용 직통번호** 부여. Dynamic NAT = 직통번호 3개를 **먼저 온 사람이 빌려 씀**. PAT = 대표번호 하나를 **모두가 내선으로 나눠 씀**. Static PAT = "대표번호 + 내선 8080번은 무조건 웹팀 80번 자리로 연결".

### SNAT vs DNAT (방화벽 · Linux 용어)

| 용어 | 바꾸는 것 | 주요 용도 | Cisco IOS 대응 |
|---|---|---|---|
| **SNAT** (Source NAT) | **출발지** 주소(+포트) | 내부 Host의 외부 접속 | `ip nat inside source list ... overload` (PAT) |
| **DNAT** (Destination NAT) | **목적지** 주소(+포트) | 외부에서 내부 서버 접속 | `ip nat inside source static ...` (Static NAT · PAT의 역방향) |

> 💡 **Linux**에선 iptables `-t nat` 의 **MASQUERADE(SNAT)** · **DNAT** 타깃. 4장 11-7절 "MASQUERADE보다 NAT 예외를 먼저"의 MASQUERADE가 바로 PAT, **7장 Docker `-p 3000:3000` 이 DNAT**(DOCKER Chain)이었다.

> ⚠️ 방화벽 제품은 **NAT Rule과 Security Policy를 따로** 쓴다. NAT Rule로 변환만 하고 허용은 Security Policy로 반드시 같이 구성.

---

## 🟢 6. NAT ≠ 방화벽 ⭐⭐

PAT 환경에선 외부에서 먼저 보낸 패킷을 **어느 내부 Host에 줄지 Entry가 없어서** 결과적으로 막히는 경우가 많다 → 그래서 NAT를 보안 장비로 **오해**한다.

**NAT를 방화벽 대신 쓰면 안 되는 이유**

- **Static NAT · Port Forwarding** 을 걸면 외부 시작 연결이 **내부로 들어온다**
- NAT Rule은 **변환 조건**이지 보안 정책이 아님
- 앱 상태 · 사용자 권한 판단 ❌
- 악성 트래픽도 허용된 변환 경로를 **그대로 통과**
- **내부에서 나가는 악성 연결**(C2 서버 접속)은 자동 차단 ❌

**주소 은닉**: PAT 쓰면 밖에서 사설 주소가 직접 안 보이지만 — 앱 데이터 · 헤더에 내부 주소가 섞일 수 있고, 공개 서비스 · 공인 주소는 계속 스캔당하고(7장), 내부 감염 Host의 외부 연결은 그대로 나간다 → **Patch · 인증 · 망 분리 · Egress Filtering**과 같이

**최소 노출 원칙** (웹 공개 예)
- 외부 **TCP 443만** DMZ 웹서버 443으로
- TCP 22 · DB 포트 외부 공개 ❌
- 관리 접속은 **VPN · 관리망 · Bastion**
- 변환된 서비스 앞에 **ACL · Stateful Firewall**
- 서비스 종료 시 **NAT Rule · ACL · DNS Record 같이 삭제**
- 로그는 **NTP로 시간 맞추기** (NAT 로그 ↔ 앱 로그 대조)

> 🍼 대표번호 시스템 덕에 장난전화가 직원에게 직접 안 가는 건 **부수 효과**. 하지만 "웹팀 직통 연결"(Port Forwarding)을 열어 두면 그 회선으론 누구나 들어오고, 직원이 사기 전화를 **거는 것**은 못 막는다. 보안은 별도 경비실(방화벽)이 한다.

> 💡 클라우드도 같다: **AWS NAT Gateway**는 프라이빗 서브넷의 **아웃바운드만** 가능하게 하는 PAT 장비이고, 허용 정책은 **Security Group · NACL**(9장)이 한다.

---

## 🟢 7. NAT와 Routing · ACL

### NAT ≠ Routing

NAT는 주소만 바꾸고 **다음 Hop을 만들어 주지 않는다.** 사용자 인터넷 접속에 필요한 경로:

- 내부 Client Default Gateway → 경계 라우터 내부 인터페이스
- 경계 라우터 Default Route → ISP 라우터
- ISP · 외부 라우터의 **반환 Route** → NAT Global 주소 대역
- 내부 서버의 반환 Route → 경계 라우터 내부 인터페이스

### NAT ACL ≠ 보안 ACL ⭐⭐ (4장 15-3절 복습)

```text
access-list 10 permit 10.10.10.0 0.0.0.255
ip nat inside source list 10 interface GigabitEthernet0/1 overload
```

| ACL 용도 | permit | deny |
|---|---|---|
| **NAT ACL** (`ip nat ... list 10`) | **변환 대상에 포함** | **변환에서 제외** (통과는 함) |
| **Interface ACL** (`ip access-group`) | 패킷 **통과** | 패킷 **차단** |
| Crypto ACL (4장) | IPsec **보호 대상** | 보호 안 함 |

→ 같은 ACL 문법이어도 **누가 참조하느냐**로 의미가 바뀐다. ACL 10의 permit은 "보안상 통과시켜라"가 **아니다**

### Interface ACL과 NAT 처리 순서

Cisco IOS는 **Outside 인터페이스 Inbound ACL을 NAT 역변환보다 먼저** 검사한다 → Outside Inbound ACL의 Destination은 **변환 전 Global 주소(203.0.113.2)** 로 쓴다 (15절). 방화벽 제품은 순서가 다를 수 있으니 문서로 확인 (예: Palo Alto는 NAT Rule은 Pre-NAT 주소 · Zone, Security Rule은 Pre-NAT 주소 + Post-NAT Zone 기준).

### 비대칭 Routing

요청과 응답이 **같은 NAT 장비를 지나지 않으면** 역변환 불가. 경계 장비 2대 · 이중 ISP · 로드밸런서 · 동적 Routing 환경에선 **양방향이 같은 상태 정보를 가진 장비**를 지나게 설계 (방화벽 Cluster는 세션 동기화)

> 💡 4장 · 5장 "반환 경로" 문제의 NAT 버전.

---

## 🔬 8. NAT와 VPN

### Site-to-Site VPN 트래픽은 NAT에서 제외 ⭐ (4장 11-7절)

```text
10.10.10.0/24 → Internet       : PAT 적용
10.10.10.0/24 → 10.20.20.0/24  : NAT 제외, IPsec 적용
```

VPN 트래픽에 PAT가 먼저 걸려 출발지가 203.0.113.2로 바뀌면 **Traffic Selector(10.10.10.0/24 ↔ 10.20.20.0/24)와 안 맞아서 암호화 안 됨**

**NAT Exemption** = 특정 트래픽을 NAT 대상에서 빼는 정책. **일반 PAT보다 먼저 평가**되게. 확인: VPN 목적지로 ping 시 **PAT Entry가 안 생기는지** + IPsec SA **encaps 카운터 증가** + 인터넷 목적지는 PAT Entry 생성

```text
! Cisco NAT ACL로 VPN 제외 (4장 15-3절)
ip access-list extended NAT-INTERNET
 deny   ip 10.10.10.0 0.0.0.255 10.20.20.0 0.0.0.255    ← VPN은 변환 제외
 permit ip 10.10.10.0 0.0.0.255 any                       ← 나머지 PAT
```

### NAT-T ≠ PAT

**NAT-T**(4장) = IPsec이 **NAT 장비를 통과**하려고 ESP를 **UDP 4500**에 싸는 것. 내부 사용자 PAT와 **목적이 다르다**.

### 중복 사설 주소

두 조직이 둘 다 192.168.0.0/24면 VPN으로 상대를 구분 못 함 → 한쪽 주소 변경 / VPN 구간 **Policy NAT** / Proxy · Gateway / 장기적으로 IPAM. NAT로 우회 가능하지만 **복잡도 · 장애 분석 난이도 ↑** → 설계 단계에서 방지 (4장 10절 "양쪽 내부망 안 겹치게"와 같은 이야기)

---

## 🔬 9. 실습 환경

**Cisco IOS 라우터(EDGE-R1)가 NAT/PAT**, Ubuntu는 변환 **전 · 후 통신을 검증**하는 Host. GNS3 기준 (Packet Tracer면 내장 PC · Server)

> ⚠️ Inside · Outside는 **서로 다른 서브넷**이어야 한다. 단일 VMnet8 안에서 Ubuntu끼리 통신한 결과를 Cisco NAT 검증으로 착각하지 않는다.

```text
 [CLIENT-1 10.10.10.10] ─┐
 [CLIENT-2 10.10.10.11] ─┤ G0/0 10.10.10.1 (inside)
                         ├── EDGE-R1 ── G0/1 203.0.113.2 (outside) ── [OUTSIDE-SRV 203.0.113.100]
 [WEB-1   10.10.20.10 ] ─┘ G0/2 10.10.20.1 (inside, DMZ)                  (외부 Test 서버, :8000)
```

| 장비 | Interface | IP | 역할 | Default Gateway |
|---|---|---|---|---|
| EDGE-R1 | G0/0 | 10.10.10.1/24 | 사용자 LAN, **NAT Inside** | |
| EDGE-R1 | G0/2 | 10.10.20.1/24 | DMZ, **NAT Inside** | |
| EDGE-R1 | G0/1 | 203.0.113.2/24 | 외부망, **NAT Outside** | |
| CLIENT-1 · 2 | NIC | 10.10.10.10 · .11 | 내부 Client | 10.10.10.1 |
| WEB-1 | NIC | 10.10.20.10 | **DMZ 웹서버** (:80) | 10.10.20.1 |
| OUTSIDE-SRV | NIC | 203.0.113.100 | **외부 Test 서버** (:8000) | 없음 (같은 Segment) |

- ⭐ **OUTSIDE-SRV에 사설망(10.10.x.x) 반환 Route를 넣지 않는다** → 실제 인터넷처럼 사설 주소를 모르게 해야 NAT 효과가 보인다 (4장 wan-router, 5장 R1 · R2와 같은 원리)
- 별도 외부 ISP 라우터(203.0.113.1)는 선택

```bash
# OUTSIDE-SRV
mkdir -p ~/nat-lab && cd ~/nat-lab && printf 'outside server\n' > index.html
python3 -m http.server 8000 --bind 0.0.0.0
# WEB-1 (80은 특권 포트라 sudo — 7장 Port 범위 필기!)
mkdir -p ~/nat-lab && cd ~/nat-lab && printf 'dmz web server\n' > index.html
sudo python3 -m http.server 80 --bind 0.0.0.0
```

---

## 🔬 10. 경계 Router 기본 구성과 기준선

```text
enable
configure terminal
hostname EDGE-R1
interface GigabitEthernet0/0
 description INSIDE-USER-LAN
 ip address 10.10.10.1 255.255.255.0
 ip nat inside
 no shutdown
interface GigabitEthernet0/2
 description INSIDE-DMZ
 ip address 10.10.20.1 255.255.255.0
 ip nat inside
 no shutdown
interface GigabitEthernet0/1
 description OUTSIDE-NETWORK
 ip address 203.0.113.2 255.255.255.0
 ip nat outside
 no shutdown
end
show ip interface brief        ! Status · Protocol 둘 다 up
show ip route connected
```

| 상태 | 의미 |
|---|---|
| up/up | 정상 |
| administratively down/down | `shutdown` 상태 |
| down/down | 케이블 · 상대 · 가상 Link |
| up/down | L2 프로토콜 · 반대쪽 설정 |

(선택, ISP 라우터 있을 때만) `ip route 0.0.0.0 0.0.0.0 203.0.113.1` = Default Route

### NAT 전 기준선 ⭐

```bash
# CLIENT-1
ip route                                                # default via 10.10.10.1
curl -v --connect-timeout 3 http://203.0.113.100:8000/  # ❌ 실패가 정상!
# OUTSIDE-SRV
sudo tcpdump -ni any 'tcp port 8000'                     # Source 10.10.10.10 SYN만 보이고 응답은 못 나감
```

→ 외부 서버가 **사설 주소로 응답할 길을 모르니** 실패. 성공한다면 OUTSIDE-SRV에 사설망 Route가 있는지 점검

---

## 🔬 11. Static NAT

DMZ 웹서버 10.10.20.10 ↔ 외부 203.0.113.10 **고정 1:1**

```text
configure terminal
ip nat inside source static 10.10.20.10 203.0.113.10
end
show ip nat translations
!  Pro  Inside global   Inside local   Outside local  Outside global
!  ---  203.0.113.10    10.10.20.10    ---            ---          ← Pro "---" = 포트 무관 전체 IP Mapping
```

```bash
# OUTSIDE-SRV
curl -v --connect-timeout 3 http://203.0.113.10/
# WEB-1
sudo tcpdump -n -i any 'tcp port 80'      # 목적지가 10.10.20.10으로 역변환되어 보임
```

- Inside Global(203.0.113.10)이 Outside 인터페이스와 **같은 서브넷**이면 라우터가 **NAT Alias로 ARP에 대신 응답** (`show ip aliases`). 다른 Prefix면 외부 라우터가 그 주소를 EDGE-R1로 Routing해야 함 — **Static NAT 명령이 ISP Route를 만들어 주진 않는다**
- 제거: `no ip nat inside source static 10.10.20.10 203.0.113.10` (`no` + 원래 명령 전체)

---

## 🔬 12. Dynamic NAT

```text
configure terminal
access-list 10 permit 10.10.10.0 0.0.0.255                                   ! ① 변환 대상 선택 (NAT ACL)
ip nat pool PUBLIC-POOL 203.0.113.110 203.0.113.112 netmask 255.255.255.0     ! ② 외부 주소 Pool (3개)
ip nat inside source list 10 pool PUBLIC-POOL                                 ! ③ ①과 ② 연결 (overload 없음)
end
```

- Pool에 **다른 장비가 쓰는 주소를 넣지 않는다** (OUTSIDE-SRV가 .100이라 .110부터)
- overload가 없으니 **Pool 주소 1개 = 내부 Host 1개** → 동시 3대까지

```bash
# CLIENT-1 · 2
curl --connect-timeout 3 http://203.0.113.100:8000/
```
```text
show ip nat translations
show ip nat statistics       ! Inside/Outside 인터페이스, Total active, Hits, Misses, Pool 사용량
show access-lists 10          ! Hit 증가
```

**Pool 고갈**: 주소 수보다 많은 Host가 동시에 통신 → 기존 Host는 유지, **새 Host 실패**, Statistics에 Pool 최대 · Misses 증가 → Pool 확장 또는 **PAT**. Timeout을 무작정 줄이면 정상 장기 세션이 끊김

**제거 순서**: Translation 정리 → 참조 해제 → Pool · ACL 삭제
```text
clear ip nat translation *          ! ⚠️ Lab에서만! 운영에선 활성 세션 끊김
configure terminal
no ip nat inside source list 10 pool PUBLIC-POOL
no ip nat pool PUBLIC-POOL
no access-list 10
end
```

---

## 🔬 13. PAT Overload ⭐

사용자 LAN 전체가 **Outside 인터페이스 주소 203.0.113.2 하나를 공유**

```text
configure terminal
access-list 10 permit 10.10.10.0 0.0.0.255
ip nat inside source list 10 interface GigabitEthernet0/1 overload
end
```

- `interface GigabitEthernet0/1` = 그 인터페이스 IP를 Inside Global로 (DHCP · PPPoE로 주소가 바뀌어도 OK)
- **`overload` = 포트까지 바꿔서 여러 연결이 한 주소를 공유** ← 이게 PAT

```text
show ip nat translations
!  Pro  Inside global        Inside local         Outside local        Outside global
!  tcp  203.0.113.2:49152    10.10.10.10:49152    203.0.113.100:8000   203.0.113.100:8000
!  tcp  203.0.113.2:1024     10.10.10.11:49152    203.0.113.100:8000   203.0.113.100:8000
```

→ 두 Client가 **같은 출발지 포트 49152**를 써서 두 번째는 라우터가 **다른 포트(1024)** 로 구분. Inside Global 주소는 **같고 포트만 다름**

- ICMP Echo엔 TCP/UDP 포트가 없어서 **ICMP Identifier**로 구분 (`show ip nat translations verbose` 로 생성 시각 · 남은 시간)
- **PAT 용량**: 포트 수만으로 계산 ❌. Global 주소 수 · 장비 최대 Entry · CPU · 메모리 · 사용자당 세션 수 · Timeout · 공격 트래픽 → **Translation 수 · 포트 사용률 · Drop 모니터링**

**Pool Overload** (주소 여러 개를 PAT로): `ip nat pool PAT-POOL 203.0.113.110 203.0.113.112 netmask 255.255.255.0` → `ip nat inside source list 10 pool PAT-POOL overload` (같은 ACL 10을 쓰는 Interface PAT는 먼저 제거). 확인 후 **Interface PAT로 되돌린다** (15절 Outside ACL이 203.0.113.2 응답만 허용하니까)

> 💡 7장 Port 범위 필기의 **Ephemeral Port**가 여기서 PAT의 재료가 된다. 집 공유기 · AWS NAT Gateway가 바로 이 PAT.

---

## 🔬 14. Static PAT와 Port Forwarding

⚠️ 11절 Static NAT(같은 내부 주소 10.10.20.10)가 남아 있으면 **충돌** → `show ip nat translations` 로 제거 확인

```text
configure terminal
ip nat inside source static tcp 10.10.20.10 80 203.0.113.2 8080
end
```

| Parameter | 값 | 의미 |
|---|---|---|
| Protocol | tcp | TCP만 |
| Inside Local IP / Port | 10.10.20.10 / **80** | 실제 서버 · 실제 Listen 포트 |
| Inside Global IP / Port | 203.0.113.2 / **8080** | 외부에 공개하는 주소 · 포트 |

```bash
# OUTSIDE-SRV
curl -v http://203.0.113.2:8080/          # → dmz web server
# WEB-1
sudo tcpdump -ni any 'tcp port 80'         # 외부는 8080으로 왔지만 여기선 목적지 80
```

- 일부 IOS: `ip nat inside source static tcp 10.10.20.10 80 interface GigabitEthernet0/1 8080` (`?` 로 지원 키워드 확인)

### SSH Port Forwarding의 위험 ⚠️

`ip nat inside source static tcp 10.10.20.10 22 203.0.113.2 2222` 는 가능하지만 **포트 번호만 바꾼다고 안전해지지 않는다** (7장: 자동 스캔은 모든 포트를 탐색). 운영에선:

- 관리자는 **Remote Access VPN**(5장)으로 접속
- **관리망 Source만 ACL**로 허용 (9장)
- Password 대신 **SSH Key + MFA**
- **Bastion Host** · 관리 Proxy
- 로그인 실패 · 접속 로그 모니터링

> 💡 7장 Docker `-p 3000:3000` = 이 Static PAT(DNAT)의 Linux 버전. 그래서 **Static PAT를 걸면 반드시 Outside ACL**(다음 절)이 따라와야 한다.

---

## 🔬 15. Outside ACL로 공개 범위 제한 ⭐

**Traffic Matrix 먼저** (9장 "정책 표 먼저"와 같음)

| Source | Destination | Protocol · Port | 정책 |
|---|---|---|---|
| 승인된 외부 Client (OUTSIDE-SRV 203.0.113.100) | 203.0.113.2 | TCP 8080 | 허용 |
| 그 외 외부 | 203.0.113.2 | TCP 8080 | 차단 · 로그 |
| 외부 | 203.0.113.2 | 내부에서 시작한 TCP의 **응답** | 허용 |
| 외부 | 사용자 LAN | 외부에서 시작한 연결 | 차단 |
| 사용자 LAN | 외부 Test 서버 | TCP 8000 | 허용 (PAT) |

```text
configure terminal
ip access-list extended OUTSIDE-IN
 remark Allow approved client to published web port
 10 permit tcp host 203.0.113.100 host 203.0.113.2 eq 8080
 remark Deny other access to published web port
 20 deny   tcp any host 203.0.113.2 eq 8080 log
 remark Allow return traffic for sessions started from inside
 30 permit tcp any host 203.0.113.2 established
 40 permit icmp any host 203.0.113.2 echo-reply
 50 permit icmp any host 203.0.113.2 unreachable
 60 permit icmp any host 203.0.113.2 time-exceeded
 remark Deny all other inbound traffic
 90 deny   ip any any log
interface GigabitEthernet0/1
 ip access-group OUTSIDE-IN in
end
show ip access-lists OUTSIDE-IN        ! Hit Counter
```

- ⭐ **Destination이 203.0.113.2(변환 전 Global 주소)** 인 이유: Cisco IOS는 **Outside Inbound ACL을 NAT 역변환보다 먼저** 검사 (7절)
- **`established`** = 내부에서 시작한 TCP 세션의 **응답(ACK · RST 플래그가 있는 패킷)** 만 허용. ⚠️ 플래그만 보는 거라 **진짜 Stateful은 아니다** (위조 ACK 패킷도 통과 가능) → 운영에선 **Reflexive ACL · Zone-Based Firewall · Stateful Firewall**
- ICMP는 필요한 타입만(Echo Reply · Unreachable · Time Exceeded). Unreachable을 막으면 PMTUD Black Hole (6장 MTU 필기)
- `remark` 로 각 줄 목적 기록, `log` 로 차단 기록, **Sequence 번호**로 나중에 한 줄만 수정 (18절 장애 5)

> 💡 9장 10절 "Stateless ACL은 응답 방향도 고려해야 한다"의 실제 사례. 9장에선 응답 방향에 ACL이 없어서 괜찮았지만, 여기선 **응답이 들어오는 Outside in에 ACL이 있으니 established 줄이 필요**하다.

**원격으로 경계 ACL 바꿀 때 안전 절차**: 설정 저장 · Backup → Console 등 **별도 관리 경로 준비** → **허용 규칙 먼저** 추가 → Hit Counter 확인 → 차단 규칙 추가 → 서비스 · 관리 접속 재검증 → 문제 시 즉시 **Rollback**

---

## 🔬 16. Capture와 상태 확인 명령

### 16-1. Capture 위치별로 다르게 보인다 ⭐ (6장 3절 복습)

| Capture 위치 | Source | Destination |
|---|---|---|
| CLIENT-1 | 10.10.10.10:49152 | 203.0.113.100:8000 |
| EDGE-R1 **Inside** 쪽 | 10.10.10.10:49152 | 203.0.113.100:8000 |
| EDGE-R1 **Outside** 쪽 | **203.0.113.2:변환포트** | 203.0.113.100:8000 |
| OUTSIDE-SRV | **203.0.113.2:변환포트** | 203.0.113.100:8000 |

- NAT 장비 **양쪽 동시 Capture**가 가장 확실한 증거 (GNS3 Link Capture, 안 되면 CLIENT-1 · OUTSIDE-SRV tcpdump)
- Client 자신의 Capture엔 **변환된 주소가 안 보인다** (NAT는 라우터에서 일어나니까)

```bash
sudo tcpdump -ni any 'tcp port 8000'      # CLIENT-1 / OUTSIDE-SRV 양쪽
```

- **앱 로그엔 NAT 이후 주소만 남는다**: Python 서버 로그 `203.0.113.2 - - [...] "GET / HTTP/1.1" 200` → 어느 내부 Client였는지 알려면 **같은 시각의 NAT 로그**가 필요 → **NTP 시간 동기화 + 타임존 기록** 필수
- PCAP 민감정보 주의 (6장 2절)

### 16-2. 상태 확인 명령

| 명령 | 확인 |
|---|---|
| `show ip nat translations` | 현재 Entry. 예상 Host · Inside Local/Global · 포트 · 목적지 · 프로토콜이 맞나 |
| `show ip nat translations verbose` | 생성 시각 · 남은 시간 |
| `show ip nat statistics` | Total active · Static · Dynamic · **Inside/Outside 인터페이스** · **Hits/Misses** · Expired · Dynamic mappings |
| `show running-config \| include ip nat` | NAT 관련 줄만 (인터페이스 문맥은 `section interface` 와 같이) |
| `show access-lists` | NAT ACL · Outside ACL Hit |
| `show ip route` | 경로 |
| `clear ip nat translation *` | Dynamic Entry 전부 삭제 — ⚠️ **Lab에서만** |
| `debug ip nat` → `undebug all` | 실시간 NAT 처리 — ⚠️ 운영 CPU 폭증, **show · ACL Counter · Capture 먼저** |

**트래픽을 보냈는데 Entry가 안 생기면**: Inside/Outside 지정 누락 · NAT ACL과 Source 불일치 · Route 없음 · 앞선 정책에서 차단

---

## 🔬 17. Timeout과 장애 분석 5단계

### 17-1. Translation Timeout

Dynamic NAT · PAT Entry는 일정 시간 안 쓰면 만료된다(프로토콜 · 상태별로 다름: TCP Established / 종료 중 / UDP / ICMP / DNS).

| Timeout이 너무 길면 | 너무 짧으면 |
|---|---|
| 안 쓰는 Entry가 남아 포트 · 자원 낭비, 대규모 환경에서 **테이블 고갈** | 유휴 시간이 있는 **장기 세션 끊김** (VPN · DB · WebSocket · SSH), 재연결 증가 |

→ **Keepalive**가 NAT Entry를 유지하는 데 쓰이지만 너무 짧게 하면 트래픽 · 부하 ↑ (4장 DPD, 5장 keepalive와 같은 이야기)

> 💡 DevOps 실무: "SSH 접속해 두고 잠깐 자리 비웠더니 끊겼다", "DB 커넥션 풀이 가끔 죽는다"의 단골 원인이 **NAT / 로드밸런서 Idle Timeout**. AWS NAT Gateway도 Idle Timeout(350초)이 있다.

### 17-2. 장애 분석 5단계 ⭐

| 순서 | 확인 항목 | 명령 | 정상 상태 |
|---|---|---|---|
| 1 | Client **Default Gateway** | Client `ip route` | default via 10.10.10.1 |
| 2 | **Inside · Outside 지정** | `show ip nat statistics` | 내부 = Inside, 외부 = Outside |
| 3 | **NAT 대상 ACL** | `show access-lists 10` | 시험할 때 Hit 증가 |
| 4 | **Translation 생성** | `show ip nat translations` | 해당 Client Entry 생성 |
| 5 | **외부 구간** | `show ip access-lists OUTSIDE-IN`, 외부 `sudo ss -lntp` · `sudo tcpdump -ni any` | Deny 증가 없음, 서버 Listen, 변환된 Source의 요청 · 응답 보임 |

**판단**

- **Translation이 안 생김** → 1~3번 문제 (Gateway · Inside/Outside · NAT ACL 범위)
- **Translation은 있는데 응답 없음** → 5번 문제 (Outside ACL · 외부 서버 Listen · Host 방화벽 · 반환 경로)
- **외부 공개 서비스만 실패** → Static PAT 포트 Mapping · 내부 서버 Listen 포트 · OUTSIDE-IN 허용 규칙

> 💡 4장 9단계, 5장 6단계, 6장 7단계, 9장 5단계와 같은 사고방식: **패킷 경로를 따라 한 단계씩**. 4번 Translation Table이 "패킷이 NAT까지 왔나"의 경계선이다.

---

## 🔬 18. 장애 재현 6종

> 15절 OUTSIDE-IN이 걸린 상태, Interface PAT로 돌려 둔 상태에서 시작

| # | 망가뜨리기 | 관찰 | 확인 명령 | 복구 |
|---|---|---|---|---|
| 1 | G0/0에서 `no ip nat inside` | **Translation이 안 생김** | `show ip nat statistics` (Inside 목록에서 빠짐) | `ip nat inside` |
| 2 | NAT ACL을 `permit 10.10.**1**.0 0.0.0.255` 로 잘못 | Client 트래픽이 ACL에 안 맞아 **Translation 없음** | `show access-lists 10` **Hit 안 오름** | 올바른 대역으로 재작성 |
| 3 | (ISP 라우터 있을 때) Default Route 삭제 | 목적지 Route 없어 전달 실패 | `show ip route 0.0.0.0` | Route 복구 |
| 4 | Static PAT를 `... 10.10.20.10 **8080** 203.0.113.2 8080` 으로 잘못 | 외부 8080 → 내부 **8080**으로 가는데 서비스가 없어 실패 | WEB-1 `sudo ss -lntp` (80만 Listen) | 내부 포트를 80으로 |
| 5 | OUTSIDE-IN에서 `no 10` (승인 규칙 삭제) | **Static PAT Entry는 그대로**인데 **Seq 20 Deny Counter 증가** | `show ip access-lists OUTSIDE-IN` | `10 permit tcp host 203.0.113.100 host 203.0.113.2 eq 8080` (Seq 번호로 Deny 위에 다시) |
| 6 | 주소 **1개짜리** Dynamic Pool(`ONE-POOL`) | CLIENT-1이 .110 쓰는 동안 **CLIENT-2 실패**, Misses 증가 | `show ip nat statistics` | PAT로 복구, 임시 ACL Seq 35 삭제 |

- 장애 4 · 6처럼 같은 ACL 10 · 같은 외부 포트를 쓰는 기존 Rule이 있으면 **먼저 제거하고** 잘못된 Rule을 넣는다 (같은 외부 포트엔 Mapping 하나만)
- 장애 6에선 OUTSIDE-IN이 203.0.113.2 응답만 허용하니 Pool 주소(.110) 응답용 **임시 규칙** `35 permit tcp any host 203.0.113.110 established` 를 넣었다가 복구 때 삭제
- ⭐ 장애 5 교훈: **NAT Rule을 계속 바꾸기 전에 ACL에서 뭐가 막히는지 먼저** 본다

> 🍼 장애 5 = 교환기 장부(Static PAT)엔 "8080 → 웹팀" 연결이 멀쩡히 있는데, **정문 경비(Outside ACL)** 가 손님을 돌려보내는 상황. 장부만 보면 원인을 못 찾는다.

---

## 🟢 19. 운영 · 한계 · IPv6 · 종합 실습

### 19-1. 운영 고려사항

- **이름**: `INSIDE-USERS` · `DMZ-WEB-PUBLISH` · `INTERNET-PAT-POOL` · `VPN-NAT-EXEMPT` (❌ ACL1 · POOL1)
- **변경 관리**: 대상 · 변환 전후 주소 · 관련 ACL/Firewall · DNS Record · 예상 사용자 · 검증 방법 · **Rollback 명령** · 시간 · 담당자
- **모니터링**: 활성 Translation 수 · 최대 대비 사용률 · **PAT 포트 사용률** · Pool 할당률 · 생성 실패 · Drop · CPU · 메모리 · 인터페이스 Error · 공개 서비스 연결 수 · 비정상 분포 → **Baseline**을 알아야 행사 트래픽 vs 앱 오류 vs 스캔 · 공격 구분 (6장 15절)
- **로그 · 시간**: 경계 장비 · Client · 서버 · VPN · 앱 · SIEM 모두 **같은 NTP**, 타임존 기록 (KST와 UTC가 섞이면 같은 세션을 잘못 연결)
- **불필요 Rule 제거**: 임시 Port Forwarding · Test Static NAT에 **만료일**. 서비스 종료 시 NAT Rule + ACL + **DNS Record** + 모니터링 · 인증서 + 문서 같이 정리 (사용 안 하는 공개 Rule = 공격 표면, 7장)
- **Backup · Rollback**: `show running-config` → `copy running-config startup-config`, Console · Out-of-Band 관리 · 자동 Rollback 준비

### 19-2. NAT의 한계

| 한계 | 설명 |
|---|---|
| End-to-End 깨짐 | Payload에 IP · 포트를 넣는 프로토콜, P2P, 외부 → 내부 직접 연결, 동적 채널 프로토콜 → **ALG · STUN · TURN · ICE · Proxy** 필요 |
| **이중 NAT** | 조직 라우터 + 상위 ISP/공유기 NAT → 내 장비에만 Port Forwarding해도 외부에서 못 들어옴. **라우터 Outside 주소가 사설 대역이면 상위 NAT 의심** |
| **Hairpin NAT** | 내부 사용자가 공개 도메인 · 공인 주소로 **같은 내부 서버**에 접속하려 할 때 필요. 대안 = **Split-Horizon DNS**(내부 DNS가 내부 주소로 응답) |

> 💡 집에서 공유기 아래 공유기를 하나 더 달았더니 포트포워딩이 안 되는 게 **이중 NAT**.

### 19-3. IPv6

IPv6는 주소가 충분해서 **주소 부족 해결 목적의 NAT가 필요 없을 수 있다.** 하지만 **NAT가 줄어도 보안 정책은 사라지지 않는다** → Stateful Firewall · IPv6 ACL · 망 분리 · 최소 권한 Routing · RA/ND 보안 · IPv6 로그 · 모니터링. **전역 주소 = 모든 외부 연결 허용이 아니다** → 주소 변환과 접근제어를 **분리해서** 이해

### 19-4. 종합 실습

**요구사항**: 사용자 LAN = Outside 주소로 **PAT** / DMZ 10.10.20.10:80 = **203.0.113.2:8080 공개** / 외부 → 사용자 LAN 시작 연결 **차단** / DMZ 공개는 **승인된 OUTSIDE-SRV에서만** / NAT 상태 · ACL Hit · Listen · 양쪽 패킷 **전부 검증**

```bash
curl -v http://203.0.113.100:8000/        # CLIENT-1: PAT
curl -v http://203.0.113.2:8080/          # OUTSIDE-SRV: 공개 웹
nc -vz -w 3 203.0.113.2 8081               # OUTSIDE-SRV: 허용 안 한 포트 → OUTSIDE-IN 90 Deny 증가
```

| 검증 | 성공 기준 |
|---|---|
| Interface | 필요한 것 모두 up/up |
| Routing | 내부 · DMZ · 외부 Route 존재 |
| **PAT** | 두 Client의 **Inside Global 주소 같고 포트로 구분** |
| **Static PAT** | 외부 8080 → 내부 80 |
| ACL | 승인 Client 허용, 그 외 Deny Counter 증가 |
| Server | WEB-1 :80 · OUTSIDE-SRV :8000 Listen + 응답 |
| Capture | 내부 · 외부에서 변환 전후 주소 · 포트 확인 |
| 반환 | **같은 NAT 장비를 거쳐** 원래 Client로 |

→ 저장 전에 **Test Rule · 잘못된 ACL · 임시 Static NAT** 남았는지 재확인 후 `copy running-config startup-config`

---

## 📖 이 장 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **공인 / 사설 IP** | 인터넷 전체에서 하나뿐인 주소 / 조직 안에서 자유롭게 재사용하는 주소 (10/8 · 172.16/12 · 192.168/16) |
| **NAT** | 경계에서 IP 주소를 다른 주소로 바꾸는 것 (대표번호) |
| **PAT (Overload)** | IP + 포트까지 바꿔서 여러 Host가 주소 하나를 공유 |
| **경계 네트워크** | 신뢰 수준이 다른 망이 만나는 곳 (사내 ↔ 인터넷, DMZ ↔ 내부) |
| **DMZ** | 외부 공개 서버를 내부망과 분리해 두는 완충 구역 |
| **Inside / Outside** | 관리자가 NAT 관점에서 지정한 내부 쪽 / 외부 쪽 인터페이스 |
| **Translation Table** | 누가 어떤 주소 · 포트로 바뀌었는지 적은 장부 |
| **Inside Local / Global** | 내 Host의 실제 주소 / 밖에서 보이는 내 주소 |
| **Outside Local / Global** | 내부에서 보는 상대 주소 / 상대의 실제 주소 (보통 같음) |
| **Static NAT** | 내부 1 ↔ 외부 1 고정 (모든 포트) |
| **Dynamic NAT** | Pool에서 먼저 온 Host에 외부 주소를 빌려줌 |
| **NAT Pool** | 변환에 쓸 외부 주소 묶음 |
| **Pool 고갈** | Pool 주소가 다 쓰여 새 Host가 변환 못 받는 상태 |
| **Static PAT / Port Forwarding** | 외부 특정 포트 → 내부 서버 특정 포트로 고정 연결 |
| **SNAT / DNAT** | 출발지 변환 / 목적지 변환 (Linux · 방화벽 용어) |
| **MASQUERADE** | Linux iptables의 SNAT(PAT) 방식 |
| **NAT ACL** | 변환 **대상**을 고르는 ACL (permit = 변환, deny = 제외) |
| **NAT Exemption** | 특정 트래픽(VPN 등)을 NAT에서 빼는 정책 |
| **NAT Alias** | Static NAT 주소에 대해 라우터가 대신 ARP 응답 |
| **established** | ACL에서 ACK · RST 플래그 있는 TCP(응답)만 허용. 진짜 Stateful은 아님 |
| **Hits / Misses** | 기존 Entry로 처리 / Entry를 못 찾음 |
| **Translation Timeout** | 안 쓰는 Entry를 지우기까지 시간 |
| **비대칭 Routing** | 요청과 응답이 다른 장비를 지나 역변환이 안 되는 문제 |
| **이중 NAT** | NAT가 두 단계 이상 겹친 상태 |
| **Hairpin NAT (NAT Loopback)** | 내부 → 공인 주소 → 다시 내부 서버로 꺾어 들어가는 변환 |
| **Split-Horizon DNS** | 내부에선 내부 주소, 외부에선 공인 주소로 응답하는 DNS |
| **ALG** | 앱 Payload 안의 주소까지 고쳐 주는 NAT 보조 기능 |
| **NAT Gateway (AWS)** | 프라이빗 서브넷의 아웃바운드 인터넷용 관리형 PAT |

## 20. 🧠 자기 점검 문제

**Q1.** 사설 IPv4 3대역을 Prefix로 쓰고, 172.32.1.1은 사설인가?
<details><summary>정답</summary>

10.0.0.0/8, 172.16.0.0/12(172.16~172.31), 192.168.0.0/16. 172.32.1.1은 /12 범위 밖이라 **사설이 아니다**.
</details>

**Q2.** Inside / Outside는 장비가 자동으로 판단하나?
<details><summary>정답</summary>

아니다. 관리자가 인터페이스마다 `ip nat inside` / `ip nat outside` 로 **NAT 관점에서 지정**한다. 하나라도 빠지면 변환이 안 된다.
</details>

**Q3.** 10.10.10.10:49152 → 198.51.100.20:80 요청이 PAT(203.0.113.2)를 거칠 때 변환 후 · 응답 · 역변환 후 주소를 써라.
<details><summary>정답</summary>

변환 후 203.0.113.2:30001 → 198.51.100.20:80, 응답 198.51.100.20:80 → 203.0.113.2:30001, 역변환 후 198.51.100.20:80 → 10.10.10.10:49152. (Cisco는 원래 포트가 안 겹치면 49152를 그대로 쓸 수도 있다)
</details>

**Q4.** Inside Local · Inside Global · Outside Local · Outside Global을 예와 함께 설명하라. "Local = 사설"로 외우면 왜 위험한가?
<details><summary>정답</summary>

Inside Local = 내부 Host 실제 주소(10.10.10.10), Inside Global = 밖에서 보이는 그 Host(203.0.113.2), Outside Global = 외부 Host 실제 주소(198.51.100.20), Outside Local = 내부에서 보는 외부 Host 주소(보통 같음). Local/Global의 기준은 **사설/공인이 아니라 "어디서 본 주소냐"** 라서, 외부 주소까지 변환하는 특수 구성에서 틀린다.
</details>

**Q5.** Static NAT · Dynamic NAT · PAT · Static PAT의 용도를 하나씩.
<details><summary>정답</summary>

Static NAT = 외부 공개 서버 1:1, Dynamic NAT = 제한된 Pool 공유(동시 Host 수 = Pool 크기), PAT = 사용자 인터넷 접속(주소 하나 공유), Static PAT = 특정 포트만 내부 서버로 Port Forwarding.
</details>

**Q6.** NAT가 방화벽이 아닌 이유 3가지.
<details><summary>정답</summary>

Static NAT · Port Forwarding을 걸면 외부 연결이 들어온다 / NAT Rule은 변환 조건이지 보안 정책이 아니고 앱 · 권한을 판단하지 않는다 / 허용된 경로의 악성 트래픽과 **내부에서 나가는 악성 연결**을 막지 못한다.
</details>

**Q7.** `access-list 10 permit 10.10.10.0 0.0.0.255` 를 NAT에 쓸 때 permit의 의미는? NAT ACL의 deny는?
<details><summary>정답</summary>

permit = **변환 대상에 포함**(보안상 통과 허용이 아님), deny = **변환에서 제외**(차단이 아님). 인터페이스 ACL의 permit/deny(통과/차단)와 다르다.
</details>

**Q8.** Site-to-Site VPN 트래픽을 PAT에서 제외해야 하는 이유와 확인 방법은? NAT-T와는 무엇이 다른가?
<details><summary>정답</summary>

PAT로 출발지가 203.0.113.2로 바뀌면 Traffic Selector(10.10.10.0/24 ↔ 10.20.20.0/24)와 안 맞아 암호화가 안 된다. 확인: VPN 목적지 ping 시 **PAT Entry가 안 생기고 IPsec encaps가 증가**. NAT-T는 IPsec이 NAT를 **통과하려고 ESP를 UDP 4500에 싸는 것**으로 목적이 다르다.
</details>

**Q9.** NAT 적용 전 CLIENT-1 → OUTSIDE-SRV 접속이 실패하는 게 정상인 이유는?
<details><summary>정답</summary>

OUTSIDE-SRV는 사설 대역(10.10.x.x)으로 가는 반환 Route가 없어서 응답을 못 보낸다(실제 인터넷과 같음). OUTSIDE-SRV tcpdump엔 Source 10.10.10.10의 SYN만 보인다.
</details>

**Q10.** PAT에서 두 Client가 같은 출발지 포트 49152를 썼다. 라우터는 어떻게 구분하나?
<details><summary>정답</summary>

Inside Global 주소는 같고(203.0.113.2), 두 번째 연결에 **다른 Inside Global 포트**(예: 1024)를 할당해 Translation Table에서 구분한다.
</details>

**Q11.** OUTSIDE-IN의 Destination을 내부 주소(10.10.20.10)가 아니라 203.0.113.2로 쓴 이유는? `established` 는 진짜 Stateful인가?
<details><summary>정답</summary>

Cisco IOS는 Outside Inbound ACL을 **NAT 역변환보다 먼저** 검사하므로 변환 전 Global 주소 기준으로 써야 한다. `established` 는 ACK · RST **플래그만 보는 것**이라 진짜 Stateful이 아니다(위조 가능). 운영은 Reflexive ACL · ZBF · Stateful Firewall.
</details>

**Q12.** 외부에서 공개 웹(8080)만 안 된다. Static PAT Entry는 정상으로 보인다. 무엇을 확인하나?
<details><summary>정답</summary>

**Outside ACL의 Deny Counter**(승인 규칙 누락), 내부 서버의 실제 **Listen 포트**(80인데 8080으로 Mapping하지 않았나), Static PAT의 포트 Mapping. NAT Rule을 계속 바꾸기 전에 ACL부터 본다.
</details>

**Q13.** Translation이 아예 안 생길 때와, 생기는데 응답이 없을 때 각각 어디를 보나?
<details><summary>정답</summary>

안 생김 → Client Gateway, Inside/Outside 지정, NAT ACL 범위(Hit 증가 여부). 생기는데 응답 없음 → Outside ACL, 외부 서버 Listen · Host 방화벽, 외부 서버의 반환 경로.
</details>

**Q14.** Dynamic NAT Pool 고갈 시 증상과 해결은? Timeout을 짧게 줄이는 게 답인가?
<details><summary>정답</summary>

기존 Host는 유지, 새 Host 실패, Statistics에 Pool 최대 · Misses 증가. 해결은 Pool 확장이나 **PAT 적용**. Timeout을 무작정 줄이면 정상 장기 세션(SSH · DB · VPN)이 끊긴다.
</details>

**Q15.** 외부 서버 로그에 203.0.113.2만 찍혀 있다. 어느 내부 Client가 접속했는지 어떻게 알아내나? 무엇이 전제돼야 하나?
<details><summary>정답</summary>

같은 시각 · 같은 Global 포트의 **NAT Translation 로그**와 대조한다. 그러려면 경계 장비 · 서버 · 로그 시스템이 **같은 NTP로 시간 동기화**되고 타임존이 기록돼야 한다.
</details>

## 21. 명령어 치트시트

| 목적 | 명령 (Cisco IOS) |
|---|---|
| Inside / Outside 지정 | `interface G0/0` → `ip nat inside` / `interface G0/1` → `ip nat outside` |
| Static NAT | `ip nat inside source static 10.10.20.10 203.0.113.10` |
| NAT ACL | `access-list 10 permit 10.10.10.0 0.0.0.255` |
| Dynamic Pool | `ip nat pool PUBLIC-POOL 203.0.113.110 203.0.113.112 netmask 255.255.255.0` → `ip nat inside source list 10 pool PUBLIC-POOL` |
| **PAT (Interface)** | `ip nat inside source list 10 interface GigabitEthernet0/1 overload` |
| PAT (Pool) | `ip nat inside source list 10 pool PAT-POOL overload` |
| **Static PAT** | `ip nat inside source static tcp 10.10.20.10 80 203.0.113.2 8080` |
| Outside ACL | `ip access-list extended OUTSIDE-IN` → `10 permit tcp host ... host 203.0.113.2 eq 8080` · `30 permit tcp any host 203.0.113.2 established` |
| ACL 한 줄 삭제 / 재삽입 | `ip access-list extended OUTSIDE-IN` → `no 10` / `10 permit ...` |
| 상태 | `show ip nat translations [verbose]` · `show ip nat statistics` |
| 설정 | `show running-config \| include ip nat` · `show running-config \| section interface` |
| ACL Hit | `show access-lists` · `show ip access-lists OUTSIDE-IN` |
| ARP · Alias | `show ip aliases` · `show arp` |
| Entry 삭제 (Lab) | `clear ip nat translation *` |
| Debug (짧게) | `debug ip nat` → `undebug all` |
| 저장 | `copy running-config startup-config` |

| 목적 | 명령 (Ubuntu) |
|---|---|
| Test 서버 | `python3 -m http.server 8000 --bind 0.0.0.0` · `sudo python3 -m http.server 80 --bind 0.0.0.0` |
| 접속 | `curl -v --connect-timeout 3 http://IP:포트/` |
| 포트만 | `nc -vz -w 3 IP 포트` |
| Listen | `sudo ss -lntp` |
| Capture | `sudo tcpdump -ni any 'tcp port 8000'` |

## 22. 📄 한 장 요약

- 사설 IPv4 = **10/8 · 172.16/12 · 192.168/16**. 인터넷에 직접 못 나감 → 경계에서 **NAT**
- **NAT** = IP 변환, **PAT** = IP + 포트 변환(여러 Host가 주소 하나 공유)
- **Inside / Outside** = 관리자가 지정. 빠지면 변환 없음
- PAT 4단계: 변환 전 → 변환 후 → 응답 → **Translation Table로 역변환**. Cisco는 포트가 안 겹치면 원래 포트 유지
- **Inside Local**(내 실제) · **Inside Global**(밖에서 보이는 나) · Outside Global(상대 실제) · Outside Local(보통 같음). 기준 = **어디서 본 주소냐**
- Static NAT(1:1) · Dynamic NAT(Pool, 고갈 주의) · **PAT**(사용자 인터넷) · **Static PAT**(Port Forwarding)
- SNAT(출발지, Linux MASQUERADE) · **DNAT**(목적지, Docker `-p`)
- ⭐ **NAT ≠ 방화벽**: Port Forwarding은 외부 연결을 들여보내고, 내부 악성 연결은 못 막음 → **ACL · Firewall 따로**
- NAT ≠ Routing: **반환 Route** 필수. 비대칭 Routing이면 역변환 실패
- ⭐ **NAT ACL permit = 변환 대상**, deny = 변환 제외 (Interface ACL과 의미 다름)
- **VPN 트래픽은 NAT Exemption** (Selector 일치). NAT-T(UDP 4500)는 다른 개념
- Cisco Outside Inbound ACL은 **NAT보다 먼저** → Destination은 **Global 주소**. `established` = 플래그 기반, 진짜 Stateful 아님
- 검증 = **Translation Table + Hits/Misses + ACL Counter + 양쪽 Capture**. 앱 로그엔 NAT 후 주소만 → **NTP 동기화**
- 장애: **Gateway → Inside/Outside → NAT ACL → Translation → 외부(ACL · Listen · 반환)**. Entry 없음 = 앞쪽, Entry 있는데 응답 없음 = 뒤쪽
- Timeout 너무 길면 고갈, 너무 짧으면 장기 세션 끊김 (Keepalive)
- `clear ip nat translation *` · `debug` 는 Lab에서만
- 한계: End-to-End 깨짐(ALG · STUN), **이중 NAT**, Hairpin NAT(→ Split-Horizon DNS)
- **IPv6**: NAT 줄어도 **방화벽 · ACL은 그대로 필요**
- 운영: 의미 있는 이름 · 변환 관리 · 모니터링 · **임시 Rule 만료일** · Backup/Rollback

## 📎 강의 자료 10장 체크 포인트

- [ ] 공인 · 사설 주소, 경계 네트워크, Inside/Outside
- [ ] NAT 동작 원리 · 헤더 변경 · Translation Table · 상태성
- [ ] NAT 주소 용어 4가지
- [ ] NAT 유형 비교 (Static · Dynamic · PAT · Static PAT · SNAT/DNAT)
- [ ] NAT와 보안 · Routing · ACL · VPN
- [ ] 실습 환경 · 경계 Router 기본 구성 · 기준선
- [ ] Static NAT · Dynamic NAT · PAT Overload · Static PAT 구성
- [ ] Outside ACL로 공개 범위 제한 · 안전한 적용 절차
- [ ] Packet Capture로 변환 확인 · 상태 확인 명령
- [ ] Translation Timeout · 장애 분석 절차 · 장애 재현 6종
- [ ] 운영 고려사항 · NAT 한계와 IPv6
- [ ] 종합 구성 실습

## 23. 배운 점 / 경력기술서용 메모

**배운 점**

- 지금까지 장마다 조금씩 나왔던 NAT가 한 장에 모였다: 4장 MASQUERADE 예외, 5장 VPN Pool 반환 경로, 7장 Docker DNAT, 9장 ACL. 결국 경계 장비에선 **Routing · NAT · ACL · VPN이 같이 맞아야** 통신이 된다.
- "NAT ACL의 permit은 허용이 아니라 변환 대상"이라는 게 4장 Cisco ACL 3종 표와 그대로 이어진다.
- 장애 5(Static PAT는 멀쩡한데 Outside ACL이 막음)처럼, Translation Table만 보면 원인을 놓친다. **카운터와 Capture**로 어느 단계에서 멈췄는지 본다.
- AWS NAT Gateway(PAT) + Security Group/NACL(접근제어)이 정확히 이 장의 "NAT ≠ 방화벽" 구조.
- 📝 실습 후 채우기:

**경력기술서용 메모 (내 역할 / 결과 / 수치)**

- 📝 실습 후 채우기: (예: GNS3 Cisco 경계 라우터에 Static NAT · Dynamic NAT · PAT · Static PAT 구성, Outside 확장 ACL로 공개 범위를 승인 Client로 제한, Translation Table · ACL 카운터 · 양쪽 Capture로 변환 검증, NAT 장애 6종 재현 · 복구 절차 문서화)
