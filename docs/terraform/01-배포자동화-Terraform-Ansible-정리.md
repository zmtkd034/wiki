# 📗 [기말평가] 배포 자동화를 위한 Terraform — 1~11장 정리 (Terraform · Ansible)

> 📗 **기말평가 범위 자료**입니다 → [기말 자료 모음](../exam/final/README.md)
> 교안(PDF)을 내 말로 다시 정리한 노트입니다. 실습 따라 치기용 긴 코드·설치 절차는 줄이고, **개념 + 꼭 알아야 할 핵심 문법 + ⚠️ 실수 포인트** 위주로 담았습니다.

| 항목 | 내용 |
|---|---|
| 교안 | 배포자동화를 위한 Terraform — AWS 인프라 구성과 Ansible 연계 (PDF) |
| 한 줄 요약 | **Terraform으로 인프라를 만들고(프로비저닝), Ansible로 서버 안을 구성한다(구성 관리)** |
| 구성 | [큰 그림](#-큰-그림) · [Part 1 Terraform (1~9장)](#part-1-terraform) · [Part 2 Ansible (10장)](#part-2-ansible-10장) · [Part 3 연계 (11장)](#part-3-terraform--ansible-연계-11장) · [명령어 치트시트](#-명령어-치트시트) · [용어](#-용어-사전) · [자기 점검](#-자기-점검) · [한 장 요약](#-한-장-요약) |
| 함께 보기 | 💡 [하이브리드 및 경계 보안 통합 9~10장 (Terraform State·모듈·CI/CD)](../hybrid-security/01-하이브리드-경계보안-통합-이론-정리.md#9장-terraform-hcl과-state-관리) |

---

## 🧭 큰 그림

```
 ┌──────────────── Terraform (1~9장) ────────────────┐      ┌──────── Ansible (10장) ────────┐
 │  "무엇을 만들까"  →  인프라 프로비저닝              │      │  "만든 서버를 어떻게 쓸까"      │
 │                                                    │      │  →  구성 관리 · 배포            │
 │  .tf 코드(HCL) ─ init ─ plan ─ apply ─ destroy      │      │  inventory + playbook(YAML)    │
 │        │                  │                         │      │        │  SSH (Agentless)      │
 │     Provider ──▶ AWS API (VPC·Subnet·SG·EC2 …)      │      │        ▼                       │
 │        │                                            │      │  패키지·사용자·파일·서비스      │
 │     State(tfstate) ── Backend(S3) ── Workspace      │      └────────────────────────────────┘
 └────────────────────────┬───────────────────────────┘                    ▲
                          │  output (public_ip)  ──▶  inventory.ini  ──────┘   (11장 연계)
```

| 장 | 주제 | 핵심 한 줄 |
|---|---|---|
| 1 | IaC와 Terraform | 인프라를 **코드로 선언** → 재현성·버전관리·표준화·자동화 |
| 2 | 기본 사용법 | **init → fmt → validate → plan → apply → destroy** |
| 3 | 블록과 Provider | `required_providers` = 뭘 설치 / `provider` = 어떻게 사용 |
| 4 | Resource vs Data Source | **만든다(관리)** vs **찾는다(조회)** |
| 5 | variable·output·locals | 입력 / 출력 / 내부 공통값, 파일 분리 |
| 6 | AWS 퍼블릭 인프라 | VPC→Subnet→IGW→RT→Route→Assoc→SG→EC2, **참조 = 의존성** |
| 7 | 반복·조건 | **count(개수) / for_each(항목) / dynamic(내부 블록)** |
| 8 | 모듈 | root가 child를 조립, **variable=입력 / output=반환** |
| 9 | State·Backend·협업 | state = 기억 장치, **drift**, S3 backend, workspace |
| 10 | Ansible | Agentless·SSH·YAML·**멱등성**, playbook·template·handler |
| 11 | 연계 | Terraform output → Ansible inventory |

---

# Part 1. Terraform

## 1장. IaC와 Terraform 이해

### 1.1 수작업 인프라의 한계 → IaC
- 콘솔 클릭 방식은 규모가 커지면: **일관성 부족, 반복 작업 증가, 변경 이력 추적 어려움, 자동화 어려움, 실수 증가**
- 예: 운영은 SSH를 특정 IP만 허용했는데 개발은 실수로 전체 개방 / 태그 누락

### 1.2 IaC(Infrastructure as Code) ⭐
인프라를 **코드로 정의하고 코드 기준으로 관리**하는 방식
> 원하는 상태를 코드로 작성 → 도구가 읽음 → 실제 환경과 비교 → 필요한 것만 생성·변경·삭제

| 장점 | 의미 |
|---|---|
| **선언형** | "어떻게"가 아니라 "**어떤 상태여야 하는가**"를 적는다 |
| **재현성** | 같은 코드 → 같은 인프라 (개인·개발·테스트·운영) |
| **버전 관리** | Git으로 누가·언제·무엇을 바꿨는지, 리뷰, 롤백 |
| **표준화** | 이름·태그·네트워크·보안 규칙을 코드로 반복 적용 |
| **자동화** | CI/CD(GitHub Actions, Jenkins, GitLab CI)와 결합 |

### 1.3 Terraform이란
- **HashiCorp**가 만든 대표 IaC 도구, 언어는 **HCL**(사람이 읽기 쉬운 선언형 언어)
- AWS 전용이 아니라 **멀티 플랫폼**(Azure, GCP, Kubernetes, GitHub, Cloudflare, Datadog, VMware …) → 범용 인프라 관리 도구

### 1.4 핵심 구성 요소 ✍️
| 요소 | 역할 |
|---|---|
| **Provider** | 어떤 플랫폼과 통신할지 (예: AWS, region 지정) |
| **Resource** | 실제로 **생성·관리**할 자원 (EC2, VPC, SG …) |
| **Variable** | 값을 외부로 분리 → 재사용 |
| **Output** | 실행 결과 중 중요한 값 출력 (IP, ID) |
| **Data Source** | 이미 존재하는 정보 **조회** |
| **State** | 관리 중인 자원과 실제 ID의 연결 정보 (`terraform.tfstate`) |

> ⭐ Terraform은 **코드 + state + 실제 인프라**를 함께 비교해 변경 내용을 계산한다.

### 1.5 Terraform vs CloudFormation
| 항목 | Terraform | CloudFormation |
|---|---|---|
| 개발 | HashiCorp | AWS |
| 범위 | **멀티 클라우드** | AWS 중심 |
| 언어 | **HCL** | YAML / JSON |
| 상태 관리 | **별도 state 파일** | AWS **스택(Stack)** 상태 |

---

## 2장. Terraform 기본 사용법

### 2.1 작업 디렉터리 ⭐
- Terraform은 **현재 디렉터리의 모든 `.tf` 파일을 하나의 구성으로** 읽는다
- 파일을 나누는 이유는 실행 순서가 아니라 **가독성·관리 편의**
- 확장자가 `.tf`가 아니면(`main.tf.txt`) 인식 못 함
- 2장 실습은 **local Provider**(`local_file`)로 비용·인증 없이 흐름만 익힘

### 2.2 기본 명령어 ⭐⭐
| 명령 | 역할 | 기억할 점 |
|---|---|---|
| `terraform init` | 작업 디렉터리 초기화, **Provider 다운로드** | 가장 먼저. `.terraform/`, `.terraform.lock.hcl` 생성 |
| `terraform fmt` | 코드 **형식 자동 정렬** | 의미는 안 바뀜. 협업·리뷰·diff 감소 |
| `terraform validate` | **문법·구조** 검사 | 성공 ≠ 원하는 결과 보장 |
| `terraform plan` | 변경 예정 사항 **미리 계산** | 실제 변경 X, **검토 보고서** |
| `terraform apply` | 실제 반영 (yes 확인) | `-auto-approve`는 확인 생략 |
| `terraform destroy` | Terraform이 만든 자원 **삭제** | 💰 실습 후 필수 |
| `terraform output` | output 값 다시 보기 | `terraform output 이름` |

- plan 기호: **`+` 생성 / `~` 수정 / `-` 삭제**

### 2.3 init을 다시 실행해야 할 때 ✍️
- 처음 사용할 때 / **Provider 설정 변경** / **모듈 추가** / **Backend 설정 변경**
- Backend가 바뀌면 state **저장 위치·접근 방식·잠금·인증**이 바뀌고 기존 state 이전이 필요할 수 있음 → 반드시 재초기화

### 2.4 state 파일
- `apply` 후 `terraform.tfstate` 생성 → 무엇을 만들었고, 실제 속성·코드와의 연결이 무엇인지 기록
- 코드 수정 후 plan → "이미 있음 + 내용 다름" → **수정(~)**으로 계획 → **항상 원하는 상태 기준으로 비교**

---

## 3장. Terraform 블록과 Provider

### 3.1 HCL 기본 구조
```hcl
블록종류 "라벨1" "라벨2" {
  인자이름 = 값
}
```
- **블록**: 설정의 큰 틀 (`terraform`, `provider`, `resource`, `data`, `variable`, `output`, `locals`)
- **인자(argument)**: 블록 안의 구체적 값 (`region = "ap-northeast-2"`)

### 3.2 terraform 블록
- Terraform **자체의 실행 조건** 정의: 버전 조건, 필요한 Provider, **Backend**

### 3.3 버전 조건 표현 ✍️⭐
| 표현 | 의미 |
|---|---|
| `>= 1.5.0` | 1.5.0 이상 |
| `= 1.5.7` | 정확히 1.5.7만 (재현성이 아주 중요할 때) |
| `>= 1.5.0, < 2.0.0` | 1.5.0 이상 2.0.0 미만 ← **실무에서 많이 씀** (메이저 변경 차단) |
| `~> 5.0` | **5.x 허용, 6.0 이상 불허** |

- 버전을 안 적으면: 동작 변화, 팀원마다 다른 버전, 재현성 저하 → **범위는 고정**

### 3.4 required_providers vs provider ⭐⭐
| 구분 | 역할 | 한 줄 |
|---|---|---|
| **required_providers** | 어떤 Provider가 필요한지, source·version | "**무엇을 설치**" |
| **provider 블록** | 그 Provider를 어떻게 사용할지 (region, profile) | "**어떻게 사용**" |
- `source = "hashicorp/aws"` → 네임스페이스(hashicorp) / 이름(aws)
- resource = "**무엇을** 만들지", provider = "**어디에** 만들지"

### 3.5 인증 🔐
- ⚠️ **액세스 키를 코드에 직접 쓰지 않는다**
- AWS Provider는 SDK 인증 체인을 따름: 환경 변수 → `~/.aws/credentials` → `~/.aws/config` → **IAM Role**
- `aws configure` 후 `profile`로 지정 가능 / 인증 확인은 `aws sts get-caller-identity`

### 3.6 init 결과물
| 파일 | 의미 |
|---|---|
| `.terraform/` | 다운로드된 Provider 플러그인·메타데이터 (직접 수정 X) |
| `.terraform.lock.hcl` | **실제 선택된 Provider 버전 기록** → 팀원 간 같은 버전 (재현성) |

### ⚠️ 3장 자주 나는 오류
- init 전에 plan → "초기화 필요"
- Provider source 오타 (`hashcorp/aws`)
- `required_version`보다 낮은 CLI 버전
- 인증 정보 없음·잘못된 프로필·권한 부족

---

## 4장. Resource와 Data Source

### 4.1 핵심 구분 ⭐⭐⭐
| 구분 | **Resource** | **Data Source** |
|---|---|---|
| 의미 | 새로 **생성·관리** | 이미 있는 것을 **조회(읽기)** |
| 블록 | `resource "aws_vpc" "main"` | `data "aws_vpc" "selected"` |
| 수명주기 | 생성·변경·삭제 관리 | 관리 X (destroy 대상 아님) |
| state | **관리 대상**으로 기록 | 조회 결과가 반영될 수는 있지만 관리 대상 아님 |
| 참조 | `aws_vpc.main.id` | `**data.**aws_vpc.selected.id` |
| 역할 | 내가 배포하는 대상 | **입력값 공급** 도구 |

- 로컬 이름(`main`)은 Terraform **내부 참조용** — AWS 콘솔 이름과 다름
- `data.` 접두사는 같은 타입 이름(`aws_vpc`)을 구분하기 위해 붙음

### 4.2 aws_ami 조회 ✍️
```hcl
data "aws_ami" "amazon_linux" {
  most_recent = true            # 여러 개 중 최신 1개
  owners      = ["amazon"]      # 소유자 제한 (엉뚱한 이미지 방지)
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}
# 사용: ami = data.aws_ami.amazon_linux.id
```
- AMI ID는 **리전마다 다르고 계속 업데이트** → 하드코딩보다 조회
- `owners`가 없으면 같은 이름 패턴의 **다른 계정 이미지**를 잡을 위험

### 4.3 기타 조회
- `data "aws_vpc"`: ID로 또는 **태그(`tag:Name`)로** 조회 (태그 체계가 명확해야 함)
- `data "aws_subnets"`: `vpc-id` 필터 → `.ids`로 **Subnet ID 리스트** 반환

### 4.4 값을 넣는 3가지 방식 ⭐
| 방식 | 장점 | 단점 |
|---|---|---|
| 직접 지정 (하드코딩) | 가장 단순 | 리전 바뀌면 깨짐, 업데이트 반영 X |
| **Data Source 자동 조회** | 최신값·리전 차이 흡수 | 필터가 모호하면 예상 밖 결과, 재현성↓ |
| **변수 입력** | 통제력·재현성↑, 승인된 값만 | 사람이 값 관리 |

### 4.5 실무 패턴
- **공통 기반(VPC·Subnet)은 Data Source로 조회, 내 배포 대상(EC2·ALB)은 Resource로 생성**
- 승인된 **골든 이미지**: 소유자 제한 + 태그·이름 필터 + `most_recent` → 운영 정책을 코드화
- 읽는 법: "필요한 기존 정보를 먼저 **조회**하고, 그 값으로 새 리소스를 **생성**"

---

## 5장. 변수·출력값·로컬값과 코드 구조화

### 5.1 세 가지 도구 ⭐⭐
| 도구 | 역할 | 참조 |
|---|---|---|
| **variable** | **외부 입력**값 (코드와 값 분리) | `var.이름` |
| **output** | 결과를 **밖으로 노출** | `terraform output` |
| **locals** | **내부 공통값**·계산 결과 재사용 (외부에서 못 바꿈) | `local.이름` |

- variable 자료형: `string`, `number`, `bool`, `list(string)`, `map(string)`, `object({...})`
- `default`가 있으면 생략 가능 / 없으면 **반드시 값 제공** / `description`으로 문서화
- output의 `sensitive = true` → 화면·로그에 노출 안 되게 (CI/CD에서 안전 전달)

### 5.2 값 전달 방법
| 방법 | 예 | 특징 |
|---|---|---|
| **terraform.tfvars** | `instance_type = "t3.micro"` | **자동으로 읽힘**, 환경별 값 관리 |
| **CLI** | `terraform plan -var="instance_type=t3.small"` | 일회성·파이프라인, 많아지면 불편 |
- ⭐ CLI로 명시한 값이 **우선**한다고 이해

### 5.3 locals + merge
```hcl
locals {
  common_tags = { Environment = "dev", Project = "terraform-lab" }
}
tags = merge(local.common_tags, { Name = var.instance_name })  # 공통 + 개별 태그 합치기
```

### 5.4 파일 분리 구조 ✍️
| 파일 | 역할 |
|---|---|
| `main.tf` | provider, resource, data |
| `variables.tf` | variable 선언 |
| `outputs.tf` | output 정의 |
| `locals.tf` | 공통 태그·이름 규칙 |
| `terraform.tfvars` | 변수의 **실제 값** |
- 같은 디렉터리면 **하나의 구성** → `main.tf`에서 `variables.tf`의 변수 사용 OK
- 발전 흐름: 하드코딩 → **입력은 variable / 공통은 locals / 결과는 output**

### ⚠️ 5장 자주 하는 실수
- variable 선언 없이 `var.` 사용 → 오류
- locals를 `var.`로 참조 → **`local.`로 참조**해야 함
- output을 입력용으로 착각 → output은 **결과 보기용**
- tfvars에 `variable { }` 블록을 씀 → tfvars에는 **`이름 = 값`만**

---

## 6장. Terraform으로 AWS 퍼블릭 인프라 구성

### 6.1 구성 순서 ⭐
**VPC → Subnet → IGW(VPC 연결) → Route Table → Route(0.0.0.0/0 → IGW) → Route Table Association → Security Group → EC2**

| 리소스 | 역할 |
|---|---|
| `aws_vpc` | 전체 사설 네트워크 범위 (CIDR, 예 10.10.0.0/16) |
| `aws_subnet` | VPC를 나눈 실제 배치 구간 (CIDR은 **VPC 범위 안**), AZ 지정, `map_public_ip_on_launch` |
| `aws_internet_gateway` | VPC의 **인터넷 연결 지점** |
| `aws_route_table` + `aws_route` | 트래픽 경로 규칙 (`destination_cidr_block = "0.0.0.0/0"`, `gateway_id` = IGW) |
| `aws_route_table_association` | 라우팅 테이블을 **특정 Subnet에 연결** (자동 적용 X) |
| `aws_security_group` | 인스턴스 수준 **가상 방화벽** (ingress/egress) |
| `aws_instance` | 실제 서버 (ami, instance_type, subnet_id, vpc_security_group_ids, key_name) |

### 6.2 퍼블릭 서브넷의 3조건 ⭐⭐
1. 퍼블릭 IP 할당 가능 (`map_public_ip_on_launch = true`)
2. **IGW가 VPC에 연결**
3. 그 Subnet에 연결된 Route Table에 **`0.0.0.0/0 → IGW`** 경로
> 퍼블릭 IP만 있어도, IGW만 있어도 **부족** — 라우팅까지 맞아야 통신

### 6.3 Security Group 작성 방식
| 방식 | 특징 |
|---|---|
| **인라인** | `aws_security_group` 안에 `ingress { }` / `egress { }` |
| **독립형** | 본체 + `aws_vpc_security_group_ingress_rule` / `egress_rule` 리소스로 규칙 분리 (`ip_protocol = "-1"` = 모든 프로토콜) |

### 6.4 참조 = 의존성 ⭐⭐
- `vpc_id = aws_vpc.main.id`는 값 전달이면서 **"VPC가 먼저 있어야 한다"는 의존 관계 선언**
- Terraform이 참조를 분석해 **생성 순서를 자동 계산**: VPC → (Subnet/IGW/RT/SG) → (Route/Assoc) → EC2

### 6.5 depends_on ⭐
- 참조로 드러나지 않는 **논리적 선후관계**가 있을 때만 명시
- 대표 예: **NAT용 EIP는 IGW가 붙은 뒤**여야 함 → `aws_eip`에 `depends_on = [aws_internet_gateway.igw]`
- ⚠️ 남용 금지 — **참조로 표현 가능하면 참조 우선**

### 6.6 plan = 설계 검토 단계
CIDR 범위, 리전·AZ, SG 포트, 키 페어 이름, EC2가 원하는 Subnet에 들어가는지 → 확인 후 apply

### ⚠️ 6장 실습 핵심
- `key_name`은 **AWS에 이미 존재하는 키 페어 이름**이어야 함 (없으면 EC2 생성 실패)
- Amazon Linux 2023 기본 사용자 = **`ec2-user`** (Ubuntu는 `ubuntu`)
- 실습용 SSH 0.0.0.0/0 허용은 편의일 뿐 — 운영은 **관리 IP만**
- 💰 끝나면 `terraform destroy`

---

## 7장. 고급 표현식과 반복 구성

### 7.1 count ✍️
- **정수 개수만큼** 반복, 주소는 **숫자 인덱스** `aws_instance.web[0]`
- `count.index`로 순번 사용 (예: 이름 `web-0, web-1`)
- 적합: 동일 설정을 단순 개수만큼
- ⚠️ 한계: **중간 항목이 빠지면 인덱스가 밀려** 엉뚱한 리소스가 변경·재생성될 수 있음

### 7.2 for_each ✍️⭐
- **컬렉션의 각 항목 기준** 반복, 주소는 **키** `aws_instance.web["web-a"]`
- `each.key` / `each.value` (set이면 둘이 같고, map이면 키·값 구분)
- 적합: 이름이 중요, 항목별 속성이 다름, **변경 안정성** → 실무에서 더 선호

| 구분 | count | for_each |
|---|---|---|
| 기준 | **개수** | **항목** |
| 식별 | 숫자 인덱스 | 키 |
| 기억 | "3개 만들어라" | "이 목록의 각 항목별로 만들어라" |

### 7.3 조건식
- `조건 ? 참값 : 거짓값` → `var.environment == "prod" ? "t3.small" : "t3.micro"`
- ⭐ **조건부 생성 패턴**: `count = var.enable_bastion ? 1 : 0` (생성되면 주소가 `[0]` 배열 형태)

### 7.4 컬렉션 타입
| 타입 | 특징 |
|---|---|
| **list** | 순서 있는 모음 — 순서 변경 영향 받음 |
| **map** | key-value — **for_each와 궁합** |
| **object** | 여러 속성을 묶은 구조 — `map(object({ cidr = string, az = string }))` |
- 실무 단골: **`for_each = var.subnets` + `each.value.cidr` / `each.value.az`**

### 7.5 for 표현식
- 리소스를 만드는 반복이 아니라 **데이터를 가공**하는 필터·매퍼
- 리스트: `[for n in var.names : upper(n)]`
- 필터: `[for u in var.users : u.name if u.is_admin]`
- 맵: `{ for k, v in var.subnets : k => v.cidr }`
- 조합: **for로 가공 → for_each에 투입**

### 7.6 dynamic 블록
- 리소스 **내부의 중첩 블록**(예: SG의 `ingress`)을 반복 생성
- `dynamic "ingress" { for_each = var.ingress_rules  content { from_port = ingress.value.port ... } }`

### 7.7 선택 기준 ⭐⭐
| 상황 | 선택 |
|---|---|
| 같은 리소스를 단순 개수로 | **count** |
| 항목 기반으로 안정적으로 | **for_each** |
| 리소스 **내부 블록** 반복 | **dynamic** |
| 데이터 가공 | **for** |

---

## 8장. 모듈화와 재사용 구조

### 8.1 모듈이란 ⭐
- **한 디렉터리의 .tf 파일 집합** = 모듈 (모든 Terraform 구성은 모듈의 일부)
- 관련 리소스를 하나로 캡슐화한 **재사용 가능한 구성 단위** (예: VPC+Subnet+RT+IGW)

| 구분 | 의미 | 비유 |
|---|---|---|
| **root module** | 명령(init/plan/apply)을 **직접 실행하는 디렉터리** | 메인 작업 공간 |
| **child module** | root가 `module` 블록으로 **불러오는** 하위 구성 (관례상 `modules/` 폴더) | 재사용 부품 |

### 8.2 module 블록과 데이터 흐름 ✍️⭐
```hcl
module "network" {
  source   = "./modules/network"   # 모듈 위치 (로컬 경로 / Git / Terraform Registry)
  vpc_cidr = "10.10.0.0/16"         # = child의 variable로 들어감
}
# child의 output 참조: module.network.vpc_id
```
- 모듈 = **함수**처럼: **variable = 입력 / resource = 내부 처리 / output = 반환값**
- 흐름: root가 값 전달 → child가 리소스 생성 → output으로 노출 → root(또는 다른 모듈)가 참조
- **모듈 간 연결**: `subnet_id = module.network.public_subnet_id` → network 결과를 compute에 전달

### 8.3 장점과 설계 기준
- 장점: **재사용성, 일관성(표준 모듈), 유지보수성, 가독성** → 핵심은 코드 단축보다 **책임 분리**
- 입력값: 사용자가 바꿔야 할 **핵심만** 노출, 타입·description 명확히
- 출력값: 다음 단계에서 **실제로 필요한 값만**
- 모듈로 묶을 기준: 항상 함께 쓰이나? 다른 프로젝트에서도 쓰나? 입출력 인터페이스가 명확한가? root가 더 읽기 쉬워지나?

### ⚠️ 8장 실습 핵심
- 모듈 추가·변경 후 **`terraform init` 다시**
- **S3 버킷 이름은 전 세계 고유** → 겹치면 생성 실패
- `random_pet`(이름), `random_password`(비밀번호) 예제: `keepers` 값이 같으면 새로 생성 안 함
- destroy는 root에서 실행하면 **child 리소스까지 함께 삭제**

---

## 9장. State, Backend, 협업 방식

### 9.1 State ⭐⭐
- Terraform이 **인프라를 기억하는 저장소** — 리소스 주소 ↔ 실제 ID, 속성, 의존 관계, output
- 코드 = "무엇을 원하나" / state = "무엇이 실제로 있고 코드의 어떤 리소스와 연결되나"
- 역할: **리소스 추적, 변경 계산(코드+state 비교), output 관리**
- `apply` 이후 생성 (`terraform.tfstate`, `terraform.tfstate.backup`)

### 9.2 local state의 한계
**내 PC에만 있음 / 동기화 어려움 / 동시 apply 충돌 / 유실 위험** → 개인 실습용, 협업에 취약

### 9.3 Drift ✍️⭐
- 코드·state·실제 인프라 사이에 **불일치**가 생긴 상태 (주로 **콘솔에서 수동 변경**)
- 문제: plan이 예상과 다름, Terraform이 **되돌리려 함**, 운영 설정이 덮어써질 수 있음
- 발견: **`terraform plan`**을 주기적으로

### 9.4 state 명령
| 명령 | 용도 |
|---|---|
| `terraform state list` | 관리 중인 리소스 **주소 목록** |
| `terraform state show <주소>` | 특정 리소스의 저장된 속성 |
- 직접 수정용이라기보다 **진단 도구** — ⚠️ state 파일 **수동 편집 금지**

### 9.5 Backend ⭐
- state를 **어디에 저장하고 어떻게 관리할지** 정의 (terraform 블록 안)
```hcl
terraform {
  backend "s3" {
    bucket = "my-terraform-state-bucket"
    key    = "network/dev/terraform.tfstate"   # 버킷 안 경로 → 환경별 분리
    region = "ap-northeast-2"
  }
}
```
- **S3 backend** 장점: 중앙 저장, 버킷 접근 제어, key로 환경 분리, AWS와 통합
- ⚠️ S3 버킷은 **미리 존재**해야 함 (backend는 저장 위치를 알려줄 뿐)

### 9.6 -reconfigure vs -migrate-state ⭐⭐
| 옵션 | 의미 | 기억 |
|---|---|---|
| `init -reconfigure` | 기존 backend 설정 무시, **현재 코드 기준으로 다시 연결** | "**설정 다시 잡기**" |
| `init -migrate-state` | 기존 state를 **새 backend로 이동** (local → S3 등) | "**state까지 옮기기**" |

### 9.7 Workspace
- 같은 코드에서 **state를 논리적으로 분리** (default, dev, stage, prod)
- 명령: `workspace show` / `list` / `new dev` / `select prod`
- 코드에서 `terraform.workspace`로 이름 활용 (예: 태그 `vpc-dev`)
- ⚠️ state만 분리될 뿐 **리소스 이름 충돌은 자동 해결 안 됨** (S3·IAM 이름 등 naming 전략 별도)

### 9.8 협업 원칙 ⭐
- local state로 협업 X → **중앙 backend**
- **콘솔 수동 변경 최소화** (drift 방지)
- state 파일 임의 수정 X
- backend **key 경로를 환경/프로젝트/구성 단위로 명확히**
- plan을 자주 확인

---

# Part 2. Ansible (10장)

## 10-1. 기본 이해와 원격 제어

### 개요
- 여러 서버를 **일관되게** 관리하는 자동화 도구 — "명령을 실행했다"가 아니라 "**서버가 원하는 상태가 되었는가**" 기준
- 수작업 문제: 반복 비효율, **설정 불일치**, 이력 추적 어려움, 재현성 부족

### 특징 ⭐⭐
| 특징 | 의미 |
|---|---|
| **Agentless** | 대상 서버에 **에이전트 설치 불필요** |
| **SSH 기반** | 기존 SSH로 접속해 작업 |
| **YAML playbook** | 사람이 읽기 쉬운 형식 |
| **멱등성** | 여러 번 실행해도 **결과가 동일** (이미 원하는 상태면 변경 안 함) |

### 구성 요소 ✍️
| 요소 | 의미 |
|---|---|
| **Control Node** | Ansible이 설치되어 명령을 실행하는 곳 |
| **Managed Node** | 작업 대상 서버 (SSH 접속 + **Python 실행 가능**이면 됨, Ansible 설치 불필요) |
| **Inventory** | 대상 서버 목록·그룹·접속 정보 |
| **Module** | 실제 작업 단위 (ping, apt, service, copy, file …) |
| **Playbook** | 자동화 절차를 YAML로 쓴 파일 |

### Inventory
```ini
[web]
10.10.10.11 ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/lab.pem
```
- 확인: `ansible-inventory -i inventory.ini --graph` (또는 `--list`)

### Ad-hoc Command
- 형식: `ansible -i inventory.ini <대상> -m <모듈> -a "<인수>"` — 1회성·빠른 점검용
| 모듈 | 용도 |
|---|---|
| **ping** | ICMP ping이 **아님** → SSH 접속 + Python 실행 가능 확인 (`pong`) |
| **command** | 셸을 거치지 않음 → **파이프·리다이렉션 불가**, 더 안전 |
| **shell** | 셸 기능(`\|`, `>`) 필요할 때만 |
| **apt** | 패키지 (`state=present`) |
| **service** | 서비스 (`state=started enabled=yes`) |
- **`-b` (become)** = sudo 권한 상승

### ⚠️ SSH 접속 실패 원인
잘못된 IP·계정, 키 경로 오류, **키 권한**(`chmod 400`), 방화벽·보안그룹

## 10-2. Playbook

### 구조 ⭐
```yaml
---
- name: Install nginx on web servers   # play 이름
  hosts: web                           # 대상 그룹
  become: true                         # 관리자 권한
  tasks:
    - name: Install nginx package
      ansible.builtin.apt:
        name: nginx
        state: present
```
- Playbook → Play(hosts, become) → Tasks(모듈 호출)
- YAML: `key: value`, 리스트는 `-`, **들여쓰기가 구조** (탭 X, 공백 일관되게)
- 실행: `ansible-playbook -i inventory.ini install-nginx.yml`

### 실행 결과 해석 ✍️⭐
| 상태 | 의미 |
|---|---|
| **ok** | 이미 원하는 상태 (변경 없음) |
| **changed** | 실제 변경 발생 |
| **unreachable** | SSH 접속 실패 |
| **failed** | 작업 실패 (패키지명·권한·문법) |
- **멱등성 확인**: 두 번째 실행에서 대부분 **ok** → 안심하고 반복 실행 가능

### 주요 모듈
| 모듈 | 용도 | 주요 인수 |
|---|---|---|
| apt | 패키지 | name, state(present/absent), update_cache |
| service | 서비스 | state(started/stopped/restarted), enabled |
| copy | 파일 **그대로** 복사 | src, dest, mode |
| file | 파일·디렉터리 상태 | path, state(directory/touch), mode |
| user | 사용자 계정 | name, shell, create_home |
| lineinfile | 파일의 **특정 줄만** 수정 | path, regexp, line |
| setup | facts 수집 | filter |

### 변수·Facts·반복·조건
- **vars**: `vars:`에 선언, `"{{ 변수 }}"` (Jinja2)로 참조
- **Facts**: 대상 서버 정보 자동 수집(OS, 호스트명, IP, CPU …) → `-m setup -a "filter=ansible_distribution*"`
- **loop**: `loop:` + `{{ item }}`
- **when**: `when: ansible_distribution == "Ubuntu"` (facts로 분기)

### ⚠️ Playbook 실수
들여쓰기 오류 / 모듈 인수를 모듈 아래로 안 넣음 / `{{ }}` 누락·따옴표 / **`hosts: all`로 잘못 지정해 의도치 않은 서버까지 적용**

## 10-3. Template과 Handler

### copy vs template ⭐
| 모듈 | 용도 |
|---|---|
| **copy** | 정적 파일을 **그대로** 복사 (모든 서버 동일) |
| **template** | **Jinja2 변수 치환** 후 배포 → 서버마다 다른 결과 (`.j2` 확장자 관례) |
- 템플릿 변수 예: `{{ inventory_hostname }}`, `{{ ansible_distribution }}`, `{{ ansible_default_ipv4.address }}`

### Handler ⭐⭐
- 평소엔 실행 안 됨 → task가 **`notify`**를 보내고 **실제 변경(changed)이 있을 때만** 실행
- 용도: 설정 변경 후 **서비스 재시작·reload** → 불필요한 재시작 방지
- ⚠️ `notify` 값과 handler `name`이 **정확히 일치**해야 함

```
Task 실행 ─┬─ 변경 없음(ok)  → handler 실행 X
           └─ 변경(changed)  → notify → handler 실행 (예: Restart nginx)
```

### ⚠️ 10-3 실수 포인트
- 템플릿 변수 오류: 변수명 오타, 없는 facts, **gather_facts 비활성**
- src 경로 혼동 (playbook 실행 위치 기준)
- playbook 성공 ≠ 서비스 접속 가능 → nginx 상태·방화벽·보안그룹 **별도 검증**

---

# Part 3. Terraform + Ansible 연계 (11장)

### 역할 분리 ⭐⭐⭐
| | **Terraform** | **Ansible** |
|---|---|---|
| 분류 | **인프라 프로비저닝** | **구성 관리·배포 자동화** |
| 질문 | 무엇을 **만들** 것인가 | 만든 서버를 어떻게 **쓸 수 있게** 할 것인가 |
| 대상 | VPC, Subnet, SG, EC2, LB, DB, 퍼블릭 IP, **output 제공** | 패키지, 사용자, 설정 파일, 템플릿, 서비스, 앱 배포 |
| 상태 | state 파일 | 서버 내부 상태 (멱등성) |

> **Terraform이 서버를 만들고, Ansible이 서버를 웹 서버 상태로 완성한다.** — 경쟁이 아니라 **다른 계층의 협업 도구**

### 왜 Terraform provisioner로 다 하지 않나
Terraform에도 `remote-exec`, `file`, `local-exec`가 있지만:
1. **역할 분리** — 인프라 코드에 서버 구성 스크립트가 섞이면 유지보수 어려움
2. **변경 관리** — 설정만 바뀌면 **playbook만 재실행**
3. **재사용성** — playbook은 AWS·GCP·온프레미스 어디든 (Terraform 코드는 provider별)
4. **운영 확장** — 여러 서버, 환경별 설정, 롤링 배포, 템플릿, 그룹별 작업

### 연계 흐름
1. Terraform으로 EC2 + SG(22, 80) 생성 → 2. **output으로 public_ip** 출력 → 3. Ansible **inventory**에 IP 등록 → 4. `ansible all -m ping` → 5. playbook으로 nginx 설치·시작 → 6. 브라우저 확인 → 7. `terraform destroy`
- 디렉터리를 `terraform/` 와 `ansible/` 로 **역할별 분리**
- `ansible.cfg`의 `host_key_checking = False`는 실습 편의 — **운영에선 켜두는 것이 안전**

### output → inventory 연결 방식 ✍️
| 방식 | 특징 |
|---|---|
| 1. 수동 | output 보고 사람이 inventory 작성 — 흐름 이해용, 서버 많으면 번거로움 |
| 2. 스크립트 | `terraform output -raw public_ip` 값으로 inventory **자동 생성** — 자주 씀 |
| 3. `local_file` 리소스 | Terraform이 직접 inventory 파일 생성 — 편하지만 다른 도구용 로직이 섞임 |
| (확장) | **동적 인벤토리**, CI/CD 파이프라인 |

### user_data vs Ansible
| | user_data | Ansible |
|---|---|---|
| 시점 | **최초 부팅 시** 1회 | 언제든 **반복 실행** |
| 관리 | 재실행·변경 관리 불편 | 상태 기반, Role·변수·템플릿으로 구조화 |
- 실무: user_data로 **최소 초기 준비**, 본격 구성은 Ansible

### 헷갈리는 질문
- Terraform이 서버 안에 접속해 설정하는 도구? → **아니다** (인프라 생성·상태 관리가 핵심)
- Ansible로 VM도 만들 수 있나? → 일부 가능하지만 **인프라 생성은 Terraform이 더 구조적**

### 실무 발전 방향
여러 서버 그룹별(web/batch/db) playbook → dev/staging/prod 변수 분리 → **CI/CD**(Git → terraform apply → inventory 생성 → ansible-playbook → 검증)

---

## 🧰 명령어 치트시트

| Terraform | 의미 |
|---|---|
| `terraform init` | 초기화·Provider 다운로드 |
| `terraform init -reconfigure` | backend 연결 재설정 |
| `terraform init -migrate-state` | state를 새 backend로 이동 |
| `terraform fmt` / `validate` | 형식 정리 / 문법 검사 |
| `terraform plan [-var="k=v"]` | 변경 미리보기 |
| `terraform apply [-auto-approve]` | 적용 |
| `terraform output [-raw 이름]` | 출력값 확인 |
| `terraform destroy` | 삭제 |
| `terraform state list` / `show` | state 확인 |
| `terraform workspace new/select/list/show` | workspace 관리 |

| Ansible | 의미 |
|---|---|
| `ansible --version` | 설치 확인 |
| `ansible-inventory -i inv --graph` | inventory 확인 |
| `ansible -i inv all -m ping` | 접속 확인 |
| `ansible -i inv web -m apt -a "name=nginx state=present" -b` | ad-hoc + sudo |
| `ansible -i inv all -m setup -a "filter=..."` | facts 조회 |
| `ansible-playbook -i inv site.yml` | playbook 실행 |

---

## 📖 용어 사전

| 용어 | 뜻 |
|---|---|
| IaC | 인프라를 코드로 정의·관리 |
| 선언형 | "어떤 상태여야 하나"를 기술 |
| HCL | Terraform 구성 언어 |
| Provider | 외부 플랫폼 API와 통신하는 플러그인 |
| Resource | Terraform이 생성·관리하는 자원 |
| Data Source | 기존 정보 조회 (`data.`) |
| State | 관리 리소스 ↔ 실제 인프라 연결 기록 |
| .terraform.lock.hcl | 실제 선택된 Provider 버전 고정 |
| ~> 5.0 | 5.x 허용, 6.0 불허 |
| tfvars | 변수 실제 값 파일 (자동 로드) |
| locals | 내부 공통값 (`local.`) |
| merge() | 맵 합치기 |
| depends_on | 명시적 의존성 |
| count / for_each | 개수 반복 / 항목(키) 반복 |
| dynamic | 내부 중첩 블록 반복 |
| for 표현식 | 리스트·맵 데이터 가공 |
| root / child module | 실행 디렉터리 / 호출되는 재사용 부품 |
| Backend | state 저장 위치·방식 |
| Drift | 코드·state·실제 불일치 |
| Workspace | 같은 코드의 state 분리 |
| Agentless | 대상 서버에 에이전트 불필요 (Ansible) |
| 멱등성 | 여러 번 실행해도 결과 동일 |
| Control / Managed Node | 실행하는 곳 / 대상 서버 |
| Inventory | Ansible 대상 서버 목록 |
| Ad-hoc | 1회성 Ansible 명령 |
| Playbook | YAML 자동화 절차 |
| Facts | 대상 서버 자동 수집 정보 |
| Template (Jinja2) | 변수 치환 파일 배포 |
| Handler / notify | 변경 시에만 실행되는 후속 작업 / 그 호출 |
| become (-b) | sudo 권한 상승 |
| user_data | EC2 최초 부팅 스크립트 |

---

## 🧠 자기 점검

<details><summary>Q1. IaC의 "선언형"이란?</summary>

"어떻게 만들지" 순서가 아니라 "**어떤 상태가 되어야 하는지**"를 코드로 정의하고, 도구가 현재 상태와 비교해 필요한 작업을 계산하는 방식.
</details>

<details><summary>Q2. Terraform 기본 실행 순서와 plan의 역할은?</summary>

init → (fmt → validate) → plan → apply → destroy. plan은 실제 변경 없이 생성(+)·수정(~)·삭제(-) 예정 사항을 보여주는 **검토 단계**.
</details>

<details><summary>Q3. terraform init을 다시 실행해야 하는 경우 4가지는?</summary>

처음 사용할 때, Provider 설정 변경, 모듈 추가, **Backend 설정 변경**.
</details>

<details><summary>Q4. version = "~> 5.0" 의 의미는?</summary>

5.x 버전은 허용하고 6.0 이상은 허용하지 않음.
</details>

<details><summary>Q5. required_providers와 provider 블록의 차이는?</summary>

required_providers = 어떤 Provider를 어디서·어느 버전으로 **설치**할지 선언. provider 블록 = 그 Provider를 어떻게 **사용**할지(region, profile) 설정.
</details>

<details><summary>Q6. .terraform.lock.hcl의 역할은?</summary>

실제로 설치·선택된 Provider 버전을 기록해 팀원 간 같은 버전을 쓰게 함 (재현성).
</details>

<details><summary>Q7. Resource와 Data Source의 차이, 참조 형식은?</summary>

Resource는 생성·변경·삭제를 관리(`aws_vpc.main.id`), Data Source는 기존 정보를 조회만(`data.aws_vpc.selected.id`). destroy 시 Data Source는 삭제 대상 아님.
</details>

<details><summary>Q8. aws_ami 조회에서 owners와 most_recent의 역할은?</summary>

owners: 소유자 제한으로 다른 계정의 비슷한 이름 이미지 방지. most_recent: 여러 결과 중 최신 1개 선택.
</details>

<details><summary>Q9. variable / output / locals 의 차이와 참조 방법은?</summary>

variable = 외부 입력(`var.x`), output = 결과 노출(`terraform output`), locals = 내부 공통값(`local.x`, 외부에서 변경 불가).
</details>

<details><summary>Q10. terraform.tfvars에 variable 블록을 써도 되나?</summary>

안 된다. tfvars에는 이미 선언된 변수의 **`이름 = 값`만** 적는다.
</details>

<details><summary>Q11. 퍼블릭 서브넷에서 인터넷 통신이 되려면 필요한 3가지는?</summary>

퍼블릭 IP 할당, IGW가 VPC에 연결, 그 Subnet에 연결된 Route Table에 0.0.0.0/0 → IGW 경로.
</details>

<details><summary>Q12. 참조(aws_vpc.main.id)가 단순 값 전달 이상인 이유는?</summary>

의존 관계 선언이기도 해서 Terraform이 생성 순서를 자동 계산한다.
</details>

<details><summary>Q13. depends_on은 언제 쓰나? 예는?</summary>

참조로 드러나지 않는 논리적 선후관계가 있을 때만. 예: NAT용 EIP를 IGW 생성 이후에 만들도록 `depends_on = [aws_internet_gateway.igw]`.
</details>

<details><summary>Q14. count의 한계와 for_each가 선호되는 이유는?</summary>

count는 숫자 인덱스라 중간 항목 삭제 시 인덱스가 밀려 재생성될 수 있음. for_each는 키로 식별해 변경에 안정적이고 항목별 속성을 줄 수 있음.
</details>

<details><summary>Q15. 조건부 생성 패턴은?</summary>

`count = var.enable_bastion ? 1 : 0` — true면 1개, false면 0개.
</details>

<details><summary>Q16. dynamic 블록과 count/for_each의 차이는?</summary>

count/for_each는 **리소스 자체**를 반복, dynamic은 리소스 **내부 중첩 블록**(예: SG ingress)을 반복.
</details>

<details><summary>Q17. root module과 child module은? child의 output 참조 형식은?</summary>

root = 명령을 실행하는 디렉터리, child = module 블록으로 불러오는 하위 구성. 참조는 `module.모듈이름.출력명`.
</details>

<details><summary>Q18. drift란? 어떻게 발견하나?</summary>

코드·state·실제 인프라 사이의 불일치(주로 콘솔 수동 변경). `terraform plan`으로 발견.
</details>

<details><summary>Q19. init -reconfigure 와 -migrate-state 차이는?</summary>

-reconfigure = backend 연결 설정을 다시 잡기, -migrate-state = 기존 state를 새 backend로 옮기기.
</details>

<details><summary>Q20. workspace를 쓰면 리소스 이름 충돌도 해결되나?</summary>

아니다. state만 분리될 뿐, S3 버킷·IAM 이름 등은 별도 naming 전략 필요.
</details>

<details><summary>Q21. Ansible이 Agentless라는 의미와 Managed Node 조건은?</summary>

대상 서버에 에이전트를 설치하지 않고 SSH로 작업. Managed Node는 SSH 접속 가능 + 원격 계정 + Python 실행 가능하면 됨.
</details>

<details><summary>Q22. Ansible ping 모듈은 ICMP ping인가?</summary>

아니다. SSH 접속과 원격 Python 실행이 가능한지 확인하는 모듈 (성공 시 pong).
</details>

<details><summary>Q23. command와 shell 모듈의 차이는?</summary>

command는 셸을 거치지 않아 파이프·리다이렉션 불가(더 안전), shell은 셸 기능 사용 가능.
</details>

<details><summary>Q24. playbook 결과 ok와 changed의 차이는?</summary>

ok = 이미 원하는 상태(변경 없음), changed = 실제 변경 발생.
</details>

<details><summary>Q25. copy와 template의 차이는?</summary>

copy는 파일을 그대로 복사, template은 Jinja2 변수를 서버별 값으로 치환해 배포.
</details>

<details><summary>Q26. handler는 언제 실행되나?</summary>

notify한 task에서 **실제 변경(changed)**이 있을 때만. notify 값과 handler 이름이 정확히 일치해야 함.
</details>

<details><summary>Q27. Terraform과 Ansible의 역할 차이는?</summary>

Terraform = 인프라 프로비저닝(무엇을 만들지), Ansible = 구성 관리·배포(만든 서버를 쓸 수 있게).
</details>

<details><summary>Q28. Terraform provisioner 대신 Ansible을 쓰는 이유 4가지는?</summary>

역할 분리, 변경 관리 용이(playbook만 재실행), 재사용성(클라우드 무관), 운영 자동화 확장.
</details>

<details><summary>Q29. user_data와 Ansible의 차이는?</summary>

user_data는 최초 부팅 시 1회 실행(재실행·변경 관리 불편), Ansible은 반복 실행 가능한 상태 기반 관리.
</details>

---

## 📄 한 장 요약

- **IaC**: 인프라를 코드로 **선언** → 재현성·버전관리·표준화·자동화. Terraform(HashiCorp, HCL, 멀티 클라우드, **state 파일**) vs CloudFormation(AWS, YAML/JSON, 스택)
- **명령**: init(Provider 다운로드) → fmt → validate(문법만) → **plan(+ ~ -)** → apply → destroy. init 재실행: Provider·모듈·**Backend** 변경 시
- **블록**: `terraform`(버전·Provider·Backend) / **required_providers = 설치, provider = 사용** / `~> 5.0` = 5.x만 / 키는 코드에 쓰지 말고 인증 체인 / lock 파일 = 버전 고정
- **Resource vs Data**: 만든다(`aws_x.y`) vs 찾는다(`data.aws_x.y`). AMI는 owners + filter + most_recent. 공통 기반은 조회, 내 배포 대상은 생성
- **variable·output·locals**: 입력(`var.`) / 출력 / 내부(`local.`). tfvars 자동 로드, CLI `-var` 우선. 같은 디렉터리 .tf는 하나의 구성
- **AWS 퍼블릭**: VPC→Subnet→IGW→RT→Route(0/0→IGW)→Assoc→SG→EC2. 퍼블릭 3조건. **참조 = 의존성**, depends_on은 숨은 선후관계만(EIP↔IGW)
- **반복**: **count(개수, 인덱스 밀림 주의) / for_each(키, 안정적) / dynamic(내부 블록) / for(데이터 가공)**, 조건부 생성 `count = cond ? 1 : 0`
- **모듈**: root가 child 조립, **variable=입력 / output=반환**, `module.이름.출력`, 핵심은 책임 분리
- **State**: 인프라 기억 장치. local은 협업 취약 → **S3 backend**. **drift**는 plan으로 발견. **reconfigure(재연결) vs migrate-state(이동)**. workspace는 state만 분리
- **Ansible**: **Agentless·SSH·YAML·멱등성**. Control/Managed Node, inventory, ad-hoc(ping≠ICMP, command vs shell, -b), playbook(ok/changed/unreachable/failed), vars·facts·loop·when, **template(Jinja2) + handler(changed일 때만)**
- **연계**: **Terraform이 만들고(output IP) → Ansible이 구성(inventory)**. provisioner보다 역할 분리·재사용. user_data는 최초 1회, Ansible은 반복 가능
