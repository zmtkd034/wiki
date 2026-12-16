# .gitignore로 비밀 정보 커밋 막기

키나 비밀번호는 <mark>한 번 커밋되면 기록에 계속 남는다</mark>. 그래서 저장소를 만들 때 `.gitignore`부터 넣었다.

## 막아둔 것

| 패턴 | 뭘 막나 |
|---|---|
| `*.pem`, `*.key` | 키 페어, 개인 키 |
| `.env`, `.env.*` | 환경 변수, API 키 |
| `*.tfstate*`, `.terraform/` | Terraform 상태 파일 (비밀값이 들어갈 수 있음) |
| `credentials`, `*.secret` | 자격 증명 |

## 알게 된 것

- <mark>.gitignore는 이미 커밋된 파일에는 효과가 없다</mark> → `git rm --cached 파일명`
- 이미 올라갔다면 파일만 지우는 걸로 끝이 아니라 <mark>키를 바로 폐기하고 재발급</mark>
- 웹 에디터로 올리는 파일엔 .gitignore가 적용 안 됨 → 내가 직접 조심
- 다음 단계: pre-commit 훅이나 gitleaks로 자동 검사
