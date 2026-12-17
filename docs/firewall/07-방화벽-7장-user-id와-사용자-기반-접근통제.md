# 방화벽 7장 — User-ID로 사람 기준으로 막기

> IP 주소 대신 "누가" 쓰는지로 규칙을 만드는 장이다.

> [!NOTE]
> **한눈에 보기**
> - IP는 사람이 아니다
> - User-ID는 인증이 아니라 이미 인증된 결과를 가져오는 것
> - 사용자 Zone에만 켠다
> - 앞에서 NAT하면 구분 불가

## 한눈에 보는 용어

**User-ID** : 어떤 IP를 지금 누가 쓰고 있는지 연결해서 알아내는 기능

**IP-사용자 매핑** : "192.168.10.10 = alice" 같은 연결 정보

**AD (Active Directory)** : 회사에서 직원 계정과 로그인을 관리하는 MS 서비스

**LDAP** : 사용자·그룹 정보를 조회하는 방식. 방화벽은 이걸로 "alice는 영업팀"을 알아냄

**DHCP** : PC에 IP를 자동으로 나눠주는 기능. 그래서 같은 PC라도 IP가 바뀔 수 있음

**unknown 사용자** : IP에 사용자 정보가 안 붙은 상태

## 1. 왜 IP로는 부족한가

<mark>**IP 주소는 위치일 뿐, 사람이 아니다.**</mark> DHCP 때문에 IP는 계속 바뀌고, 자리를 옮기면 IP도 바뀌고, 여러 사람이 한 PC를 같이 쓰기도 한다. "192.168.10.10은 막아라"로는 "인턴은 막아라"를 정확히 할 수 없다.

## 2. User-ID는 인증이 아니다

처음엔 User-ID가 방화벽에서 로그인시키는 기능인 줄 알았다. 실제로는 **이미 다른 곳(AD 로그인, VPN, 웹 포털 등)에서 로그인한 결과를 가져와서** <mark>**IP와 사람을 연결하는 기능**</mark>이다. 방화벽이 직접 비밀번호를 확인하는 게 아니다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🔑 AD·VPN 로그인<br/>인증은 여기서"):::pc --> B("📋 IP ↔ 사용자 매핑"):::srv --> C("🛡️ 방화벽 User-ID"):::fw --> D("👥 LDAP 그룹 확인"):::srv --> E("📝 정책·로그에 이름"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

흐름: 출발지 IP를 본다 → 그 IP를 쓰는 사용자를 찾는다 → LDAP으로 그 사람 그룹을 찾는다 → 정책과 로그에 이름이 나온다

<details>
<summary>📝 보충 설명 — 인증과 식별</summary>

- **인증(Authentication)**: 진짜 그 사람이 맞는지 확인 (비밀번호, OTP)
- **식별(Identification)**: 지금 이 트래픽이 누구 것인지 알아내는 것
- User-ID는 식별이다. 인증은 AD 같은 다른 시스템이 한다.

</details>

## 3. 설정할 때 주의할 것

- User Identification은 <mark>**사용자 PC가 있는 Zone에만 켠다.**</mark> 인터넷 쪽에 켜면 바깥 IP까지 조회하려 해서 낭비고 위험하다
- 이름 형식을 맞춘다. lab\alice와 alice@lab.local은 다르게 인식될 수 있다
- <mark>**방화벽 앞에서 NAT가 일어나면 여러 사람이 한 IP로 보여서 구분이 안 된다**</mark>
- 로그아웃이 제대로 안 잡히면, DHCP로 같은 IP를 받은 다음 사람이 이전 사람 이름으로 기록될 수 있다
- unknown 사용자를 한 번에 다 막으면 프린터·서버까지 막힌다. 단계적으로

## 4. 개인정보 주의

로그에 사람 이름이 남는다. <mark>**이것도 개인정보라서 보관 기간과 열람 권한을 관리해야 한다**</mark>.

## 정리

- IP는 사람이 아니다
- User-ID는 인증이 아니라 이미 인증된 결과를 가져오는 것
- 사용자 Zone에만 켠다
- 앞에서 NAT하면 구분 불가
