# 실습: GNS3로 OSPF + eBGP/iBGP

## 순서

<mark>IP 설정 → OSPF(AS 안에서만) → BGP</mark> 순서로 하나씩. 한 번에 다 하면 어디서 막혔는지 모름

## 헷갈렸던 것

- **eBGP / iBGP 구분**: `remote-as` 숫자가 내 AS랑 다르면 eBGP, 같으면 iBGP. 이것만 보면 됨
- **iBGP는 루프백으로 이웃** 맺고 `update-source lo0` 필수 → 없으면 엉뚱한 IP로 연결 시도해서 안 붙음
- **next-hop-self**: eBGP로 받은 경로를 iBGP로 넘길 때 다음 홉이 외부 IP 그대로라 <mark>안쪽 라우터가 그 IP를 몰라서 못 씀</mark> → 경계 라우터에 next-hop-self
- **중간 라우터도 BGP 필요**: 트래픽이 지나가는 라우터가 목적지를 모르면 버림
- `network` 명령은 <mark>"라우팅 테이블에 정확히 있는 것"만 광고</mark>한다 (켜는 게 아니라 올리는 것)
- 확인 ping은 `source 루프백`을 붙여야 함 → 상대가 내 루프백으로 돌아오는 길을 알기 때문

## 확인 순서

`show ip bgp summary` (이웃) → `show ip bgp` (받은 경로) → `ping 목적지 source 루프백`
