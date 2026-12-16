# 실습 — GNS3 OSPF + NAT로 인터넷 연결

> 내부 사설망 PC들이 OSPF와 NAT를 거쳐 인터넷에 나가게 만든 실습이다.

## 핵심 설정

| 장비 | 할 일 |
|---|---|
| PC | IP, 마스크, 게이트웨이 입력 후 저장 (게이트웨이는 라우터에서 확인하고) |
| 중간 라우터 | 기본 경로 필요 → 출구 라우터에서 default-information originate로 OSPF에 뿌려줌 |
| 출구 라우터 | 인터넷 쪽 nat outside, 내부 쪽 nat inside, ACL로 대역 지정 후 overload |

## 배운 것

- 출구 라우터에서 nat inside는 <mark>**사설망이 들어오는 모든 인터페이스**</mark>에 걸어야 한다. 하나 빠뜨리면 그쪽 PC만 인터넷이 안 된다
- <mark>**응답이 돌아오려면 내부 대역들이 OSPF에 다 들어가 있어야 한다**</mark>
- 원인 찾기: PC에서 traceroute → 마지막으로 응답한 장비의 다음 장비가 문제 → 거기서 `show ip route`, `show ip nat translations`
- 리눅스는 설정 파일을 고치면 적용(apply)하고 `ip route`로 실제 반영됐는지 확인

<details>
<summary>📝 보충 설명 — default-information originate</summary>

출구 라우터에만 인터넷으로 가는 기본 경로(0.0.0.0/0)가 있으면 내부 라우터들은 인터넷 가는 길을 모른다. 이 명령을 쓰면 출구 라우터가 OSPF로 "인터넷 가려면 나한테 와"라고 기본 경로를 뿌려준다. always 옵션은 자기한테 기본 경로가 없어도 뿌리니까 조심해야 한다.

</details>
