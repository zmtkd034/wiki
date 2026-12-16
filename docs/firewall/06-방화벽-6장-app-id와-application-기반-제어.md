# 방화벽 6장 — App-ID와 앱 기반 제어

## 핵심

- <mark>포트 ≠ 앱</mark>: 443 안에 온갖 앱이 다 다니고, 앱이 포트를 바꿔 쓰기도 함
- App-ID = 시그니처·프로토콜 분석·문맥·휴리스틱으로 판단 (생성형 AI 아님)
- <mark>첫 패킷(SYN)엔 앱 정보가 없다</mark> → 세션이 진행되면서 앱이 확정되면 정책을 다시 평가
- 의존 앱(Dependency)을 빼먹으면 식별 전에 막힘

## 꼭 기억할 것 ⭐

- `any` = 모든 포트 허용 / <mark>`application-default` = 표준 포트만</mark> (web-browsing을 8080으로 쓰면 막힘)
- Risk가 높다 ≠ 악성
- 새 App-ID 규칙은 기존 포트 규칙 <mark>위에</mark> 넣고, 확인 후 기존 규칙 비활성화
- HTTPS는 복호화 안 하면 그냥 `ssl`로 보임
- `incomplete` = 연결 자체가 덜 됨(네트워크 먼저 확인)
- 전환 순서: 가시성 확보 → 분류 → 일부 적용 → application-default → 기존 규칙 축소 → 튜닝
