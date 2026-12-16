# 네트워크 보안 6장 — Wireshark · tcpdump 패킷 분석

## 핵심

- 패킷 = 실제로 지나간 것. 단, <mark>캡처한 지점을 지난 것만</mark> 보이고 암호화된 내용은 못 봄
- 캡처 전에 <mark>승인 받고 필요한 만큼만</mark>. PCAP 파일은 민감정보
- 읽는 순서: Ethernet(MAC) → IP(TTL) → TCP/UDP(포트) → 앱

## 필터 두 종류 ⭐

- **Capture Filter**(BPF) = 저장하기 **전**에 거름 (`host 10.0.0.1`)
- **Display Filter** = 저장한 **뒤**에 골라 봄 (`ip.addr == 10.0.0.1`)

## TCP에서 꼭 알 것

- 연결: SYN → SYN-ACK → ACK
- <mark>닫힌 포트 = RST가 바로 옴 / DROP = 응답 없음(재전송 후 타임아웃) / REJECT = ICMP 거절이 바로 옴</mark>
- CLOSE-WAIT가 쌓이면 앱 버그, TIME-WAIT는 정상
- TTL로 OS 추정 가능 (리눅스 64, 윈도우 128)

## 그 외

- DNS NXDOMAIN 급증은 주의 신호
- <mark>HTTP 404는 연결은 성공한 것</mark> (앱 오류)
- TLS 1.3은 인증서까지 암호화, 그래도 SNI·IP·크기는 보임
- 평소 모습(Baseline) 없이 "이상하다" 판단 금지
- tcpdump 자주 쓰는 옵션: `-nn` `-i` `-c` `-w` `-r`
