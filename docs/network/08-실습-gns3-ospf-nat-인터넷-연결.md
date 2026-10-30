# 🧪 [실습] GNS3로 OSPF + NAT 구성해서 내부 PC를 인터넷(1.1.1.1)에 연결하기

> GNS3에서 직접 해 본 실습을 **패킷 하나를 따라가는 방식**으로 정리한 노트입니다. "ping이 안 간다 → 어디서 막혔나 → 무엇을 고쳤나"를 실제 겪은 순서대로 적었습니다. 라우팅 기초는 [13-cidr-arp-스위치와-라우터-패킷-흐름.md](./13-cidr-arp-스위치와-라우터-패킷-흐름.md), OSPF는 [14-강의-5장-ospf-동적-라우팅.md](./14-강의-5장-ospf-동적-라우팅.md)를 함께 보세요.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-10-30 |
| 🗂️ 분류 | Network |
| 🛠️ 사용 기술 | GNS3 · Cisco IOS (c3600) · VPCS · NAT 노드 · Cloud(VMware VMnet) · OSPF · default-information originate · NAT/PAT (overload) · ACL · trace · Ubuntu netplan |
| ✍️ 한 줄 요약 | 사설 IP를 쓰는 PC가 인터넷에 나가려면 **① 게이트웨이 ② 모든 라우터의 기본 경로 ③ 출구 라우터의 NAT ④ 돌아오는 경로** 4가지가 다 있어야 한다 |
| ✅ 결과 | PC2 → 1.1.1.1 ping 성공 (PC2 IP 설정 + R3 `default-information originate`로 해결) / Ubuntu 서버(192.168.30.200)는 진행 중 |
| 🔗 함께 보기 | [07-실습-gns3-ospf-ebgp-ibgp.md](./07-실습-gns3-ospf-ebgp-ibgp.md) · [17-실습-트러블슈팅-모음.md](./17-실습-트러블슈팅-모음.md) |

---

## 🧭 처음 읽는다면 (비전공자 가이드)

**인터넷 = 공용 도로, 사설 IP = 아파트 동호수**라고 생각하자.

| 네트워크 단어 | 비유 | 이 실습에서 |
|---|---|---|
| 사설 IP (192.168.x.x, 172.16.x.x, 10.x.x.x) | 아파트 안 동호수 — 단지 밖에선 의미 없음 | PC2 192.168.20.30 |
| 게이트웨이 | 아파트 정문 | PC2 → R1 (192.168.20.253) |
| 기본 경로 (0.0.0.0/0) | "모르는 주소는 일단 정문 쪽으로" 표지판 | R1, R2가 R3 방향으로 |
| NAT | 경비실이 택배 보낸 사람을 **아파트 대표 주소로 바꿔 적고 장부에 기록** | R3 |
| NAT 변환 표 | 경비실 장부 — 답장이 오면 장부 보고 원래 집으로 | `show ip nat translations` |

**🟢 1회독:** 1 → 2 → 3 → 4 → 6 → 8 → 10
**🔬 2회독:** 5 · 7 · 9(문제)

---

## 🎯 학습 목표 체크리스트

- [ ] 인터넷 통신에 필요한 4가지(게이트웨이 · 기본 경로 · NAT · 복귀 경로)를 말할 수 있다
- [ ] `trace` 결과를 보고 어느 장비에서 막혔는지 찾을 수 있다
- [ ] `host not reachable` 과 `Destination host unreachable` 의 차이를 안다
- [ ] `default-information originate` 가 무엇을 해 주는지 설명할 수 있다
- [ ] NAT inside / outside를 어느 인터페이스에 붙이는지 안다 (**s1/1에도 inside!**)

---

## 🟢 1. 토폴로지

```
 [Kali 192.168.20.100]                                                      NAT1 (실제 인터넷 출구)
   Cloud1(VMnet2)                                                              │ nat0
        │                                                                      │ f0/1 (DHCP로 IP 받음, NAT outside)
     Switch2 ── PC2 192.168.20.30                                              │
        │ f0/0 .253                                                            │
       R1 ──s1/0── 10.1.12.0/24 ──s1/0── R2 ──s1/1── 10.1.23.0/24 ──s1/1── R3
        .1                        .2      │ f0/0 .253          .2       .3     │ f0/0 .254
                                          │                                    │
                                   Cloud2(VMnet3)                           Switch1 ── PC1 172.16.3.30
                                 [Ubuntu 192.168.30.200]                       └── Firefox 컨테이너
```

| 장비 | 인터페이스 | IP | 비고 |
|---|---|---|---|
| R1 | s1/0 / f0/0 | 10.1.12.1 / **192.168.20.253** | PC2·Kali의 게이트웨이 |
| R2 | s1/0 / s1/1 / f0/0 | 10.1.12.2 / 10.1.23.2 / **192.168.30.253** | Ubuntu의 게이트웨이 |
| R3 | s1/1 / f0/0 / f0/1 | 10.1.23.3 / **172.16.3.254** / DHCP | 인터넷 출구 + NAT |
| PC2 | e0 | 192.168.20.30 /24, GW 192.168.20.253 | VPCS |
| PC1 | e0 | 172.16.3.30 /24, GW 172.16.3.254 | VPCS |

> ⚠️ R1 f0/0은 **.253** 이다 (.254 아님). 게이트웨이는 "아마 이거겠지"로 넣지 말고 라우터에서 `show ip int brief`로 **확인하고** 넣는다. 실제로 이걸 확인하고서 해결됐다.

---

## 🟢 2. 인터넷에 나가려면 필요한 4가지 ⭐

| # | 필요한 것 | 어디에 | 없으면 나오는 증상 |
|---|---|---|---|
| ① | **IP + 게이트웨이** | PC | PC에서 `host (1.1.1.1) not reachable` (PC를 떠나지도 못함) |
| ② | **기본 경로 0.0.0.0/0** | 지나가는 모든 라우터 | 그 라우터가 `Destination host unreachable` 을 돌려보냄 |
| ③ | **NAT** (inside/outside + ACL + overload) | 출구 라우터 R3 | R3까지는 가는데 인터넷에서 응답이 없음 (사설 IP는 인터넷에서 못 돌아옴) |
| ④ | **돌아오는 경로** (192.168.20.0 등) | R3, R2 | 응답이 R3까지 왔다가 PC로 못 감 |

이번 실습에서 실제로 막혔던 곳은 **①과 ②** 였다.

---

## 🟢 3. 실제로 고친 순서 (PC2 → 1.1.1.1)

### 3-1. 증상 ① — PC2에 IP가 없었다

```
PC2> trace 1.1.1.1
host (1.1.1.1) not reachable

PC2> show ip
IP/MASK  : 0.0.0.0/0
GATEWAY  : 0.0.0.0
```

`not reachable` = **패킷이 PC를 떠나지도 못함.** 게이트웨이가 없으니 보낼 곳이 없다.

```
R1# show ip int brief          ← 먼저 게이트웨이 주소 확인 → f0/0 = 192.168.20.253
PC2> ip 192.168.20.30 255.255.255.0 192.168.20.253
PC2> save
PC2> ping 192.168.20.253       ← 게이트웨이까지 OK
```

> ⚠️ VPCS는 **여러 줄을 한 번에 붙여넣으면 명령이 붙어버린다** (`saveping ...` → Bad command). 한 줄씩 입력.

### 3-2. 증상 ② — R1에 기본 경로가 없었다

```
PC2> trace 1.1.1.1
 1   192.168.20.253   15 ms
 2  *192.168.20.253   (ICMP type:3, code:1, Destination host unreachable)
```

**R1이 직접** "그 주소 모름"을 돌려보냈다. R1에서 확인:

```
R1# show ip route
Gateway of last resort is not set        ← 기본 경로 없음
O  172.16.3.0 via 10.1.12.2               ← 경로 앞 O = OSPF 쓰는 중
O  10.1.23.0 via 10.1.12.2
```

OSPF를 쓰고 있으니 R1, R2에 정적 경로를 하나씩 넣는 대신 **출구 라우터 R3가 OSPF로 기본 경로를 뿌리게** 했다.

```
R3)
router ospf 1
 default-information originate
```

결과 (R1):

```
Gateway of last resort is 10.1.12.2 to network 0.0.0.0
O*E2  0.0.0.0/0 [110/1] via 10.1.12.2, Serial1/0
```

| 기호 | 뜻 |
|---|---|
| `O` | OSPF로 배움 |
| `*` | 기본 경로 후보 (candidate default) |
| `E2` | OSPF 밖에서 들어온 외부 경로, 타입 2 (거리 따라 비용이 안 늘어남 → 그래서 [110/1]) |

→ PC2에서 `ping 1.1.1.1` **성공** 🎉

### 3-3. 🔬 `default-information originate` 조건

R3 **자신이 먼저 기본 경로를 갖고 있어야** 광고한다. R3 f0/1을 `ip address dhcp`로 설정하면 NAT1에서 IP와 함께 기본 경로(S*)도 받아온다. 기본 경로가 없어도 무조건 뿌리려면 `default-information originate always` (실무에선 비추천 — 출구가 죽어도 계속 끌어당김).

---

## 🔬 4. R3 NAT 설정 (기준 설정)

```
R3)
interface f0/1
 ip address dhcp
 ip nat outside
 no shutdown
interface f0/0
 ip nat inside
interface s1/1
 ip nat inside                     ← R1·R2 쪽 사설망은 여기로 들어온다!
exit
access-list 1 permit 192.168.20.0 0.0.0.255
access-list 1 permit 192.168.30.0 0.0.0.255
access-list 1 permit 172.16.3.0 0.0.0.255
ip nat inside source list 1 interface f0/1 overload
```

| 줄 | 뜻 | 자주 하는 실수 |
|---|---|---|
| `ip nat outside` | 인터넷 쪽 | — |
| `ip nat inside` | 사설망이 **들어오는** 쪽 | f0/0에만 넣고 **s1/1을 빼먹음** → PC1만 되고 PC2는 안 됨 |
| `access-list 1` | 변환해 줄 출발지 목록 | 새 대역(192.168.30.0) 추가를 잊음 |
| `overload` | 여러 PC가 **f0/1 주소 하나**를 포트 번호로 나눠 씀 (PAT) | 빼면 주소 1개로 1대만 |

> 📝 실습 후 채우기: 내 R3 실제 설정 (`show run \| section nat` / `show access-lists`) 

---

## 🟢 5. 패킷 따라가기 — PC2 ping 1.1.1.1

| 순서 | 위치 | 출발지 → 목적지 | 무슨 일 |
|---|---|---|---|
| 1 | PC2 | 192.168.20.30 → 1.1.1.1 | 내 대역 아님 → 게이트웨이 R1에게 |
| 2 | R1 | (그대로) | `O*E2 0.0.0.0/0` → R2 |
| 3 | R2 | (그대로) | 기본 경로 → R3 |
| 4 | R3 | **R3 f0/1 주소** → 1.1.1.1 | s1/1(inside) → f0/1(outside): **출발지 변경 + 장부 기록** |
| 5 | 인터넷 | 1.1.1.1 → R3 f0/1 주소 | 응답은 출발지·목적지가 뒤집혀서 돌아옴 |
| 6 | R3 | 1.1.1.1 → **192.168.20.30** | 장부 보고 목적지 원상 복구, OSPF 경로로 R2에게 |
| 7 | R2 → R1 → PC2 | (그대로) | R1에서는 192.168.20.0이 직접 연결(C) → ARP로 PC2에게 |

👉 **주소가 바뀌는 곳은 R3 딱 한 곳.** 나머지 라우터는 목적지를 보고 길만 고른다.

---

## 🟢 6. 어디서 막혔는지 찾는 법

**PC에서 `trace` → 마지막으로 응답한 장비 바로 다음이 범인.**

| trace 결과 | 의심 |
|---|---|
| `host not reachable` | PC IP/게이트웨이 (`show ip`) |
| 1번 줄(R1)이 `Destination host unreachable` | R1 기본 경로 |
| R2에서 멈춤 | R2 기본 경로 |
| R3까지 가고 `* * *` | R3 NAT (inside/outside, ACL) 또는 R3의 복귀 경로 |

| 확인 명령 | 보는 것 |
|---|---|
| `show ip int brief` | IP, up/up |
| `show ip route` | `Gateway of last resort`, `O*E2` / `S*` |
| `show ip ospf neighbor` | FULL |
| `show ip nat translations` | ping 중에 변환 기록이 생기는지 |

> 🔬 **Wireshark로 NAT 눈으로 보기:** R3의 s1/1 링크와 f0/1 링크 선을 각각 우클릭 → Start capture. 같은 ping인데 s1/1에선 출발지 192.168.20.30, f0/1에선 R3 주소로 바뀌어 있다.

---

## 🛠️ 7. 진행 중 — Ubuntu 서버(192.168.30.200)가 1.1.1.1로 안 감

| 확인한 것 | 결과 |
|---|---|
| `ping 192.168.30.253` (R2) | ✅ 성공 |
| `ping 1.1.1.1` | ❌ `From 192.168.30.200 Destination Host Unreachable` (**서버 자신**이 보낸 오류 = 서버를 떠나지 못함) |
| netplan 파일 (`50-cloud-init.yaml`) | `via: "192.168.30.253"` 으로 맞게 적혀 있음 |
| `ip route` | ❌ `default via 192.168.30.2` ← **파일과 실제 경로가 다름** |

**남은 할 일**

```
sudo netplan apply                 # 파일 내용을 실제로 적용 (에러 메시지 확인)
ip route                           # default via 192.168.30.253 으로 바뀌었는지
grep -r "via" /etc/netplan /run/netplan /lib/netplan 2>/dev/null   # 다른 설정 파일이 있는지
```

라우터 쪽에도 필요:

```
R2)  router ospf 1
      network 192.168.30.0 0.0.0.255 area 0     ← R3가 192.168.30.0으로 응답을 돌려보낼 수 있게
R3)  access-list 1 permit 192.168.30.0 0.0.0.255  ← 새 대역도 NAT 대상에
```

> 💡 교훈: **설정 파일 ≠ 실제 상태.** 파일을 고쳤으면 적용(`netplan apply`)하고, 반드시 `ip route`로 실제 상태를 확인한다. 라우터도 마찬가지 — `show run`(설정)과 `show ip route`(실제)는 다를 수 있다.

---

## 🛠️ 8. 트러블슈팅

| 증상 | 원인 | 해결 |
|---|---|---|
| VPCS `host not reachable` | IP/게이트웨이 없음 | `ip <IP> <MASK> <GW>` → `save` |
| `ICMP type:3, code:1` from 라우터 | 그 라우터에 목적지 경로 없음 | 기본 경로 추가 / `default-information originate` |
| VPCS `Bad command: "saveping ..."` | 여러 줄 붙여넣기 | 한 줄씩 입력 |
| PC1은 인터넷 되는데 PC2는 안 됨 | R3 s1/1에 `ip nat inside` 없음 / ACL에 대역 없음 | 둘 다 추가 |
| 리눅스 `From <내IP> Destination Host Unreachable` | 기본 게이트웨이 잘못/없음 | `ip route` 확인 → netplan 수정 → `netplan apply` |
| netplan 고쳤는데 그대로 | 적용 안 함 / 다른 yaml 파일 | `netplan apply`, `grep -r via /etc/netplan` |

---

## 📝 9. 시험 대비 문제

**Q1.** 사설 IP를 쓰는 PC가 인터넷과 통신하려면 필요한 4가지는?
<details><summary>정답</summary>① PC의 IP·게이트웨이 ② 경로상 모든 라우터의 기본 경로 ③ 출구 라우터의 NAT ④ 응답이 돌아올 내부 경로.</details>

**Q2.** VPCS의 `host not reachable` 과 라우터가 보낸 `Destination host unreachable` 의 차이는?
<details><summary>정답</summary>앞은 PC가 패킷을 내보내지도 못한 것(게이트웨이 문제). 뒤는 패킷이 그 라우터까지 갔지만 라우터가 목적지 경로를 몰라 ICMP type 3로 돌려보낸 것.</details>

**Q3.** `O*E2 0.0.0.0/0` 에서 O, *, E2는 각각 무슨 뜻인가?
<details><summary>정답</summary>O = OSPF로 배움, * = 기본 경로 후보, E2 = OSPF 외부 경로 타입 2(내부 비용이 더해지지 않음).</details>

**Q4.** `default-information originate` 가 동작하지 않는 대표 원인은?
<details><summary>정답</summary>그 라우터 자신에게 기본 경로가 없음. (`always` 옵션을 쓰면 없어도 광고)</details>

**Q5.** R3의 f0/0에만 `ip nat inside` 를 넣었다. PC1과 PC2 중 누가 인터넷이 안 되나?
<details><summary>정답</summary>PC2. PC2의 패킷은 R2를 거쳐 s1/1로 들어오므로 s1/1에도 inside가 있어야 변환된다.</details>

**Q6.** `ip nat inside source list 1 interface f0/1 overload` 에서 overload를 빼면?
<details><summary>정답</summary>f0/1 주소 하나를 한 번에 한 내부 호스트만 쓸 수 있다. overload(PAT)는 포트 번호로 구분해 여러 호스트가 공유.</details>

**Q7.** NAT 장부에서 Inside local과 Inside global은 이 실습에서 각각 무엇인가?
<details><summary>정답</summary>Inside local = 192.168.20.30(PC2의 사설 주소), Inside global = R3 f0/1이 받은 주소(밖에서 보이는 주소).</details>

**Q8.** trace가 R3까지 응답하고 그 뒤로 `* * *` 이다. 의심할 곳 2가지는?
<details><summary>정답</summary>R3의 NAT 설정(inside/outside, ACL 대역) 또는 R3의 출구(f0/1 IP·기본 경로).</details>

**Q9.** 리눅스에서 `ip route` 는 `default via 192.168.30.2` 인데 netplan 파일엔 .253이 적혀 있다. 무엇을 의심하고 무엇을 하나?
<details><summary>정답</summary>파일이 적용되지 않았거나 다른 설정 파일이 덮어쓰고 있음. `netplan apply` 후 `ip route` 재확인, `grep -r via /etc/netplan`으로 다른 파일 검색.</details>

---

## ✅ 10. 한 장 요약

```
PC        : ip <IP> <MASK> <GW>   → save         (GW는 라우터에서 확인하고 넣기)
중간 라우터: 기본 경로 필요         → 출구에서 default-information originate 로 OSPF 배포
출구 라우터: nat outside(인터넷쪽) / nat inside(사설망이 들어오는 모든 쪽)
             access-list 로 대역 지정 → ip nat inside source list N interface <out> overload
복귀      : 내부 대역들이 OSPF에 들어가 있어야 응답이 돌아옴
찾기      : PC에서 trace → 마지막 응답 다음 장비 → show ip route / show ip nat translations
리눅스    : 설정 파일 고치면 apply → ip route 로 실제 확인
```

---

## 📝 실습 후 채우기

- PC2 → 1.1.1.1: ✅ 성공
- PC1 → 1.1.1.1: 
- Ubuntu → 1.1.1.1: 
- `show ip nat translations` 캡처 메모: 

## 경력기술서용 메모

GNS3 + VMware 연동 환경(실제 VM을 Cloud 노드로 연결)에서 OSPF 기반 사내망과 NAT/PAT 인터넷 출구를 구성하고, trace·라우팅 테이블 분석으로 게이트웨이 누락과 기본 경로 미배포 문제를 단계적으로 진단해 `default-information originate`로 해결함.
