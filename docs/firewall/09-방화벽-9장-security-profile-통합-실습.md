# 방화벽 9장 — Security Profile로 안까지 검사하기

> 허용한 통신 안에 악성코드나 공격이 섞여 있는지 검사하는 장이다.

> [!NOTE]
> **한눈에 보기**
> - 정책 = 통과 여부, 프로파일 = 내용 검사, 프로파일은 Allow 규칙에만
> - 테스트는 EICAR
> - AWS 기본 DNS는 방화벽을 안 거친다
> - 취약점 방어는 alert 먼저, 그 다음 차단

## 한눈에 보는 용어

**Security Profile** : 허용된 세션의 내용을 검사하는 설정 묶음

**URL Filtering** : 접속하는 사이트 주소(카테고리)로 막거나 경고

**Antivirus** : 오가는 파일에서 알려진 악성코드 찾기

**Anti-Spyware** : 감염된 PC가 공격자 서버(C2)와 통신하는 걸 찾기

**Vulnerability Protection** : 서버 취약점을 노리는 공격 막기 (IPS 역할)

**WildFire** : 처음 보는 파일을 클라우드 샌드박스에서 실행해보고 판정

**EICAR** : 백신 테스트용 무해한 문자열. 진짜 악성코드처럼 탐지됨

**DNS Sinkhole** : 악성 도메인을 물어보면 가짜 IP를 돌려줘서 감염 PC를 찾아내는 기법

**SNI** : HTTPS 접속 초반에 "어느 사이트로 가요"라고 평문으로 알려주는 부분

## 1. 정책과 프로파일은 하는 일이 다르다

보안 정책은 "통과시킬지"를 정하고, Security Profile은 "통과한 것 안에 나쁜 게 있는지"를 본다. 그래서 <mark>**프로파일은 허용(Allow) 규칙에만 붙일 수 있다.**</mark> 이미 막힌 통신은 볼 필요가 없으니까.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A(["📦 트래픽"]):::pc --> P{"🛡️ 보안 정책"}:::fw
    P -->|"차단"| TL("📝 Traffic Log"):::bad
    P -->|"허용"| PR("🔍 Security Profile<br/>URL·백신·스파이웨어·취약점"):::srv
    PR -->|"탐지"| TH("🚨 Threat Log"):::bad
    PR -->|"깨끗"| OK(["✅ 통과"]):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

로그도 따로다. <mark>**정책에서 막힌 건 Traffic Log에, 프로파일에서 탐지한 건 Threat Log에 남는다**</mark>.

<details>
<summary>📝 보충 설명 — C2 서버란</summary>

- **C2 (Command and Control)**: 공격자가 감염된 PC들에 명령을 내리는 서버
- 감염 PC는 주기적으로 C2에 접속해서 "할 일 있어요?" 하고 묻는다. 이 통신을 잡으면 감염 PC를 찾을 수 있다.
- 이때 C2 도메인을 DNS로 먼저 물어보는데, 이걸 이용한 게 DNS Sinkhole이다.

</details>

## 2. 실습에서 배운 것

- **URL Filtering**: block이나 alert로 설정한 것만 로그가 남는다. HTTPS는 복호화 안 하면 SNI로 도메인까지만 본다
- **Antivirus**: 진짜 악성코드 대신 EICAR 문자열로 테스트한다
- **DNS 테스트 함정**: <mark>**AWS 기본 DNS 서버로 물어보면 그 질의는 방화벽을 안 거친다.**</mark> 그래서 테스트할 땐 외부 DNS(8.8.8.8)를 직접 지정했다
- **Vulnerability Protection**: <mark>**처음부터 차단하지 말고 alert로 먼저 걸어서 정상 서비스가 걸리는지 본 다음**</mark> 차단(reset-both)으로 바꾼다
- <mark>**기본 프로파일은 건드리지 말고 복사해서 고친다**</mark>

## 3. 탐지가 없다고 고장은 아니다

아무것도 안 잡힐 때는 라이선스, 시그니처 업데이트, 트래픽이 실제로 방화벽을 지나는지, HTTPS라서 안 보이는 건 아닌지를 차례로 본다.

## 정리

- 정책 = 통과 여부, 프로파일 = 내용 검사, 프로파일은 Allow 규칙에만
- 테스트는 EICAR
- AWS 기본 DNS는 방화벽을 안 거친다
- 취약점 방어는 alert 먼저, 그 다음 차단
