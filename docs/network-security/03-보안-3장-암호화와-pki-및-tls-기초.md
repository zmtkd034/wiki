# 네트워크 보안 3장 — 암호화, PKI, TLS

> HTTPS 자물쇠가 실제로 어떻게 동작하는지 이해하는 장이다.

> [!NOTE]
> **한눈에 보기**
> - 인코딩은 보안이 아니다
> - 키 교환은 비대칭, 데이터는 대칭
> - 인증서 = 공개키 + 신원 + CA 서명, 개인키는 없다
> - 개인키는 600 권한, 커밋 금지, 유출 시 폐기

## 한눈에 보는 용어

**인코딩** : 형식만 바꾸는 것 (Base64). 누구나 되돌릴 수 있어서 보안이 아님

**암호화** : 키가 있어야 풀 수 있게 바꾸는 것. 기밀성

**해시** : 어떤 데이터든 고정 길이 값으로 바꾸는 것. 되돌릴 수 없음. 무결성 확인용

**대칭키** : 암호화와 복호화에 같은 키를 씀 (AES). 빠르지만 키를 어떻게 나눌지가 문제

**비대칭키** : 공개키와 개인키 한 쌍 (RSA, ECC). 느리지만 키 교환과 서명에 씀

**전자서명** : 개인키로 서명하고 공개키로 확인. 누가 보냈는지, 안 바뀌었는지 증명

**인증서** : 공개키 + 주인 정보 + 인증기관(CA)의 서명

**PKI** : 인증서를 발급·검증·폐기하는 신뢰 체계 전체

**TLS** : 인터넷 통신을 암호화하는 프로토콜. HTTPS의 S

## 1. 인코딩, 암호화, 해시는 다르다

처음엔 Base64로 바꾸면 암호화된 줄 알았다. <mark>**인코딩은 형식만 바꾼 거라 누구나 되돌릴 수 있다.**</mark> 암호화는 키가 있어야 풀리고, 해시는 아예 되돌릴 수 없다.

<details>
<summary>📝 보충 설명 — 비밀번호는 어떻게 저장하나</summary>

- 비밀번호는 암호화가 아니라 **해시**로 저장한다. 서버도 원래 비밀번호를 알 필요가 없으니까
- 그냥 해시(SHA-256)는 빨라서 무차별 대입에 약하다. <mark>**일부러 느린 Argon2, bcrypt, scrypt, PBKDF2를 쓰고**</mark>
- 사람마다 다른 랜덤값(**Salt**)을 섞어서, 같은 비밀번호라도 저장값이 다르게 한다

</details>

## 2. 대칭키와 비대칭키를 같이 쓴다

대칭키는 빠르지만 상대에게 키를 안전하게 전달하기 어렵다. 비대칭키는 공개키를 그냥 공개해도 되지만 느리다. 그래서 TLS는 <mark>**비대칭키로 안전하게 키를 만들고, 실제 데이터는 대칭키로 암호화**</mark>한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🔑 비대칭키<br/>안전하게 키 만들기"):::fw --> B("🗝️ 같은 대칭키 생성"):::srv --> C("📦 대칭키로 데이터 암호화<br/>빠름"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — HMAC과 전자서명 차이</summary>

- **HMAC**: 해시 + 서로 공유한 비밀키. 안 바뀌었는지와 우리끼리 보낸 건지 확인. 키를 둘 다 가지고 있어서 "누가 보냈는지"를 제3자에게 증명은 못 함
- **전자서명**: 내 개인키로 서명. 나만 개인키를 가지니까 내가 보냈다는 걸 부인 못 함(부인방지)
- 둘 다 내용을 숨기지는 않는다(기밀성 X)

</details>

## 3. 인증서와 신뢰 체인

인증서는 "이 공개키는 이 도메인 거다"라고 인증기관이 서명해준 신분증이다. 인증서에는 개인키가 없다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    S("📜 서버 인증서<br/>example.com"):::pc -->|"서명 확인"| I("📜 중간 인증서"):::srv -->|"서명 확인"| R("🏛️ 루트 인증서<br/>내 PC에 원래 있음"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

브라우저는 서버 인증서 → 중간 인증서 → 루트 인증서 순서로 서명을 따라 올라가서, 루트가 내 컴퓨터에 원래 들어 있는 믿을 만한 인증서면 통과시킨다. <mark>**서버가 중간 인증서를 안 보내주는 게 흔한 오류다**</mark>.

<details>
<summary>📝 보충 설명 — 인증서에서 이름 확인, 폐기</summary>

- 도메인 이름은 인증서의 **SAN** 항목으로 확인한다
- 개인키가 유출되면 인증서를 **폐기**한다. 폐기 목록(CRL)이나 실시간 조회(OCSP)로 확인
- 요즘은 인증서 수명이 점점 짧아져서 ACME(Let's Encrypt 같은) 자동 갱신이 필수다

</details>

## 4. TLS 1.3 접속 과정

1. 클라이언트: "이 사이트(SNI) 접속할게요, 내 키 조각은 이거예요"
2. 서버: 자기 키 조각 + 인증서 + 서명
3. 서로 키 조각으로 같은 대칭키를 만들고, 그 뒤는 암호화 통신

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','actorBkg':'#E8F4FD','actorBorder':'#8EC5E8','actorTextColor':'#2F4858','actorLineColor':'#B8A9C9','signalColor':'#9A8FB0','signalTextColor':'#9C88C2','noteBkgColor':'#FFF4E6','noteBorderColor':'#F4C38A','noteTextColor':'#5B4636','sequenceNumberColor':'#FFFFFF'},'sequence':{'mirrorActors':false,'actorMargin':70}}}%%
sequenceDiagram
    autonumber
    participant C as 💻 브라우저
    participant S as 🖥️ 서버
    C->>S: ClientHello (SNI + 내 키 조각)
    S->>C: ServerHello (서버 키 조각) + 인증서 + 서명
    Note over C,S: 둘 다 같은 대칭키를 계산
    C->>S: 🔒 암호화된 요청
    S-->>C: 🔒 암호화된 응답
```

TLS 1.3은 접속마다 새 키를 만들어서, 나중에 서버 개인키가 털려도 예전 통신은 못 푼다(Forward Secrecy).

## 5. TLS가 못 하는 것

TLS를 써도 IP, 포트, 접속하는 도메인(SNI)은 보인다. 그리고 <mark>**계정 탈취, 앱 취약점, 악성코드는 막지 못한다**</mark>. 테스트할 때 <mark>**`curl -k`(인증서 검사 무시)는 운영에서 쓰면 안 된다**</mark>.

## 정리

- 인코딩은 보안이 아니다
- 키 교환은 비대칭, 데이터는 대칭
- 인증서 = 공개키 + 신원 + CA 서명, 개인키는 없다
- 개인키는 600 권한, 커밋 금지, 유출 시 폐기
