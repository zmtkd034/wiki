# 네트워크 보안 10장 — NAT · PAT와 경계 네트워크

## 핵심

- 사설 IP는 인터넷에 직접 못 나감 → 경계에서 NAT
- **NAT** = IP 변환 / **PAT** = IP + 포트 변환 (여러 PC가 공인 IP 하나 공유)
- Inside / Outside는 관리자가 지정 (빠지면 변환 안 됨)
- 주소 이름: Inside Local(내 실제 IP) / <mark>Inside Global(밖에서 보이는 내 IP)</mark>
- Static PAT = 포트 포워딩 / DNAT = Docker `-p`가 하는 것

## 오해하기 쉬운 것 ⭐

- <mark>NAT는 방화벽이 아니다</mark>. 포트 포워딩은 오히려 외부 연결을 들여보냄 → ACL·방화벽은 따로
- NAT는 라우팅도 아니다 → <mark>돌아오는 경로</mark> 필요
- NAT용 ACL에서 permit = "변환할 대상" (인터페이스 ACL의 permit과 뜻이 다름)
- VPN 트래픽은 NAT에서 빼야 함 (NAT 예외)

## 장애 볼 때

변환 테이블에 항목이 <mark>없으면 앞쪽(게이트웨이·inside/outside·ACL) 문제</mark>, <mark>있는데 응답이 없으면 뒤쪽(외부·반환 경로) 문제</mark>

## 그 외

- 앱 로그엔 NAT 후 주소만 남음 → 장비 간 시간(NTP)을 맞춰야 추적 가능
- IPv6는 NAT가 줄어도 방화벽·ACL은 여전히 필요
