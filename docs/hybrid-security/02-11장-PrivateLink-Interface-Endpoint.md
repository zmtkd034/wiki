# 📗 [기말평가] 하이브리드 및 경계 보안 통합 — 11장 PrivateLink(Interface Endpoint) 이론 정리

> 📗 **기말평가 범위 자료**입니다 → [기말 자료 모음](../exam/final/README.md) · 앞부분: [1~10장 이론 정리](01-하이브리드-경계보안-통합-이론-정리.md)
> 실습(Terraform 코드·CLI 명령)은 뺐고, 이론과 **⚠️ 실습 핵심**(장애 재현에서 얻는 교훈)만 남겼습니다. 강의 자료를 내 말로 다시 정리한 노트입니다.

| 항목 | 내용 |
|---|---|
| 강의 자료 | [11장. PrivateLink(Interface Endpoint) 기반 서비스 공개 (Notion)](https://narrow-theater-918.notion.site/11-PrivateLink-Interface-Endpoint-431b92d6e7ac81c4a552db9f7d59d62b) |
| 한 줄 요약 | PrivateLink는 **네트워크 전체가 아니라 서비스 하나(NLB 뒤)를 소비자 → 제공자 단방향으로** 공개한다 |
| 구성 | [큰 그림](#-큰-그림) · [1. 왜 PrivateLink](#1-왜-privatelink인가) · [2. 엔드포인트 종류](#2-vpc-엔드포인트의-종류) · [3. 구성 요소](#3-구성-요소) · [4. 출발지 IP](#4-트래픽-경로와-출발지-ip-) · [5. DNS](#5-dns) · [실습 핵심](#️-실습-핵심) · [오류](#-자주-발생하는-오류) · [자기 점검](#-자기-점검) · [한 장 요약](#-한-장-요약) |

---

## 🧭 큰 그림

```
  소비자 VPC 10.50.0.0/16                                  제공자 VPC 10.60.0.0/16
 ┌─────────────────────────────┐                         ┌──────────────────────────────────┐
 │ Client ──①──▶ Interface      │  ══ PrivateLink ══▶     │ NLB(internal) ──③──▶ 웹 서버 a/c  │
 │  (10.50.x)    Endpoint ENI   │  (라우팅 경로 없음)  ②  │   + SG          (④ 0.0.0.0:80 수신)│
 │               + SG           │                         │ Endpoint Service                 │
 │ PHZ: web.svc.internal ─CNAME─▶ 엔드포인트 DNS          │  (허용 주체 · 연결 수락)           │
 └─────────────────────────────┘                         └──────────────────────────────────┘
       두 VPC 사이엔 Peering·TGW 없음 → 서로의 CIDR을 몰라도 됨 (겹쳐도 OK)
```

---

## 1. 왜 PrivateLink인가

### 1.1 네트워크 연결 vs 서비스 연결 ⭐⭐
- **TGW·VPC Peering** = 네트워크 ↔ 네트워크. 경로가 열리면 SG가 허용하는 **모든 주소·포트로 양방향** → CIDR 중복 불가, 상대 VPC 전체가 신뢰 범위
- **PrivateLink** = 제공자가 **NLB 뒤 서비스 하나**만 공개, 소비자는 **자기 VPC 안의 엔드포인트 ENI**로만 접속

| 구분 | VPC Peering | Transit Gateway | **PrivateLink** | Verified Access(8장) |
|---|---|---|---|---|
| 연결 단위 | VPC ↔ VPC | 여러 VPC·VPN 허브 | **서비스(NLB 리스너) 하나** | 애플리케이션 하나 |
| 방향 | 양방향 | 양방향(표로 제한) | **소비자 → 제공자 단방향** | 사용자 → 앱 |
| CIDR 중복 | 불가 | 불가 | **가능** | 해당 없음 |
| 판단 기준 | 경로 + SG | 경로 + SG | **허용 주체·연결 수락 + SG** | 사용자·장치 신원 정책 |
| 대표 용도 | 소수 VPC 직접 연결 | 하이브리드·다수 VPC 허브 | **SaaS·공통 서비스 공개, AWS 서비스 사설 접속** | 사용자 대상 Zero Trust |

### 1.2 단방향의 의미 ✍️
- 소비자 클라이언트 → 엔드포인트로 연결 **시작 가능**
- 제공자 서버 → 소비자 VPC로 **새 연결 시작 불가** (응답만 같은 연결로 돌아감)
- 두 VPC 사이 **라우팅 테이블 경로가 전혀 없다**

---

## 2. VPC 엔드포인트의 종류

| 종류 | 동작 | 대상 | 비용 |
|---|---|---|---|
| **Gateway Endpoint** | 라우팅 테이블에 **접두사 목록(Prefix List) 경로** 추가 | **S3, DynamoDB** | **시간당 요금 없음** |
| **Interface Endpoint** | 서브넷마다 **ENI** 생성 → 그 사설 IP로 접속 | 대부분의 AWS 서비스, **사용자 Endpoint Service** | AZ별 시간당 + 처리량 |
| **Gateway Load Balancer Endpoint** | 라우팅 테이블 **다음 홉**으로 어플라이언스에 전달 | 서드파티 방화벽 | AZ별 시간당 + 처리량 |

- 이 장 = **Interface Endpoint로 우리가 만든 서비스를 공개**
- 💡 Network Firewall 엔드포인트도 "라우팅 테이블의 다음 홉" 방식이었다 ([7장](01-하이브리드-경계보안-통합-이론-정리.md#7장-aws-network-firewall과-중앙-inspection))

---

## 3. 구성 요소

| 리소스 | 소유 | 역할 |
|---|---|---|
| 대상(EC2) | 제공자 | 실제 서비스 |
| **Network Load Balancer** | 제공자 | 서비스의 입구. **Endpoint Service는 NLB를 통해서만** 대상에 전달 |
| **Endpoint Service** | 제공자 | NLB를 PrivateLink 서비스로 등록 (이름 형식 `com.amazonaws.vpce.<리전>.vpce-svc-...`) |
| **허용 주체**(Allowed principals) | 제공자 | 서비스를 찾고 **연결을 요청할 수 있는** 계정·역할 |
| **연결 수락**(Acceptance) | 제공자 | `acceptance_required = true`면 요청이 **pendingAcceptance**로 대기 → 제공자가 수락해야 **available** |
| **Interface Endpoint** | 소비자 | 소비자 서브넷마다 ENI 생성, **SG를 붙임** |
| DNS 이름 | 소비자 | 엔드포인트 리전·AZ DNS 이름. 원하는 이름은 **Private Hosted Zone**으로 연결 |

- 생성 순서 흐름: **대상 → NLB(리스너·대상 그룹) → Endpoint Service → 허용 주체 → (소비자) Interface Endpoint → 연결 수락 → DNS**

---

## 4. 트래픽 경로와 출발지 IP ⭐⭐⭐

| 구간 | 판단하는 곳 | **SG가 보는 출발지** | 올바른 규칙 |
|---|---|---|---|
| ① Client → 엔드포인트 ENI | 엔드포인트 SG(소비자) | Client 사설 IP | Client SG에서 오는 TCP 80 허용 |
| ② 엔드포인트 → NLB | NLB SG(제공자) | **소비자 Client의 사설 IP** (엔드포인트 ENI가 **아님**) | **소비자 VPC CIDR**에서 오는 TCP 80 허용 |
| ③ NLB → 대상 | 대상 SG(제공자) | **NLB의 사설 IP** | **NLB SG를 참조**해 TCP 80 허용 (트래픽 + 상태 검사) |
| ④ 대상 프로세스 | 서버 설정 | — | **0.0.0.0:80**에서 수신 (127.0.0.1이면 실패) |

### 자주 틀리는 두 가지 ⚠️
1. **NLB SG는 PrivateLink 트래픽에도 인바운드 규칙을 적용**하며, 출발지는 엔드포인트 ENI가 아니라 **소비자 클라이언트 IP**
   - 소비자 대역이 겹치거나 알 수 없으면 → NLB의 "**PrivateLink 트래픽에 인바운드 규칙 적용**"을 끄고 **허용 주체·연결 수락으로 통제**
2. **Client IP Preservation은 PrivateLink 트래픽에 효과 없음** → 대상이 보는 출발지는 **항상 NLB 사설 IP**
   - 응답이 NLB로 돌아가므로 **비대칭 라우팅 문제 없음**
   - 원래 클라이언트 주소가 필요하면 **Proxy Protocol v2** (NLB가 원래 주소를 담은 헤더를 붙임 → 서버가 해석해야 함)

### 기타
- **NLB 상태 검사**는 **NLB SG의 아웃바운드** 규칙을 따르고 **대상 SG의 인바운드**를 거친다
- ⚠️ **NLB는 SG 없이 만들면 나중에 붙일 수 없다** → 생성 시 붙인다 (Terraform에선 **교체(재생성)**로 나타남)

---

## 5. DNS

- 엔드포인트를 만들면 **리전 DNS 이름 + AZ별 DNS 이름**이 생기고, 각 **엔드포인트 ENI 사설 IP**로 해석된다
- 사람이 쓰기 좋은 이름 붙이는 두 방법:

| 방법 | 조건 |
|---|---|
| Endpoint Service의 **Private DNS 이름** + 엔드포인트 `private_dns_enabled` | 제공자가 퍼블릭 DNS에 **TXT 레코드로 도메인 소유 검증** 필요 |
| 소비자가 **Private Hosted Zone에 CNAME** 등록 | 소비자 VPC에 연결한 PHZ만 있으면 됨 (이 장의 방식: `web.svc.internal → 엔드포인트 리전 DNS`) |

- 💡 3장 연결: PHZ는 **VPC에 연결(Association)**해야 조회되고, VPC의 `enableDnsSupport`·`enableDnsHostnames`가 켜져 있어야 함

---

## ⚠️ 실습 핵심

### 설계·Terraform 관련 교훈
- 두 VPC 사이에 **Peering·TGW를 만들지 않는다** — 둘을 잇는 것은 PrivateLink뿐
- 엔드포인트 ENI·NLB·웹 서버는 **사설 서브넷**(local 경로만), 퍼블릭엔 관리용 EC2만
- SG 규칙을 **별도 리소스**로 관리 → 콘솔에서 규칙 하나 지우면 Plan에 **그 규칙만 재생성**으로 보여 **Drift 읽기 쉬움**
- `auto_accept = false` 상태에서도 Terraform은 **pendingAcceptance를 생성 완료로 본다**
- **연결 수락은 Drift가 아니다** — 수락 후 plan은 **No changes** (연결 상태는 Terraform이 읽기만 하는 값. `auto_accept = false`는 "자동 수락 안 함"이지 "미수락 유지"가 아님)
- 허용 주체 등록 후 엔드포인트를 만들도록 **`depends_on`** (참조로 안 드러나는 숨은 의존성 — 💡 [Terraform 6장](../terraform/01-배포자동화-Terraform-Ansible-정리.md#65-depends_on-))
- AMI ID는 하드코딩하지 않고 SSM 공개 파라미터로 조회
- 수락 전에는 소비자가 엔드포인트를 만들어도 **서비스에 닿지 않는다** (curl 실패)
- 검증: Client는 **10.60.x로 가는 경로가 없는데도** 자기 VPC 주소(엔드포인트 ENI)로만 서비스 접속 / 웹 서버 로그의 출발지는 **NLB IP**(소비자 IP 안 보임)
- 소비자 Client에서 제공자 웹 서버로 **SSH 불가** — 80번 서비스 하나만 공개했기 때문

### 장애 재현 4가지 ⭐⭐
| 막은 곳 | 증상 | 확인 결과 | 교훈 |
|---|---|---|---|
| ① **엔드포인트 SG** 규칙 삭제 | curl 시간 초과 | 엔드포인트 available, 대상 healthy (제공자 정상) | **소비자 쪽** 문제. Terraform plan/apply로 복구 |
| ② **NLB SG** 인바운드(소비자 CIDR) 삭제 | curl 시간 초과 | 엔드포인트 available, 대상 healthy (상태 검사는 아웃바운드 규칙이라 영향 X) | **제공자 입구** 문제. "PrivateLink 규칙 적용"을 끄면 다시 성공 |
| ③ **대상 SG**(NLB SG 참조) 삭제 | curl 시간 초과 | **대상 모두 unhealthy** (FailedHealthChecks) | 모두 unhealthy면 NLB는 **fail open**으로 계속 보내지만 SG가 막아 실패 → **대상 쪽 먼저** 확인 |
| ④ **서버 바인드** 127.0.0.1 | curl은 **성공**(c만 응답) | A만 unhealthy, **terraform plan은 No changes** | **부분 장애** — 교차 영역 분산으로 사용자는 모를 수 있음, **대상 상태 모니터링으로만** 드러남. **Terraform은 OS 내부 설정을 모른다**(State에 있는 리소스만 복구 가능) |

### 장애 위치 판단 순서 ✍️
| 관찰 | 먼저 볼 곳 |
|---|---|
| 엔드포인트 **pendingAcceptance / rejected** | 제공자의 **연결 수락, 허용 주체** |
| available + 대상 모두 healthy + 접속 실패 | ① 엔드포인트 SG → ② NLB SG (PrivateLink 규칙 적용 여부 포함) |
| 대상 **모두 unhealthy** | ③ 대상 SG, NLB SG **아웃바운드**, 서버 프로세스 |
| **일부** 대상만 unhealthy, 접속 성공 | ④ 해당 서버 설정·프로세스 |
| **이름 해석 실패** | PHZ의 VPC 연결, 레코드, 엔드포인트 DNS 이름 |

### 정리(비용)
- 💰 NLB, Interface Endpoint(2개 AZ), EC2, 공인 IPv4에 **시간당 요금** → 같은 날 **terraform destroy**
- 콘솔로 VPC 안에 수동 리소스를 추가했다면 먼저 지워야 함 (안 그러면 **DependencyViolation**)
- 과정 마지막이면 State 버킷도 정리 (버전 관리 버킷 → **모든 버전·삭제 마커** 삭제 후 버킷 삭제)

---

## 🚨 자주 발생하는 오류

| 오류·현상 | 원인 | 올바른 접근 |
|---|---|---|
| 엔드포인트 생성 실패(권한·서비스 없음) | **허용 주체 미등록**, 서비스 이름 오타, 다른 리전 | 허용 주체와 service_name 확인 |
| 계속 **pendingAcceptance** | 연결 수락 안 함 | 수락. 자동이 필요하면 `acceptance_required = false` 또는 같은 계정 `auto_accept = true` |
| NLB SG에 **엔드포인트 서브넷 대역만** 허용 | 출발지를 엔드포인트 ENI로 오해 | **소비자 Client 대역** 허용 또는 PrivateLink 규칙 적용 끄기 |
| 대상 SG에 **소비자 대역** 허용 | 대상이 소비자 IP를 본다고 오해 (Client IP Preservation은 효과 없음) | **NLB SG를 참조** |
| 대상 unhealthy인데 대상 SG 정상 | NLB SG 아웃바운드가 막음, 서버가 127.0.0.1 수신 | NLB SG 아웃바운드, 서버 수신 주소 확인 |
| NLB에 SG를 나중에 붙이려 함 | SG 없이 만든 NLB엔 붙일 수 없음 | **생성 시** 붙임 (Terraform은 교체로 표시) |
| 서비스 이름 해석 실패 | PHZ가 소비자 VPC에 미연결, VPC DNS 설정 꺼짐 | PHZ의 vpc 연결, enable_dns_support·hostnames |
| destroy 중 DependencyViolation | 콘솔로 추가한 리소스가 남음 | 수동 리소스 먼저 삭제 |
| 실습 후 요금 계속 | 일시정지 스크립트가 이 장 리소스를 모름 | destroy + 남은 리소스 확인을 같은 날 |

---

## 🧠 자기 점검

<details><summary>Q1. PrivateLink와 TGW·Peering의 근본적 차이는?</summary>

TGW·Peering은 네트워크 ↔ 네트워크(양방향, CIDR 중복 불가). PrivateLink는 NLB 뒤 **서비스 하나**를 소비자 → 제공자 **단방향**으로 공개하며 **CIDR이 겹쳐도** 된다. 두 VPC 사이에 라우팅 경로가 없다.
</details>

<details><summary>Q2. Gateway Endpoint와 Interface Endpoint 차이는?</summary>

Gateway: 라우팅 테이블에 Prefix List 경로, S3·DynamoDB, 시간 요금 없음. Interface: 서브넷마다 ENI(사설 IP), 대부분 AWS 서비스·사용자 Endpoint Service, AZ별 시간·처리량 요금.
</details>

<details><summary>Q3. Endpoint Service가 트래픽을 대상에 넘기는 유일한 통로는?</summary>

**Network Load Balancer(NLB)**.
</details>

<details><summary>Q4. 허용 주체와 연결 수락의 역할은?</summary>

허용 주체 = 서비스를 찾고 연결을 요청할 수 있는 계정·역할. 연결 수락 = acceptance_required가 true면 요청이 pendingAcceptance로 대기하고 제공자가 수락해야 available.
</details>

<details><summary>Q5. NLB SG가 PrivateLink 트래픽에서 보는 출발지 IP는?</summary>

엔드포인트 ENI가 아니라 **소비자 클라이언트의 사설 IP** → 소비자 VPC CIDR을 허용해야 함.
</details>

<details><summary>Q6. 대상(웹 서버)이 보는 출발지 IP와 대상 SG 규칙은?</summary>

항상 **NLB의 사설 IP** (Client IP Preservation은 PrivateLink에 효과 없음) → 대상 SG는 **NLB SG를 참조**.
</details>

<details><summary>Q7. 소비자 대역이 겹치거나 모를 때 제공자는 어떻게 통제하나?</summary>

NLB의 "PrivateLink 트래픽에 인바운드 규칙 적용"을 끄고 **허용 주체와 연결 수락**으로 통제.
</details>

<details><summary>Q8. 원래 클라이언트 IP가 필요하면?</summary>

**Proxy Protocol v2** — NLB가 원래 주소 헤더를 붙이고 서버가 해석.
</details>

<details><summary>Q9. 연결 수락 후 terraform plan 결과와 그 이유는?</summary>

**No changes**. 연결 상태는 Terraform이 읽기만 하는 값이고, auto_accept = false는 "자동 수락 안 함"이지 "미수락 유지"가 아니므로 Drift가 아님.
</details>

<details><summary>Q10. 서버가 127.0.0.1로 바인드된 장애가 Terraform plan에 안 보이는 이유는?</summary>

Terraform은 **OS 내부 설정을 모르고**, State에 있는 리소스만 비교·복구할 수 있기 때문.
</details>

<details><summary>Q11. 대상이 모두 unhealthy일 때 먼저 볼 곳은?</summary>

③ 대상 SG(NLB SG 참조 규칙), NLB SG 아웃바운드, 서버 프로세스.
</details>

<details><summary>Q12. NLB에 SG를 나중에 붙일 수 있나?</summary>

없다. SG 없이 만든 NLB에는 붙일 수 없으므로 생성 시 붙인다 (Terraform에선 교체로 나타남).
</details>

<details><summary>Q13. 사람이 쓰기 좋은 DNS 이름을 붙이는 두 방법은?</summary>

① Endpoint Service Private DNS 이름 + private_dns_enabled (TXT로 도메인 소유 검증 필요) ② 소비자 PHZ에 CNAME → 엔드포인트 리전 DNS.
</details>

---

## 📄 한 장 요약

- **PrivateLink** = 서비스 하나를 **소비자 → 제공자 단방향** 공개, **라우팅 경로 없음, CIDR 중복 OK**, 판단은 **허용 주체·연결 수락 + SG**
- **엔드포인트 3종**: Gateway(S3·DynamoDB, Prefix List, 무료) / **Interface(ENI, 유료)** / GWLB Endpoint(다음 홉, 방화벽)
- **제공자**: 대상 → **NLB(필수 입구)** → Endpoint Service → 허용 주체 → 연결 수락 / **소비자**: Interface Endpoint(ENI + SG) → PHZ CNAME
- **출발지 IP**: ① Client IP → ② NLB SG도 **소비자 Client IP**를 봄 → ③ 대상은 **NLB IP**만 봄(**NLB SG 참조**) → ④ 서버는 **0.0.0.0** 수신
- Client IP Preservation **효과 없음** → 필요하면 **Proxy Protocol v2** / NLB SG는 **생성 시** / 상태 검사 = NLB SG 아웃바운드 + 대상 SG 인바운드
- **수락은 Drift 아님**, **OS 설정 장애는 plan에 안 보임**, 판단 순서: 수락 상태 → ①② SG → ③ 대상 → ④ 서버 → DNS
