# PentAGI 오픈소스 조사 (AI 침투 테스트 도구)

> 저장소 첫 화면만 보고 정리한 것. README 본문·소스 분석과 실행은 아직 안 함.

## 뭔지

- `vxcontrol/pentagi` — <mark>AI 에이전트가 침투 테스트를 스스로 진행</mark>하게 하는 오픈소스
- 라이선스 MIT, 백엔드 Go · 프론트 React · Docker Compose로 배포
- 여러 LLM(OpenAI, Anthropic 등)을 붙일 수 있는 것으로 보임

## 생각한 것

- 에이전트가 <mark>실제 공격 명령을 실행</mark>하는 도구 → <mark>허가받은 대상에만, 격리된 환경에서</mark>
- 자율 에이전트를 운영하려면 격리 · 권한 최소화 · 로그(관측성)가 같이 필요
- 실행 대신 먼저 이 도구의 코드를 정적 점검해보기로 함 → [코드 점검 프로젝트](../../projects/2026-10-20-pentagi-코드-점검/README.md)
