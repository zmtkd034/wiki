# 네트워크 보안 6장 — Wireshark와 tcpdump 패킷 분석

> 네트워크에서 실제로 무엇이 오갔는지 직접 보는 법을 배운다.

## 한눈에 보는 용어

**패킷 캡처** : 네트워크를 지나가는 패킷을 그대로 저장하는 것

**tcpdump** : 리눅스 명령줄 캡처 도구

**Wireshark** : 화면으로 패킷을 보는 분석 도구

**PCAP** : 캡처한 패킷을 저장한 파일

**Capture Filter** : 저장하기 전에 걸러서 필요한 것만 저장 (BPF 문법)

**Display Filter** : 저장한 것 중에서 보고 싶은 것만 화면에 표시 (Wireshark 문법)

**3-way Handshake** : TCP 연결 시작 과정. SYN → SYN-ACK → ACK

**RST** : 연결을 바로 끊는 TCP 신호

## 1. 패킷은 "실제로 지나간 것"이다

설정이나 로그는 "그랬을 것"이지만 패킷은 실제 증거다. 다만 <mark>**캡처한 위치를 지나간 것만 보이고, 암호화된 내용은 안 보인다.**</mark> NAT나 VPN 안쪽과 바깥쪽에서 캡처하면 주소가 다르게 보인다.

<mark>**캡처는 승인받고, 필요한 만큼만 한다**</mark>. <mark>**PCAP에는 개인정보가 들어 있을 수 있어서 공개하면 안 된다**</mark>.

## 2. 패킷 읽는 순서

바깥부터 안으로: 이더넷(MAC 주소) → IP(출발지·목적지 IP, TTL) → TCP/UDP(포트) → 애플리케이션(HTTP, DNS)

<details>
<summary>📝 보충 설명 — 두 가지 필터 차이</summary>

- **Capture Filter**: 저장 전에 거름. 예) `host 10.0.0.5`, `port 80`. 안 맞으면 아예 저장 안 됨
- **Display Filter**: 저장 후 화면에서 거름. 예) `ip.addr == 10.0.0.5`, `tcp.port == 80`, `dns`
- 문법이 서로 다르다. 헷갈리기 쉽다

</details>

## 3. TCP 연결 보기

연결은 SYN → SYN-ACK → ACK 세 번으로 시작한다. 여기서 응답 모양으로 원인을 알 수 있다.

- 포트가 닫혀 있으면: 바로 **RST**가 온다
- 방화벽이 조용히 버리면(DROP): 응답이 없어서 SYN을 계속 다시 보내다 시간 초과
- 방화벽이 거부하면(REJECT): 바로 ICMP 도달 불가 메시지

<mark>**바로 실패하면 닫힌 포트나 REJECT, 한참 기다리다 실패하면 DROP**</mark>이다.

<details>
<summary>📝 보충 설명 — 자주 보는 값</summary>

- **TTL**: 패킷이 거칠 수 있는 남은 횟수. 리눅스는 64, 윈도우는 128에서 시작해서 라우터를 지날 때마다 1씩 줄어든다
- **프로토콜 번호**: 1 = ICMP, 6 = TCP, 17 = UDP, 50 = ESP
- **ICMP**: 8/0 = ping 요청/응답, 3/3 = 포트 도달 불가, 11 = TTL 만료
- **TIME-WAIT**: 먼저 끊은 쪽에 잠깐 남는 정상 상태 / <mark>**CLOSE-WAIT가 쌓이면 앱이 연결을 안 닫는 버그**</mark>

</details>

## 4. 암호화되면 뭐가 보이나

HTTP는 내용이 다 보인다(Follow TCP Stream). HTTPS(TLS 1.3)는 내용과 인증서까지 암호화되지만 IP, 포트, 접속 도메인(SNI), 크기, 시간 간격은 보인다.

## 정리

- 캡처 위치를 지나간 것만, 암호화된 건 안 보인다
- Capture Filter는 저장 전, Display Filter는 저장 후
- 닫힌 포트 = RST, DROP = 시간 초과, REJECT = ICMP
- PCAP은 민감 정보
