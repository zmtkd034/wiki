# 네트워크 보안 5장 — SSL/TLS 원격접속 VPN (OpenVPN)

## 핵심

- **Remote Access VPN** = 사용자 PC ↔ 회사 내부망. <mark>사람과 기기를 먼저 인증하고, 접속 후에도 최소 권한</mark>
- "SSL VPN"은 이름만 그렇고 실제는 TLS
- OpenVPN 기본 UDP 1194
- 인증: 사람마다 클라이언트 인증서 + 계정 + MFA
- **Split 터널** = 회사 대역만 VPN으로 / **Full 터널** = 전부 VPN으로
- VPN 주소 대역(10.8.0.0/24)은 회사·집 네트워크와 <mark>겹치지 않게</mark>

## 제일 많이 막히는 것 ⭐

<mark>돌아오는 경로</mark>: 내부 서버에 "10.8.0.0/24는 VPN 서버로 보내라" 경로가 없으면 터널은 붙는데 응답이 사라진다

## 보안 습관

- <mark>CA 개인키(`ca.key`)는 절대 복사하지 않는다</mark>
- `.ovpn` 파일에 내 개인키가 들어있음 → 권한 600, 공유·커밋 금지
- 퇴사자 등은 인증서 폐기(revoke) → CRL 갱신·배포 (CRL도 만료됨)
- AWS Client VPN: 경로 연결(Target Network) ≠ 접근 허용(Authorization Rule). 안 되면 EC2 보안 그룹부터
