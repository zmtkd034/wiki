# 📗 [기말평가] ELK를 활용한 AI 보안 운영 — 이론 정리 (1~5장)

> 📗 **기말평가 범위** 과목입니다. → [기말 대비 자료 모음](../exam/final/README.md)

> 과목 **"ELK를 활용한 AI 보안 운영"** 의 이론 부분만 정리한 노트입니다. **설치 · 설정 파일 작성 · 명령어 · 화면 조작 같은 실습 절차는 뺐고**, 개념 · 구조 · 판단 기준 · 용어만 남겼습니다.
> 강의 자료를 내 말로 풀어 쓴 것이며 원문을 옮기지 않았습니다. 💡 표시는 앞 과목(네트워크 보안 · 방화벽 · AI)과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 🔗 강의 자료 | [Notion · ELK를 활용한 AI 보안 운영](https://narrow-theater-918.notion.site/ELK-AI-3eab92d6e7ac80fdb33bf5300d926121) |
| ✍️ 한 줄 요약 | 흩어진 로그를 **중앙으로 모아(Filebeat → Logstash) · 공통 필드로 정리하고(파싱 · ECS 정규화) · 저장 · 검색하고(Elasticsearch) · 탐지 · 시각화(Kibana · KQL · Lens) · ML로 이상을 찾되**, **경보 ≠ 공격 확정**이고 **AI는 보조, 최종 판단은 분석가** |
| 📑 구성 | [1장 보안 운영과 ELK](#1장-elk-기반-보안-운영의-이해) · [2장 수집 구조](#2장-elk-환경과-보안-로그-수집-이론만) · [3장 파싱 · ECS](#3장-보안-로그-파싱과-ecs-정규화) · [4장 탐지 · 시각화](#4장-kibana-기반-탐지와-시각화) · [5장 ML 이상 탐지](#5장-머신러닝-기반-이상-탐지) · [용어 사전](#-용어-사전) · [자기 점검](#-자기-점검) · [한 장 요약](#-한-장-요약) |

## 🧭 한눈에 보기

> 🍼 **비유**: 건물 곳곳의 CCTV · 출입기록 · 경보기(= 서버 · 방화벽 · 웹 로그)를 **관제실 한 곳으로 모아**, 같은 양식으로 정리하고, 수상한 패턴을 찾아내는 **보안 관제 시스템**. AI는 관제 요원 옆의 **보고서 초안 작성 비서**일 뿐, 경찰을 부를지는 요원이 정한다.

```text
로그 파일 → Filebeat(수집) → Logstash(파싱 · 정규화) → Elasticsearch(저장 · 검색 · 집계) → Kibana(검색 · 시각화 · 탐지)
                                                                                   ↓
                                                         분석가 조사 → (선별 · 비식별화) → 생성형 AI 보조 → 원본 대조 · 최종 판단
```

⚠️ **ELK의 E · L · K 순서는 데이터 처리 순서가 아니다.** 실제 흐름은 **수집 → 처리 → 저장 → 조회**. 그리고 **로그는 Elasticsearch에 저장**되고 Kibana는 그걸 **보여 줄 뿐**이다.

---

# 1장. ELK 기반 보안 운영의 이해

## 1-1. 보안 운영에서 로그가 필요한 이유

**로그 한 줄만으로는 판단할 수 없다.** SSH 로그인 실패 1건은 사용자 실수일 수도, 공격일 수도 있다. **같은 출발지 IP에서 짧은 시간에 여러 계정 실패가 반복**되면 그때 무차별 대입을 **의심**한다 → 개별 로그가 아니라 **여러 로그의 관계**를 본다

| 로그의 역할 | 예 |
|---|---|
| **이상 징후 발견** | 평소와 다른 로그인 시간, 비정상적으로 많은 요청, 반복 인증 실패 |
| **공격 경로 추적** | 방화벽 → 웹 → OS → 앱 로그를 **시간순으로 연결** |
| **피해 범위 확인** | 같은 IP · 계정 · 파일 Hash · 도메인이 다른 시스템에도 있는지 |
| **대응 근거 확보** | IP 차단 · 계정 잠금 · 서버 격리의 근거 |

**서버마다 직접 로그를 보는 방식의 한계**: 서버마다 접속해야 함 · 위치 · 형식이 제각각 · 오래된 로그는 순환 · 삭제 · **여러 시스템을 시간순 비교 어려움** · 통계 · 실시간 탐지 · 공유 어려움 → **중앙 수집 + 공통 필드 + 검색 · 시각화 플랫폼**이 필요

⚠️ 검색 결과가 없다고 **공격이 없었다고 단정 ❌** (검색 범위 밖 · 순환된 파일 · 다른 인증 방식 가능)

## 1-2. 로그 · 이벤트 · 경보 · 인시던트 ⭐⭐⭐

| 구분 | 뜻 | 예 |
|---|---|---|
| **로그 (Log)** | 시스템이 만든 **원시 기록** | SSH 로그인 실패 한 줄 |
| **이벤트 (Event)** | 필드가 추출된 **분석 가능한 활동 정보** | 출발지 IP · 사용자가 추출된 로그인 실패 |
| **경보 (Alert)** | **탐지 조건을 만족**한 이벤트 | 5분 동안 같은 IP 로그인 실패 10회 이상 |
| **인시던트 (Incident)** | **조사 · 대응이 필요한 사건 단위** (여러 경보 · 로그를 묶음) | 포트 스캔 → SSH 반복 시도 → 로그인 성공 → 관리자 명령 = **계정 침해 의심** |

> ⭐ **경보 발생 = 공격 확정 ❌.** 정상 관리 작업 · 취약점 점검 · 사용자 반복 실수도 경보를 만든다 → 원본 로그와 주변 이벤트로 **오탐 여부 판단**

- 탐지 **규칙**(예: 10건 이상)은 아직 경보가 아니라 **평가 기준**. 규칙이 실행돼 만든 알림이 경보
- 목적지 22번 접속만으로 **포트 스캔이라 단정 ❌** (여러 포트 · 호스트 탐색 패턴이 필요), 인증 실패 10건 ≠ **계정 탈취 성공**

> 💡 방화벽 12장 "alert · high ≠ 침해 성공", "Deny ≠ 공격"과 같은 원칙.

## 1-3. 중앙집중식 로그 관리

= 여러 시스템의 로그를 **하나의 중앙 플랫폼으로 수집해 저장 · 검색 · 분석**

**자동으로 다 해결해 주지는 않는다** → 함께 고려할 것: 수집 대상 · 우선순위, 발생량 · 저장 용량, **보관 기간**, ⭐ **시스템 간 시간 동기화(NTP)**, 개인정보 보호, **전송 구간 보호**, 접근 권한, **위 · 변조 방지**, 탐지 규칙의 **오탐 · 미탐**, 장애 시 데이터 손실 방지

> ⭐ 시간이 맞지 않으면 여러 로그를 **시간순으로 연결할 수 없다** (네트워크 보안 10장 · 방화벽 2장 NTP와 같은 이야기)

## 1-4. SIEM ⭐⭐

✍️ **SIEM (Security Information and Event Management)** = 다양한 시스템 · 보안 장비의 로그를 **수집 · 정규화 · 검색 · 상관분석 · 탐지 · 경보 · 조사**하는 보안 운영 플랫폼

| 구성 | 중점 |
|---|---|
| **SIM** (Security Information Management) | 로그 **수집 · 저장 · 검색 · 보고 · 규정 준수** |
| **SEM** (Security Event Management) | **실시간 분석 · 상관분석 · 탐지 · 경보** |

| SIEM 기능 | 뜻 |
|---|---|
| 수집 | 서버 · 네트워크 · 보안 장비 로그 가져오기 |
| **파싱** | 원본 한 줄에서 시간 · IP · 사용자 등 **필드 추출** |
| **정규화** | 제품마다 다른 필드 이름을 **공통 형식으로** |
| 저장 · 검색 | 중앙 보관, 조건 검색 |
| ✍️ **상관분석** | **여러 데이터 소스의 관련 이벤트를 연결** |
| 탐지 · 경보 | 규칙 · 임계값으로 의심 활동을 찾아 알림 |
| 시각화 · 조사 · 보고 | 대시보드, 원본 근거 확인, 보고서 |

## 1-5. ELK와 Elastic Stack ⭐⭐⭐

| 구성요소 | 핵심 역할 | 보안 운영 예 |
|---|---|---|
| ✍️ **Elasticsearch** | **저장 · 검색 · 집계** | 로그인 실패 저장, IP별 집계 |
| ✍️ **Logstash** | **수집 · 파싱 · 변환** (Input → Filter → Output) | SSH 로그에서 사용자 · IP 추출 |
| ✍️ **Kibana** | **검색 · 시각화 · 탐지** (웹 화면) | KQL 검색, 대시보드, 경보 확인 |
| ✍️ **Filebeat** | **경량 수집기** — 서버의 로그 파일을 읽어 전달 | auth.log 새 줄을 Logstash로 |

- **ELK** = Elasticsearch + Logstash + Kibana. 이후 Beats · Agent · 보안 · 관측 기능이 붙어 ✍️ **Elastic Stack**
- Filebeat는 ELK 약어엔 없지만 **대상 서버에서 가볍게** 로그를 읽어 보내는 역할 (무거운 처리기를 서버마다 돌리지 않으려고)
- ELK 가치: 흩어진 로그를 **한곳에** · 텍스트를 **필드로** · **빠른 검색** · **상관분석**(같은 source.ip로 방화벽 · 웹 · Linux 활동을 한 번에) · 시각화 · 탐지

### Elasticsearch 핵심 용어 ⭐⭐

| 용어 | 뜻 | 🍼 비유 |
|---|---|---|
| ✍️ **Document** | 저장되는 **데이터 한 건** (보통 JSON) | 표의 **한 행** |
| ✍️ **Field** | Document를 이루는 **개별 항목** (source.ip, user.name …) | 표의 **칸** |
| ✍️ **Index** | Document들을 모아 둔 **저장 단위** | 표(테이블) |
| ✍️ **Mapping** | 각 Field의 **데이터 형식** 정의 | 칸마다 "날짜 · 숫자 · 글자" 지정 |

| 필드 | 알맞은 형식 | 이유 |
|---|---|---|
| @timestamp | **date** | 시간 범위 검색 · 정렬 |
| source.ip | **ip** | IP 검색 · 네트워크 범위 처리 |
| source.port · event.severity | integer / long | 숫자 비교 · 집계 |
| user.name | **keyword** | **정확한 값** 검색 · 집계 |
| message | **text** | 원본 메시지 **전문(全文) 검색** |

→ 포트가 문자열, 시간이 일반 텍스트로 저장되면 **범위 검색 · 정렬이 어려움** → 저장 전에 형식 설계

| 분석 작업 | 뜻 | 예 |
|---|---|---|
| **검색** | 조건에 맞는 **개별 이벤트** 찾기 | source.ip가 203.0.113.50인 이벤트 |
| ✍️ **집계** | 이벤트를 묶어 **통계** 계산 | 출발지 IP별 건수, 시간대별 추세 |

⏰ **시간대**: Elasticsearch는 @timestamp를 **UTC로 저장**(끝의 Z = UTC), Kibana가 **표시 시간대(KST)** 로 바꿔 보여 준다. 원본에 연도 · 시간대가 없으면 **파싱 규칙으로 보완**

### Logstash 처리 구조

✍️ **Input → Filter → Output** (받기 → 파싱 · 변환 → 보내기)

- **파싱** = 원본에서 값 꺼내기 / **정규화** = 공통 이름으로 바꾸기 (src · src_ip · client_ip · remote_addr → 전부 **source.ip**)

### Kibana 주요 화면

| 화면 | 역할 |
|---|---|
| ✍️ **Discover** | Document를 검색하고 **원본 내용 확인** (조사 도구) |
| **KQL** | 이벤트 **필터링** 언어 (⚠️ 횟수 계산 · 경보 생성은 못 함) |
| Visualization · ✍️ **Dashboard** | 차트 · 표, 여러 시각화를 한 화면에 |
| 탐지 · 조사 | 규칙 · 임계값으로 경보 → 분석가가 원본 조사 (**탐지 규칙 ≠ 공격 자동 확정**) |
| ✍️ **Data View** | Kibana가 **어느 인덱스를 검색할지 연결**하는 설정 (데이터를 복사해 저장하는 곳 ❌) |

### Filebeat vs Syslog ⭐

| | Filebeat | Syslog |
|---|---|---|
| 정체 | 서버에 설치하는 **수집 프로그램** | 로그 메시지 **형식 · 프로토콜 계열** (제품 이름 ❌) |
| 방식 | 서버의 **로그 파일을 읽어** 전달 | **장비가 직접 중앙 수신기로 전송** |
| 적합 | 서버 파일 로그 | 방화벽 · 네트워크 장비 |

→ 장비 로그는 Logstash가 직접 받거나, rsyslog가 파일로 쓰고 Filebeat가 읽어도 된다. **모든 로그가 Syslog 서버를 거쳐야 하는 건 아님**

## 1-6. 보안 운영 활용 사례

| 사례 | 확인할 것 |
|---|---|
| **SSH 무차별 대입** | 같은 IP 반복 실패 · 대상 계정 · **실패 후 성공 여부** · 방화벽 · 관리자 권한 사용 |
| **웹 스캔** | 짧은 시간 여러 URL · **404 반복** · **/admin · /.env · /wp-login.php** 같은 민감 경로 · User-Agent · 빈도 |
| **방화벽 위협 로그** | Severity · 위협 이름 · **허용/차단 여부** · 같은 IP가 다른 내부 시스템에도 접근했나 |
| **계정 이상 행위** | 평소와 다른 시간 로그인 · 한 계정 여러 IP · 로그인 직후 sudo · 한 IP가 여러 계정 |
| **장애 vs 보안 이벤트** | 오류 · 트래픽 증가가 **항상 공격은 아님** (배포 실수 · 정상 사용자 증가) |

## 1-7. ELK와 생성형 AI의 역할 구분 ⭐⭐⭐

| | ELK | 생성형 AI | 분석가 |
|---|---|---|---|
| 역할 | 수집 · 저장 · 검색 · 탐지 | 요약 · 위험도 초안 · 추가 조사 항목 · 대응 초안 · 보고서 초안 | **원본 조사 · 최종 판단** |
| 한계 | 탐지 = 확정 ❌ | ✍️ **할루시네이션**(없는 사실 생성) | |

**AI 사용 6원칙** ⭐

1. 전체 로그가 아니라 **조사에 필요한 이벤트만**
2. **개인정보 · 인증정보 · 내부 기밀 제거** (✍️ **비식별화**)
3. **로그에 없는 사실을 만들지 말라고 지시**
4. AI가 제시한 근거를 **원본 로그에서 다시 확인**
5. **위험도 · 대응 여부는 분석가가 결정**
6. 계정 차단 · 서버 격리를 **AI가 직접 실행하지 않게**

- 비식별화의 함정: **가명은 같은 대상에 일관되게** (모두 같은 이름으로 바꾸면 여러 계정 공격을 한 계정으로 오해), 이름만 바꾸고 **이메일 등 다른 식별자를 남기면 불충분**
- AI가 "계정 탈취 성공"이라고 해도 실패 기록 10건뿐이면 → **"성공 여부 미확인"** 으로 고치고 로그인 성공 기록 · 정상 작업 여부를 **추가 조사 항목**으로. AI의 집계 숫자도 원본과 대조

> 💡 방화벽 12장 Bedrock 분석(요약 · 마스킹 · "로그 이상 결론 금지" · 사람 검수 · Human-in-the-Loop)과 완전히 같은 원칙.

## 1-8. 판단은 "확인된 사실 → 가능한 원인 → 추가 증거" 순서

| 추가 확인 자료 | 목적 | 해석 시 주의 |
|---|---|---|
| SSH 로그인 성공 기록 | 실패 후 성공했나 | 성공도 정상 사용자일 수 있음 |
| 계정 사용 이력 · 작업 일정 | 정상 관리 작업인가 | **자동화 작업의 오래된 비밀번호**도 반복 실패 유발 |
| 방화벽 Traffic Log | 허용 · 차단 확인 | **트래픽 허용 ≠ 인증 성공** |
| 다른 목적지 인증 로그 | 같은 출발지 활동 범위 | **공유 NAT 주소일 수 있어 IP로 개인 특정 ❌** |
| sudo · 감사 · 프로세스 기록 | 접속 이후 행위 | 감사 설정이 없으면 기록 안 될 수 있음 |

## 1-9. 단계별 확인 기준 (어디서 막혔나) ⭐

| 단계 | 확인할 사실 | 이상 시 먼저 볼 것 |
|---|---|---|
| 원본 생성 | 활동이 실제 로그로 남았나 | 서비스 로그 설정 · 파일/journal 위치 |
| **Filebeat 수집** | 정확한 파일을 읽나 | 경로 · **읽기 권한** · 전송 오류 |
| **Logstash 파싱** | 받고 필드를 추출했나 | 입력 방식 · 원본 형식 · 파싱 오류 |
| **Elasticsearch 저장** | 예상 인덱스에 있나 | 출력 대상 · 인증 · Mapping |
| **Kibana 검색** | 조회 범위에 포함됐나 | **Data View · 시간 범위** · 검색 필드 · 값 |

- Kibana에 결과가 없다고 **Elasticsearch를 재설치 ❌** → 한 단계씩
- ⚠️ **이벤트 발생 시각 ≠ 수집 시각**: 오래된 샘플 로그를 오늘 넣었으면 **최근 시간만 검색할 때 안 보인다**

---

# 2장. ELK 환경과 보안 로그 수집 (이론만)

> 2장은 대부분 실습(Docker Compose 실행 · 설정 작성)이라 **구조와 문제 해결 순서만** 남겼습니다.

- 2장의 핵심 = **수집 흐름 확인**: 샘플 로그 → **Filebeat → Logstash → Elasticsearch → Kibana Discover**
- 이 단계에선 필드 파싱을 안 하므로 **원본 내용이 message 필드에 문자열로 저장되는 게 정상** (파싱 · 정규화는 3장)
- 수집 대상 3종: **Linux 인증 로그 · Nginx Access Log · Palo Alto Threat Log**
- Elastic Stack 구성요소는 **모두 같은 버전**으로 맞춘다
- 원본 수집 인덱스 = **security-raw-***

### 수집 장애 확인 순서 ⭐ (앞에서부터 하나씩)

1. 샘플 로그 **파일이 존재**하는가
2. Filebeat가 **파일을 발견**했는가
3. Filebeat가 **Logstash에 연결**됐는가
4. Logstash **Pipeline이 정상 시작**됐는가
5. Logstash가 **Elasticsearch에 연결**됐는가
6. **인덱스가 생성**됐는가
7. Kibana **Data View**가 올바른가
8. Discover **시간 범위 · KQL Filter**가 올바른가

- Elasticsearch가 안 뜨는 흔한 원인: Linux 커널 설정 값(메모리 맵 수) · **메모리 부족** (Heap을 임의로 너무 낮추면 더 불안정)

> 💡 1장 "단계별 확인 기준"과 같은 사고방식. 네트워크 장애를 계층별로 좁히는 것과도 같다.

---

# 3장. 보안 로그 파싱과 ECS 정규화

## 3-1. 비정형 로그 → 구조화 이벤트

로그 전체가 하나의 **message 문자열**이면 어려운 것: IP별 건수 · 사용자별 실패 횟수 · 포트 범위 검색 · 성공/실패 비율 · **Linux · Nginx · 방화벽 이벤트 연결**

→ 파싱해서 **JSON 구조화 이벤트**(@timestamp · host · source · user · event · process …)로 만든다

## 3-2. 파싱 vs 정규화 ⭐⭐⭐

| 구분 | 질문 | 예 |
|---|---|---|
| ✍️ **파싱 (Parsing)** | 원본에서 **어떤 값을 꺼낼까** | 203.0.113.50을 client_ip로 추출 |
| ✍️ **정규화 (Normalization)** | 꺼낸 값을 **어떤 공통 이름으로** 저장할까 | client_ip → **source.ip** |

→ 세 제품 로그가 모두 **source.ip**를 쓰면 **검색 한 번**으로 같은 IP의 전체 활동을 조회

## 3-3. ECS (Elastic Common Schema) ⭐⭐⭐

✍️ **ECS** = 다양한 데이터 소스의 이벤트를 **일관된 필드 이름 · 구조**로 표현하는 **공통 스키마**

**장점**: 제품이 달라도 **같은 검색식 재사용** · 대시보드 · 탐지 규칙을 여러 소스에 적용 · 출발지/목적지/사용자 의미 명확 · **생성형 AI에 줄 이벤트 구조도 일관**

| ECS 필드 | 뜻 | 예 |
|---|---|---|
| **@timestamp** | **실제 이벤트 발생 시간** (수집 시간 ❌) | 2026-09-21T10:02:03+09:00 |
| ✍️ **event.original** | **파싱 전 원본 로그** (보존) | 원본 문자열 |
| event.kind | 최상위 종류 | event, alert |
| event.category | 일반 범주 | authentication, web, network |
| event.type | 동작 유형 | start, access |
| **event.action** | 구체적 동작 | ssh_login_failed, (방화벽) allow · block |
| **event.outcome** | 성공 · 실패 결과 | success, failure |
| **event.dataset** | 소속 데이터셋 | linux.auth, nginx.access |
| event.severity | 숫자 심각도 | 70, 90 |
| host.name | 발생 Host | web01 |
| **source.ip / source.port** | 출발지 | 203.0.113.50 / 52134 |
| destination.ip / destination.port | 목적지 | 10.0.20.10 / 443 |
| user.name | 사용자 | root |
| url.original · http.response.status_code | 웹 요청 · 응답 코드 | /admin · 404 |
| rule.name · threat.indicator.name | 방화벽 규칙 · 위협 이름 | |

### ECS 적용 시 주의 ⭐

ECS 이름만 맞춘다고 끝이 아니다:
- source.ip가 **실제 출발지**인가, destination.ip가 **실제 대상**인가
- event.action 값이 로그 종류별로 **일관적**인가
- ⭐ **event.outcome을 방화벽 allow/block과 혼동하지 않았나** → 방화벽의 allow · block · alert는 **장비가 한 동작이므로 event.action**, event.outcome은 **인증 성공 · 실패처럼 결과가 명확할 때**
- 포트 · 상태 코드가 **숫자로** 저장됐나
- **@timestamp가 수집 시간이 아니라 발생 시간**인가
- 원본이 **event.original에 보존**됐나

## 3-4. Logstash Filter (개념)

| Filter | 하는 일 |
|---|---|
| **조건문 (if)** | 로그 종류(log_type)별로 **다른 Filter** 적용 |
| ✍️ **Grok** | **정규식 패턴**으로 비정형 문자열에서 필드 추출 (IP · USERNAME · POSINT · WORD · SYSLOGTIMESTAMP · HTTPDATE · GREEDYDATA 등 패턴 이름 사용) |
| **CSV** | 쉼표 구분 로그(예: **Palo Alto CSV 로그**)를 열 단위로 분리 |
| ✍️ **Date** | 시간 문자열을 **@timestamp(date)** 로 변환 (연도 · 시간대 보완) |
| **Mutate** | 필드 이름 변경 · 복사 · 형식 변환 (예: message → event.original 복사) |

- Grok **DATA** = 가능한 짧게, **GREEDYDATA** = 가능한 길게 일치
- Linux Syslog 시간엔 **연도가 없어** 파싱 때 붙여야 함, 시간대 설정이 Kibana와 일치해야

## 3-5. 파싱 실패 이벤트 격리 ⭐⭐

| 실패 Tag | 의미 |
|---|---|
| ✍️ **_grokparsefailure** | Grok 패턴과 원본이 **불일치** |
| _csvparsefailure | CSV 열 분리 오류 |
| ✍️ **_dateparsefailure** | 시간 문자열 **변환 실패** |
| _unknown_log_type | 등록 안 된 로그 종류 |

- ⭐ 실패 이벤트를 **삭제하지 않고 별도 인덱스(security-deadletter-*)에 보관** → 나중에 패턴 고쳐 **재처리** 가능, 정상 분석 데이터에 잘못된 이벤트가 섞이지 않음
- 정상 이벤트 = **security-logs-*** / 원본 = **security-raw-***
- (교육용 deadletter 인덱스는 Logstash 공식 **Dead Letter Queue** 기능과 **완전히 같은 뜻은 아님**)

## 3-6. 원본 vs 정규화 데이터 비교

| Raw Data View | Normalized Data View |
|---|---|
| @timestamp · log_type · **message** · 파일 경로 | **source.ip · destination · user.name · event.action · event.outcome** … |
| 원본 확인용 | **필드 기반 검색 · 집계**용 |

**자주 생기는 문제 (개념)**: 모든 이벤트가 deadletter로 → **Tag와 원본 비교** / 새 필드가 Kibana에 안 보임 → **Data View 필드 새로 고침** / 시간이 안 보임 → **@timestamp 형식 · 시간대 · Kibana 시간 범위** / 원본이 사라짐 → **event.original 복사 순서** 확인

---

# 4장. Kibana 기반 탐지와 시각화

## 4-1. 이벤트 → 탐지 → Finding → Alert → Incident

| 구분 | 뜻 | 예 |
|---|---|---|
| **Event** | 개별 기록 | SSH 실패 1건 |
| **Detection condition** | 확인할 이벤트를 고르는 **기준** | 같은 IP 실패 4건 이상 |
| ✍️ **Finding** | 조건을 만족해 **조사 대상으로 고른 결과** | 203.0.113.77의 반복 실패 |
| **Alert** | 탐지 엔진이 **자동 생성한 경보** | 운영 환경 자동 생성 |
| **Incident** | 여러 증거를 종합한 **보안 사고** | 키 노출 + 계정 탈취 + C2 통신 |

## 4-2. 좋은 탐지 기준의 구성 요소 ⭐⭐⭐

| 요소 | 질문 | 예 |
|---|---|---|
| **Data source** | 어떤 로그? | linux.auth |
| **Event condition** | 어떤 이벤트? | ssh_login_failed |
| ✍️ **Entity** | **무엇을 기준으로 묶나?** | source.ip |
| ✍️ **Threshold** | 몇 회 이상? | 4회 |
| ✍️ **Time window** | 어느 시간 안에서? | 10분 |
| **Severity** | 우선순위 | Medium |
| **Exception** | 제외할 정상 활동 | 승인된 취약점 진단 IP |
| **Evidence** | 판정에 필요한 추가 정보 | 로그인 성공 여부 |
| (대응) | 무엇을 할지 | |

## 4-3. KQL (Kibana Query Language) ⭐⭐⭐

✍️ **KQL** = Kibana에서 문서를 **필터링**하는 검색 언어. **데이터를 바꾸지 않고**, **집계(건수 계산)도 직접 하지 않는다** (계산은 Discover · Lens가)

| 문법 | 예 | 뜻 |
|---|---|---|
| 기본 | `event.dataset : "linux.auth"` | 필드 : 값 |
| **and** | `event.dataset : "linux.auth" and event.action : "ssh_login_failed"` | 둘 다 |
| **or** | `user.name : ("root" or "admin" or "ubuntu")` | 하나라도 |
| **not** | `event.dataset : "nginx.access" and not http.response.status_code : 200` | 제외 (⚠️ 중요한 것까지 빼지 않게) |
| **필드 존재** | `threat.indicator.name : *` | 그 필드가 있는 문서 |
| **범위** | `event.severity >= 70` | 숫자 비교 |
| **Wildcard** | `url.original : /admin*` | 패턴 (따옴표 없이, **문자열 필드에만**) |
| **괄호** | `... and (url.original : "/admin" or url.original : "/.env")` | 우선순위 명확히 |

- 정확한 값은 **따옴표**, 패턴은 **따옴표 없이**
- 시간 구간은 보통 **Kibana 시간 선택기**로 (검색식 재사용 쉬움)
- 최종 결과 = **시간 범위 + Data View + KQL + Filter** 조합

## 4-4. 탐지 시나리오 (사고방식)

| 시나리오 | 보는 것 |
|---|---|
| **SSH 무차별 대입** | 같은 source.ip의 실패 **횟수 · 시간 · 대상 계정 수** → 성공 이벤트 있나 |
| **웹 민감 경로 스캔** | /admin · /.env · /wp-login.php · /phpmyadmin, **404 반복**, 요청 빈도 |
| **여러 Dataset 상관분석** | 같은 source.ip로 **방화벽 → 웹 → Linux** 연결 |

- 단일 이벤트가 아니라 **횟수 · 시간 · Entity · 주변 증거**를 함께
- 침해 후엔 **내부 자산이 출발지**가 되므로 destination.ip · user.name · 실행 명령으로 **피벗(pivot)** 해 조사 계속
- 조사 결과는 **저장**해 재사용

## 4-5. Kibana Lens · Dashboard

✍️ **Lens** = 필드를 끌어다 차트 · Metric · Table을 만드는 **시각화 편집기**

| 분석 질문 | 알맞은 표현 |
|---|---|
| 현재 수치는? | **Metric** |
| 시간에 따라 변하나? | **Line · Area** (추세 · 급증) |
| 어떤 항목이 많나? | **Horizontal bar** (순위) |
| 구성 비율은? | Donut · Bar |
| 정확한 세부 값은? | **Table** |

| 집계 | 뜻 |
|---|---|
| **Count of records** | 조건에 맞는 문서 수 |
| ✍️ **Unique count** | **서로 다른 값의 수** (고유 출발지 IP 수) |
| ✍️ **Top values** | 빈도 높은 값 (상위 source.ip) |
| **Date histogram** | 시간 구간별 문서 수 |
| Average · Max | 숫자 통계 |

- 3D 차트 · 과한 색 ❌ → 운영 대시보드는 **짧은 시간에 이상을 파악**하도록
- Dashboard = **요약 · 추세 · 상세 조사 패널**을 한 화면에

## 4-6. 탐지 튜닝과 품질 관리 ⭐⭐

**오탐 vs 미탐 균형**: 탐지가 너무 많으면 중요한 신호를 놓치고(경보 피로), 너무 좁히면 실제 공격을 놓친다

- 오탐 예: **승인된 점검 · VPN 공유 주소** / 미탐 예: 기준을 피하는 **느린 공격 · 분산 공격**

| 튜닝 지표 | 뜻 |
|---|---|
| 탐지 건수 | 기간 내 Finding 수 |
| **오탐 비율** | 조사 후 정상으로 판정된 비율 |
| 중복 비율 | 같은 원인 반복 |
| 조사 소요 시간 | 탐지 → 1차 판정 |
| **Incident 전환율** | 실제 사고로 이어진 비율 |
| **데이터 누락** | 대상 로그가 수집 안 된 시간 |

**예외 처리 원칙**: IP 하나를 **영구 제외 ❌** → 대상 · 업무 목적 · 요청자 · 승인자 · **시작일 · 만료일** · 적용 규칙 · 검토 주기 · **악용 시 보완 통제** 기록. 승인된 스캐너라도 **예상 밖 시간 · 대상 · 경로**면 조사

**데이터 품질 점검** ⭐: 대시보드가 조용한 이유가 **공격이 없어서인지 수집이 멈춰서인지** 구분 → 최근 @timestamp 갱신 · 예상 Dataset 존재 · 빈 필드 증가 · **deadletter 증가** · 시간대 일치 · 저장 공간(쓰기 차단)

**대시보드 해석 한계**: 집계는 시간 · 필터에 따라 바뀜 · **이벤트 건수 ≠ 사용자 수 · 공격자 수** · 한 공격이 여러 로그 생성 · **중복 수집은 건수를 부풀림** · 빈 필드는 집계 제외 · 샘플에서 맞던 임계값이 운영에서도 맞는 건 아님

> 💡 방화벽 10장(Threshold · 오탐 · 미탐), 네트워크 보안 11장 Traffic Matrix의 **Owner · Expiry**와 같은 원칙.

---

# 5장. 머신러닝 기반 이상 탐지

> 5장은 Kibana 화면 실습 위주라 **개념 · 결과 해석 · 규칙과의 비교**만 남겼습니다. (Elastic ML은 유료 구독 또는 Trial이 필요한 기능)

## 5-1. 규칙 기반 탐지 vs ML 이상 탐지 ⭐⭐⭐

| | 규칙 기반 (고정 임계값) | ML 이상 탐지 |
|---|---|---|
| 기준 | 사람이 정한 숫자 ("시간당 35건 넘으면 경보") | **데이터가 스스로 학습한 "평소"** |
| 시간대 차이 | 모든 시간에 같은 기준 | **그 시간대의 평소 값**과 비교 |
| 매일 밤 요청 0에 가까움 | 급감 기준 아래 → **매일 밤 오탐** | **하루 주기를 학습**해 이상 아님 |
| 낮 급증 | 기준을 넘은 시간만 탐지 | 평소 대비 **얼마나 튀었는지**로 탐지 |
| 장점 | **단순 · 설명 쉬움** | **주기 · 패턴 반영, 미지의 변화** |
| 한계 | 주기 무시 → 오탐 · 미탐 | 학습 데이터 필요, **초반엔 판단이 넓음**, 설명 · 해석 필요 |

> 🍼 규칙 = "몇 점 넘으면 무조건 불합격", ML = "이 학생 평소 실력과 비교해서 오늘 이상하게 떨어졌나"

> 💡 방화벽 10장 "Signature vs ML", AI Foundation 지도/비지도 학습과 연결. ML 이상 탐지는 정답 라벨 없이 평소 패턴을 학습하는 **비지도** 방식에 가깝다.

## 5-2. Elastic ML 핵심 용어 ⭐⭐⭐

| 용어 | 뜻 | 🍼 비유 |
|---|---|---|
| ✍️ **Job** | **무엇을 어떻게 분석할지** 정의한 분석 작업 단위 | 분석 과제 하나 |
| ✍️ **Datafeed** | 인덱스에서 데이터를 꺼내 Job에 **공급하는 통로** | 재료 공급 벨트 |
| ✍️ **Bucket span** | 시계열을 나누는 **시간 간격** (예: 1시간) | 몇 시간 단위로 묶어 셀지 |
| ✍️ **Detector** | **분석 함수 + 대상 필드** = 무엇을 이상으로 볼지 | 채점 기준 |
| ✍️ **Influencer** | 이상에 **영향을 준 필드 값** (원인 후보) | 용의자 목록 |
| ✍️ **Anomaly score** | 얼마나 드문 일인지 **0~100 점수** | |

| Detector 함수 예 | 이상으로 보는 것 |
|---|---|
| **count** | 건수가 평소와 다름 |
| **high_count** | 평소보다 **많음** (급증) |
| **low_count** | 평소보다 **적음** (급감 = 서비스 장애 의심) — ⚠️ **급증은 무시** |
| **high_distinct_count** | 고유 값 수가 많음 (예: 한 IP가 유난히 많은 URL → **스캔 의심**) |

> ⭐ **Detector가 무엇을 이상으로 볼지 정한다.** low_count Job에서 "이상 없음"이 나와도 급증이 없었다는 뜻이 아니다 (급감만 보니까).

## 5-3. Job 종류 ⭐⭐

| Job | 답하는 질문 | 예 |
|---|---|---|
| **Single metric** | 지표 **하나**가 평소와 다른가? | 전체 요청 수 급감 |
| **Multi-metric** | 지표를 **값별로 나눠** 각각 평소와 다른가? | 응답 코드(200 · 404 · 503)별 요청 수 |
| **Population** | **다른 개체들(집단)에 비해** 튀는 개체가 있나? | 다른 IP보다 유난히 많은 URL을 요청한 IP (스캔) |

## 5-4. 결과 해석 ⭐⭐⭐

**Single Metric Viewer 읽는 법**

| 화면 요소 | 뜻 |
|---|---|
| 진한 선 | **실제 값** |
| 연한 음영 | 모델이 예상한 **정상 범위(model bounds)** — 선이 안에 있으면 "평소와 같다" |
| 색 점 | **이상 지점** (점수별 색) |

| 색 | Severity | ✍️ Anomaly score | 해석 |
|---|---|---|---|
| 🔴 빨강 | **critical** | **75 이상** | 매우 드문 일 → **우선 확인** |
| 🟠 주황 | major | 50~75 | 드문 일 |
| 🟡 노랑 | minor | 25~50 | 다소 특이 |
| 🔵 파랑 | warning | 25 미만 | 약간 벗어남, 대부분 무시 |

- ⭐ **학습 초반엔 음영이 매우 넓다** → 데이터를 조금밖에 못 봐서 "평소"를 확신 못 함 → 웬만큼 튀어도 이상으로 안 봄. 데이터가 쌓일수록 범위가 좁아진다

| Anomalies 표 열 | 뜻 |
|---|---|
| Time | 이상이 생긴 버킷(시간 구간) |
| Score | 점수 · 색 |
| Detector | 어떤 함수가 찾았나 |
| Found for | 어떤 값에서 (예: 응답 코드 200) |
| Influenced by | 영향 준 필드 값 |
| ✍️ **Actual** | 그 버킷의 **실제 값** |
| ✍️ **Typical** | 모델이 예상한 **평소 값** |
| Description | 실제가 예상보다 몇 배 높은지 · 낮은지 |

- **Anomaly Explorer** = 여러 Job · 여러 개체의 이상을 **시간대별 칸(Swim lane)** 으로 비교
- "No matching anomalies found" = **잘못된 결과가 아니라** 그 Detector 기준으로 이상이 없었다는 뜻

## 5-5. Anomaly Detection vs Outlier Detection ⭐⭐

| | **Anomaly Detection** | **Outlier Detection** |
|---|---|---|
| 데이터 | **시계열** (시간축 있음) | **정적 데이터** (시간축 없음) |
| 질문 | **"언제"** 평소와 달랐나 | 다른 행들과 **동떨어진 행(개체)** 은 누구인가 |
| 비유 | 이 학생의 **오늘 성적이 평소와 다른가** | **반 전체 성적표**에서 튀는 학생은 누구인가 |
| 준비 | 원본 로그 그대로 | **"행 하나 = 개체 하나"** 표로 요약 (예: IP별 요청 수 · 고유 URL 수 · 전송량 → Transform) |

> 💡 ML 결과도 **확률적 판단**: 점수가 높다고 공격 확정 ❌, 원본 로그 · 주변 이벤트로 조사 (방화벽 10장 Score · Threshold와 같은 원칙).

---

# 📖 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| **로그 / 이벤트 / 경보 / 인시던트** | 원시 기록 / 필드로 정리된 활동 / 탐지 조건을 만족한 이벤트 / 조사 · 대응할 사건 |
| **중앙집중식 로그 관리** | 여러 시스템 로그를 한곳에 모아 저장 · 검색 · 분석 |
| **SIEM (SIM + SEM)** | 수집 · 정규화 · 상관분석 · 탐지 · 경보 · 조사 보안 운영 플랫폼 |
| **상관분석** | 여러 소스의 관련 이벤트를 연결 |
| **ELK / Elastic Stack** | Elasticsearch + Logstash + Kibana / + Beats · Agent 등 전체 제품군 |
| **Elasticsearch** | 저장 · 검색 · 집계 엔진 |
| **Logstash** | Input → Filter → Output 데이터 처리 파이프라인 |
| **Kibana** | 검색 · 시각화 · 탐지 웹 화면 |
| **Filebeat** | 서버 로그 파일을 읽어 보내는 경량 수집기 |
| **Syslog** | 로그 메시지 형식 · 전송 프로토콜 계열 |
| **Document / Field / Index / Mapping** | 데이터 한 건 / 항목 / 저장 단위 / 필드 형식 정의 |
| **text vs keyword** | 전문 검색용 / 정확한 값 · 집계용 |
| **Data View** | Kibana가 검색할 인덱스를 연결하는 설정 |
| **Discover** | 원본 이벤트를 검색 · 확인하는 화면 |
| **파싱 / 정규화** | 값 꺼내기 / 공통 이름으로 바꾸기 |
| **ECS** | Elastic 공통 필드 스키마 |
| **event.original** | 파싱 전 원본 로그 보존 필드 |
| **Grok** | 패턴으로 비정형 문자열에서 필드 추출 |
| **_grokparsefailure** | Grok 파싱 실패 Tag |
| **Dead letter 인덱스** | 파싱 실패 이벤트를 따로 보관하는 곳 |
| **KQL** | Kibana 필터링 검색 언어 |
| **Finding** | 탐지 조건을 만족해 조사 대상으로 고른 결과 |
| **Entity / Threshold / Time window** | 묶는 기준 / 임계값 / 시간 구간 |
| **Lens** | Kibana 시각화 편집기 |
| **Unique count / Top values** | 고유 값 수 / 상위 빈도 값 |
| **피벗 (Pivot)** | 한 단서(IP · 사용자)를 기준으로 다른 데이터로 조사를 이어 가기 |
| **Job / Datafeed / Bucket span / Detector / Influencer** | ML 분석 작업 / 데이터 공급 / 시간 간격 / 판단 기준 / 원인 후보 |
| **Anomaly score / Actual / Typical** | 이상 점수(0~100) / 실제 값 / 예상 평소 값 |
| **Single · Multi-metric · Population Job** | 지표 하나 / 값별로 나눠 / 집단 대비 튀는 개체 |
| **Anomaly vs Outlier Detection** | 시계열 "언제" / 정적 데이터 "누가" |
| **할루시네이션 · 비식별화** | AI가 없는 사실을 만드는 것 · 개인정보를 가려 식별 못 하게 |

# 🧠 자기 점검

<details><summary>1. 경보가 발생하면 공격이 확정된 것인가?</summary>

아니다. 정상 관리 작업 · 취약점 점검 · 사용자 실수도 경보를 만든다. 원본 로그와 주변 이벤트로 오탐 여부를 판단한다.
</details>

<details><summary>2. SIM과 SEM의 차이는?</summary>

SIM = 수집 · 저장 · 검색 · 보고 · 규정 준수, SEM = 실시간 분석 · 상관분석 · 탐지 · 경보. 현재 SIEM은 둘을 통합.
</details>

<details><summary>3. Elasticsearch · Logstash · Kibana · Filebeat의 역할은? 로그는 어디에 저장되나?</summary>

ES = 저장 · 검색 · 집계, Logstash = 수집 · 파싱 · 변환, Kibana = 검색 · 시각화 · 탐지, Filebeat = 서버 로그 파일 경량 수집. **로그는 Elasticsearch에 저장**되고 Kibana는 조회만 한다.
</details>

<details><summary>4. user.name은 keyword, message는 text로 두는 이유는?</summary>

keyword = 정확한 값 검색 · 집계, text = 원본 메시지 전문 검색.
</details>

<details><summary>5. 파싱과 정규화의 차이는?</summary>

파싱 = 원본에서 값을 꺼내기(203.0.113.50 → client_ip), 정규화 = 공통 이름으로 바꾸기(client_ip → source.ip).
</details>

<details><summary>6. 방화벽의 allow · block을 ECS의 어느 필드에 넣나? event.outcome은 언제 쓰나?</summary>

장비가 한 동작이므로 **event.action**. event.outcome은 인증 성공 · 실패처럼 결과가 명확할 때.
</details>

<details><summary>7. 파싱 실패 이벤트를 삭제하지 않고 별도 인덱스에 두는 이유는?</summary>

나중에 패턴을 고쳐 재처리할 수 있고, 정상 분석 데이터에 잘못된 이벤트가 섞이지 않는다.
</details>

<details><summary>8. KQL로 "5분 동안 10회 이상"을 계산할 수 있나?</summary>

없다. KQL은 문서를 필터링만 한다. 횟수 · 시간 구간 계산은 집계 · 탐지 규칙에서 정의한다.
</details>

<details><summary>9. 좋은 탐지 기준의 요소 5가지 이상은?</summary>

Data source · Event condition · Entity · Threshold · Time window · Severity · Exception · Evidence · 대응.
</details>

<details><summary>10. 대시보드가 조용하다면 무엇을 먼저 확인하나?</summary>

공격이 없어서인지 **수집이 멈춰서인지**: 최근 @timestamp 갱신 · 예상 Dataset 존재 · deadletter 증가 · 시간대 · 저장 공간.
</details>

<details><summary>11. 매일 밤 요청이 0에 가까워지는 서비스에서 고정 임계값과 ML의 차이는?</summary>

고정 임계값은 매일 밤 급감 경보(오탐), ML은 하루 주기를 학습해 이상으로 보지 않는다.
</details>

<details><summary>12. Bucket span · Detector · Influencer는?</summary>

시계열을 나누는 시간 간격 / 분석 함수 + 대상 필드(무엇을 이상으로 볼지) / 이상에 영향을 준 필드 값(원인 후보).
</details>

<details><summary>13. Anomaly score 75 이상의 등급과 Actual · Typical의 뜻은?</summary>

critical(빨강, 우선 확인). Actual = 실제 값, Typical = 모델이 예상한 평소 값.
</details>

<details><summary>14. Anomaly Detection과 Outlier Detection의 차이는?</summary>

Anomaly = 시계열에서 "언제" 평소와 달랐나, Outlier = 시간축 없는 데이터에서 다른 개체와 동떨어진 "누구"인가.
</details>

<details><summary>15. 생성형 AI에 로그를 줄 때 지켜야 할 원칙 3가지는?</summary>

필요한 이벤트만 · 개인정보 등 비식별화 · 로그에 없는 사실 생성 금지 지시 · 근거를 원본과 대조 · 최종 판단은 분석가 · AI가 직접 조치 실행 ❌ 중 3가지.
</details>

# 📄 한 장 요약

- 로그 한 줄로는 판단 불가 → **여러 로그의 관계**, 결과 없음 ≠ 공격 없음
- **로그 → 이벤트 → 경보 → 인시던트**, ⭐ **경보 ≠ 공격 확정**
- 중앙 로그 관리 = 자동 해결 ❌, ⭐ **시간 동기화(NTP)** · 보관 · 보호 · 오탐/미탐
- **SIEM = SIM(수집 · 보고) + SEM(실시간 · 상관분석 · 탐지)**
- **ELK**: Elasticsearch(저장 · 검색 · 집계) · Logstash(Input → Filter → Output) · Kibana(검색 · 시각화 · 탐지) + **Filebeat**(경량 수집). E · L · K ≠ 처리 순서, **저장은 Elasticsearch**
- **Document · Field · Index · Mapping**, keyword(정확 · 집계) vs text(전문 검색), @timestamp는 **UTC 저장**
- Filebeat(파일 읽기) vs **Syslog**(장비가 전송하는 형식 · 프로토콜)
- 단계별 장애 확인: 원본 → Filebeat → Logstash → Elasticsearch → **Data View · 시간 범위**
- **파싱(꺼내기) vs 정규화(공통 이름)**, ✍️ **ECS**, **event.original 보존**, 방화벽 allow/block = **event.action**
- Grok · CSV · Date · Mutate, 실패 Tag(**_grokparsefailure** · _dateparsefailure) → **deadletter 인덱스에 보관**
- 탐지 기준 = **Data source · 조건 · Entity · Threshold · Time window · Severity · Exception · Evidence**
- **KQL = 필터링만** (and · or · not · 존재 * · 범위 · Wildcard), 집계는 Lens
- **Lens**: Metric · Line · Bar · Table / Count · **Unique count** · **Top values** · Date histogram
- 튜닝: **오탐 vs 미탐**, 예외는 **만료일 · 승인 · 보완 통제**, 조용한 대시보드 = **수집 중단 의심**, 건수 ≠ 공격자 수
- **규칙 vs ML**: 고정 기준 vs 학습한 평소(주기 반영)
- ML: **Job · Datafeed · Bucket span · Detector · Influencer**, low_count는 급감만
- **Single · Multi-metric · Population**, Score **75+ critical**, **Actual vs Typical**, 초반엔 정상 범위가 넓음
- **Anomaly(시계열 "언제") vs Outlier(정적 "누가")**
- AI는 **요약 · 초안 보조**, ⭐ **필요한 것만 · 비식별화 · 지어내지 않게 · 원본 대조 · 분석가가 최종 판단 · AI가 조치 실행 ❌**
