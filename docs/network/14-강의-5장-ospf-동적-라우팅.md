# 강의 5장 — OSPF 동적 라우팅

## 정적 vs OSPF

- 정적 = "모르는 곳"을 내가 하나하나 적는 것
- OSPF = <mark>"내가 가진 것"만 알리면 서로 알아서 계산</mark> → 돌아오는 길 누락 문제가 자연스럽게 해결

## 동작

Hello로 이웃 찾기 → 정보(LSA) 교환 → 지도(LSDB) 완성 → <mark>누적 Cost가 제일 낮은 길</mark> 계산 → 라우팅 테이블

- 이웃 상태 <mark>FULL = 정상</mark> (DROTHER끼리는 2-Way도 정상)
- 와일드카드 마스크 = 255 − 서브넷 마스크
- PC 쪽 LAN과 루프백은 `passive-interface` (Hello 안 보내게)
- Cost 조정: `ip ospf cost`, 기본 경로 배포: `default-information originate`

## 이웃이 어디서 멈췄는지 = 장애 힌트

| 증상 | 의심 |
|---|---|
| 이웃이 아예 안 보임 | 포트 down, 서브넷·Area·Timer 불일치, Passive |
| INIT에서 멈춤 | 한쪽 방향만 막힘 (ACL) |
| <mark>EXSTART에서 멈춤</mark> | <mark>양쪽 MTU가 다름</mark> |
| FULL인데 경로가 없음 | network 누락, 더 좋은 경로가 이김 |
| 예상과 다른 길 | 라우터마다 Cost 기준이 다름 |

## 습관

- Router ID는 직접 지정, 작은 망은 Area 0 하나로 시작
- <mark>FULL이라고 끝이 아니다</mark> → 실제 경로와 끝단 PC 통신까지 확인
