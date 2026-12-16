# 방화벽 4장 — Security Policy와 Rulebase 설계

## 핵심

- 정책은 <mark>새 세션의 첫 패킷</mark>에서 평가, 응답은 세션으로 자동 통과
- 조건: Zone · 주소 · 사용자 · 앱 · 서비스. `application-default` = 그 앱의 표준 포트에서만 허용
- Action: Allow · Deny · Drop(조용히 버림) · Reset

## 꼭 기억할 것 ⭐

- <mark>위에서부터 처음 맞는 규칙 하나로 결정</mark> → 구체적인 Allow를 넓은 Deny보다 위에
- 기본 규칙(같은 Zone 허용, 다른 Zone 차단)은 맨 아래에 있고 못 지움 → <mark>명시적 Deny 규칙을 따로 만들어야 로그·Hit Count가 남음</mark>
- 순서: 요구사항 → 트래픽 표 → 주소·서비스 객체 → 규칙 → Commit
- <mark>정책을 바꿨는데 그대로면 → 기존 세션 때문</mark>

## 검증

정책 매칭 테스트 → 실제 트래픽 → 세션 테이블(양방향 바이트) → Traffic Log(어느 규칙에 걸렸나) → Hit Count

## 장애 볼 순서

호스트 → 라우팅 → 정책 매칭 → 세션 → 로그 → 패킷 캡처
