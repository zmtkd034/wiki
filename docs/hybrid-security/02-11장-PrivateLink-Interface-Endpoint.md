# 하이브리드 경계 보안 11장 — PrivateLink (Interface Endpoint)

> 기말 범위 · [기말 자료 모음](../exam/final/README.md) · 앞 내용은 [1~10장 정리](01-하이브리드-경계보안-통합-이론-정리.md)
> 수업 자료 보고 내가 이해한 대로 다시 쓴 노트. 실습 명령어는 빼고, 실습하면서 알게 된 것만 남김.

---

## 한 줄로 먼저

PrivateLink는 <mark>**네트워크를 통째로 연결하는 게 아니라, 서비스 딱 하나만 열어주는 방법**</mark>이다.

처음엔 "VPC끼리 연결하는 거면 Peering이나 TGW랑 뭐가 달라?" 싶었는데, 비유로 생각하니까 바로 이해됐다.

- **Peering / TGW** = 두 건물 사이에 **복도를 뚫는 것**. 복도가 생기면 (보안 그룹이 막지 않는 한) 아무 방이나 왔다 갔다 할 수 있다.
- **PrivateLink** = 상대 건물이 **내 건물 1층에 창구 하나를 차려주는 것**. 나는 그 창구로만 요청할 수 있고, 상대 건물 안으로는 못 들어간다.

```
  우리 VPC (소비자)                              상대 VPC (제공자)
 ┌─────────────────────┐                      ┌──────────────────────────┐
 │ Client ─▶ 엔드포인트  │ ══ PrivateLink ══▶  │ NLB ─▶ 웹 서버 2대        │
 │          (우리 VPC 안 │   (라우팅 경로 없음)  │ Endpoint Service         │
 │           에 생긴 창구)│                      │ (누구한테 열지 · 수락)    │
 └─────────────────────┘                      └──────────────────────────┘
```

---

## 1. Peering · TGW랑 뭐가 다른가

제일 중요한 차이 세 가지만 기억하면 된다.

1. **연결 단위** — Peering·TGW는 *네트워크 ↔ 네트워크*, PrivateLink는 <mark>*서비스(NLB 리스너) 하나*</mark>
2. **방향** — Peering·TGW는 양방향, PrivateLink는 <mark>**소비자 → 제공자 한 방향**</mark>
   - 우리 쪽 클라이언트는 요청을 보낼 수 있지만, 상대 서버가 우리 VPC로 **새 연결을 먼저 시작할 수는 없다**. (응답은 같은 연결로 돌아옴)
3. **CIDR 중복** — Peering·TGW는 IP 대역이 겹치면 안 되는데, PrivateLink는 <mark>**겹쳐도 된다**</mark>. 두 VPC 사이에 라우팅 경로 자체가 없어서 서로 주소를 알 필요가 없기 때문.

> 그래서 PrivateLink를 쓰는 대표적인 경우: **SaaS 회사가 고객에게 서비스 공개**, 회사 안 **공통 서비스 공개**, **AWS 서비스를 인터넷 안 거치고 쓰기**.
> 참고로 8장의 Verified Access는 "사람 → 앱" 접근이라 결이 다르다.

---

## 2. VPC 엔드포인트 종류 (3가지)

헷갈리기 쉬워서 표로 정리.

| 종류 | 어떻게 동작? | 어디에 씀? | 요금 |
|---|---|---|---|
| Gateway Endpoint | 라우팅 테이블에 경로 추가 | **S3, DynamoDB만** | <mark>무료</mark> |
| **Interface Endpoint** | 서브넷마다 **ENI(네트워크 카드)** 를 만들어서 그 사설 IP로 접속 | 대부분의 AWS 서비스, **우리가 만든 서비스** | 시간당 + 처리량 |
| GWLB Endpoint | 라우팅의 다음 홉으로 보냄 | 서드파티 방화벽 | 시간당 + 처리량 |

이번 장은 **Interface Endpoint**로 우리가 만든 서비스를 공개하는 내용.

---

## 3. 누가 뭘 만드나

역할이 **제공자(서비스 주는 쪽)** 와 **소비자(쓰는 쪽)** 로 나뉜다.

**제공자가 만드는 것**
- 웹 서버(EC2) — 실제 서비스
- **NLB** — <mark>Endpoint Service는 무조건 NLB를 통해서만 서버로 전달한다</mark> (ALB 아님!)
- **Endpoint Service** — 이 NLB를 PrivateLink 서비스로 등록
- **허용 주체** — 이 서비스에 "연결 요청할 수 있는" 계정/역할 목록
- **연결 수락** — 수락이 필요하게 설정하면 요청이 `pendingAcceptance`로 대기하고, <mark>제공자가 수락해야 `available`이 된다</mark>

**소비자가 만드는 것**
- **Interface Endpoint** — 우리 서브넷마다 ENI가 생기고, 여기에 **보안 그룹**을 붙인다
- **DNS 이름** — 엔드포인트 주소가 길어서, Private Hosted Zone으로 보기 좋은 이름(`web.svc.internal`)을 붙임

순서로 보면: 서버 → NLB → Endpoint Service → 허용 주체 → (소비자) 엔드포인트 생성 → **제공자가 수락** → DNS

---

## 4. ⭐ 보안 그룹이 보는 출발지 IP (제일 많이 틀리는 부분)

여기가 이번 장 핵심이다. 실습 때 나도 여기서 막혔다.

요청이 지나가는 구간을 4개로 나누면:

| 구간 | 검사하는 곳 | 보안 그룹이 보는 출발지 | 그래서 규칙은? |
|---|---|---|---|
| ① 클라이언트 → 엔드포인트 | 엔드포인트 SG (우리 쪽) | 클라이언트 IP | 클라이언트에서 오는 80 허용 |
| ② 엔드포인트 → NLB | NLB SG (상대 쪽) | <mark>**클라이언트 IP** (엔드포인트 IP 아님!)</mark> | **우리 VPC 대역**에서 오는 80 허용 |
| ③ NLB → 웹 서버 | 서버 SG (상대 쪽) | <mark>**NLB IP**</mark> | **NLB 보안 그룹**에서 오는 80 허용 |
| ④ 서버 프로그램 | 서버 설정 | — | `0.0.0.0:80`으로 받아야 함 |

### 헷갈렸던 것 1 — NLB는 누구 IP를 보나?
당연히 "엔드포인트 ENI IP가 보이겠지" 했는데 아니었다. <mark>NLB 보안 그룹에는 **원래 클라이언트 IP**가 보인다.</mark>
그래서 NLB SG에 엔드포인트 서브넷 대역만 허용하면 접속이 안 된다.

- 만약 소비자 쪽 대역을 모르거나 겹치면? → NLB의 **"PrivateLink 트래픽에 인바운드 규칙 적용"** 을 끄고, 대신 **허용 주체 + 연결 수락**으로 누가 들어올지 통제한다.

### 헷갈렸던 것 2 — 웹 서버는 누구 IP를 보나?
<mark>항상 **NLB IP**만 보인다.</mark> NLB의 "클라이언트 IP 보존" 기능은 **PrivateLink 트래픽에는 효과가 없다.**
그래서 서버 SG에 우리 VPC 대역을 넣어봐야 소용없고, **NLB 보안 그룹을 참조**해야 한다.
(원래 클라이언트 IP가 꼭 필요하면 **Proxy Protocol v2** — NLB가 원래 주소를 헤더에 담아주고 서버가 읽는 방식)

### 같이 알아둘 것
- NLB 상태 검사는 **NLB SG 아웃바운드** 규칙을 따르고, **서버 SG 인바운드**를 지나간다.
- <mark>NLB는 보안 그룹 없이 만들면 나중에 붙일 수 없다.</mark> 만들 때 붙여야 함. (Terraform에서는 "교체(재생성)"로 뜸)

---

## 5. DNS

엔드포인트를 만들면 길고 복잡한 DNS 이름이 생기고, 이게 우리 VPC 안의 엔드포인트 ENI IP로 연결된다.
보기 좋은 이름을 붙이는 방법은 두 가지:

1. 제공자가 Private DNS 이름을 설정 → 대신 **TXT 레코드로 도메인 소유 증명**을 해야 해서 번거로움
2. <mark>소비자가 **Private Hosted Zone에 CNAME** 하나 만들기</mark> → 간단해서 실습은 이 방법 사용

> 3장에서 배운 거랑 연결됨: PHZ는 **VPC에 연결**해야 조회되고, VPC의 DNS 설정(`enableDnsSupport`, `enableDnsHostnames`)이 켜져 있어야 한다.

---

## 6. 실습하면서 알게 된 것

### 연결 수락 전에는 아무것도 안 된다
소비자가 엔드포인트를 만들어도, 제공자가 **수락하기 전까지는** 접속이 안 된다 (curl 실패).

### 수락은 Drift가 아니다
수락하고 나서 `terraform plan`을 돌렸는데 **No changes**가 나왔다.
처음엔 "콘솔에서 바꿨으니 Drift 아닌가?" 했는데, 연결 상태는 Terraform이 **읽기만 하는 값**이라 그렇다.
`auto_accept = false`는 "Terraform이 자동으로 수락 안 함"이라는 뜻이지, "수락 안 된 상태로 유지"라는 뜻이 아님.

### 장애를 일부러 4번 내봤다
구간별로 하나씩 막고 증상을 봤다. 이게 정리해보니 제일 도움이 됐다.

| 막은 곳 | 증상 | 확인해보니 | 배운 점 |
|---|---|---|---|
| ① 엔드포인트 SG | 시간 초과 | 엔드포인트·서버 다 정상 | 우리 쪽 문제 |
| ② NLB SG | 시간 초과 | 엔드포인트·서버 다 정상 | 상대 입구 문제. "PrivateLink 규칙 적용"을 끄니 다시 됨 |
| ③ 서버 SG | 시간 초과 | <mark>서버가 전부 unhealthy</mark> | 서버 상태가 비정상이면 SG보다 **서버 쪽부터** 보기 |
| ④ 서버가 127.0.0.1로만 받게 바꿈 | **접속은 됨** (한 대만 응답) | 한 대만 unhealthy, <mark>terraform plan은 No changes</mark> | **부분 장애**는 사용자가 모를 수 있음. 그리고 <mark>Terraform은 서버 안 설정은 모른다</mark> |

4번이 제일 인상적이었다. 사용자 입장에서는 멀쩡해 보이는데 실제로는 서버 한 대가 죽어 있는 상태. **상태 모니터링이 왜 필요한지** 체감했다.

### 장애 났을 때 보는 순서 (내가 정한 체크리스트)
1. 엔드포인트가 `pendingAcceptance`·`rejected`? → 제공자 **수락 / 허용 주체** 확인
2. 엔드포인트 정상 + 서버 정상인데 접속 실패? → **① 엔드포인트 SG → ② NLB SG**
3. 서버가 **전부** unhealthy? → **③ 서버 SG**, NLB SG 아웃바운드, 서버 프로그램
4. 서버 **일부만** unhealthy인데 접속은 됨? → **④ 그 서버 설정**
5. 이름이 안 풀림? → **PHZ VPC 연결**, 레코드 확인

### 비용
NLB, 엔드포인트(2개 AZ), EC2가 다 **시간당 요금**이라 <mark>실습 끝나면 그날 바로 `terraform destroy`</mark>.
콘솔에서 따로 만든 리소스가 있으면 먼저 지워야 destroy가 안 막힌다 (`DependencyViolation`).

---

## 7. 자주 하는 실수 모음

- 엔드포인트 생성 실패 → **허용 주체 등록 안 함**, 서비스 이름 오타, 다른 리전
- 계속 `pendingAcceptance` → **수락을 안 함**
- NLB SG에 엔드포인트 서브넷만 허용 → 출발지는 **클라이언트 IP**임
- 서버 SG에 소비자 대역 허용 → 서버는 **NLB IP**만 봄
- NLB에 SG를 나중에 붙이려 함 → **안 됨**, 만들 때 붙이기
- 이름 해석 실패 → PHZ를 **VPC에 연결 안 함**

---

## 스스로 물어보기

<details><summary>PrivateLink가 Peering/TGW와 가장 다른 점은?</summary>

네트워크 전체가 아니라 서비스 하나를, 소비자 → 제공자 한 방향으로만 연다. 라우팅 경로가 없어서 IP 대역이 겹쳐도 된다.
</details>

<details><summary>Endpoint Service 앞에 반드시 있어야 하는 것은?</summary>

NLB (Network Load Balancer)
</details>

<details><summary>NLB 보안 그룹은 어떤 출발지 IP를 보나?</summary>

엔드포인트 IP가 아니라 소비자 클라이언트 IP. 그래서 소비자 VPC 대역을 허용해야 한다.
</details>

<details><summary>웹 서버 보안 그룹에는 뭘 허용해야 하나?</summary>

NLB 보안 그룹. 서버는 항상 NLB IP만 보기 때문 (클라이언트 IP 보존이 PrivateLink에선 안 먹힘).
</details>

<details><summary>연결을 수락한 뒤 terraform plan 결과는? 왜?</summary>

No changes. 연결 상태는 Terraform이 읽기만 하는 값이라 Drift가 아님.
</details>

<details><summary>서버가 127.0.0.1로만 받는 장애가 plan에 안 보이는 이유는?</summary>

Terraform은 서버 OS 안 설정은 관리하지 않기 때문. State에 있는 리소스만 비교한다.
</details>

---

## 한 장 요약

- PrivateLink = <mark>서비스 하나만, 한 방향으로</mark>. 경로 없음 → IP 겹쳐도 OK
- 엔드포인트 3종: Gateway(S3·DynamoDB, 무료) / **Interface(ENI)** / GWLB(방화벽)
- 제공자: 서버 → **NLB(필수)** → Endpoint Service → 허용 주체 → **수락**
- 소비자: Interface Endpoint(+SG) → PHZ CNAME
- 출발지 IP: NLB SG는 <mark>클라이언트 IP</mark>, 서버 SG는 <mark>NLB IP</mark> → 서버 SG는 NLB SG 참조
- NLB SG는 **만들 때** 붙이기 / 수락은 Drift 아님 / 서버 안 설정 장애는 plan에 안 보임
