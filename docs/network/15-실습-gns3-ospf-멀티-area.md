# 실습: GNS3 OSPF 멀티 Area

## 배운 것

- IP 설정과 라우팅은 별개. IP만으로는 <mark>바로 옆 장비까지만</mark> 통신된다
- OSPF `network` 한 글자 오타(13 vs 23)로 Area 0이 끊겼다 → 입력하고 바로 `show run | section ospf`로 확인하는 습관
- <mark>루프백을 OSPF보다 먼저 만들기</mark> → Router ID가 루프백으로 깔끔하게 잡힘
- 정적 경로가 남아 있으면 OSPF보다 우선됨 (AD 1 < 110) → <mark>OSPF로 바꿀 땐 기존 `ip route` 지우기</mark>

## 실제로 막혔던 것

- 주소 중복(Duplicate address) → 다른 라우터 IP를 잘못 넣음
- 시리얼 포트가 down → `no shutdown` 빠짐
- 설정 모드에서 `show` 치면 오류 → 앞에 `do` 붙이기
