# 네트워크 보안 7장 — 정찰과 Nmap 스캔

> 무엇이 켜져 있고 어디까지 열려 있는지 확인하는 장이다. 공격자도 방어자도 같은 기술을 쓴다.

> [!NOTE]
> **한눈에 보기**
> - 승인 범위 안에서만
> - 열림은 취약이 아니다
> - 결과는 그 위치에서 본 상태
> - 방화벽은 임시, 안 쓰는 서비스는 끄기

## 한눈에 보는 용어

**정찰** : 대상에 무엇이 있고 어디까지 노출됐는지 알아보는 것

**Passive 정찰** : 직접 건드리지 않고 공개 정보·로그로 알아보기 (조용하지만 놓칠 수 있음)

**Active 정찰** : 직접 패킷을 보내서 확인 (확실하지만 흔적이 남음)

**Nmap** : 대표적인 포트 스캔 도구

**open / closed / filtered** : 열림 / 닫힘 / 방화벽에 막혀 알 수 없음

**Scope** : 허락받은 스캔 범위

**배너** : 서비스가 접속하면 먼저 보여주는 버전 정보

## 1. 허락이 먼저다

스캔은 <mark>**승인받은 범위(Scope) 안에서만**</mark> 한다. 남의 서버, 공용망, 허락 안 받은 공인 IP를 스캔하면 안 된다. 공격자와 방어자의 차이는 기술이 아니라 권한·범위·목적이다.

그리고 <mark>**포트가 열렸다고 취약한 건 아니다**</mark>. 스캔은 입구를 찾는 시작일 뿐이고 취약 여부는 8장에서 판단한다.

## 2. 포트 상태 읽기

| 응답 | 상태 |
|---|---|
| TCP SYN-ACK | open |
| TCP RST | closed |
| 응답 없음 | filtered (방화벽) |
| UDP 응답 없음 | open 또는 filtered (구분 어려움) |

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A(["📤 SYN 보냄"]):::pc --> R{"응답은?"}:::srv
    R -->|"SYN-ACK"| O("🟢 open"):::net
    R -->|"RST"| C("🔴 closed"):::bad
    R -->|"없음"| F("🟡 filtered"):::srv
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<mark>**결과는 "이 위치에서 본 상태"다**</mark>. 내부에서 보면 열려 있어도 밖에서 보면 막혀 있을 수 있다.

<details>
<summary>📝 보충 설명 — 자주 쓰는 Nmap 옵션</summary>

- `-sn` : 살아 있는 호스트만 찾기 (포트 스캔 안 함)
- `-sT` : 연결을 끝까지 맺는 스캔. 일반 권한, 서버 로그에 남음
- `-sS` : SYN만 보내고 끊는 스캔. sudo 필요, 로그는 덜 남지만 IDS에는 보임
- `-sU` : UDP 스캔. 느림
- `-sV` / `-O` : 서비스 버전 / OS 추정. 어디까지나 추정
- `-Pn` : 호스트 확인 단계를 건너뜀. 방화벽 우회 기능이 아니다
- `-oA` : 결과를 파일로 저장

</details>

## 3. 방화벽 켜면 어떻게 바뀌나

방화벽을 켜고 다시 스캔하면 closed가 filtered로 바뀐다. 하지만 방화벽으로 막는 건 임시 조치고, <mark>**안 쓰는 서비스는 꺼버리는 게 근본 해결**</mark>이다.

<details>
<summary>📝 보충 설명 — Docker는 UFW를 우회한다</summary>

- Docker로 `-p 8080:80`처럼 포트를 열면 <mark>**Docker가 iptables에 직접 규칙을 넣어서 UFW 설정을 무시하고 외부에 열린다**</mark>
- 내부에서만 쓸 거면 `-p 127.0.0.1:8080:80`으로 열고
- 꼭 바깥에서 스캔해서 실제로 닫혔는지 확인한다

</details>

## 4. 기록할 때

<mark>**사실과 판단을 나눠 쓴다**</mark>. "22번 open"은 사실, "OpenSSH 8.9로 보임"은 추정이라고 쓴다. 결과 파일도 민감 정보다.

## 정리

- 승인 범위 안에서만
- 열림은 취약이 아니다
- 결과는 그 위치에서 본 상태
- 방화벽은 임시, 안 쓰는 서비스는 끄기
