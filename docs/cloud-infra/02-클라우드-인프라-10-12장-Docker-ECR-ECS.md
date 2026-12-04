# 📗 [기말평가] 클라우드 인프라 아키텍처 — 10~12장 이론 정리 (Docker · ECR · ECS)

> 📗 **기말평가 범위**입니다. → [기말 대비 자료 모음](../exam/final/README.md) · 앞부분 0~9장: [01-클라우드-인프라-아키텍처-이론-정리.md](./01-클라우드-인프라-아키텍처-이론-정리.md)
> 명령어 · 콘솔 절차 · 소스 코드 같은 **실습은 뺐고**, 개념 · 판단 기준 + **실습에서 얻은 중요한 교훈(⚠️ 실습 핵심)** 만 남겼습니다. 강의 자료를 내 말로 정리했습니다.

| 항목 | 내용 |
|---|---|
| 🔗 강의 자료 | [Notion · 클라우드 인프라 아키텍처](https://narrow-theater-918.notion.site/40cb92d6e7ac8191ad95d602f095aec1) (10 · 11 · 12장) |
| ✍️ 한 줄 요약 | **Docker로 앱을 이미지로 만들고(최소 권한 · 비밀값 금지) → ECR에 안전하게 저장하고(태그 불변 · 스캔) → ECS Fargate가 "항상 N개" 실행하며 → ALB 헬스체크 · 롤링 배포 · 회로 차단기 · Auto Scaling으로 운영**한다 |

## 🧭 큰 그림

```text
10장  Dockerfile → docker build → 이미지(secapp:v1, v2) → docker run / Compose (로컬)
11장  docker push → ECR 리포지토리 → Task Definition(설계도) → ECS Service(항상 N개) → Fargate Task
12장  인터넷 → ALB(유일한 진입점) → Target Group(Task IP) → Task × 2 (두 AZ) + 롤링 배포 · 회로 차단기 · 자동 확장
```

> 💡 9장 EC2 Auto Scaling과 **같은 구조**: 골든 AMI ↔ **컨테이너 이미지**, Launch Template ↔ **Task Definition**, ASG ↔ **ECS Service**, Instance Refresh ↔ **롤링 배포**.

---

# 10장. Docker 기초

## 10-1. VM vs 컨테이너 ⭐⭐⭐

| 구분 | 가상 머신 (EC2) | ✍️ **컨테이너** |
|---|---|---|
| 격리 단위 | **OS 전체** (각자 커널) | **프로세스** (호스트 **커널 공유**) |
| 격리 기술 | 하이퍼바이저 | 리눅스 커널 ✍️ **namespace**(보이는 범위) · ✍️ **cgroup**(쓸 수 있는 자원) |
| 시작 시간 | 수십 초~수 분 | **약 1초** |
| 크기 | GB | MB~수백 MB |
| 보안 경계 | **강함** | 커널 취약점 · 잘못된 설정(**특권 모드**) 시 **호스트로 탈출** 가능 |

> ⭐ 컨테이너는 **"가벼운 VM"이 아니라 "격리된 프로세스"**. 안에서 ps를 치면 자기 프로세스만(PID namespace), 자기 파일시스템만(mount), 자기 네트워크만(network) 보이지만 **커널은 호스트와 같다** → 컨테이너 보안의 핵심 = **안의 프로세스 권한 최소화**
> 💡 **Fargate**는 Task마다 **별도 경량 VM**을 만들어 다른 고객과 커널을 공유하지 않게 한다.

## 10-2. 핵심 용어 ⭐⭐

| 용어 | 뜻 | 🍼 비유 |
|---|---|---|
| ✍️ **이미지** | 앱 · 런타임 · 라이브러리 · 실행 명령을 담은 **읽기 전용 패키지** | 설치 파일 · 클래스 |
| ✍️ **컨테이너** | 이미지를 **실행한 것**(프로세스) | 실행 중인 프로그램 · 객체 |
| ✍️ **Dockerfile** | 이미지를 만드는 **설계도**(명령 목록) | 레시피 |
| ✍️ **레이어** | Dockerfile 각 단계가 만든 **변경분**. 쌓여서 이미지가 됨 | 투명 필름 겹치기 |
| ✍️ **레지스트리** | 이미지 **저장소** (Docker Hub, ECR) | 앱스토어 |
| **태그** | 사람이 읽는 버전 이름 (v1, v2) | |
| **빌드 컨텍스트** | docker build가 데몬에 보내는 **현재 디렉터리 전체** | |

## 10-3. Dockerfile 좋은 습관 ⭐⭐⭐

| 습관 | 이유 |
|---|---|
| **공식 slim 베이스 이미지** | 패키지가 적을수록 **크기 ↓ · 취약점 ↓** |
| ⭐ **자주 바뀌는 것(코드)을 뒤에, 드물게 바뀌는 것(패키지)을 앞에** | 각 단계 입력이 같으면 **레이어 캐시 재사용**, 한 단계가 바뀌면 **그 뒤는 모두 다시 빌드** |
| 버전처럼 매번 바뀌는 **ARG · ENV는 끝(CMD 앞)에** | ARG가 앞에 있으면 값이 바뀔 때 뒤 RUN이 전부 재실행 |
| ✍️ **USER 10001** (root ❌, 숫자 UID) | 앱이 뚫려도 **일반 사용자** 권한만, 숫자면 쿠버네티스가 "root 아님" 검사 가능 |
| pip --no-cache-dir | 다운로드 캐시를 이미지에 안 남김 |
| 앱은 **0.0.0.0에 바인딩** | 127.0.0.1이면 컨테이너 밖(호스트 · ALB)에서 못 들어옴 |
| ✍️ **.dockerignore** | **.env · 키 · .aws 자격 증명**이 빌드 컨텍스트로 넘어가지 않게 |
| 불필요한 API 문서 화면(/docs) 끄기 | 공격 표면 축소 |

- RUN · COPY = **크기 있는 레이어**, ENV · USER · CMD = **설정만 바꿈(0B)**
- v1 → v2처럼 끝의 ARG만 다르면 **레이어는 동일, 이미지 설정만 다름** → 푸시할 때 레이어를 다시 안 올림
- ✍️ **멀티스테이지 빌드** = FROM을 여러 번, **빌드 도구 · 중간 산출물은 앞 단계에만** 두고 최종엔 결과물만 COPY --from → 작고 안전한 이미지
- ⚠️ CPU 아키텍처 확인: Fargate x86 → **amd64** 이미지 필요 (Apple Silicon/Graviton ARM 이미지는 **exec format error**)

## 10-4. 컨테이너 보안 ⭐⭐⭐ (실습 핵심)

| 옵션 | 효과 | 막는 것 |
|---|---|---|
| **root 아닌 사용자 (USER)** | 앱 파일을 못 바꿈 | RCE 후 코드 변조 |
| ✍️ **--read-only** (+ --tmpfs /tmp) | 루트 파일시스템 읽기 전용 (**root여도** 못 씀) | **악성 도구 설치 · 웹쉘** |
| ✍️ **--cap-drop ALL** | 리눅스 **capability**(root 권한을 쪼갠 것) 전부 제거 | 네트워크 조작 · 소유권 변경 |
| ✍️ **no-new-privileges** | setuid 등으로 **권한 상승 금지** | 컨테이너 안 권한 상승 |
| --memory · --cpus · --pids-limit | **cgroup 자원 상한** | 자원 독점 · **포크 폭탄** |

> ⭐ "Permission denied"(파일 권한) vs "Read-only file system"(파일시스템 자체) — 두 번째는 **root가 돼도 막히는 두 번째 방어선**

### 이미지에 남는 비밀값 ⭐⭐⭐

- ⚠️ **"빌드 중에만 쓰고 rm으로 지우면 괜찮다"는 틀렸다** → 이미지는 레이어를 쌓는 구조라 **COPY한 레이어에 그대로 남고**, rm은 위 레이어에 **삭제 표시(whiteout)** 만 추가 → docker save로 꺼낼 수 있다. **ENV · ARG로 넣은 값도 history · inspect에 남는다**

| 상황 | 올바른 방법 |
|---|---|
| 실행 중 필요한 비밀값 (DB 비밀번호) | **이미지에 넣지 않고 실행 시 주입** → ECS Task Definition의 **secrets(Secrets Manager)** 또는 Task Role로 앱이 조회 |
| AWS 자격 증명 | 이미지 · 환경 변수 ❌ → ✍️ **ECS Task Role** |
| 빌드 중에만 필요한 토큰 | **BuildKit 비밀 마운트**(레이어에 안 남음) |

- 이미지 **취약점 스캔**(Trivy, ECR 스캔)으로 베이스 이미지의 알려진 CVE 확인

## 10-5. 실행 · 네트워크 · Compose

- ⚠️ **포트는 127.0.0.1에 명시**: -p 8080:80처럼 IP를 생략하면 **0.0.0.0(모든 인터페이스)** 에 열리고, Docker가 iptables를 직접 수정해 **ufw로 막은 포트도 열릴 수 있다** (네트워크 보안 7장 "Docker 포트는 UFW 우회"와 같은 이야기)
- 컨테이너끼리 이름으로 통신하려면 **같은 사용자 정의 네트워크**에 (기본 bridge는 이름 해석 ❌)
- ✍️ **Docker Compose** = 여러 컨테이너 설정을 **YAML 하나에 선언**하고 한 번에 up/down. **서비스 이름 = 네트워크 안 DNS 이름**, depends_on은 **시작 순서만**(준비될 때까지 기다리진 않음)
- 구조: **proxy만 포트 공개, api는 내부 네트워크에만** → 12장 "**ALB만 공개, Task는 비공개**"와 같은 구조
- 💡 Compose · ECS Task Definition · 쿠버네티스 매니페스트 = 모두 "**실행 설정을 파일로 선언**"

| 문제 | 원인 |
|---|---|
| 컨테이너가 바로 Exited | 앱 시작 오류 → logs |
| 접속 실패(Recv failure) | 앱이 **127.0.0.1**에만 바인딩 |
| **exec format error** | **CPU 아키텍처 불일치** |
| 다른 컨테이너 이름을 못 찾음 | 서로 다른 네트워크 / 기본 bridge |
| port is already allocated | 호스트 포트 중복 |

---

# 11장. ECR과 ECS Fargate

## 11-1. ECR (Elastic Container Registry) ⭐⭐

✍️ **ECR** = AWS가 운영하는 **컨테이너 이미지 레지스트리** (docker push/pull 그대로 사용)

| | Docker Hub (공개) | **Amazon ECR (프라이빗)** |
|---|---|---|
| 접근 통제 | 계정 · 토큰 | ✍️ **IAM 정책**으로 사람 · 역할별 push · pull |
| 네트워크 | 인터넷 | **VPC Endpoint로 인터넷 없이** |
| 전송 요금 | — | 같은 리전 Fargate · EC2로는 **무료** |
| 보안 | 요금제별 | **태그 불변성 · 암호화 · 취약점 스캔 · 수명 주기** |
| ECS 연동 | 별도 인증 | **Task 실행 역할로 바로 pull** |

| | 프라이빗 레지스트리 | 퍼블릭 레지스트리 (ECR Public) |
|---|---|---|
| 용도 | 회사 · 팀 내부 | **누구나** 받는 공개 이미지 |
| 범위 | **리전마다 하나** | 전역 |
| pull | **IAM 인증 필수** | **익명 허용** |

- ⚠️ 흔한 사고 = **내부 이미지를 퍼블릭에 실수로 푸시** (레이어 속 비밀값을 전 세계가 꺼낼 수 있음) → 주소가 public.ecr.aws인지 확인
- 남의 공개 이미지: **인증 게시자 · 다이제스트 고정 · 스캔** 확인

| 구성 | 뜻 |
|---|---|
| 레지스트리 | 계정 · 리전마다 하나 (스캔 · 복제 설정) |
| ✍️ **리포지토리** | 같은 이름 이미지 버전 묶음 (권한 · 불변성 · 암호화) |
| 이미지 | **매니페스트**(레이어 목록 + 설정) + 레이어 |
| **태그** | 사람이 읽는 이름 → 다이제스트 하나를 가리킴 |
| ✍️ **다이제스트** | 매니페스트의 **SHA-256 해시** — 내용이 같으면 항상 같음 |

### ECR 보안 설정 ⭐⭐⭐

| 설정 | 의미 |
|---|---|
| ✍️ **태그 불변성 (IMMUTABLE)** | 이미 있는 태그로 **덮어쓰기 금지** |
| 암호화 | AES-256 또는 **KMS** (리포지토리 만들 때만 지정) |
| 취약점 스캔 | 이미지 패키지의 **CVE** 검사 |
| 수명 주기 정책 | 오래된 이미지 **자동 삭제** |

- ⭐ **태그 불변성이 필요한 이유**: 푸시 권한을 뺏은 공격자가 **v1에 악성 이미지를 덮어쓰면** 다음 Task 재시작 때 그게 실행되는데, 운영자는 여전히 "v1 배포했다"고 믿는다 → 더 강하게는 **다이제스트(@sha256:…)로 고정**

| 스캔 | 기본 (Basic) | 향상된 (Enhanced) |
|---|---|---|
| 주체 | ECR | ✍️ **Amazon Inspector** |
| 대상 | **OS 패키지** | OS + **언어 패키지(pip 등)** |
| 시점 | 푸시 때 · 수동 | **새 CVE가 나오면 계속 재검사** |

### 인증 vs 인가 ⭐

- **로그인 토큰**: 유효 **12시간**, 토큰을 받은 주체의 권한과 **똑같다**(더 주지 않음), ~/.docker/config.json에 **암호화 안 된 base64**로 저장
- **인증(로그인)** = ecr:GetAuthorizationToken (Resource *) / **인가(push · pull)** = 리포지토리 권한 → **로그인 성공해도 권한 없으면 denied**

## 11-2. ECS (Elastic Container Service) ⭐⭐⭐

✍️ **ECS** = AWS가 운영하는 **컨테이너 오케스트레이터**. "이 이미지를 이 설정으로 **항상 N개**" **선언**만 하면 ECS가 실제 상태를 맞춘다

| | docker run / Compose | **ECS** |
|---|---|---|
| 위치 | VM 한 대 | **여러 AZ** |
| 컨테이너가 죽으면 | 사람이 재실행 | **Service가 새 Task** |
| 새 버전 | 중지 후 재실행 | **하나씩 교체, 실패하면 기존 유지** |
| 설정 기록 | 명령 옵션 · compose.yaml | ✍️ **Task Definition (리비전으로 이력)** |
| 권한 · 네트워크 | 호스트 · Docker 네트워크 | **IAM 역할 · VPC 서브넷 · SG** |
| 로그 | docker logs | **CloudWatch Logs** |

- 컨트롤 플레인은 AWS 운영 · **무료**, 요금은 실행 컴퓨팅(Fargate/EC2)에서

| 실행 방식 | 서버 관리 | 과금 |
|---|---|---|
| ✍️ **Fargate** | **AWS (서버가 안 보임)** | **Task의 vCPU · 메모리 × 시간** |
| EC2 | 사용자 (AMI · 패치 · 용량) | EC2 인스턴스 |
| ECS Managed Instances | AWS가 EC2 대신 운영 | EC2 + 관리 요금 |

> 💡 공동 책임: **Fargate는 호스트 OS 패치가 AWS 책임**, EC2 launch type은 고객 책임.

| 구성 요소 | 뜻 |
|---|---|
| ✍️ **Cluster** | Task · Service를 묶는 논리적 단위 |
| ✍️ **Task Definition** | **docker run 옵션을 JSON으로 적은 설계도** (이미지 · 포트 · 환경 변수 · CPU/메모리 · 읽기 전용 · 로그 · 역할), **리비전** |
| ✍️ **Task** | Task Definition으로 **실행 중인 인스턴스** |
| ✍️ **Service** | **desired count 유지** + 죽으면 새로 + **새 리비전으로 교체 배포** + LB 연결 |

### Task 시작 과정과 실패 지점 ⭐⭐

| 단계 | 상태 | 실패 시 |
|---|---|---|
| 배치(AZ 선택) | PROVISIONING | |
| 네트워크(ENI · SG · IP) | | **서브넷 IP 부족** |
| 이미지 받기(실행 역할로 ECR 인증 → 매니페스트 → S3 레이어) | PENDING | ✍️ **CannotPullContainerError** |
| 실행 준비(로그 설정 · 비밀값 주입) | | ✍️ **ResourceInitializationError** |
| 컨테이너 시작(CMD) | RUNNING | |
| 종료 | STOPPED | **Essential container in task exited** |

| ✍️ stoppedReason | 의미 |
|---|---|
| CannotPullContainerError … **not found** | 이미지 주소 · **태그 오류** |
| CannotPullContainerError … **i/o timeout** | 이미지 받을 **네트워크 경로 없음** (ECR Endpoint · S3 Endpoint · SG) |
| CannotPullContainerError … **AccessDenied** | **실행 역할**의 ECR 권한 없음 |
| ResourceInitializationError | 로그 그룹 · 비밀값 주입 실패 |

- ⚠️ 실습 핵심: 잘못된 이미지 태그로 배포해도 **기존 Task는 계속 RUNNING** (기본 롤링 배포는 새 Task가 정상이 되기 전 기존을 안 없앰 → **서비스 중단 없음**). 다만 **배포가 끝나지 않고 실패를 반복** → 12장 **회로 차단기**

### 네트워크 — awsvpc 모드 ⭐

- Fargate Task는 항상 ✍️ **awsvpc**: **Task마다 자기 ENI · 사설 IP · SG** → EC2처럼 서브넷 · 라우팅 · SG가 그대로 적용 → ALB Target Group은 **Task IP**를 등록
- **Private 서브넷 Task가 시작하려면** (NAT 없이):

| 대상 | 용도 | 경로 |
|---|---|---|
| ECR API | 인증 토큰 | Interface Endpoint **ecr.api** |
| ECR 레지스트리 | 매니페스트 | Interface Endpoint **ecr.dkr** |
| **S3** | **레이어 실제 다운로드** | **S3 Gateway Endpoint** |
| CloudWatch Logs | 로그 전송 | Interface Endpoint **logs** |

### 두 가지 역할 ⭐⭐⭐

| | ✍️ **Task 실행 역할 (Execution role)** | ✍️ **Task 역할 (Task role)** |
|---|---|---|
| 쓰는 주체 | **ECS 에이전트(플랫폼)** | **컨테이너 안의 앱 코드** |
| 언제 | Task 시작 전 · 인프라 작업 | 앱이 AWS SDK를 호출할 때 |
| 권한 예 | **ECR Pull · CloudWatch Logs 쓰기 · 비밀값 가져오기** | S3 · DynamoDB 등 앱이 쓰는 API |
| 없으면 | CannotPull · ResourceInitialization | 앱 로그에 AccessDenied |
| 신뢰 주체 | ecs-tasks.amazonaws.com | ecs-tasks.amazonaws.com |

- ⚠️ 둘을 합치면 앱 코드가 **ECR 전체 · 비밀값 주입 권한까지** 갖게 된다 → 분리
- Task 역할 자격 증명은 **169.254.170.2** 엔드포인트로 제공 (EC2 IMDS와 같은 역할) → 앱에 **SSRF**가 있으면 노릴 수 있으므로 **Task 역할 최소화가 마지막 방어선**
- Fargate CPU · 메모리는 **허용된 조합만** (예: 0.25 vCPU → 512MB · 1GB · 2GB)

---

# 12장. ECS 운영: ALB · 확장 · 배포

## 12-1. ALB와 ECS ⭐⭐

| Compose (10장) | ECS + ALB (12장) |
|---|---|
| proxy만 포트 공개 | **ALB = 유일한 공개 진입점** |
| api는 내부 네트워크에만 | **Task는 퍼블릭 IP 없음, sg-app은 sg-alb에서만** |
| proxy_pass http://api:8000 | **Target Group(type ip)** — ECS가 Task IP 자동 등록 |
| 1개 실행 | **Service desired 2, 두 AZ** |

- ALB는 **healthy 대상에만** 보내고, ECS는 ALB가 unhealthy로 판정한 Task를 **중지하고 새 Task로 교체**
- ⭐ 헬스체크 경로는 **가볍고 정확하게**: 너무 무거우면(DB 조회) **DB 장애 하나로 모든 Task 교체 = 연쇄 장애**, 너무 가벼우면(무조건 200) 고장 Task에도 요청
- ✍️ **Deregistration delay** = 대상 해제 시 **진행 중 요청을 기다리는 시간**(기본 300초) — 짧으면 배포 빠름, 길면 긴 요청 보호. 상태: **draining**
- **보안 그룹 체인**: sg-alb(교육장 IP → 80) → sg-app(**sg-alb → 80 · 8000만**) → Task는 VPC 안에서도 ALB를 안 거치면 접근 불가

| ALB 오류 | 원인 |
|---|---|
| **503** | **healthy 대상 없음** |
| **502** | 대상이 연결을 끊거나 잘못된 응답(앱 크래시) |
| **504** | 대상 **응답 시간 초과** |
| unhealthy · **Target.Timeout** | ALB → Task 포트 **SG 차단** |
| unhealthy · **ResponseCodeMismatch** | /health가 200이 아님 |

## 12-2. 롤링 배포 · 회로 차단기 ⭐⭐⭐

| 설정 | 값 | 의미 (desired 2) |
|---|---|---|
| ✍️ **minimumHealthyPercent** | 100 | 배포 중에도 정상 Task를 **2개 아래로 안 내림** |
| ✍️ **maximumPercent** | 200 | 배포 중 **최대 4개**까지 동시 실행 |

→ 새 Task 2개가 먼저 뜨고 healthy가 된 뒤 예전 Task가 draining · 종료. ⚠️ **잠시 두 버전이 함께 요청을 받는다** → **두 버전이 동시에 동작해도 문제없게**(DB 스키마 호환) 설계

- ✍️ **배포 회로 차단기 (Deployment circuit breaker)**: 새 Task가 일정 횟수 이상 실패(시작 실패 · 헬스체크 실패)하면 배포를 **FAILED** 판정, rollback=true면 **마지막 성공 배포로 자동 롤백**. 기준 = desired의 절반(**최소 3, 최대 200**) → desired 2면 **3번 실패 시 롤백**
- **수동 롤백** = 이전 Task Definition 리비전으로 서비스 업데이트
- ✍️ **Health check grace period** = 시작 후 앱이 준비될 때까지 **ALB 헬스체크 실패를 무시** (짧으면 느린 앱이 준비 중 교체, 길면 고장을 늦게 발견)

## 12-3. Service Auto Scaling ⭐⭐

| 구성 | 값 |
|---|---|
| Scalable target | 서비스 DesiredCount, **최소 2 · 최대 4** |
| 정책 | ✍️ **Target tracking** |
| 지표 | ✍️ **ALBRequestCountPerTarget** (Task당 분당 요청 수) |
| 목표값 | 600 |
| Cooldown | Scale-out 60초 / Scale-in 120초 |

- 계산: Task 2개가 분당 3,000건 → Task당 1,500 → 목표 600이면 5개 필요 → **최대 4에서 멈춤** (9장 ASG와 같은 계산)
- 확장은 빠르게, 축소는 보수적으로

## 12-4. EC2 Auto Scaling vs ECS vs EKS ⭐⭐⭐

| 항목 | EC2 Auto Scaling | **ECS on Fargate** | EKS |
|---|---|---|---|
| 배포 단위 | AMI + Launch Template | **이미지 + Task Definition** | 이미지 + K8s 매니페스트 |
| 확장 단위 | 인스턴스 | **Task** | Pod (노드는 따로) |
| 원하는 상태 | ASG desired | **Service desired count** | Deployment replicas |
| 롤링 배포 | Instance Refresh | **Service 배포(min/max percent)** | RollingUpdate(maxSurge/maxUnavailable) |
| 자동 확장 | ASG 정책 | **Application Auto Scaling** | HPA + Cluster Autoscaler/Karpenter |
| LB 연결 | ASG가 인스턴스 등록 | **ECS가 Task IP 등록** | LB Controller가 Pod IP 등록 |
| OS 패치 | **고객** | **AWS** | 고객(또는 Fargate면 AWS) |
| 앱 권한 | Instance Profile | **Task Role** | Pod Identity / IRSA |
| 난도 | 낮음 | 낮음~중간 | **높음** |
| 이식성 | AWS 전용 | AWS 전용 | **K8s 표준(클라우드 간 이식)** |

> ⭐ 용어는 달라도 구조는 같다: **원하는 상태를 선언하면 컨트롤러가 맞춘다 · 새 버전을 조금씩 교체한다 · LB 헬스체크가 교체를 판단한다**

## 12-5. 운영 보안 점검 (실습 → 운영)

| 항목 | 실습 | 운영 권장 |
|---|---|---|
| 이미지 고정 | 태그 + 불변 리포지토리 | **다이제스트 고정 · 서명 검증** |
| Endpoint 가용성 | app-a 한 곳 | **AZ마다 Endpoint** |
| 확장 상한 | 최대 4 | **비용 예산과 연동한 상한 + 비용 경보** |
| 배포 알림 | 없음 | **ECS 배포 이벤트 → EventBridge 알림** |
| 삭제 보호 | — | **ALB Deletion protection** |

## 💰 정리 순서 (실습 핵심)

**Auto Scaling 등록 해제 → 서비스 desired 0 → 서비스 삭제 → ALB → Target Group → Task Definition 등록 해제 → 클러스터 → ECR 리포지토리 → 로그 그룹 · 역할 → Interface Endpoint**(S3 Gateway는 무료라 남음) → 남은 **Task · Endpoint ENI** 확인. 콘솔 **리전이 서울인지** 먼저 확인

---

# 📖 용어 사전

| 용어 | 쉬운 설명 |
|---|---|
| 컨테이너 · namespace · cgroup | 격리된 프로세스 · 보이는 범위 격리 · 자원 상한 |
| 이미지 · 레이어 · Dockerfile · 레지스트리 | 읽기 전용 패키지 · 변경분 · 설계도 · 저장소 |
| 레이어 캐시 | 입력이 같은 단계는 재사용, 바뀐 단계 이후는 재빌드 |
| 멀티스테이지 빌드 | 빌드 단계와 실행 단계를 나눠 최종 이미지를 작게 |
| .dockerignore | 빌드 컨텍스트에서 뺄 파일 목록 |
| whiteout | 레이어 구조에서 rm이 남기는 삭제 표시(원본은 아래 레이어에 남음) |
| capability · no-new-privileges · read-only | root 권한 조각 · 권한 상승 금지 · 파일시스템 읽기 전용 |
| Docker Compose | 여러 컨테이너를 YAML로 선언 · 실행 |
| ECR · 리포지토리 · 다이제스트 | AWS 이미지 저장소 · 이미지 버전 묶음 · 내용 해시 |
| 태그 불변성 | 같은 태그 덮어쓰기 금지 |
| Basic / Enhanced 스캔 | OS 패키지 / + 언어 패키지 · 지속 재검사(Inspector) |
| ECS · Fargate | AWS 오케스트레이터 · 서버리스 실행 방식 |
| Cluster · Task Definition · Task · Service | 묶음 · 설계도(리비전) · 실행 인스턴스 · N개 유지 관리자 |
| awsvpc | Task마다 ENI · IP · SG |
| Task 실행 역할 / Task 역할 | 플랫폼(Pull · 로그 · 비밀값) / 앱 코드의 AWS 권한 |
| stoppedReason | Task가 멈춘 이유(CannotPull · ResourceInitialization 등) |
| Deregistration delay · draining | 해제 전 진행 중 요청 마무리 시간 · 그 상태 |
| minimumHealthyPercent · maximumPercent | 배포 중 최소 정상 비율 · 최대 동시 비율 |
| 배포 회로 차단기 | 실패 반복 시 FAILED + 자동 롤백 |
| Application Auto Scaling | ECS 서비스 Task 수 자동 조정 |
| EKS | 관리형 쿠버네티스 |

# 🧠 자기 점검

<details><summary>1. 컨테이너가 "가벼운 VM"이 아닌 이유는?</summary>

OS 전체가 아니라 **프로세스**를 namespace · cgroup으로 격리하고 **호스트 커널을 공유**한다. 그래서 커널 취약점 · 특권 설정 시 호스트 탈출 위험이 있다.
</details>

<details><summary>2. Dockerfile에서 requirements 설치를 코드 복사보다 먼저 두는 이유는?</summary>

드물게 바뀌는 단계를 앞에 두면 코드만 바뀔 때 **레이어 캐시를 재사용**해 빌드가 빠르다 (바뀐 단계 이후는 모두 재빌드).
</details>

<details><summary>3. 빌드 중 복사한 비밀 파일을 rm으로 지우면 안전한가?</summary>

아니다. COPY 레이어에 그대로 남고 rm은 whiteout만 추가 → docker save로 꺼낼 수 있다. 실행 시 주입(Secrets Manager) · Task Role · BuildKit 비밀 마운트를 쓴다.
</details>

<details><summary>4. --read-only · --cap-drop ALL · no-new-privileges가 막는 것은?</summary>

악성 도구 설치 · 웹쉘(root도 쓰기 불가) / root 권한 조각 사용 / setuid 등 권한 상승.
</details>

<details><summary>5. -p 8080:80 대신 -p 127.0.0.1:8080:80을 쓰는 이유는?</summary>

IP를 생략하면 0.0.0.0에 열리고 Docker가 iptables를 직접 바꿔 ufw로 막은 포트도 열릴 수 있다.
</details>

<details><summary>6. ECR 태그 불변성이 필요한 이유는?</summary>

푸시 권한을 뺏은 공격자가 같은 태그에 악성 이미지를 덮어쓰면, 운영자는 "v1"이라 믿은 채 악성 이미지가 실행된다. 더 강하게는 다이제스트 고정.
</details>

<details><summary>7. Basic과 Enhanced 스캔의 차이는?</summary>

Basic = ECR, OS 패키지, 푸시 때. Enhanced = Inspector, OS + 언어 패키지, 새 CVE가 나오면 계속 재검사.
</details>

<details><summary>8. Task Definition과 Service의 차이는?</summary>

Task Definition = 실행 설계도(리비전), Service = desired count 유지 · 교체 배포 · LB 연결 관리자.
</details>

<details><summary>9. CannotPullContainerError의 원인 3가지는?</summary>

not found = 주소 · 태그 오류 / i/o timeout = 네트워크 경로(ECR · S3 Endpoint · SG) 없음 / AccessDenied = 실행 역할 권한 없음.
</details>

<details><summary>10. Private 서브넷 Fargate Task가 NAT 없이 시작하려면 필요한 경로는?</summary>

Interface Endpoint ecr.api · ecr.dkr · logs + **S3 Gateway Endpoint**(레이어 다운로드).
</details>

<details><summary>11. Task 실행 역할과 Task 역할을 분리하는 이유는?</summary>

실행 역할(ECR Pull · 로그 · 비밀값)은 플랫폼용. 합치면 앱 코드가 그 권한까지 갖게 되어, SSRF 등으로 앱이 뚫리면 피해가 커진다.
</details>

<details><summary>12. 헬스체크 경로가 DB까지 조회하면 생기는 문제는?</summary>

DB 장애 하나로 모든 Task가 unhealthy → 전부 교체되는 연쇄 장애.
</details>

<details><summary>13. ALB 503 · 502 · 504의 원인은?</summary>

503 = healthy 대상 없음, 502 = 대상이 끊거나 잘못된 응답, 504 = 대상 응답 시간 초과.
</details>

<details><summary>14. minimumHealthyPercent 100 · maximumPercent 200, desired 2의 배포 동작은?</summary>

정상 Task를 2개 아래로 안 내리고 최대 4개까지 띄워, 새 2개가 healthy가 된 뒤 예전 2개를 종료. 잠시 두 버전이 함께 응답.
</details>

<details><summary>15. 배포 회로 차단기는 언제 동작하나? desired 2면?</summary>

새 Task 실패가 기준(desired의 절반, 최소 3)을 넘으면 FAILED + 자동 롤백. desired 2면 3번 실패.
</details>

<details><summary>16. EC2 Auto Scaling · ECS · EKS의 확장 단위와 OS 패치 책임은?</summary>

인스턴스 · 고객 / Task · AWS(Fargate) / Pod · 고객(Fargate면 AWS).
</details>

# 📄 한 장 요약

- **컨테이너 = 격리된 프로세스**(namespace · cgroup, **커널 공유**) ≠ 가벼운 VM, Fargate는 Task마다 경량 VM
- 이미지 · 레이어 · Dockerfile · 레지스트리 · 태그, **자주 바뀌는 건 뒤에(캐시)**, 버전 ARG는 끝에, **USER 숫자 UID**, slim · .dockerignore · 0.0.0.0 바인딩, **멀티스테이지**, **amd64 확인**
- 보안: **non-root · --read-only · --cap-drop ALL · no-new-privileges · 자원 상한**, ⭐ **rm해도 레이어에 비밀값이 남는다** → 실행 시 주입 · Task Role · BuildKit secret
- 포트는 **127.0.0.1 명시**(Docker는 ufw 우회), Compose = 선언형 · 서비스 이름 DNS · proxy만 공개
- **ECR**: IAM 통제 · VPC Endpoint · **태그 불변성(덮어쓰기 공격 방지) · 다이제스트 고정** · 스캔(Basic OS / **Enhanced = Inspector, 언어 패키지 · 지속**) · 퍼블릭 실수 푸시 주의 · 로그인 토큰 12시간 · **인증 ≠ 인가**
- **ECS**: "항상 N개" 선언, **Cluster · Task Definition(리비전) · Task · Service**, **Fargate**(서버리스 · OS 패치 AWS · vCPU/메모리 × 시간)
- Task 시작 실패: **CannotPull(not found · i/o timeout · AccessDenied) · ResourceInitialization**, 잘못된 배포에도 **기존 Task 유지**
- **awsvpc**(Task마다 ENI · SG), NAT 없이 **ecr.api · ecr.dkr · logs + S3 Gateway**
- ⭐ **실행 역할(플랫폼: Pull · 로그 · 비밀값) vs Task 역할(앱 코드)** 분리, 169.254.170.2 · SSRF → Task 역할 최소화
- **ALB = 유일한 진입점**, Target Group(ip), unhealthy Task 자동 교체, **헬스체크는 가볍고 정확하게**, Deregistration delay, **503 · 502 · 504**
- **롤링 배포 min 100 / max 200**(두 버전 공존 → 호환 설계), ⭐ **회로 차단기**(최소 3회 실패 → 자동 롤백), grace period
- **Service Auto Scaling**: Target tracking · **ALBRequestCountPerTarget** · 최소 2 · 최대 4
- **EC2 ASG ↔ ECS ↔ EKS**: 인스턴스 · Task · Pod / Instance Profile · Task Role · Pod Identity, 구조는 같다(선언 → 컨트롤러가 맞춤)
