# 🔥 AI 이용한 강력 방화벽 (Palo Alto NGFW) — 학습 노트

중간평가 범위 **"AI 이용한 강력 방화벽"** 과목 노트입니다. Palo Alto Networks **PAN-OS 10.2.3 VM-Series**를 GNS3에서 구축하고 Zone · 정책 · NAT · App-ID · User-ID까지 진행합니다. 강의 자료(Notion)를 내 말로 정리했고, 강의 슬라이드 PDF는 제외했습니다.

- 🔗 강의 자료: [Notion · AI 이용한 강력 방화벽](https://narrow-theater-918.notion.site/AI-3eab92d6e7ac80e7b9bafaacaeea73e7)
- 🔗 먼저 보면 좋은 노트: [../network-security/09-보안-9장-acl-기반-네트워크-접근제어.md](../network-security/09-보안-9장-acl-기반-네트워크-접근제어.md) · [10장 NAT](../network-security/10-보안-10장-nat-pat와-경계-네트워크.md) · [11장 DMZ](../network-security/11-보안-11장-dmz-및-경계-방어-통합-구성.md) — Cisco로 했던 걸 Palo Alto로 다시 하는 과목

## 📚 학습 현황

| 장 | 노트 | 핵심 한 줄 | 상태 |
|---|---|---|---|
| 1 | [01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md](./01-방화벽-1장-방화벽과-차세대-방화벽의-이해.md) | 포트 한계 → App-ID · User-ID · Content-ID. 허용 ≠ 안전, Commit, Mgmt/Data Plane | 완료 |
| 2 | [02-방화벽-2장-gns3-기반-palo-alto-vm-series-초기-구축.md](./02-방화벽-2장-gns3-기반-palo-alto-vm-series-초기-구축.md) | Adapter 0 = Management, Host-Only 관리망, 초기 설정 · Commit · 백업 | 완료 |
| 3 | [03-방화벽-3장-security-zone-virtual-router와-기본-네트워크-구성.md](./03-방화벽-3장-security-zone-virtual-router와-기본-네트워크-구성.md) | Layer3 + Zone + Virtual Router + Default Route. Route 있음 ≠ 허용 | 완료 |
| 4 | [04-방화벽-4장-security-policy와-rulebase-설계.md](./04-방화벽-4장-security-policy와-rulebase-설계.md) | First Match · intrazone/interzone-default · Traffic Log · Session End Reason | 완료 |
| 5 | [05-방화벽-5장-nat-policy와-traffic-log-기반-검증.md](./05-방화벽-5장-nat-policy와-traffic-log-기반-검증.md) | NAT Policy + Security Policy, ⭐ DNAT = Pre-NAT IP · Post-NAT Zone | 완료 |
| 6 | [06-방화벽-6장-app-id와-application-기반-제어.md](./06-방화벽-6장-app-id와-application-기반-제어.md) | App-ID 식별 · Application Shift · application-default · incomplete/unknown | 완료 |
| 7 | [07-방화벽-7장-user-id와-사용자-기반-접근통제.md](./07-방화벽-7장-user-id와-사용자-기반-접근통제.md) | IP-to-User · Group Mapping, User-ID ≠ 인증, known-user/unknown, NAT · DHCP 주의 | 완료 |
| **2부** | **AWS VM-Series (PAN-OS 11.2, PAYG + Advanced Security)** | ⚠️ 인터페이스: e1/1 Trust · e1/2 DMZ · e1/3 Untrust | |
| 8 | [08-방화벽-8장-aws-실습-환경-배포와-경로-검증.md](./08-방화벽-8장-aws-실습-환경-배포와-경로-검증.md) | Route Table + VR 두 계층, 통신 성공 ≠ 방화벽 경유 (Traffic Log로 증명) | 완료 |
| 9 | [09-방화벽-9장-security-profile-통합-실습.md](./09-방화벽-9장-security-profile-통합-실습.md) | URL · AV(EICAR) · DNS Sinkhole · WildFire · VP, alert → reset-both → Rollback | 완료 |
| 10 | [10-방화벽-10장-ai-ml-기반-위협-탐지-기초.md](./10-방화벽-10장-ai-ml-기반-위협-탐지-기초.md) | Score · Threshold · Precision/Recall, Accuracy 함정, Deny ≠ 악성 Label | 완료 |
| 11 | [11-방화벽-11장-지능형-위협-차단.md](./11-방화벽-11장-지능형-위협-차단.md) | ATP · Advanced URL · Advanced WildFire, License + Content + Cloud(MGT) | 완료 |
| 12 | [12-방화벽-12장-이상-트래픽-분석과-ai-기반-대응.md](./12-방화벽-12장-이상-트래픽-분석과-ai-기반-대응.md) | 로그 상관분석, Bedrock 보고서 검수, Zone Protection | 완료 |
| 13 | [13-방화벽-13장-ngfw-통합-구성-실습과-리소스-정리.md](./13-방화벽-13장-ngfw-통합-구성-실습과-리소스-정리.md) | 변경 제안서, AWS/PAN-OS 계층 진단, 스택 삭제 · 구독 취소 | 완료 |

## 🧪 실습 표준 환경

| 항목 | 값 |
|---|---|
| 이미지 | pa-vm-kvm-10.2.3.qcow2 (PAN-OS 10.2.3) |
| PA VM | 4 vCPU · 10240MB, GNS3 VM(16GB) 안에서 실행 |
| Management | 192.168.56.10/24 (Host-Only) |
| ethernet1/1 · 1/2 · 1/3 | 10.0.0.2 (Z-UNTRUST) · 192.168.10.1 (Z-TRUST) · 192.168.20.1 (Z-DMZ) |
| Virtual Router | VR-LAB, 0.0.0.0/0 → 10.0.0.1 |
| Host | TRUST-CLIENT 192.168.10.10 · DMZ-WEB 192.168.20.10 · OUTSIDE-HOST 10.0.0.10 · 공개 주소 10.0.0.100 |

> ⚠️ 설정 파일(Export XML) · API Key · 관리자 암호 · 실제 사용자 이름이 들어간 화면은 이 위키에 올리지 않는다.
