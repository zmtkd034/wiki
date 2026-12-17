# 네트워크 보안 4장 — IPsec과 Site-to-Site VPN

> 본사와 지사(또는 회사와 AWS)를 인터넷 위의 암호화 터널로 연결하는 방법이다.

> [!NOTE]
> **한눈에 보기**
> - IKE(협상) → SA(약속) → ESP(암호화)
> - 방화벽: UDP 500, UDP 4500, 프로토콜 50
> - Traffic Selector는 거울 대칭
> - IP Forwarding, NAT 예외 확인

## 한눈에 보는 용어

**VPN** : 공용 인터넷 위에 암호화된 사설 통로를 만드는 것

**Site-to-Site VPN** : 두 네트워크의 게이트웨이끼리 터널을 만드는 방식. 직원 PC에는 프로그램이 필요 없음

**IPsec** : IP 계층에서 패킷을 암호화하는 표준. 앱을 안 고쳐도 모든 통신이 보호됨

**IKE** : 양쪽이 서로 인증하고 암호화 방식과 키를 협상하는 과정

**ESP** : 실제 데이터를 암호화하는 부분 (프로토콜 번호 50)

**SA** : 양쪽이 합의한 암호화 약속. 한 방향당 하나

**Tunnel 모드** : 원래 패킷을 통째로 암호화하고 새 헤더를 붙이는 방식

**NAT-T** : 중간에 NAT가 있을 때 ESP를 UDP 4500에 담아 보내는 방식

## 1. 어떻게 동작하나

1. **IKE**로 서로 인증하고 키를 만든다 (UDP 500)
2. 합의 결과로 **SA**가 생긴다
3. **ESP**로 실제 패킷을 암호화해서 보낸다

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🤝 IKE<br/>인증·키 협상<br/>UDP 500"):::srv --> B("📜 SA<br/>암호화 약속"):::pc --> C("🔒 ESP<br/>데이터 암호화<br/>프로토콜 50"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

Site-to-Site는 원래 패킷을 통째로 감싸는 Tunnel 모드를 쓴다. 헤더가 늘어나서 MTU 문제가 생길 수 있다.

<details>
<summary>📝 보충 설명 — 방화벽에서 열어야 할 것</summary>

- UDP 500 : IKE 협상
- UDP 4500 : NAT-T
- 프로토콜 50 : ESP
- ESP는 포트가 아니라 **프로토콜 번호**다. "50번 포트"라고 하면 틀린다
- AH(51)는 무결성만 있고 암호화가 없어서 잘 안 쓴다

</details>

## 2. 양쪽 설정이 거울처럼 맞아야 한다

어떤 대역끼리 터널로 보낼지(Traffic Selector)는 양쪽이 거울처럼 대칭이어야 한다. A는 "내 10.1.0.0 ↔ 상대 10.2.0.0", B는 "내 10.2.0.0 ↔ 상대 10.1.0.0". 안 맞으면 협상이 실패한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🛡️ 게이트웨이 A<br/>내 10.1.0.0 ↔ 상대 10.2.0.0"):::fw --- T(("🔒 터널")):::net --- B("🛡️ 게이트웨이 B<br/>내 10.2.0.0 ↔ 상대 10.1.0.0"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

## 3. 터널이 올라와도 통신이 안 되는 이유

실습에서 제일 많이 막힌 부분이다.
- 게이트웨이에서 <mark>**IP Forwarding을 안 켜면 터널이 정상이어도 PC끼리 통신이 안 된다**</mark>
- 인터넷용 NAT(MASQUERADE) 규칙이 VPN 트래픽까지 바꿔버리면 안 된다 → <mark>**VPN용 NAT 예외 규칙을 먼저 넣는다**</mark>

<details>
<summary>📝 보충 설명 — IP Forwarding이란</summary>

리눅스는 기본적으로 자기 앞으로 온 패킷만 받고, 다른 곳으로 가는 패킷을 대신 넘겨주지 않는다. 라우터나 VPN 게이트웨이 역할을 하려면 `net.ipv4.ip_forward=1`로 "남의 패킷도 넘겨줘"를 켜야 한다.

</details>

## 4. 잘 됐는지 확인하는 법

"연결됨(ESTABLISHED)"만 보고 끝내면 안 된다. <mark>**SA 카운터가 실제로 올라가는지**</mark>, 인터넷 구간에서 캡처하면 ESP(암호화)로 보이고 내부 구간에서는 평문으로 보이는지까지 확인한다.

안 될 때 순서: 인터페이스·주소 → 인터넷 연결 → IKE 포트 → IKE SA → Child SA → 라우팅·Forwarding → 방화벽·NAT → 카운터·캡처

<mark>**약한 암호화를 켜거나 방화벽을 꺼서 해결하면 안 된다**</mark>.

## 정리

- IKE(협상) → SA(약속) → ESP(암호화)
- 방화벽: UDP 500, UDP 4500, 프로토콜 50
- Traffic Selector는 거울 대칭
- IP Forwarding, NAT 예외 확인
