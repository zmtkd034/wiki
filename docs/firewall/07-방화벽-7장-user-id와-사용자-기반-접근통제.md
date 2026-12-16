# 방화벽 7장 — User-ID와 사용자 기반 제어

## 핵심

- <mark>IP = 위치일 뿐, 사람이 아니다</mark> (DHCP, 자리 이동, 공유 IP)
- User-ID 흐름: 출발지 IP → 사용자 → 그룹(LDAP) → 정책·로그에 이름 표시
- <mark>User-ID는 인증이 아니다</mark>. AD·VPN·포털 등에서 이미 인증한 결과를 모아오는 것

## 꼭 기억할 것 ⭐

- User Identification은 <mark>사용자가 들어오는 Zone에만</mark> 켠다 (Untrust 전체 X)
- 이름 형식이 맞아야 함 (`lab\alice` ≠ `alice@lab.local`)
- 같은 IP라도 로그인한 사용자가 다르면 결과가 다름
- unknown 사용자를 한 번에 다 막지 말고 단계적으로
- <mark>방화벽 앞에서 NAT를 하면 사용자 구분 불가</mark>
- DHCP 환경에서 로그아웃이 안 잡히면 <mark>다음 사람이 이전 사람 이름으로 기록</mark>될 수 있음
- 사용자 이름도 개인정보 → 로그 보관·마스킹 주의
