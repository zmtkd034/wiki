# 강의 2장 — 이더넷 스위칭과 VLAN

## 스위치가 하는 일

- <mark>보낸 쪽 MAC으로 배우고(학습), 받는 쪽 MAC으로 보낸다(전달)</mark>
- 모르는 주소나 브로드캐스트 → 같은 VLAN 안에만 뿌림(Flooding). 300초 안 쓰면 잊음
- 충돌 도메인은 포트마다, 브로드캐스트 도메인은 <mark>라우터 포트마다 / VLAN마다</mark>

## VLAN

- <mark>VLAN 1개 = 서브넷 1개 = 브로드캐스트 도메인 1개</mark>
- **Access** 포트 = VLAN 하나, 태그 없음 (PC 쪽)
- **Trunk** 포트 = VLAN 여러 개, 802.1Q 태그(4바이트) 붙임 (스위치끼리)
- **Native VLAN** = 트렁크에서 태그 없이 가는 VLAN. <mark>양쪽이 반드시 같아야 함</mark>
- 다른 VLAN끼리 통신하려면 라우터나 L3 스위치 필요 (Router-on-a-Stick / SVI)

## 보안 습관

- Native VLAN은 안 쓰는 VLAN으로, DTP(자동 트렁크) 끄고 직접 지정
- 안 쓰는 포트는 shutdown, 관리 VLAN 분리

## 프레임 · MTU

- 프레임 64~1518바이트 (태그 붙으면 1522)
- MTU 1500 = 프레임 안에 실리는 IP 패킷 크기 (프레임 크기랑 다른 말)

## 장애 확인 순서

링크 → 포트의 VLAN → VLAN 존재 여부 → 트렁크 → 허용 VLAN → Native → MAC 테이블
