# 방화벽 2장 — GNS3에 Palo Alto VM 올리기

## 핵심

- 구조: Windows → VMware → GNS3 VM → PA-VM. 안 켜지면 GNS3 VM·중첩 가상화부터 확인
- 자원: 4 vCPU · 10GB 메모리 · NIC 4개
- <mark>Adapter 0 = 관리 포트</mark>, 1 = Untrust, 2 = Trust, 3 = DMZ → 실제로 맞는지 확인
- 관리망은 Host-Only(DHCP 끔)로. Bridged는 X

## 실습에서 배운 것

- 켜졌다 ≠ 로그인 됨 ≠ Web UI 됨 ≠ Commit 됨 ≠ 통신 됨 → <mark>단계마다 따로 확인</mark>
- 초기 계정 admin/admin은 <mark>바로 변경</mark>
- 관리 IP는 콘솔에서 바꾸기 (바꾸는 순간 원격 세션이 끊김)
- 시간대 Asia/Seoul + NTP → 로그 시간이 맞아야 분석 가능
- <mark>Commit 성공 ≠ 통신 성공</mark>
- commit(적용) ≠ save(내부 저장) ≠ export(내 PC 백업)
