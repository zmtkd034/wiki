# 하이브리드 경계 보안 11장 — PrivateLink

> 기말 범위 · [기말 자료 모음](../exam/final/README.md) · [1~10장 정리](01-하이브리드-경계보안-통합-이론-정리.md)

## 한 줄 요약

PrivateLink는 <mark>**네트워크를 통째로 연결하지 않고, 서비스 하나만 열어주는 방법**</mark>이다.

- **Peering / TGW** = 두 건물 사이에 복도를 뚫는 것 → 아무 방이나 왔다 갔다 가능
- **PrivateLink** = 상대가 내 건물 1층에 **창구 하나**를 차려주는 것 → 그 창구로만 요청 가능

## Peering · TGW와 다른 점

1. 연결 단위: 네트워크가 아니라 <mark>서비스(NLB) 하나</mark>
2. 방향: <mark>소비자 → 제공자 한 방향</mark>만 (상대 서버가 먼저 연결을 걸 수 없음)
3. 두 VPC 사이에 경로가 없어서 <mark>IP 대역이 겹쳐도 된다</mark>

## 엔드포인트 3종류

| 종류 | 특징 |
|---|---|
| Gateway | S3·DynamoDB 전용, 라우팅 테이블에 경로 추가, **무료** |
| **Interface** | 서브넷마다 ENI 생성, 그 사설 IP로 접속, 유료 ← 이번 장 |
| GWLB | 방화벽 같은 어플라이언스로 보낼 때 |

## 구성

- **제공자**: 웹 서버 → <mark>**NLB**(필수, ALB 안 됨)</mark> → Endpoint Service → 허용 주체 → **연결 수락**
- **소비자**: Interface Endpoint(+보안 그룹) 생성 → 보기 좋은 이름은 Private Hosted Zone에 CNAME
- 수락 전에는 `pendingAcceptance` 상태라 접속이 안 된다

## ⭐ 보안 그룹이 보는 출발지 IP (제일 헷갈리는 부분)

| 구간 | 보이는 출발지 | 허용할 것 |
|---|---|---|
| 클라이언트 → 엔드포인트 | 클라이언트 IP | 클라이언트 |
| 엔드포인트 → **NLB** | <mark>클라이언트 IP</mark> (엔드포인트 IP 아님) | **소비자 VPC 대역** |
| NLB → **웹 서버** | <mark>NLB IP</mark> | **NLB 보안 그룹** |

- 처음엔 NLB에 엔드포인트 IP가 보일 줄 알았는데, **원래 클라이언트 IP**가 보인다.
- 웹 서버는 항상 NLB IP만 본다. "클라이언트 IP 보존" 기능은 PrivateLink에선 안 먹힌다. (원래 IP가 필요하면 Proxy Protocol v2)
- 소비자 대역을 모르면 NLB의 "PrivateLink 트래픽에 규칙 적용"을 끄고 **허용 주체 + 수락**으로 통제
- <mark>NLB 보안 그룹은 만들 때 붙여야 한다</mark> (나중에 못 붙임)

## 실습하면서 알게 된 것

- **수락은 Drift가 아니다**: 수락 후 `terraform plan` → No changes. 연결 상태는 Terraform이 읽기만 하는 값.
- **장애를 일부러 내봤다**:
  - 엔드포인트 SG / NLB SG 막음 → 시간 초과, 서버는 정상
  - 서버 SG 막음 → 서버가 **전부 unhealthy** → 이럴 땐 서버 쪽부터 본다
  - 서버를 127.0.0.1로만 받게 바꿈 → 접속은 되는데 한 대만 응답하는 **부분 장애**. <mark>terraform plan에도 안 잡힌다</mark> (Terraform은 서버 안 설정을 모름) → 상태 모니터링이 필요한 이유
- 실습 끝나면 그날 바로 `terraform destroy` (NLB·엔드포인트 시간당 요금)

## 장애 확인 순서

1. 엔드포인트가 `pendingAcceptance`? → 제공자 수락 / 허용 주체
2. 서버 정상인데 접속 실패? → 엔드포인트 SG → NLB SG
3. 서버 전부 unhealthy? → 서버 SG, 서버 프로그램
4. 이름이 안 풀림? → PHZ가 VPC에 연결됐는지
