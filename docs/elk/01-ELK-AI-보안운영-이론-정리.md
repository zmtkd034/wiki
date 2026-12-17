# ELK와 AI로 보안 운영하기

> 흩어진 로그를 한 곳에 모아서(ELK), 공격을 찾고(KQL, 탐지 규칙), 평소와 다른 걸 찾고(ML), AI로 분석을 돕는 과목이다.

> [!NOTE]
> **한눈에 보기**
> - 경보는 공격 확정이 아니다
> - 시간 동기화(NTP) 필수
> - 필드 이름은 ECS로 맞추고, 파싱 실패는 따로 보관
> - 탐지 규칙 = 조건 + 기준값 + 예외 + 대응
> - ML 결과는 Detector 기준에서만 의미
> - AI는 초안, 판단은 사람

| 부분 | 한 줄 |
|---|---|
| 1. 로그와 ELK | 경보가 울렸다고 공격이 확정된 건 아니다 |
| 2. 파싱과 정규화 | 원본 로그를 같은 이름표(ECS)로 맞춘다 |
| 3. 탐지 | 좋은 탐지 규칙은 조건, 기준값, 예외, 대응까지 |
| 4. ML 이상 탐지 | "이상 없음"은 그 기준에서만 이상 없다는 뜻 |
| 5. AI 활용 | AI는 초안, 판단은 사람 |

---

## 1. 로그와 ELK

### 한눈에 보는 용어

**로그** : 시스템이 남기는 기록 한 줄

**이벤트** : 의미 있는 일 하나 (로그인 실패 등)

**경보 (Alert)** : 규칙에 걸려서 사람에게 알리는 것

**인시던트** : 실제 보안 사고로 확인된 것

**SIEM** : 여러 곳의 로그를 모아서 연관 분석하고 경보를 내는 보안 관제 시스템

**ELK** : Elasticsearch(저장·검색) + Logstash(가공) + Kibana(화면). 요즘은 Beats까지 Elastic Stack

**Filebeat** : 서버에 깔아서 로그 파일을 Elasticsearch/Logstash로 보내는 가벼운 수집기

**인덱스** : Elasticsearch에서 데이터를 담는 단위 (DB의 테이블 같은 것)

### 경보는 공격 확정이 아니다

로그 → 이벤트 → 경보 → 인시던트로 갈수록 확인이 쌓인다. <mark>**경보가 울렸다고 공격이 확정된 건 아니다.**</mark> 관리 작업, 점검, 사용자가 비밀번호를 여러 번 틀린 것도 경보가 된다. 원본 로그를 보고 판단한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("📜 로그"):::pc --> B("📌 이벤트"):::srv --> C("🚨 경보"):::fw --> D("🔥 인시던트"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

### 로그를 모을 때 챙길 것

중앙에 모은다고 자동으로 해결되지 않는다. 무엇을 모을지, 얼마나 보관할지, 누가 볼 수 있는지, 그리고 <mark>**모든 장비의 시간을 NTP로 맞추는 것**</mark>이 중요하다. 시간이 다르면 여러 로그를 순서대로 이어 볼 수 없다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    S("🖥️ 서버 로그"):::pc --> FB("📤 Filebeat"):::srv --> LS("🔧 Logstash<br/>가공"):::srv --> ES("🗄️ Elasticsearch<br/>저장·검색"):::fw --> KB("📊 Kibana<br/>화면"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 로그가 안 들어올 때 보는 순서</summary>

앞에서부터 하나씩: 로그 파일이 실제로 생기나 → Filebeat가 돌고 있나 → Filebeat가 그 파일을 읽을 권한이 있나 → Logstash/Elasticsearch까지 네트워크가 되나 → 파싱에서 실패했나 → Kibana에서 시간 범위를 제대로 골랐나

</details>

---

## 2. 파싱과 정규화

### 한눈에 보는 용어

**파싱** : 한 줄짜리 원본 로그를 필드(시간, IP, 사용자)로 쪼개는 것

**정규화** : 장비마다 다른 필드 이름을 같은 이름으로 맞추는 것

**ECS (Elastic Common Schema)** : Elastic이 정한 공통 필드 이름 규칙 (source.ip, user.name 등)

**Grok** : 정규식 비슷한 패턴으로 로그를 쪼개는 Logstash 필터

**Dead Letter** : 파싱에 실패한 이벤트를 따로 모아둔 곳

### 왜 이름을 맞추나

리눅스는 출발지 IP를 "rhost", 방화벽은 "src", 웹서버는 "client_ip"라고 쓴다. 이대로면 "이 IP가 한 일 전부"를 한 번에 검색할 수 없다. 전부 `source.ip`로 맞추면 한 번에 찾을 수 있다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    L1("🐧 리눅스 · rhost"):::pc --> E("🏷️ source.ip"):::net
    L2("🛡️ 방화벽 · src"):::pc --> E
    L3("🌐 웹서버 · client_ip"):::pc --> E
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — ECS 적용할 때 주의</summary>

- `event.outcome`(success/failure)은 그 행동이 성공했는지다. 방화벽의 allow/block과 섞으면 안 된다. 방화벽의 동작은 `event.action`에 넣는다
- <mark>**원본 로그는 `event.original`에 남겨둬서 나중에 대조할 수 있게 한다**</mark>

</details>

### 파싱에 실패한 건 버리지 않는다

<mark>**파싱 실패 이벤트를 지우지 않고 별도 인덱스에 보관**</mark>한다. 나중에 패턴을 고쳐서 다시 처리할 수 있고, 공격자가 일부러 이상한 형식으로 로그를 남겨 탐지를 피하는 것도 잡을 수 있다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    R(["📜 원본 로그"]):::pc --> P{"🔧 파싱 성공?"}:::srv
    P -->|"성공"| I("🗄️ security 인덱스"):::net
    P -->|"실패"| DL("📥 deadletter 인덱스<br/>나중에 재처리"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

---

## 3. 탐지

### 한눈에 보는 용어

**KQL** : Kibana에서 쓰는 검색 언어 (예: `event.outcome : "failure" and source.ip : 10.0.0.5`)

**탐지 규칙** : 특정 조건이 맞으면 경보를 내도록 만든 규칙

**Finding** : 규칙에 걸린 결과 하나

**튜닝** : 오탐을 줄이고 미탐을 막도록 규칙을 다듬는 것

**대시보드** : 여러 차트를 한 화면에 모은 것 (Kibana Lens로 만듦)

### 좋은 탐지 규칙

<mark>**조건만 있으면 안 되고, 기준값(몇 번 이상), 시간 범위(5분 안에), 예외(점검 서버 제외), 심각도, 대응 방법까지 있어야 한다**</mark>. 예) "5분 안에 같은 IP에서 로그인 실패 10번 이상, 점검 서버 제외 → 중간 등급, IP 확인 후 차단 검토"

<details>
<summary>📝 보충 설명 — 대시보드가 조용할 때</summary>

조용한 게 공격이 없어서인지, 로그 수집이 멈춰서인지 구분해야 한다. <mark>**최근 로그의 시간(@timestamp)이 계속 들어오고 있는지 먼저 본다**</mark>.

</details>

---

## 4. ML 이상 탐지

### 한눈에 보는 용어

**규칙 기반 탐지** : 사람이 정한 조건으로 찾기. 알려진 패턴에 강함

**ML 이상 탐지** : 평소 패턴을 배워서 벗어난 걸 찾기. 처음 보는 패턴도 잡지만 오탐이 있음

**Job** : ML이 무엇을 학습하고 감시할지 정한 작업 단위

**Detector** : 무엇을 이상으로 볼지 정하는 함수 (count, high_count, low_count, rare 등)

**이상 점수** : 얼마나 평소와 다른지 0~100으로 매긴 값

### Detector가 기준이다

<mark>**Detector가 무엇을 이상으로 볼지 정한다.**</mark> low_count(갑자기 줄어든 것)로 만든 Job에서 "이상 없음"이 나와도, 갑자기 늘어난 건 안 봤으니 급증이 없었다는 뜻은 아니다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    J("🤖 ML Job"):::srv --> D1("📉 low_count<br/>갑자기 줄어든 것만"):::pc
    J --> D2("📈 high_count<br/>갑자기 늘어난 것만"):::fw
    J --> D3("🦄 rare<br/>드문 값"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 결과 해석할 때</summary>

- 학습 초반에는 데이터를 조금밖에 못 봐서 "평소" 범위(그래프 음영)가 매우 넓다. 그래서 웬만큼 튀어도 이상으로 안 잡힌다. <mark>**충분히 학습시킨 뒤 본다**</mark>
- **Anomaly Detection**: 시간 흐름에서 평소와 다른 순간을 찾음
- **Outlier Detection**: 같은 시점에 여러 대상 중 혼자 튀는 것을 찾음

</details>

---

## 5. AI 활용

### 한눈에 보는 용어

**비식별화** : 실제 IP, 이름 같은 개인정보를 가리는 것

**환각** : AI가 그럴듯하지만 사실이 아닌 내용을 지어내는 것

### ELK와 AI의 역할

ELK는 로그를 모으고 찾고, AI는 요약하고 보고서 초안을 쓴다. <mark>**최종 판단은 분석가가 한다.**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    E("🗄️ ELK<br/>모으고 찾기"):::srv --> AI("🤖 AI<br/>요약·초안"):::pc --> H("🙋 분석가<br/>최종 판단"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — AI 쓸 때 원칙</summary>

- 필요한 것만 준다
- 개인정보와 공인 IP는 가린다
- 로그에 없는 내용을 지어내지 않게 지시한다
- AI 답은 원본 로그와 대조한다
- 분석가가 최종 판단한다
- 판단은 "확인된 사실 → 가능한 원인 → 추가로 필요한 증거" 순서로 쓴다

</details>

## 정리

- 경보는 공격 확정이 아니다
- 시간 동기화(NTP) 필수
- 필드 이름은 ECS로 맞추고, 파싱 실패는 따로 보관
- 탐지 규칙 = 조건 + 기준값 + 예외 + 대응
- ML 결과는 Detector 기준에서만 의미
- AI는 초안, 판단은 사람
