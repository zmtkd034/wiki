# .gitignore로 비밀 정보 커밋 막기

> 키나 비밀번호는 한 번 커밋되면 기록에 계속 남는다. 그래서 저장소를 만들 때 .gitignore부터 넣었다.

## 한눈에 보는 용어

**.gitignore** : Git이 추적하지 않을 파일 목록

**커밋 기록 (history)** : 지금까지 커밋한 모든 버전. 파일을 지워도 예전 커밋에는 남아 있음

**.pem / .key** : 서버 접속용 개인키 파일

**.env** : 환경 변수(API 키, DB 비밀번호)를 적어두는 파일

**tfstate** : Terraform 상태 파일. 비밀값이 평문으로 들어갈 수 있음

**pre-commit 훅** : 커밋하기 직전에 자동으로 검사를 돌리는 기능

## 1. 막아둔 것

| 패턴 | 뭘 막나 |
|---|---|
| `*.pem`, `*.key` | 키 페어, 개인 키 |
| `.env`, `.env.*` | 환경 변수, API 키 |
| `*.tfstate*`, `.terraform/` | Terraform 상태 파일 |
| `credentials`, `*.secret` | 자격 증명 |

## 2. 알게 된 것

<mark>**.gitignore는 이미 커밋된 파일에는 효과가 없다.**</mark> 이미 추적 중이면 `git rm --cached 파일명`으로 추적에서 빼야 한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    K(["😱 키를 커밋함"]):::bad --> A("🔑 키 폐기·재발급"):::fw --> B("🧹 git rm --cached"):::srv --> C("🛡️ gitleaks로 재발 방지"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

그리고 이미 올라간 키는 파일만 지운다고 끝나지 않는다. 예전 커밋에 남아 있으니 <mark>**키를 바로 폐기하고 새로 발급**</mark>해야 한다.

<mark>**웹 에디터나 업로드로 올리는 파일에는 .gitignore가 적용되지 않는다**</mark>. 그땐 내가 직접 조심해야 한다.

<details>
<summary>📝 보충 설명 — 자동으로 막는 방법</summary>

- **gitleaks**: 커밋 안에 키·토큰 패턴이 있는지 검사하는 도구
- **pre-commit 훅**에 gitleaks를 걸어두면 커밋할 때마다 자동 검사
- **GitHub Secret Scanning**: GitHub가 공개 저장소에 올라온 키를 감지해서 알려줌

</details>
