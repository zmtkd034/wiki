# 🛡️ Network Security 런북 (네트워크 보안 과목)

> **2026-11월부터 시작한 새 과목**입니다. 10월에 정리한 [docs/network](../network/README.md) (스위칭·라우팅·OSPF·BGP 과목)과는 **다른 과목**이라 폴더를 따로 나눴습니다. 장 번호도 **1장부터 새로** 시작합니다.
>
> ⚠️ 헷갈림 주의: docs/network 의 "강의 1장"(네트워크 기초와 TCP/IP)과 이 폴더의 "강의 1장"(네트워크 보안 개요)은 **서로 다른 수업**입니다. 이 폴더의 노트 제목에는 항상 **[네트워크 보안 · N장]** 을 붙입니다.

작성은 [templates/runbook.md](../../templates/runbook.md)를 복사해서 시작하세요.

파일명 규칙: **NN-보안-N장-주제.md** (예: 01-보안-1장-네트워크-보안-개요와-위협-모델.md)

## 🧭 비전공자라면 이렇게 읽기

이 과목은 10월 네트워크 과목 내용을 **"공격자 눈으로 다시 보는"** 과목입니다. 그래서 아래 순서를 추천합니다.

| 순서 | 노트 | 왜 |
|---|---|---|
| 0 | [00-용어집.md](./00-용어집.md) | 📖 보안·리눅스 단어가 낯설면 **여기부터** (쉬운 말 + 비유) |
| 0 | [../network/00-용어집.md](../network/00-용어집.md) | IP·포트·TCP 같은 네트워크 기본 단어가 더 필요하면 |
| 0 | [../network/02-네트워크-기초와-tcp-ip.md](../network/02-네트워크-기초와-tcp-ip.md) | "정상 통신"을 알아야 "이상한 통신"이 보인다 |
| 1 | [01-보안-1장-네트워크-보안-개요와-위협-모델.md](./01-보안-1장-네트워크-보안-개요와-위협-모델.md) | 이후 모든 장(VPN·Nmap·Wireshark·취약점 진단·ACL·NAT·DMZ)의 기초 단어 |
| 2 | [02-보안-2장-ubuntu-linux-기초.md](./02-보안-2장-ubuntu-linux-기초.md) | 모든 실습의 바탕이 되는 리눅스 기본기 (경로·권한·서비스·로그) |
| 3 | [03-보안-3장-암호화와-pki-및-tls-기초.md](./03-보안-3장-암호화와-pki-및-tls-기초.md) | 모든 암호 통신(VPN·HTTPS·SSH)의 기초. 암호화·서명·인증서·TLS를 모르면 4장 VPN이 안 읽힌다 |
| 4 | [04-보안-4장-ipsec과-site-to-site-vpn.md](./04-보안-4장-ipsec과-site-to-site-vpn.md) | 3장 암호화를 실제 네트워크에 적용. 본사↔지사 VPN 구축과 "터널은 UP인데 안 됨" 장애 분석 |
| 5 | [05-보안-5장-ssl-tls-기반-원격접속-vpn.md](./05-보안-5장-ssl-tls-기반-원격접속-vpn.md) | 사람(단말) ↔ 회사 VPN. 4장 IPsec과 비교하며 읽기, AWS Client VPN까지 |
| 6 | [06-보안-6장-wireshark와-tcpdump-패킷-분석.md](./06-보안-6장-wireshark와-tcpdump-패킷-분석.md) | 패킷을 직접 보고 읽는 법. 3~5장에서 한 캡처의 원리이자 7장 Nmap의 기초. 맨 아래 용어 사전 있음 |
| 7 | [07-보안-7장-네트워크-정찰과-nmap-스캐닝.md](./07-보안-7장-네트워크-정찰과-nmap-스캐닝.md) | 6장에서 본 Scan 패킷을 직접 보내는 쪽. 자산·노출 확인, 8장 취약점 진단의 입력 |
| 8 | [08-보안-8장-네트워크-취약점-진단.md](./08-보안-8장-네트워크-취약점-진단.md) | 7장에서 찾은 노출이 진짜 취약한지 증거로 판정. Backport 오탐과 KEV·EPSS 우선순위가 핵심 |
| 9 | [09-보안-9장-acl-기반-네트워크-접근제어.md](./09-보안-9장-acl-기반-네트워크-접근제어.md) | 8장에서 찾은 과다 노출(NET-003)을 라우터 ACL로 좁히는 법. 첫 일치·암묵적 차단·in/out이 핵심 |
| 10 | [10-보안-10장-nat-pat와-경계-네트워크.md](./10-보안-10장-nat-pat와-경계-네트워크.md) | 경계 라우터의 주소 변환. 4·5·7·9장에 흩어져 있던 NAT가 한곳에. NAT ≠ 방화벽이 핵심 |
| 11 | [11-보안-11장-dmz-및-경계-방어-통합-구성.md](./11-보안-11장-dmz-및-경계-방어-통합-구성.md) | 1~10장을 하나의 경계 구조로 통합. Traffic Matrix → 규칙 → 긍정·부정 테스트 → 카운터 |

각 노트 맨 위 **🧭 처음 읽는다면** 박스에서 🟢 기초만 먼저 보고, 🔬 심화는 2회독 때 봅니다. 이해 안 되는 문장엔 ❓를 붙여 두었다가 수업 때 질문하세요.

## 학습 현황

| 번호 | 주제 | 상태 | 런북 |
|---|---|---|---|
| 00 | 📖 네트워크 보안 용어집 (비전공자용, 쉬운 말 + 비유 · 보안/리눅스/네트워크/실습 메모) — 2026-11-02 | 완료 | [00-용어집.md](./00-용어집.md) |
| 01 | [네트워크 보안 · 1장] 네트워크 보안 개요와 위협 모델 (CIA · 자산/위협/취약점/위험 · 공격 표면 · 보안 통제 + 비전공자 비유표 + 문제 8개) — 2026-11-02 | 완료 | [01-보안-1장-네트워크-보안-개요와-위협-모델.md](./01-보안-1장-네트워크-보안-개요와-위협-모델.md) |
| 02 | [네트워크 보안 · 2장] 보안 실습을 위한 Ubuntu Linux 기초 (경로 · 파일/권한/소유권 · 리다이렉션/파이프 · sudo · apt · systemd/로그 + 실습 경험 연결 + 문제 10개) — 2026-11-02 | 완료 | [02-보안-2장-ubuntu-linux-기초.md](./02-보안-2장-ubuntu-linux-기초.md) |
| 03 | [네트워크 보안 · 3장] 암호화와 PKI 및 TLS 기초 (Encoding/암호화/Hash · 대칭키/비대칭키 · HMAC · 전자서명 · 인증서/PKI/신뢰 체인 · TLS 1.3 Handshake · OpenSSL 자체 CA 실습 · TLS 오류 분석 + SSH 키 실습 연결 + 문제 13개) — 2026-11-04 | 완료 | [03-보안-3장-암호화와-pki-및-tls-기초.md](./03-보안-3장-암호화와-pki-및-tls-기초.md) |
| 04 | [네트워크 보안 · 4장] IPsec과 Site-to-Site VPN (IKE/ESP/SA · Tunnel Mode · IKEv2 · Traffic Selector · NAT-T · strongSwan 실습 · XFRM/tcpdump 검증 · 장애 분석 9단계 + 장애 실습 5종 · GRE/Cisco 선택 실습 + netplan 실습 연결 + 문제 15개) — 2026-11-04 | 완료 | [04-보안-4장-ipsec과-site-to-site-vpn.md](./04-보안-4장-ipsec과-site-to-site-vpn.md) |
| 05 | [네트워크 보안 · 5장] SSL/TLS 기반 원격접속 VPN (Remote Access · OpenVPN TUN/Control·Data Channel/tls-crypt · Split/Full Tunnel · VPN Pool 반환 경로 · Easy-RSA PKI · GNS3 실습 · 인증서 폐기/CRL · IPsec 비교표 · AWS Client VPN + 문제 15개) — 2026-11-04 | 완료 | [05-보안-5장-ssl-tls-기반-원격접속-vpn.md](./05-보안-5장-ssl-tls-기반-원격접속-vpn.md) |
| 06 | [네트워크 보안 · 6장] Wireshark와 tcpdump 패킷 분석 (캡처 위치·윤리 · Capture vs Display Filter · tcpdump/TShark/Wireshark · Ethernet·ARP·IPv4·ICMP · TCP Flag/상태/Handshake · 닫힌 Port·DROP·REJECT 비교 · UDP·DNS·HTTP·TLS · Scan · 장애 분석 7단계 + 용어 사전 40여 개 + 문제 15개) — 2026-11-04 | 완료 | [06-보안-6장-wireshark와-tcpdump-패킷-분석.md](./06-보안-6장-wireshark와-tcpdump-패킷-분석.md) |
| 07 | [네트워크 보안 · 7장] 네트워크 정찰과 Nmap 스캐닝 (Passive/Active · 승인·Scope · Bind 주소 · Port 상태 · Discovery/-Pn · Connect vs SYN · UDP · -sV/-O/NSE · Timing·저장·diff · UFW 전후 비교 · Metasploitable2/Juice Shop 미션 · Docker의 UFW 우회 + 용어 사전 + 문제 15개) — 2026-11-05 | 완료 | [07-보안-7장-네트워크-정찰과-nmap-스캐닝.md](./07-보안-7장-네트워크-정찰과-nmap-스캐닝.md) |
| 08 | [네트워크 보안 · 8장] 네트워크 취약점 진단 (진단 vs 침투 테스트 · 절차 7단계 · Baseline · NSE Category · HTTP/SHOP/SSH/TLS 점검 · vulners · Backport 오탐 판정 · CVE/CWE/CPE/CVSS v4.0/KEV/EPSS · 우선순위 · 조치·재진단 · Finding 상태 + 용어 사전 + 문제 15개) — 2026-11-06 | 완료 | [08-보안-8장-네트워크-취약점-진단.md](./08-보안-8장-네트워크-취약점-진단.md) |
| 09 | [네트워크 보안 · 9장] ACL 기반 네트워크 접근제어 (최소 권한·정책 4요소 · 표준 vs 확장 ACL · Wildcard Mask · 첫 일치·암묵적 차단 · in/out · USER_IN/MGMT_IN 실습 · matches 검증 · Stateless vs Stateful · AWS NACL/SG 비교 + 용어 사전 + 문제 15개) — 2026-11-11 | 완료 | [09-보안-9장-acl-기반-네트워크-접근제어.md](./09-보안-9장-acl-기반-네트워크-접근제어.md) |
| 10 | [네트워크 보안 · 10장] NAT/PAT와 경계 네트워크 (사설 주소 · Inside/Outside · PAT 4단계 · Inside/Outside Local/Global · Static/Dynamic/PAT/Static PAT · SNAT/DNAT · NAT≠방화벽 · NAT ACL vs 보안 ACL · VPN NAT Exemption · Outside ACL established · 장애 분석 5단계 + 장애 재현 6종 · 이중 NAT·Hairpin·IPv6 + 용어 사전 + 문제 15개) — 2026-11-12 | 완료 | [10-보안-10장-nat-pat와-경계-네트워크.md](./10-보안-10장-nat-pat와-경계-네트워크.md) |
| 11 | [네트워크 보안 · 11장] DMZ 및 경계 방어 통합 구성 (DMZ 목적·한계 · Zone/Trust Boundary/Default Deny · 2-Leg/3-Leg/Screened Subnet/One-Arm/Cloud DMZ · North-South vs East-West·Lateral Movement · Traffic Matrix · 3-Leg 실습(Static PAT + Outside/DMZ ACL) · 긍정·부정 테스트 · 강화 계층·자주 하는 실수 + 용어 사전 + 문제 15개) — 2026-11-12 | 완료 | [11-보안-11장-dmz-및-경계-방어-통합-구성.md](./11-보안-11장-dmz-및-경계-방어-통합-구성.md) |
| 12~ | (다음 자료 받는 대로 확정) | 예정 | |

## 주의

- 실습 장비 비밀번호, VPN 사전 공유키(PSK), 인증서 개인키는 올리지 말고 <PASSWORD>, <PSK>처럼 가려서 적습니다.
- 스캔(Nmap)·취약점 진단 실습은 **학원 실습망 / 내 가상머신**에서만 합니다. 허락받지 않은 대상에 스캔하면 불법이 될 수 있습니다.
- 강의 자료 원문을 그대로 옮기지 않고, 이해한 내용과 직접 해 본 결과 위주로 적습니다.
