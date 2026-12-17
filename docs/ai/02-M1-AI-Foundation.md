# AI 캠퍼스 M1 — AI 기초

> 생성형 AI가 어떻게 동작하는지, 회사에서 쓸 때 무엇을 조심해야 하는지 배운다.

> [!NOTE]
> **한눈에 보기**
> - LLM = 다음 단어 확률 예측, 환각 가능
> - 검증 책임은 사람
> - 최신 정보는 RAG
> - API 키는 환경 변수, 노출 시 재발급

## 한눈에 보는 용어

**LLM** : 대규모 언어 모델. 다음에 올 단어를 확률로 예측하는 AI (GPT, Claude 등)

**토큰** : AI가 글을 쪼개서 처리하는 단위. 요금 기준이기도 함 (한국어는 토큰이 많이 나옴)

**파라미터** : 모델 크기를 나타내는 숫자. 많다고 무조건 똑똑하진 않음

**컨텍스트** : AI가 한 번에 기억하는 대화 범위

**임베딩** : 글의 뜻을 숫자 목록(벡터)으로 바꾼 것. 비슷한 뜻을 찾을 때 씀

**온도 (Temperature)** : 답의 다양성. 낮으면 일관되고 높으면 창의적

**환각** : 그럴듯하지만 사실이 아닌 답을 만드는 것

**RAG** : 답하기 전에 관련 자료를 검색해서 같이 넣어주는 방식

**Fine-tuning** : 모델을 내 데이터로 추가 학습시키는 것

**System Prompt** : 모든 대화에 깔리는 숨은 지시

## 1. AI는 어떻게 답하나

LLM은 <mark>**다음에 올 단어를 확률로 예측**</mark>해서 문장을 만든다. 그래서 그럴듯하지만 틀린 답(환각)이 나올 수 있다. 오류는 사실 오류, 논리 오류, 맥락 오류 세 종류가 있고, <mark>**검증 책임은 사람에게 있다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    I("💬 오늘 날씨가"):::pc --> L("🤖 LLM<br/>다음 단어 확률"):::fw
    L --> W1("좋다 60%"):::net
    L --> W2("흐리다 30%"):::srv
    L --> W3("바나나 1%"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

요즘 필요한 사람은 AI를 잘 쓰는 사람보다 AI 결과를 설계하고 검증할 수 있는 사람이다.

## 2. 최신 정보를 넣는 두 가지 방법

- **Fine-tuning**: 모델을 다시 학습시킴. 느리고 비싸고, 최신화하려면 또 학습해야 함
- **RAG**: 답할 때마다 자료를 검색해서 붙여줌. <mark>**최신 정보를 쓸 수 있고 출처를 보여줄 수 있고 학습 비용이 없다**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    Q(["❓ 질문"]):::pc --> S("🔎 문서 검색<br/>벡터 DB"):::srv --> C("📎 질문 + 찾은 문서"):::srv --> L("🤖 LLM"):::fw --> A(["💬 출처 있는 답"]):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — RAG는 어떻게 동작하나</summary>

1. 회사 문서를 잘게 나눠서 임베딩(숫자 벡터)으로 바꿔 저장 (벡터 DB)
2. 질문이 오면 질문도 임베딩으로 바꿔서 뜻이 가까운 문서 조각을 찾음
3. 찾은 조각을 질문과 같이 AI에 넣어서 답하게 함
4. 그래서 AI가 모르던 사내 정보도 답할 수 있고, 어느 문서에서 왔는지 보여줄 수 있다

</details>

## 3. 회사에서 쓸 때 문제

정보 유출, 비용, 누가 어떻게 쓰는지 관리(거버넌스), 사내 데이터 연결, 여러 모델 관리.

## 4. API로 쓸 때

<details>
<summary>📝 보충 설명 — 응답 코드</summary>

- 200 : 성공
- 400 : 요청 형식(JSON)이 틀림
- 401 : API 키 문제
- 404 : 모델 이름이 틀림
- max tokens를 너무 작게 주면 답이 중간에 잘린다

</details>

- <mark>**API 키는 GitHub에 올리지 말고 환경 변수로 쓴다.**</mark> 노출되면 바로 재발급
- 이미지도 넣을 수 있지만(Base64나 URL) 이미지도 토큰을 먹고, <mark>**개인정보나 기밀은 넣지 않는다**</mark>
- <mark>**코드 생성처럼 정확해야 하는 작업은 온도를 낮게**</mark>

## 정리

- LLM = 다음 단어 확률 예측, 환각 가능
- 검증 책임은 사람
- 최신 정보는 RAG
- API 키는 환경 변수, 노출 시 재발급
