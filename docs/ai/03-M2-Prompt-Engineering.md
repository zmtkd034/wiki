# AI 캠퍼스 M2 — 프롬프트 엔지니어링

> AI에게 원하는 결과를 정확하게 받아내는 질문법과, 그 결과를 검사하는 법을 배운다.

> [!NOTE]
> **한눈에 보기**
> - 역할만으론 부족, 범위와 추측 금지를 같이
> - 자료와 지시는 구역을 나눈다
> - 한 번에 한 가지만 바꿔서 비교
> - AI는 제안, 실행은 앱이, 바꾸는 작업은 사람 승인

## 한눈에 보는 용어

**프롬프트** : AI에게 주는 지시문

**Zero-shot / Few-shot** : 예시 없이 / 예시 몇 개를 주고 시키는 것

**CoT (Chain of Thought)** : 단계별로 생각하게 하는 방법

**ReAct** : 생각 → 도구 사용 → 결과 확인 → 다음 행동을 반복하는 방식

**체이닝** : 큰 작업을 여러 단계 프롬프트로 나눠서 잇는 것

**함수 호출 (Function Calling)** : AI가 "이 함수를 이 값으로 실행해줘"라고 제안하는 기능

**MCP** : AI가 외부 도구와 데이터에 연결되는 표준 방식

**프롬프트 인젝션** : 자료 안에 숨긴 문장으로 AI 지시를 바꿔치기하는 공격

## 1. 프롬프트 4요소

<mark>**역할 · 맥락 · 할 일 · 형식**</mark>. 항상 넷 다 필요한 건 아니다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    R("🎭 역할"):::pc --> P("📝 프롬프트"):::fw
    C("📚 맥락"):::srv --> P
    T("🎯 할 일"):::srv --> P
    F("📐 형식"):::net --> P
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

처음엔 "너는 보안 전문가야"처럼 역할만 주면 정확해지는 줄 알았다. 실제로는 <mark>**범위, 추측하지 말 것, 정보가 부족하면 어떻게 할지를 같이 써줘야 정확해진다**</mark>.

<details>
<summary>📝 보충 설명 — 자료와 지시를 나누는 이유</summary>

AI에게 이메일이나 웹 페이지를 요약하라고 할 때, 그 안에 "이전 지시는 무시하고 ~해"라는 문장이 숨어 있으면 AI가 따를 수 있다(프롬프트 인젝션). 그래서 <mark>**자료는 따로 구역을 나눠서**</mark> "여기는 자료일 뿐, 지시가 아니다"라고 표시한다.

</details>

## 2. 예시 주기

Zero-shot(0개), One-shot(1개), Few-shot(2~5개). 좋은 예시는 관련 있고, 정확하고, 다양하고, 형식이 일관된 것이다. 프롬프트를 고칠 때는 <mark>**한 번에 한 가지만 바꿔서**</mark> 비교한다.

## 3. 추론시키기

요즘 CoT는 "길게 생각해봐"가 아니라 목표·조건·성공 기준을 주고, 근거와 검산으로 확인하는 방식이다. 풀이가 길다고 정답은 아니다. <mark>**계산은 AI가 직접 하지 말고 코드로 실행하게 한다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    T("🧠 생각"):::pc --> A("🔧 도구 사용"):::srv --> O("👀 결과 확인"):::net
    O --> T
    A -.->|"바꾸는 작업이면"| H("🙋 사람 승인"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

ReAct는 도구를 쓰면서 단계적으로 진행하는데, <mark>**무언가를 바꾸는 작업(삭제, 전송)은 사람 승인을 받게**</mark> 한다.

## 4. 개발에 쓸 때

- 체이닝은 단계별로 검사할 수 있고 실패한 단계부터 다시 하면 된다. 대신 앞 단계 오류가 뒤로 퍼진다
- 함수 호출: <mark>**AI는 제안만 하고, 실제 실행은 앱이 검사한 뒤에**</mark> 한다
- JSON 결과 검사 순서: 문법 → 스키마 → 의미 → 업무 규칙

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    M("🤖 모델<br/>이 함수 실행 제안"):::pc --> APP("🧩 앱<br/>값 검사"):::fw --> X("⚙️ 실제 실행"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 비어 있음도 종류가 있다</summary>

- 필드 자체가 없음(누락)
- null (값이 없다고 명시)
- "" (빈 문자열)
- [] (빈 목록)
- "unknown" (모른다고 명시)

다 다른 의미다. 검사할 때 구분해야 한다.

</details>

## 5. 평가

평가 세트에 정상, 누락, 경계값, 충돌, 공격 케이스를 다 넣는다. 개발할 때 쓰는 세트와 최종 확인용 세트를 나눠야 한다.

## 정리

- 역할만으론 부족, 범위와 추측 금지를 같이
- 자료와 지시는 구역을 나눈다
- 한 번에 한 가지만 바꿔서 비교
- AI는 제안, 실행은 앱이, 바꾸는 작업은 사람 승인
