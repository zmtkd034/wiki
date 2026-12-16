# 실습: OSPF + NAT로 내부 PC를 인터넷에 연결

## 인터넷에 나가려면 필요한 것

1. PC에 IP·게이트웨이
2. 중간 라우터에 <mark>기본 경로(0.0.0.0/0)</mark> → 출구 라우터에서 `default-information originate`로 OSPF에 뿌림
3. 출구 라우터 NAT: 인터넷 쪽 `nat outside`, 안쪽 `nat inside`, ACL로 대역 지정 → `overload`(PAT)
4. <mark>돌아오는 길</mark>: 내부 대역이 OSPF에 들어가 있어야 응답이 돌아옴

## 실제로 막혔던 것

- PC에 IP가 안 들어가 있었음
- 중간 라우터에 기본 경로가 없었음 → originate는 <mark>출구 라우터에 기본 경로가 있어야</mark> 뿌려진다

## 어디서 막혔는지 찾기

PC에서 trace → 마지막으로 응답한 장비의 **다음** 장비 확인 → `show ip route`, `show ip nat translations`
