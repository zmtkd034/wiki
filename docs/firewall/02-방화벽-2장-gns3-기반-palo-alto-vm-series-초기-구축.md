# 방화벽 2장 — GNS3에 Palo Alto 방화벽 올리기

> 실습 환경을 만드는 장이다. 과정 자체보다 "어디서 자주 막히나"를 기억해두면 된다.

> [!NOTE]
> **한눈에 보기**
> - Adapter 0 = 관리 포트
> - 관리망은 Host-Only, 고정 IP
> - 기본 비밀번호는 바로 변경
> - Commit 성공과 통신 성공은 다르다

## 한눈에 보는 용어

**GNS3** : 네트워크 장비를 PC 안에서 가상으로 연결해 실습하는 프로그램

**PA-VM** : Palo Alto 방화벽의 가상 머신 버전

**중첩 가상화** : 가상 머신 안에서 또 가상 머신을 돌리는 것 (VMware 안의 GNS3 VM 안의 PA-VM)

**관리 포트(Management)** : 관리자가 웹 화면·SSH로 접속하는 전용 포트

**Host-Only 네트워크** : 내 PC와 가상 머신끼리만 통하는 가상 네트워크

**NTP** : 장비 시간을 정확한 시간 서버에 맞추는 기능

## 1. 구조

내 Windows PC 안에 VMware가 있고, 그 안에 GNS3 VM이 있고, 또 그 안에 방화벽(PA-VM)이 돈다. 이렇게 여러 겹이라 방화벽이 안 켜지면 먼저 GNS3 VM이 잘 떠 있는지, VMware에서 중첩 가상화가 켜져 있는지부터 본다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    subgraph W["💻 내 Windows PC"]
        subgraph V["📦 VMware"]
            subgraph G["🧪 GNS3 VM"]
                PA("🛡️ PA-VM 방화벽"):::fw
            end
        end
    end
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

방화벽 VM에는 vCPU 4개, 메모리 10GB 정도를 준다. 부족하면 부팅이 안 되거나 엄청 느리다.

## 2. 인터페이스 순서

PA-VM은 <mark>**첫 번째 네트워크 어댑터(Adapter 0)가 관리 포트**</mark>다. 그 다음부터 ethernet1/1(Untrust), 1/2(Trust), 1/3(DMZ) 순서로 연결했다. 순서가 꼬이면 엉뚱한 곳에 연결되니 꼭 확인한다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    PA("🛡️ PA-VM"):::fw
    PA --- M("⚙️ Adapter 0<br/>관리 포트"):::srv
    PA --- U("🌐 ethernet1/1<br/>Untrust"):::net
    PA --- T("💻 ethernet1/2<br/>Trust"):::pc
    PA --- D("🖥️ ethernet1/3<br/>DMZ"):::srv
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

관리망은 Host-Only로 만들고 DHCP는 끈다. 고정 IP를 직접 넣어야 해서다.

<details>
<summary>📝 보충 설명 — Bridged / NAT / Host-Only 차이</summary>

- **Bridged**: 가상 머신이 내 PC와 같은 실제 네트워크에 직접 붙음. 학원 네트워크에 방화벽이 그대로 노출될 수 있어서 실습엔 안 씀
- **NAT**: 가상 머신이 내 PC를 거쳐 인터넷에 나감
- **Host-Only**: 내 PC와 가상 머신끼리만 통함. 관리망으로 쓰기 딱 좋음

</details>

## 3. 처음 켜고 할 일

- <mark>**기본 계정 admin/admin은 바로 바꾼다**</mark>
- <mark>**관리 IP는 콘솔 화면에서 바꾼다**</mark> (웹이나 SSH로 바꾸면 바꾸는 순간 접속이 끊김)
- 시간대를 Asia/Seoul로, NTP 설정 → <mark>**로그 시간이 맞아야 나중에 분석할 수 있다**</mark>

## 4. 단계별로 따로 확인하기

켜졌다, 로그인 됐다, 웹 화면이 열린다, Commit이 됐다, 통신이 된다 — 이건 다 다른 단계다. 특히 <mark>**Commit이 성공했다고 통신이 되는 건 아니다.**</mark> 설정이 문법적으로 맞다는 뜻일 뿐이다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🔌 켜짐"):::pc --> B("🔑 로그인"):::pc --> C("🖥️ 웹 화면"):::srv --> D("🔘 Commit"):::srv --> E("📡 통신"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — commit, save, export 차이</summary>

- **commit**: 설정을 실제로 적용
- **save**: 설정을 방화벽 안에 파일로 저장 (나중에 불러오기용)
- **export**: 설정 파일을 내 PC로 내려받아 백업

</details>

## 정리

- Adapter 0 = 관리 포트
- 관리망은 Host-Only, 고정 IP
- 기본 비밀번호는 바로 변경
- Commit 성공과 통신 성공은 다르다
