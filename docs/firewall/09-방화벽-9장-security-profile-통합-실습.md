# 방화벽 9장 — Security Profile

## 핵심

- <mark>정책 = 통과시킬지 / 프로파일 = 통과한 세션 안을 검사</mark> → 프로파일은 Allow 규칙에만 붙음
- 프로파일 종류: URL 필터 · 안티바이러스 · 안티스파이웨어(C2·DNS) · 취약점 방어 · WildFire(모르는 파일)
- <mark>정책 Deny 로그 ≠ 위협 탐지 로그</mark>

## 실습에서 배운 것

- URL 필터는 block/alert만 로그가 남음. HTTPS는 SNI로 도메인만 봄
- 안티바이러스 테스트는 무해한 EICAR 문자열로
- <mark>AWS 기본 DNS(VPC Resolver)로 질의하면 방화벽을 안 거친다</mark> → 테스트는 `@8.8.8.8`
- DNS Sinkhole = 악성 도메인에 가짜 IP를 줘서 감염 PC를 찾아냄
- 취약점 방어는 <mark>alert로 먼저 → 차단(reset-both) → 문제 시 되돌리기</mark>
- 원본 프로파일은 건드리지 말고 복제해서 수정
- <mark>탐지가 없다 ≠ 고장</mark> (라이선스·업데이트·경로·HTTPS 등 확인)
