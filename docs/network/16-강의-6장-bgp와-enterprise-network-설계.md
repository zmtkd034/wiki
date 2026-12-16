# 강의 6장 — BGP와 Enterprise 네트워크 설계

## OSPF vs BGP

- OSPF = 회사 안에서 <mark>"가장 싼 길"</mark>
- BGP = 회사(AS)끼리 <mark>"계약과 정책에 맞는 길"</mark> (TCP 179, Established가 정상)

## 헷갈리는 것

- BGP `network`는 켜는 게 아니라 <mark>이미 라우팅 테이블에 정확히 있는 경로를 목록에 올리는 것</mark>
- iBGP는 다음 홉(NEXT_HOP)을 안 바꿈 → <mark>BGP 표엔 있는데 라우팅 테이블엔 없는</mark> 이유 → `next-hop-self`
- iBGP는 받은 걸 다른 iBGP에 다시 안 넘김 → Full Mesh 또는 Route Reflector
- 경로 고르기: AS_PATH 짧게 / LOCAL_PREF 높게(나가는 길) / MED 낮게(들어오는 길)

## 증상별

| 증상 | 의심 |
|---|---|
| 이웃이 Idle · Active | IP 도달 불가, AS 번호 오류, TCP 179 차단 (<mark>Active ≠ 잘 됨</mark>) |
| network 넣었는데 광고 안 됨 | 똑같은 경로가 라우팅 테이블에 없음 |
| ping이 한 방향만 | 돌아오는 경로 없음 |

## 설계

- Access – Distribution – Core 3계층 (작으면 Collapsed Core)
- <mark>이중화는 선 개수가 아니라 독립성 + 실제 전환 테스트</mark>로 판단
- 고장이 번지는 범위를 작게, 문서는 꼼꼼히 → 클라우드의 AZ 분산이랑 같은 생각
