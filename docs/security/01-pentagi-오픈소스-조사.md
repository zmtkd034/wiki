# PentAGI 오픈소스 조사 (AI 침투 테스트 도구)

> 저장소 첫 화면만 보고 정리했다. README 본문과 소스 분석, 실행은 아직 안 했다.

## 한눈에 보는 용어

**침투 테스트** : 허락받고 실제로 공격해서 어디까지 뚫리는지 확인하는 것

**AI 에이전트** : 목표를 주면 스스로 계획을 세우고 도구를 써서 작업하는 AI

**MIT 라이선스** : 자유롭게 쓰고 고칠 수 있는 오픈소스 라이선스

**Docker Compose** : 여러 컨테이너를 한 번에 띄우는 도구

**관측성 (Observability)** : 시스템이 무엇을 하는지 로그와 지표로 볼 수 있는 것

## 1. 뭔지

`vxcontrol/pentagi`는 <mark>**AI 에이전트가 침투 테스트를 스스로 진행**</mark>하게 하는 오픈소스다.
- 라이선스 MIT
- 백엔드 Go, 프론트 React, Docker Compose로 배포
- 여러 LLM(OpenAI, Anthropic 등)을 붙일 수 있는 것으로 보임

## 2. 생각한 것

에이전트가 실제 공격 명령을 실행하는 도구라서 <mark>**허가받은 대상에만, 격리된 환경에서**</mark> 써야 한다. 자율 에이전트를 운영하려면 격리, 권한 최소화, 로그가 같이 필요하다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    P("🤖 PentAGI<br/>실제 공격 명령 실행"):::fw --> A("✅ 허가받은 대상만"):::net
    P --> I("📦 격리된 환경"):::net
    P --> L("📜 로그 남기기"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

그래서 실행하기 전에 먼저 이 도구의 코드를 정적 점검해보기로 했다 → [코드 점검 프로젝트](../../projects/2026-10-20-pentagi-코드-점검/README.md)

<details>
<summary>📝 보충 설명 — 정적 점검과 동적 점검</summary>

- **정적 점검**: 코드를 실행하지 않고 읽어서 검사 (시크릿 노출, 취약한 라이브러리, 위험한 코드 패턴)
- **동적 점검**: 실제로 실행해서 동작을 보며 검사
- <mark>**모르는 도구는 정적 점검부터 하는 게 안전하다**</mark>

</details>
