# 네트워크 보안 10장 — NAT/PAT와 경계 네트워크

> 사설 주소를 인터넷 주소로 바꾸는 NAT를 Cisco 라우터로 해보는 장이다. (방화벽 5장에서 Palo Alto로 다시 함)

> [!NOTE]
> **한눈에 보기**
> - PAT = 여러 PC가 공인 IP 하나 공유, 포트로 구분
> - NAT는 방화벽이 아니다
> - NAT ACL의 permit = 변환 대상
> - 확인은 Translation Table + 카운터 + 양쪽 캡처

## 한눈에 보는 용어

**사설 IP** : 내부에서만 쓰는 주소. 10.x, 172.16~31.x, 192.168.x

**NAT** : IP 주소를 바꿔주는 것

**PAT** : IP와 포트까지 바꿔서 여러 PC가 공인 IP 하나를 같이 쓰는 것 (Cisco에서 overload)

**Static NAT** : 내부 주소 하나와 공인 주소 하나를 1:1로 고정

**Port Forwarding (Static PAT)** : 공인 IP의 특정 포트로 오면 내부 서버로 보내주는 것

**Inside / Outside** : 라우터에서 내부 쪽, 외부 쪽으로 지정한 인터페이스

**Translation Table** : 누구를 무엇으로 바꿨는지 적어둔 표. 응답을 되돌릴 때 씀

## 1. NAT는 어떻게 동작하나

내부 PC(192.168.1.10)가 인터넷에 요청하면, 라우터가 출발지를 자기 공인 IP로 바꾸고 그 기록을 Translation Table에 적는다. 응답이 오면 표를 보고 원래 PC 주소로 되돌려준다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant P as 💻 PC
    participant R as 🔄 라우터
    participant S as 🌐 웹서버
    P->>R: 출발지 192.168.1.10:5000
    Note over R: 공인 IP로 바꾸고<br/>Translation Table에 기록
    R->>S: 출발지 203.0.113.1:5000
    S-->>R: 목적지 203.0.113.1:5000
    Note over R: 표를 보고 원래 주소로
    R-->>P: 목적지 192.168.1.10:5000
```

<mark>**Inside, Outside 지정을 빼먹으면 변환이 안 된다**</mark>.

<details>
<summary>📝 보충 설명 — Cisco NAT 주소 용어 4가지</summary>

- **Inside Local**: 내 실제 주소 (192.168.1.10)
- **Inside Global**: 밖에서 보이는 내 주소 (공인 IP)
- **Outside Global**: 상대의 실제 주소
- **Outside Local**: 안에서 보이는 상대 주소 (보통 Outside Global과 같음)
- "누구 주소를 어디서 본 거냐"로 기억한다

</details>

## 2. NAT는 방화벽이 아니다

이 장에서 제일 중요한 말이다. Port Forwarding은 오히려 외부 연결을 안으로 들여보내고, 내부 PC가 악성 사이트에 접속하는 것도 못 막는다. <mark>**NAT는 주소만 바꿀 뿐이라 ACL이나 방화벽이 따로 있어야 한다.**</mark>

## 3. 헷갈리는 것들

- <mark>**NAT용 ACL에서 permit은 "변환 대상", deny는 "변환 안 함"이라는 뜻이다**</mark>. 인터페이스에 거는 ACL의 허용/차단과 의미가 다르다
- <mark>**VPN 트래픽은 NAT에서 빼줘야 한다(NAT 예외)**</mark>
- 외부에서 들어오는 ACL은 NAT보다 먼저 검사돼서, 목적지를 공인 주소로 써야 한다
- 돌아오는 경로가 없거나 비대칭이면 되돌리기가 실패한다

<details>
<summary>📝 보충 설명 — 안 될 때 보는 순서</summary>

게이트웨이 설정 → Inside/Outside 지정 → NAT ACL → Translation Table → 외부(ACL, 서버가 포트를 듣는지, 돌아오는 경로)

- Translation Table에 항목이 아예 없으면 앞쪽 문제
- 항목은 있는데 응답이 없으면 뒤쪽 문제

</details>

## 정리

- PAT = 여러 PC가 공인 IP 하나 공유, 포트로 구분
- NAT는 방화벽이 아니다
- NAT ACL의 permit = 변환 대상
- 확인은 Translation Table + 카운터 + 양쪽 캡처
