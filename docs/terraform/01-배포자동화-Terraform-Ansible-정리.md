# 배포 자동화를 위한 Terraform + Ansible

> Terraform으로 서버와 네트워크를 만들고(프로비저닝), Ansible로 서버 안을 설정한다(구성 관리). 이 두 가지를 이어서 배포를 자동화하는 과목이다.
> 함께 보기: [하이브리드 경계보안 9~10장 (State, 모듈, CI/CD)](../hybrid-security/01-하이브리드-경계보안-통합-이론-정리.md)

> [!NOTE]
> **한눈에 보기**
> - Terraform은 코드 + State + 실제를 비교
> - resource는 만들고 data는 읽기만
> - 퍼블릭 서브넷 = 공인 IP + IGW + 경로
> - 이름 있는 묶음은 for_each
> - State는 원격 + 잠금, Git에 올리지 않기
> - Terraform은 만들고 Ansible은 설정

| 장 | 한 줄 |
|---|---|
| 1~2장 | Terraform은 코드 + State + 실제를 비교해서 바꿀 것을 계산 |
| 3장 | required_providers는 무엇을 설치, provider는 어떻게 사용 |
| 4장 | resource는 만들고, data는 읽기만 |
| 5장 | variable은 입력, output은 출력, locals는 내부 공통값 |
| 6장 | 퍼블릭 서브넷은 공인 IP + IGW + 경로 세 가지 |
| 7장 | 이름 있는 묶음은 for_each |
| 8장 | 모듈로 재사용 |
| 9장 | State는 원격 + 잠금 |
| 10장 | Ansible은 에이전트 없이 SSH로 |
| 11장 | Terraform 출력 → Ansible 인벤토리 |

---

## 1~2장. IaC와 Terraform 기본

### 한눈에 보는 용어

**IaC** : 인프라를 손 대신 코드로 만들고 관리하는 것

**Terraform** : HashiCorp가 만든 IaC 도구. AWS, Azure 등 여러 클라우드를 같은 방식으로 다룸

**HCL** : Terraform 설정 파일(.tf)을 쓰는 언어

**State** : Terraform이 관리하는 자원 목록과 실제 ID를 적어둔 파일 (terraform.tfstate)

**init / plan / apply / destroy** : 준비 / 미리보기 / 적용 / 삭제

### 왜 코드로 만드나

콘솔에서 클릭으로 만들면 똑같이 다시 만들기 어렵고, 누가 뭘 바꿨는지 기록이 없다. 코드로 만들면 Git에 기록이 남고, 같은 환경을 몇 번이든 만들 수 있고, 적용 전에 plan으로 검토할 수 있다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("✏️ 코드<br/>원하는 상태"):::pc --> P{"🧮 Terraform<br/>셋을 비교"}:::fw
    S("📋 State<br/>내가 만든 것"):::srv --> P
    R("☁️ 실제 AWS"):::net --> P
    P --> PL("📝 Plan<br/>만들기·바꾸기·지우기"):::srv
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🧰 init"):::pc --> B("🧹 fmt·validate"):::srv --> C("🔍 plan"):::srv --> D("🚀 apply"):::fw --> E("🗑️ destroy"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

Terraform은 <mark>**코드(원하는 상태) + State(내가 만든 것) + 실제 AWS를 비교해서**</mark> 무엇을 만들고 바꾸고 지울지 계산한다.

<details>
<summary>📝 보충 설명 — 기본 명령 흐름</summary>

- `terraform init` : Provider 플러그인 다운로드, 작업 폴더 준비. Provider나 모듈, Backend를 바꾸면 다시 실행
- `terraform fmt` / `validate` : 코드 정렬 / 문법 검사
- `terraform plan` : 바뀔 내용 미리보기 (실제 변경 없음)
- `terraform apply` : 실제 적용
- `terraform destroy` : 만든 것 전부 삭제

</details>

<details>
<summary>📝 보충 설명 — Terraform vs CloudFormation</summary>

- **CloudFormation**: AWS 전용, AWS가 State를 관리해줌
- **Terraform**: 여러 클라우드 지원, State를 직접 관리해야 함

</details>

---

## 3장. terraform 블록과 Provider

### 한눈에 보는 용어

**Provider** : Terraform이 AWS 같은 서비스 API와 통신하게 해주는 플러그인

**required_providers** : 어떤 Provider를 어떤 버전으로 설치할지

**provider 블록** : 그 Provider를 어떻게 쓸지 (리전, 프로필)

**버전 조건 ~>** : ~> 6.0이면 6.x는 허용, 7.0부터는 불허

### 무엇을 설치하고, 어떻게 쓰나

헷갈리기 쉬운데, <mark>**required_providers는 "무엇을 설치할지", provider 블록은 "어떻게 쓸지"**</mark>다. resource는 "무엇을 만들지", provider는 "어디에 만들지"라고 보면 된다.

<mark>**인증 정보(Access Key)는 코드에 절대 쓰지 않는다**</mark>. AWS CLI 프로필이나 IAM Role을 쓴다.

---

## 4장. Resource와 Data Source

### 한눈에 보는 용어

**resource** : 새로 만들고 관리할 자원

**data** : 이미 있는 자원을 읽어오기만 하는 것

**참조** : 다른 자원의 값을 가져다 쓰는 것 (예: aws_vpc.main.id)

### 만드는 것과 읽는 것

resource는 Terraform이 만들고, 바꾸고, destroy할 때 지운다. data는 이미 있는 걸 조회만 하고 지우지 않는다. 예를 들어 최신 Ubuntu AMI ID는 매번 바뀌니까 data로 조회해서 resource에 넣는다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    D("🔍 data<br/>최신 Ubuntu AMI 조회"):::srv -->|"AMI ID 전달"| R("🏗️ resource<br/>EC2 생성"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

참조할 때 data는 앞에 `data.`이 붙는다: `data.aws_ami.ubuntu.id`

---

## 5장. 변수, 출력값, 로컬값

### 한눈에 보는 용어

**variable** : 밖에서 넣는 입력값 (var.이름)

**output** : 결과를 밖으로 보여주는 값 (terraform output)

**locals** : 코드 안에서 반복해서 쓰는 공통값 (local.이름). 밖에서 못 바꿈

**tfvars** : 변수 값을 모아둔 파일

### 셋의 역할

- variable: 환경마다 바뀌는 값 (리전, 인스턴스 크기)
- output: 만들고 나서 알아야 하는 값 (서버 공인 IP)
- locals: 이름 규칙, 공통 태그처럼 여러 번 쓰는 값

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    V("📥 variable<br/>밖에서 입력"):::pc --> M("⚙️ Terraform 코드<br/>locals = 공통값"):::srv --> O("📤 output<br/>결과 보여주기"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

값은 기본값, tfvars 파일, 환경 변수, 명령줄로 넣을 수 있고, 명령줄로 준 값이 우선한다. <mark>**비밀번호 같은 값은 sensitive로 표시하고 tfvars 파일을 Git에 올리지 않는다**</mark>.

---

## 6장. AWS 퍼블릭 인프라 만들기

### 한눈에 보는 용어

**VPC / Subnet** : 내 사설 네트워크 / 그걸 나눈 구간

**IGW** : VPC의 인터넷 연결 지점

**Route Table Association** : 라우팅 테이블을 특정 서브넷에 연결하는 것

**depends_on** : 참조로 드러나지 않는 순서를 직접 지정

### 퍼블릭 서브넷의 세 가지 조건

<mark>**공인 IP 할당 + IGW가 VPC에 연결 + 그 서브넷 라우팅 테이블에 0.0.0.0/0 → IGW**</mark>. 셋 중 하나만 빠져도 인터넷이 안 된다. <mark>**실습에서 라우팅 테이블을 만들기만 하고 서브넷에 연결(association)을 안 해서 막혔다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    A("🌐 공인 IP 할당"):::pc --> P("✅ 퍼블릭 서브넷"):::net
    B("🚪 IGW 연결"):::srv --> P
    C("🗺️ 0.0.0.0/0 → IGW<br/>+ 서브넷에 연결"):::fw --> P
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

### 참조가 곧 순서

`subnet_id = aws_subnet.public.id`처럼 참조하면 Terraform이 알아서 서브넷을 먼저 만든다. 참조로 안 드러나는 순서만 depends_on으로 지정한다. 남발하면 병렬로 못 만들어서 느려진다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    V("aws_vpc"):::pc --> S("aws_subnet<br/>vpc_id 참조"):::srv --> I("aws_instance<br/>subnet_id 참조"):::fw
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

---

## 7장. 반복과 조건

### 한눈에 보는 용어

**count** : 숫자만큼 반복 ([0], [1]로 구분)

**for_each** : 이름(키)별로 반복 (["web"], ["app"]로 구분)

**조건식** : 조건 ? 참일 때 : 거짓일 때

**dynamic 블록** : 안쪽 블록(보안 그룹 규칙 등)을 반복으로 만드는 것

### count와 for_each

count는 중간 항목을 빼면 뒤 번호가 당겨져서 멀쩡한 자원이 지워지고 다시 만들어질 수 있다. <mark>**이름 있는 묶음은 for_each가 안전하다.**</mark>

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart TB
    subgraph CNT["count · 번호로"]
        direction LR
        c0("[0] web"):::pc ~~~ c1("[1] app"):::pc ~~~ c2("[2] db"):::pc
    end
    subgraph FE["for_each · 이름으로"]
        direction LR
        f0("[web]"):::net ~~~ f1("[app]"):::net ~~~ f2("[db]"):::net
    end
    CNT ~~~ FE
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 조건부 생성</summary>

`count = var.enable_bastion ? 1 : 0` → 변수가 true면 1개, false면 안 만듦. 만들어지면 주소가 `aws_instance.bastion[0]`처럼 배열 형태가 된다.

</details>

---

## 8장. 모듈

### 한눈에 보는 용어

**모듈** : 재사용하려고 묶어둔 .tf 파일 폴더

**Root 모듈** : terraform 명령을 실행하는 폴더

**Child 모듈** : Root가 불러 쓰는 모듈

### 데이터 흐름

Root가 변수를 넘김 → 모듈 안에서 자원 생성 → 모듈이 output으로 결과를 돌려줌 → Root가 `module.이름.출력`으로 받음. <mark>**모듈을 추가하거나 바꾸면 init을 다시 해야 한다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    R("📁 Root"):::pc -->|"변수"| M("📦 Child 모듈<br/>자원 생성"):::srv -->|"output"| R2("📁 Root<br/>module.이름.출력"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

---

## 9장. State와 Backend

### 한눈에 보는 용어

**Backend** : State를 저장하는 곳 (기본은 내 PC, 팀은 S3 등)

**State Lock** : 동시에 두 명이 apply하지 못하게 잠그는 것

**Drift** : 콘솔에서 손으로 바꿔서 실제와 코드가 달라진 상태

**Workspace** : 같은 코드로 State를 여러 개 나눠 쓰는 기능

### State를 원격에 두는 이유

내 PC에 State가 있으면 팀원이 못 쓰고, PC가 고장 나면 사라지고, 둘이 동시에 apply하면 꼬인다. 그래서 <mark>**S3 같은 원격 Backend + 잠금**</mark>을 쓴다. <mark>**State에는 비밀값이 평문으로 들어갈 수 있어서 Git에 올리면 안 된다**</mark>.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    T1("👩‍💻 팀원 A<br/>apply 중"):::pc --> S3("🪣 S3 원격 State<br/>🔒 잠금"):::fw
    T2("👨‍💻 팀원 B"):::pc -.->|"잠겨 있으면 대기"| S3
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — state 명령과 Backend 옮기기</summary>

- `terraform state list` : 관리 중인 자원 목록
- `terraform state show 주소` : 자원 상세
- Backend 설정을 바꿀 때: `init -reconfigure`는 새로 시작(기존 State 안 옮김), `init -migrate-state`는 기존 State를 새 곳으로 옮김

</details>

---

## 10장. Ansible

### 한눈에 보는 용어

**Ansible** : 여러 서버에 설치·설정 작업을 자동으로 하는 구성 관리 도구

**Agentless** : 서버에 따로 프로그램을 안 깔고 SSH로 접속해서 작업

**Inventory** : 작업할 서버 목록

**Playbook** : 할 일을 순서대로 적은 YAML 파일

**Module** : Ansible의 작업 단위 (apt, copy, service 등)

**멱등성** : 여러 번 실행해도 결과가 같음. 이미 되어 있으면 안 바꿈

**Handler** : 설정이 실제로 바뀌었을 때만 실행되는 작업 (예: 서비스 재시작)

### 왜 Ansible인가

서버 10대에 nginx를 깔고 설정 파일을 넣는 걸 손으로 하면 실수가 생긴다. Ansible은 SSH로 접속해서 Playbook에 적힌 대로 한다. 이미 설치돼 있으면 건너뛴다(멱등성).

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    P("📄 Playbook"):::srv --> A("⚙️ Ansible"):::fw
    I("📋 Inventory"):::srv --> A
    A -->|"SSH"| S1("🖥️ 서버 1"):::pc
    A -->|"SSH"| S2("🖥️ 서버 2"):::pc
    A -->|"SSH"| S3("🖥️ 서버 3"):::pc
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — 실행 결과 읽기</summary>

- **ok**: 이미 원하는 상태라 안 바꿈
- **changed**: 실제로 바꿈
- **failed**: 실패
- **unreachable**: SSH 접속 실패 → 키, 사용자, 보안 그룹 22번 확인
- 두 번째 실행했는데 changed가 계속 나오면 멱등성이 깨진 것

</details>

### copy와 template, Handler

copy는 파일을 그대로 복사하고, template은 변수를 채워서(Jinja2) 서버마다 다른 파일을 만든다. <mark>**설정 파일이 바뀌었을 때만 서비스를 재시작하려면 Handler를 쓴다**</mark>. 매번 재시작하면 서비스가 불필요하게 끊긴다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    T("📝 template 적용"):::srv --> Q{"changed?"}:::fw
    Q -->|"예"| H("🔁 Handler<br/>서비스 재시작"):::net
    Q -->|"아니오"| N("😴 재시작 안 함"):::bad
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

---

## 11장. Terraform + Ansible 연계

<mark>**Terraform은 서버를 만들고, Ansible은 서버 안을 설정한다.**</mark> Terraform의 output(서버 IP)으로 Ansible inventory를 만들어서 이어준다.

```mermaid
%%{init: {'theme':'base','themeVariables':{'fontFamily':'Pretendard, Apple SD Gothic Neo, Malgun Gothic, sans-serif','fontSize':'14px','primaryColor':'#FFF4E6','primaryBorderColor':'#F4C38A','primaryTextColor':'#5B4636','lineColor':'#B8A9C9','edgeLabelBackground':'#FFFFFF','clusterBkg':'#F7F3FF','clusterBorder':'#D9CCF2'},'flowchart':{'curve':'basis','padding':18,'nodeSpacing':50,'rankSpacing':70}}}%%
flowchart LR
    TF("🏗️ Terraform<br/>서버 만들기"):::fw -->|"output · 서버 IP"| INV("📋 Ansible inventory"):::srv --> AN("⚙️ Ansible<br/>서버 안 설정"):::net
    classDef pc fill:#E8F4FD,stroke:#8EC5E8,stroke-width:2px,color:#2F4858,rx:16,ry:16
    classDef fw fill:#FFE8EC,stroke:#F2A7B6,stroke-width:2px,color:#6B2E3A,rx:16,ry:16
    classDef net fill:#E9F7EF,stroke:#9AD6B0,stroke-width:2px,color:#2E5940
    classDef srv fill:#FFF4E6,stroke:#F4C38A,stroke-width:2px,color:#5B4636,rx:16,ry:16
    classDef bad fill:#F4F4F4,stroke:#CFCFCF,stroke-width:2px,color:#777777
```

<details>
<summary>📝 보충 설명 — Terraform provisioner로 다 하면 안 되나</summary>

Terraform에도 서버 안에서 명령을 실행하는 provisioner가 있지만, 실패하면 자원 상태가 애매해지고 다시 실행하기 어렵다. 그래서 공식적으로도 최후의 수단으로 본다. 서버 안 설정은 Ansible이나 user_data에 맡기는 게 낫다.

- **user_data**: 서버가 처음 켜질 때 한 번 실행되는 스크립트. 간단한 초기 설정용
- **Ansible**: 언제든 다시 실행할 수 있고 멱등성이 있음. 지속적인 구성 관리용

</details>

## 정리

- Terraform은 코드 + State + 실제를 비교
- resource는 만들고 data는 읽기만
- 퍼블릭 서브넷 = 공인 IP + IGW + 경로
- 이름 있는 묶음은 for_each
- State는 원격 + 잠금, Git에 올리지 않기
- Terraform은 만들고 Ansible은 설정
