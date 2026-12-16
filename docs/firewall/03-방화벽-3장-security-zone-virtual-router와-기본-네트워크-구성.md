# 방화벽 3장 — Zone · Virtual Router · 기본 네트워크

## 핵심

- <mark>관리 경로(Mgmt)와 데이터 경로(ethernet)는 따로 고장난다</mark>
- 인터페이스 종류: Layer3(게이트웨이 역할) · Layer2 · Virtual Wire(투명하게 끼움) · Tap(복사해서 분석만)
- Zone 이름 자체엔 권한이 없다. 같은 Zone 허용 / 다른 Zone 차단(기본)
- Virtual Router = 데이터 트래픽 라우팅, 기본 경로 0.0.0.0/0 → Untrust 쪽

## 헷갈리는 것 ⭐

- <mark>관리 포트 기본 게이트웨이 ≠ 데이터 기본 경로</mark> (설정 위치가 다름)
- 게이트웨이 ping이 안 되면 Interface Management Profile(ping 허용) 확인. Untrust에 HTTPS·SSH 허용은 X
- <mark>경로가 있다 ≠ 허용된다</mark>: 라우팅 결정 + 보안 정책 결정 둘 다 통과해야 함
- 이 장 단계에서 Zone 간 통신이 안 되는 건 <mark>정상</mark> (정책을 아직 안 만들었으니까)
