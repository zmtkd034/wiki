# Terraform · Ansible 배포 자동화 — 핵심 정리

> 기말 범위 · [기말 자료 모음](../exam/final/README.md)
> 교안을 보고 중요한 것만 내 말로 줄여서 정리. 긴 실습 코드는 뺐다.

## 한 줄 요약

<mark>**Terraform으로 서버·네트워크를 만들고, Ansible로 그 서버 안을 설정한다.**</mark>

- Terraform = "무엇을 만들까" (VPC, 서브넷, 보안 그룹, EC2…)
- Ansible = "만든 서버를 쓸 수 있게 어떻게 세팅할까" (패키지 설치, 설정 파일, 서비스 시작…)

---

## 1. IaC가 뭔지

- 콘솔에서 클릭으로 만들면 → 환경마다 설정이 달라지고, 누가 뭘 바꿨는지 모르고, 똑같이 다시 만들기 어렵다
- IaC = 인프라를 **코드로 적어두는 것**. "어떻게 만들지"가 아니라 <mark>"이런 상태여야 한다"를 적는다 (선언형)</mark>
- 좋은 점: 똑같이 다시 만들 수 있음, Git으로 변경 기록, 코드 리뷰 가능
- Terraform vs CloudFormation: Terraform은 여러 클라우드 지원 + **state 파일**로 관리 / CloudFormation은 AWS 전용 + 스택으로 관리

## 2. 기본 명령어 순서

`init → fmt → validate → plan → apply → destroy`

| 명령 | 하는 일 |
|---|---|
| `init` | 처음 시작할 때. Provider(플러그인) 다운로드 |
| `fmt` | 코드 줄맞춤 |
| `validate` | 문법 검사 (문법만! 결과가 맞는지는 모름) |
| `plan` | <mark>실제로 바꾸기 전에 뭐가 바뀌는지 미리 보기</mark> (`+` 생성, `~` 수정, `-` 삭제) |
| `apply` | 실제 반영 |
| `destroy` | 만든 거 삭제 (실습 끝나면 꼭) |

- init을 다시 해야 할 때: Provider 바꿨을 때, 모듈 추가했을 때, **backend 바꿨을 때**
- 같은 폴더의 `.tf` 파일은 <mark>전부 하나로 합쳐서 읽는다</mark> (파일 나누는 건 보기 편하려고)

## 3. 블록과 Provider

- `required_providers` = <mark>뭘 설치할지</mark> / `provider` 블록 = <mark>그걸 어떻게 쓸지</mark>(리전 등)
- 버전: `~> 5.0` = 5.x는 되고 6.0부터는 안 됨
- `.terraform.lock.hcl` = 실제 설치된 버전을 기록 → 팀원끼리 같은 버전 쓰게 해줌
- <mark>액세스 키를 코드에 쓰면 안 된다</mark> → `aws configure` 프로필이나 IAM Role 사용

## 4. Resource vs Data Source

| | Resource | Data Source |
|---|---|---|
| 뜻 | **새로 만들고 관리** | **이미 있는 걸 찾아서 읽기** |
| 참조 | `aws_vpc.main.id` | `data.aws_vpc.main.id` |
| destroy 대상? | O | X |

- AMI는 리전마다 ID가 달라서 Data Source로 찾는 게 좋다 (`owners`로 아마존 공식만, `most_recent`로 최신)
- 실무 패턴: <mark>공통 네트워크는 찾아 쓰고(data), 내 서버는 만든다(resource)</mark>

## 5. variable · output · locals

- `variable` = 밖에서 받는 입력 (`var.이름`)
- `output` = 결과를 밖으로 보여줌 (IP, ID 등)
- `locals` = 안에서 반복 쓰는 값 (`local.이름`, 밖에서 못 바꿈)
- 값 넣는 법: `terraform.tfvars`(자동으로 읽음) 또는 `-var` 옵션 (CLI가 우선)
- 자주 틀리는 것: <mark>locals를 `var.`로 부름 → `local.`로 불러야 함</mark> / tfvars에는 `이름 = 값`만 쓴다

## 6. AWS 인프라 만들기

순서: VPC → 서브넷 → IGW → 라우팅 테이블 → 0.0.0.0/0 경로 → 서브넷에 연결 → 보안 그룹 → EC2

- 퍼블릭 서브넷이 되려면 <mark>3가지가 다 필요</mark>: 퍼블릭 IP + IGW 연결 + 라우팅 테이블에 0.0.0.0/0 → IGW
- `vpc_id = aws_vpc.main.id` 처럼 참조하면 <mark>그 자체가 "VPC 먼저 만들어"라는 순서 지정</mark>이 된다
- `depends_on`은 참조로 안 드러나는 순서만 (예: NAT용 EIP는 IGW 다음에)

## 7. 반복 · 조건

| 상황 | 쓰는 것 |
|---|---|
| 같은 거 N개 | `count` (`[0]`, `[1]`…) |
| 이름별로 하나씩, 속성이 다름 | <mark>`for_each`</mark> (`["web-a"]`…) |
| 리소스 안의 블록 반복 (SG ingress 등) | `dynamic` |
| 데이터 가공 | `for` 표현식 |

- <mark>count는 중간 항목이 빠지면 번호가 밀려서 엉뚱한 리소스가 다시 만들어질 수 있다</mark> → 그래서 for_each를 더 씀
- 조건부 생성: `count = var.enable ? 1 : 0`

## 8. 모듈

- 모듈 = 폴더 하나. 명령을 실행하는 폴더가 **root**, 불러다 쓰는 폴더가 **child**
- <mark>함수처럼 생각하면 쉬움</mark>: variable = 입력, output = 반환값 → `module.이름.출력`으로 꺼내 씀
- 모듈 추가·수정 후엔 `terraform init` 다시

## 9. State · Backend

- State = Terraform이 <mark>"내가 만든 게 실제로 뭔지" 기억하는 파일</mark>
- 로컬 state는 내 PC에만 있어서 협업 불가 → **S3 backend**로 공유
- **Drift** = 누가 콘솔에서 직접 바꿔서 코드·state·실제가 안 맞는 상태 → `plan`으로 발견
- <mark>`init -reconfigure` = backend 설정 다시 잡기 / `init -migrate-state` = state를 새 위치로 옮기기</mark>
- workspace = 같은 코드로 state만 나눔 (리소스 이름 충돌은 따로 신경 써야 함)
- state 파일은 직접 고치지 않는다

---

## 10. Ansible

- 특징: <mark>**에이전트 설치 없음(SSH로 접속)**, YAML, **멱등성**(여러 번 돌려도 결과 같음)</mark>
- Control Node(명령 내리는 곳) / Managed Node(대상 서버, SSH + Python만 되면 됨)
- inventory = 대상 서버 목록
- ad-hoc: `ansible -i inv all -m ping` ← 이 ping은 <mark>네트워크 ping이 아니라 "SSH 접속 + Python 실행 되나" 확인</mark>
- command(셸 기능 X, 안전) vs shell(파이프 등 가능)
- playbook 결과: **ok**(이미 원하는 상태) / **changed**(바뀜) / unreachable(접속 실패) / failed(실패)
- 두 번째 돌리면 대부분 ok → 이게 멱등성
- copy(파일 그대로) vs <mark>template(서버마다 값 바꿔서 배포)</mark>
- <mark>handler = 변경이 있을 때만 실행</mark> (설정 바뀌면 nginx 재시작 같은 거). notify 이름이 정확히 같아야 함

## 11. Terraform + Ansible 같이 쓰기

1. Terraform으로 EC2 만들고 → 2. output으로 IP 출력 → 3. Ansible inventory에 넣고 → 4. playbook 실행

- 왜 Terraform 하나로 다 안 하나? 역할이 섞이면 관리가 어렵고, 서버 설정만 바꿀 땐 playbook만 다시 돌리면 되니까
- user_data는 <mark>처음 부팅 때 한 번만</mark>, Ansible은 언제든 다시 실행 가능

---

## 시험 전에 이것만

- plan = 미리 보기, validate = 문법만, init 다시 = Provider·모듈·backend 변경 시
- required_providers(설치) vs provider(사용), `~> 5.0`
- Resource(만듦) vs Data(찾음, `data.`)
- `var.` / `local.` / output
- 퍼블릭 서브넷 3조건, 참조 = 순서
- count(번호 밀림) vs for_each(키), dynamic(내부 블록)
- reconfigure(재연결) vs migrate-state(이동), drift는 plan으로
- Ansible: 에이전트 없음 · SSH · 멱등성, ping ≠ 네트워크 ping, handler는 바뀔 때만
