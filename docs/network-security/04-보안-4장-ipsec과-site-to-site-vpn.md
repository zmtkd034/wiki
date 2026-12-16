# 네트워크 보안 4장 — IPsec과 Site-to-Site VPN

## 핵심

- **Site-to-Site VPN** = 두 게이트웨이 사이 암호화 터널 (사용자는 VPN 프로그램 필요 없음)
- **IPsec** = 3계층에서 보호 → 앱 수정 없이 TCP·UDP·ICMP 다 보호
- **IKE** = 인증·협상·키 만들기 / **ESP** = 실제 암호화 / **SA** = 한 방향 합의서
- <mark>ESP는 포트가 아니라 프로토콜 번호 50</mark> (AH = 51, AH는 암호화 안 함)
- Tunnel Mode = 패킷 통째로 감싸서 헤더가 늘어남 → <mark>MTU 주의</mark>

## 방화벽에서 열 것 ⭐

<mark>UDP 500(IKE) · UDP 4500(NAT-T) · 프로토콜 50(ESP)</mark>

## 실습에서 막혔던 것

- Traffic Selector는 양쪽이 <mark>거울처럼 대칭</mark>이어야 함
- <mark>IP Forwarding을 안 켜면 SA가 다 정상이어도 PC끼리 통신 안 됨</mark>
- NAT 예외 규칙은 MASQUERADE보다 먼저
- 연결 확인은 ESTABLISHED 글자가 아니라 <mark>카운터 증가 + 바깥에선 ESP, 안에선 평문</mark>으로 캡처해서

## 하지 말 것

약한 알고리즘 켜서 해결 ❌ / 방화벽 꺼서 해결 ❌ / GRE(47)는 암호화 안 됨
