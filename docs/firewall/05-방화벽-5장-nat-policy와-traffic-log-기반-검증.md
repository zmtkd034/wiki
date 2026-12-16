# 방화벽 5장 — NAT Policy와 로그로 검증하기

## 핵심

- <mark>NAT 정책(어떻게 바꿀지) + 보안 정책(허용할지) 둘 다 필요</mark>
- 종류: SNAT(나갈 때 출발지 변환) · DNAT(들어올 때 목적지 변환) · DIPP(=PAT)

## 제일 헷갈리는 DNAT 규칙 ⭐

- NAT 규칙의 목적지 Zone = <mark>원래 경로(Untrust)</mark>
- 보안 규칙의 목적지 Zone = <mark>변환된 뒤(DMZ)</mark>
- 둘 다 목적지 주소 = <mark>공개 주소(변환 전)</mark>
- 외우는 법: **주소는 변환 전, Zone은 변환 후** (보안 규칙 기준)

## 실습에서 배운 것

- NAT 규칙은 로그를 안 만든다 → 보안 규칙 로그로 확인
- NAT Hit은 있는데 보안 Deny 로그 → 보안 정책이 막은 것
- NAT 예외(No-NAT)는 위로
- DNAT 서버의 게이트웨이는 <mark>방화벽</mark>이어야 함 (아니면 비대칭)
- 바꿨는데 그대로 → 기존 세션
- 증명: Traffic Log의 NAT 주소 + 양쪽에서 캡처
