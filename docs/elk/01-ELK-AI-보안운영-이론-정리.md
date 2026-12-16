# ELK로 하는 AI 보안 운영 1~5장 — 핵심 정리

> 기말 범위 · [기말 자료 모음](../exam/final/README.md)
> 중요한 것만 남겨서 내 말로 정리. 실습 절차는 뺐다.

## 한 줄 요약

로그를 **모으고(Filebeat) → 다듬고(Logstash) → 저장하고(Elasticsearch) → 보고 찾는다(Kibana)**.

- <mark>ELK의 E·L·K 순서는 처리 순서가 아니다.</mark> 실제 흐름은 수집 → 처리 → 저장 → 조회
- <mark>로그는 Elasticsearch에 저장되고, Kibana는 보여주기만 한다</mark>

---

## 1장. 보안 운영과 로그

- 로그 한 줄로는 판단 못 함 → 여러 로그를 이어서 봐야 한다
- <mark>검색 결과가 없다고 공격이 없었던 건 아니다</mark> (검색 범위 밖, 지워진 로그일 수도)
- 로그 → 이벤트 → **경보** → 인시던트
  - <mark>경보가 떴다고 공격 확정이 아니다</mark>. 정상 작업·점검·사용자 실수도 경보를 만든다 → 원본 로그로 오탐인지 확인
- 로그를 한곳에 모아도 저절로 해결되진 않는다. 특히 <mark>서버들 시간(NTP)이 안 맞으면 순서대로 이어볼 수가 없다</mark>
- **SIEM** = SIM(수집·보고) + SEM(실시간 탐지·상관분석)
- 구성: Elasticsearch(저장·검색) / Logstash(Input → Filter → Output) / Kibana(검색·시각화) / Filebeat(가벼운 수집기)
- **AI 사용 원칙**: 요약·초안 정도만 맡기고, <mark>필요한 것만·개인정보 가리고·원본과 대조·최종 판단은 사람·AI가 직접 조치 X</mark>
- 판단 순서: 확인된 사실 → 가능한 원인 → 추가로 볼 증거

## 2장. 수집 흐름

샘플 로그 → Filebeat → Logstash → Elasticsearch → Kibana Discover

- 안 보이면 단계별로: 원본 → Filebeat → Logstash → Elasticsearch → Data View·시간 범위
- <mark>로그가 생긴 시각 ≠ 수집된 시각</mark>. 옛날 로그를 오늘 넣었으면 "최근 15분"으로 검색하면 안 보인다

## 3장. 파싱과 ECS 정규화

- **파싱** = 한 줄 로그에서 값을 꺼내기 / **정규화** = 이름을 공통 규칙으로 맞추기
- **ECS** = Elastic의 공통 필드 이름 규칙 (`source.ip`, `event.outcome` 등)
  - 원본은 `event.original`에 보존
  - <mark>방화벽 allow/block은 `event.action`</mark> (장비가 한 동작), `event.outcome`은 로그인 성공·실패처럼 결과가 명확할 때
- 파싱 실패하면 `_grokparsefailure` 태그 → <mark>지우지 말고 따로(deadletter 인덱스) 보관</mark> → 나중에 고쳐서 다시 처리

## 4장. Kibana 탐지와 시각화

- 좋은 탐지 기준에 들어가는 것: 데이터 출처, 조건, 대상(누가), 기준값, 시간 범위, 심각도, 예외, 증거
- **KQL**은 <mark>필터링만</mark> 한다 (and · or · not · 범위 · 와일드카드). 횟수 세기·집계는 Lens로
- 튜닝: 오탐(아닌데 경보) vs 미탐(맞는데 놓침). 예외를 줄 땐 만료일·승인 기록
- <mark>대시보드가 조용하면 공격이 없는 건지, 수집이 멈춘 건지부터 확인</mark>
- 건수 ≠ 공격자 수 (Unique count로 봐야 함)

## 5장. 머신러닝 이상 탐지

- 규칙 = 고정 기준 / ML = <mark>"평소"를 학습해서 벗어나면 이상</mark> (요일·시간 패턴도 반영)
- 용어: Job, Datafeed, Bucket span(몇 분 단위로 볼지), Detector(무엇을 볼지), Influencer(원인 후보)
- `low_count`는 <mark>평소보다 적은 것만 본다</mark> → 급증은 안 잡음 ("이상 없음" ≠ 급증 없음)
- 점수 75 이상 = critical, Actual(실제값) vs Typical(평소값) 비교
- <mark>학습 초반엔 정상 범위가 넓어서</mark> 웬만큼 튀어도 이상으로 안 봄
- Anomaly Detection(시간 흐름에서 "언제" 이상?) vs Outlier Detection("누가" 튀나?)

---

## 시험 전에 이것만

- 저장은 Elasticsearch, Kibana는 보여주기만, E·L·K ≠ 순서
- 경보 ≠ 공격 확정, 결과 없음 ≠ 공격 없음, NTP 시간 동기화
- 파싱(꺼내기) vs 정규화(이름 맞추기), 방화벽 allow/block = event.action, 실패는 deadletter
- KQL = 필터링만, 조용한 대시보드 = 수집 중단 의심
- ML: low_count는 급감만, 초반엔 범위 넓음, Anomaly(언제) vs Outlier(누가)
