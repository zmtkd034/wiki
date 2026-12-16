# 방화벽 (AI 이용한 강력 방화벽) 공부 노트

**1부 — GNS3 + Palo Alto**

| 장 | 핵심 한 줄 |
|---|---|
| [1장 NGFW](01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md) | 허용 ≠ 안전, Commit 해야 적용 |
| [2장 초기 구축](02-방화벽-2장-gns3-기반-palo-alto-vm-series-초기-구축.md) | Adapter 0 = 관리, Commit 성공 ≠ 통신 성공 |
| [3장 Zone·라우팅](03-방화벽-3장-security-zone-virtual-router와-기본-네트워크-구성.md) | 경로 있음 ≠ 허용 |
| [4장 보안 정책](04-방화벽-4장-security-policy와-rulebase-설계.md) | 첫 일치, 바꿨는데 그대로면 기존 세션 |
| [5장 NAT](05-방화벽-5장-nat-policy와-traffic-log-기반-검증.md) | DNAT: 주소는 변환 전, Zone은 변환 후 |
| [6장 App-ID](06-방화벽-6장-app-id와-application-기반-제어.md) | 포트 ≠ 앱, application-default |
| [7장 User-ID](07-방화벽-7장-user-id와-사용자-기반-접근통제.md) | IP ≠ 사람, User-ID ≠ 인증 |

**2부 — AWS VM-Series**

| 장 | 핵심 한 줄 |
|---|---|
| [8장 AWS 배포](08-방화벽-8장-aws-실습-환경-배포와-경로-검증.md) | 통신 됨 ≠ 방화벽 거침 |
| [9장 Security Profile](09-방화벽-9장-security-profile-통합-실습.md) | 정책 = 통과 여부, 프로파일 = 안을 검사 |
| [10장 AI·ML 기초](10-방화벽-10장-ai-ml-기반-위협-탐지-기초.md) | Threshold 낮추면 많이 잡고 오탐↑ |
| [11장 지능형 위협](11-방화벽-11장-지능형-위협-차단.md) | 라이선스 + 업데이트 + 클라우드 |
| [12장 이상 트래픽·AI](12-방화벽-12장-이상-트래픽-분석과-ai-기반-대응.md) | AI 보고서는 로그와 대조 |
| [13장 통합·정리](13-방화벽-13장-ngfw-통합-구성-실습과-리소스-정리.md) | 변경은 제안서 + 스냅샷 |
