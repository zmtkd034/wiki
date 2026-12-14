# wiki

DevOps 학습 런북 / 부트캠프 실습 기록 (비공개)

목표: DevOps 엔지니어 취업. 학원과 집에서 공통으로 쓰는 학습 기록이며, 수료 후 경력기술서를 정리할 때 원천 자료로 씁니다.

## 바로가기

### 📘 중간평가 (2026-11-20 · 재시험 11-26)


| 중간 범위 과목 | 폴더 | 내용 |
|---|---|---|
| 네트워크 (Enterprise Network 설계) | [docs/network](docs/network/README.md) | 강의 1~6장 · GNS3 실습 · 용어집 |
| 네트워크 보안 및 경계 방어 | [docs/network-security](docs/network-security/README.md) | 1~11장 (Linux · PKI/TLS · VPN · 패킷 분석 · Nmap · 취약점 진단 · ACL · NAT · DMZ) · 용어집 |
| AI 이용한 강력 방화벽 (Palo Alto) | [docs/firewall](docs/firewall/README.md) | 1부 1~7장(GNS3) · 2부 8~13장(AWS) |
| AI 캠퍼스 공통과정 | [docs/ai](docs/ai/) | M1 AI Foundation · M2 Prompt Engineering · M3 Vibe Coding |

### 📗 기말평가 (2026-11-24 이후 정리분)

| 항목 | 설명 |
|---|---|
| [📁 기말평가 자료 모음](docs/exam/final/README.md) | 기말 범위 과목 목록 · 시험 정보(공지 후 추가) |

| 기말 범위 과목 | 폴더 | 내용 |
|---|---|---|
| ELK를 활용한 AI 보안 운영 | [docs/elk](docs/elk/01-ELK-AI-보안운영-이론-정리.md) | 1~5장 이론 (SIEM · ELK 구조 · ECS 정규화 · KQL · 탐지 튜닝 · ML 이상 탐지) |
| 클라우드 인프라 아키텍처 | [docs/cloud-infra](docs/cloud-infra/) | [0~9장](docs/cloud-infra/01-클라우드-인프라-아키텍처-이론-정리.md) IAM · VPC · SG/NACL · EC2/S3 · 가용성 · ALB · RDS · ASG / [10~12장](docs/cloud-infra/02-클라우드-인프라-10-12장-Docker-ECR-ECS.md) Docker · ECR · ECS Fargate |
| 하이브리드 및 경계 보안 통합 | [docs/hybrid-security](docs/hybrid-security/) | [1~10장](docs/hybrid-security/01-하이브리드-경계보안-통합-이론-정리.md) TGW · Hybrid DNS · 라우팅 장애 분석 · Security VPC · WAF/Shield · Network Firewall · Zero Trust · Terraform / [11장](docs/hybrid-security/02-11장-PrivateLink-Interface-Endpoint.md) PrivateLink |
| 배포 자동화를 위한 Terraform | [docs/terraform](docs/terraform/01-배포자동화-Terraform-Ansible-정리.md) | 1~11장 (IaC · Provider · Resource/Data · 변수 · AWS 인프라 · 반복 · 모듈 · State · Ansible · 연계) |

### 🛠️ 실습 · 도구 런북

| 항목 | 설명 |
|---|---|
| [docs/aws](docs/aws/README.md) | AWS 런북 |
| [docs/devsecops](docs/devsecops/) | 점검 서버 구축 · WSL2 Docker 실행 가이드 |
| [docs/git](docs/git/) | .gitignore · 비밀정보 관리 |
| [docs/github](docs/github/) | 비공개 저장소 학습 위키 구성 |
| [docs/security](docs/security/) | 보안 오픈소스 조사 |

### 🚀 프로젝트 · 기록

| 항목 | 설명 |
|---|---|
| [docs/오픈소스-프로젝트.md](docs/오픈소스-프로젝트.md) | 오픈소스 프로젝트: 니모(Nemo) |
| [projects](projects/) | 프로젝트별 역할 · 기술 · 결과 |
| [conversation-log](conversation-log/) | 날짜별 대화 기록 |

### 🧰 공통

| 항목 | 설명 |
|---|---|
| [SKILLS.md](SKILLS.md) | 스킬 한눈에 보기 |
| [templates/runbook.md](templates/runbook.md) | 런북 템플릿 |

## 사용 방법

순서 일: 오늘 배운 것을 templates/runbook.md를 복사해 docs/영역/NN-주제.md 로 작성

순서 이: docs/영역/README.md의 학습 현황 표 갱신

순서 삼: SKILLS.md의 숙련도와 관련 런북 갱신

순서 사: 프로젝트는 projects/날짜-이름/ 에 역할, 기술, 결과 중심으로 정리

## 규칙

키, 비밀번호, 계정 ID, .pem 파일은 절대 커밋하지 않기. 학원 교재를 그대로 복사하지 말고 직접 실습한 내용과 이해한 내용 위주로 작성하기. 학원 PC에서는 작업 후 반드시 GitHub 로그아웃하기.
