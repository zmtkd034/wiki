# 📙 [네트워크 보안 · 강의 3장] 암호화와 PKI 및 TLS 기초 — 공부 노트

> ⚠️ **과목 구분**: 2026-11월 시작한 "네트워크 보안" 과목의 **3장**입니다. 10월 네트워크 과목(스위칭·라우팅)과는 다른 수업입니다.
>
> 강의 자료 3장의 목차를 바탕으로 **내 말로 풀어 쓴** 복습용 노트입니다. 원문을 옮기지 않고, 비전공자도 읽을 수 있게 비유·예시 위주로 정리했습니다. 💡 표시는 내가 직접 해 본 실습(SSH 키 등록, MobaXterm 개인키 접속)과 연결한 부분입니다.

| 항목 | 내용 |
|---|---|
| 📅 날짜 | 2026-11-04 |
| 🗂️ 분류 | Network Security |
| 🛠️ 사용 기술 | OpenSSL · AES(대칭키) · RSA/ECC(비대칭키) · SHA-256 · HMAC · 전자서명 · X.509 인증서 · PKI(Root/Intermediate CA) · TLS 1.3 · curl |
| ✍️ 한 줄 요약 | 암호화는 "내용 숨기기"만이 아니라 **상대 확인(인증) · 변조 확인(무결성) · 발뺌 방지(부인방지)** 까지 담당한다. TLS는 비대칭키로 서버를 확인하고 키를 만든 뒤, 실제 데이터는 빠른 대칭키로 보호한다 |
| 🔗 강의 자료 | [Notion · 3장](https://narrow-theater-918.notion.site/3-PKI-TLS-d3eb92d6e7ac82db863f01a52f85c836) |
| 🔗 함께 보기 | [00-용어집.md](./00-용어집.md) · [01-보안-1장-네트워크-보안-개요와-위협-모델.md](./01-보안-1장-네트워크-보안-개요와-위협-모델.md) · [02-보안-2장-ubuntu-linux-기초.md](./02-보안-2장-ubuntu-linux-기초.md) |

## 🧭 처음 읽는다면 (비전공자 가이드)

> 🍼 **쉽게 말하면** — 이 장은 "편지를 **자물쇠 상자**에 넣고(암호화), **봉인 도장**을 찍고(해시·전자서명), 그 도장이 진짜인지 **동사무소가 보증**해 주는(인증서·CA)" 방법을 배우는 장이다. 브라우저 주소창의 🔒 자물쇠 아이콘 뒤에서 일어나는 일이 전부 이것이다.

- 🟢 **1회독**: 1 → 2 → 4 → 5 → 8 → 9 → 10 → 14 → 15 → 22(문제)
- 🔬 **2회독**: 3, 6, 7, 11, 12, 13(실습), 16~21 과 🔬 박스
- 📖 단어가 막히면 [00-용어집.md](./00-용어집.md) 5절 "암호화 · PKI · TLS" 먼저 (비유 + 정확한 설명)
- 4장(IPsec · Site-to-Site VPN)은 이 장의 암호화 · 해시 · 서명 · 키 교환을 그대로 가져다 쓴다. **이 장이 VPN의 기초**

## 📑 목차

1. [왜 암호화가 필요한가](#-1-왜-암호화가-필요한가)
2. [Encoding · 암호화 · Hash 구분](#-2-encoding--암호화--hash-구분)
3. [암호화 기본 용어](#-3-암호화-기본-용어)
4. [대칭키 암호화](#-4-대칭키-암호화)
5. [비대칭키 암호화](#-5-비대칭키-암호화)
6. [Hash](#-6-hash)
7. [HMAC](#-7-hmac)
8. [전자서명](#-8-전자서명)
9. [인증서](#-9-인증서)
10. [PKI와 신뢰 체인](#-10-pki와-신뢰-체인)
11. [인증서 검증 과정](#-11-인증서-검증-과정)
12. [인증서 파일 형식](#-12-인증서-파일-형식)
13. [OpenSSL 실습](#-13-openssl-실습)
14. [TLS](#-14-tls)
15. [TLS 1.3 Handshake](#-15-tls-13-handshake)
16. [Cipher Suite](#-16-cipher-suite)
17. [TLS 연결 확인 명령](#-17-tls-연결-확인-명령)
18. [TLS 연결 오류 분석](#-18-tls-연결-오류-분석)
19. [TLS와 네트워크 보안의 관계](#-19-tls와-네트워크-보안의-관계)
20. [Key와 인증서 관리 원칙](#-20-key와-인증서-관리-원칙)
21. [명령어 치트시트](#21-명령어-치트시트)
22. [자기 점검 문제](#22--자기-점검-문제)
23. [한 장 요약](#23--한-장-요약)

## 🎯 학습 목표 체크리스트

- [ ] Encoding · 암호화 · Hash의 목적 차이를 설명할 수 있다
- [ ] 대칭키와 비대칭키의 장단점과 TLS에서 둘을 어떻게 섞어 쓰는지 말할 수 있다
- [ ] 블록 암호 Mode(ECB · CBC · CTR · GCM)와 IV · Nonce · Salt를 구분할 수 있다
- [ ] Hash · HMAC · 전자서명이 각각 무엇을 보장하고 무엇을 보장하지 않는지 말할 수 있다
- [ ] 인증서의 Subject · Issuer · SAN · 유효기간 · Key Usage를 OpenSSL로 확인할 수 있다
- [ ] Root CA → Intermediate CA → Server 인증서 신뢰 체인을 설명할 수 있다
- [ ] 자체 CA를 만들고 Server 인증서를 발급 · 검증할 수 있다
- [ ] TLS 1.3 Handshake 흐름과 Forward Secrecy를 설명할 수 있다
- [ ] `openssl s_client` · `curl -v` 로 TLS 연결 오류 원인을 좁힐 수 있다

---

## 🟢 1. 왜 암호화가 필요한가

데이터는 목적지까지 가는 동안 스위치 · 라우터 · 와이파이 · ISP 같은 **남의 장비를 여러 개** 지나간다. 보호하지 않으면 중간에서 누군가 **읽거나(도청) 바꾸거나(변조) 진짜 서버인 척(위장)** 할 수 있다.

> 💡 2장 실습에서 쓴 **Telnet**이 대표적인 평문 프로토콜이다. 아이디 · 비밀번호가 그대로 날아가서 패킷만 잡으면 다 보인다. 그래서 실무는 SSH를 쓴다. HTTP, FTP도 같은 문제가 있다.

### 안전한 통신이 해야 할 4가지 ⭐

| 보안 기능 | 질문 | 대표 기술 | 🍼 비유 |
|---|---|---|---|
| **기밀성** | 남이 내용을 읽을 수 있나? | 대칭키 암호화, TLS, VPN | 편지를 자물쇠 상자에 넣기 |
| **무결성** | 오는 도중 바뀌지 않았나? | Hash, HMAC, 전자서명 | 봉투 봉인이 뜯기지 않았나 |
| **인증** | 상대가 진짜 그 사람인가? | 인증서, 전자서명, PSK | 신분증 확인 |
| **부인방지** | 나중에 "나 안 했어"라고 못 하나? | 전자서명, 감사 로그 | 계약서 인감 도장 |

⚠️ **암호화만 걸었다고 4가지가 자동으로 생기지 않는다.** 방식 선택 · 키 관리 · 인증서 검증 · 프로토콜 설계가 같이 맞아야 한다. (1장 CIA와 연결)

### 데이터의 3가지 상태

| 상태 | 뜻 | 보호 기술 예 |
|---|---|---|
| Data at Rest | 디스크 · DB · 스토리지에 **저장된** 데이터 | 디스크 암호화 |
| Data in Transit | 네트워크로 **이동 중**인 데이터 | TLS, IPsec VPN |
| Data in Use | 메모리에서 **처리 중**인 데이터 | (별도 기술 필요) |

> 🍼 TLS를 걸었다고 서버 디스크에 저장된 데이터까지 안전한 건 아니다. 택배 차량에 자물쇠를 달았다고 창고까지 잠긴 건 아닌 것과 같다.

---

## 🟢 2. Encoding · 암호화 · Hash 구분

셋 다 결과가 "알아보기 힘든 문자열"이라 헷갈리지만 **목적이 완전히 다르다.** ⭐ 시험 단골

| 구분 | Encoding | 암호화 | Hash |
|---|---|---|---|
| 목적 | 데이터 **표현 형식** 바꾸기 | **기밀성** (숨기기) | **무결성** (같은지 확인) |
| 원래대로 되돌리기 | 누구나 가능 (비밀 필요 없음) | **올바른 Key**가 있어야 가능 | 되돌리는 용도가 아님 |
| 예 | Base64, URL Encoding | AES, RSA | SHA-256, SHA-3 |
| 보안 기능 | **없음** | 주로 기밀성 | 동일성 · 무결성 확인 |

```bash
printf 'security-lab' | base64          # 인코딩 → c2VjdXJpdHktbGFi
printf 'c2VjdXJpdHktbGFi' | base64 -d   # 누구나 원문 복원 가능
```

> ⚠️ **Base64는 암호화가 아니다.** 비밀번호를 Base64로 바꿔서 설정 파일에 넣었다고 "암호화했다"고 하면 안 된다. 쿠버네티스 Secret도 기본은 Base64라서 같은 함정이 있다.

---

## 🔬 3. 암호화 기본 용어

| 용어 | 뜻 |
|---|---|
| Plaintext (평문) | 암호화 전 원본 |
| Ciphertext (암호문) | 암호화된 결과 |
| Encryption / Decryption | 평문 → 암호문 / 암호문 → 평문 |
| Algorithm | 어떤 방식으로 바꿀지 정한 규칙 (AES, RSA 등) |
| Key | 결과를 결정하는 **비밀값** |

- 좋은 암호 시스템은 **알고리즘이 공개돼도 Key만 모르면 못 푼다.** 알고리즘을 숨겨서 안전해지려는 방식에 기대지 않는다. (이걸 "케르크호프스 원칙"이라고 부른다)
- **Key가 길다고 무조건 안전한 건 아니다.** 아래 중 하나라도 있으면 뚫린다.
  - 약한(오래된) 알고리즘 사용
  - Key를 평문으로 저장
  - 같은 Key를 너무 오래 사용
  - 약한 비밀번호에서 Key를 만듦
  - IV · Nonce를 재사용

> 🍼 아무리 좋은 금고(긴 Key)여도 비밀번호를 포스트잇에 붙여 두면(평문 저장) 소용없다. Key는 **생성 → 저장 → 배포 → 교체 → 폐기**까지 전 과정을 관리해야 한다.

---

## 🟢 4. 대칭키 암호화

**잠그는 열쇠 = 여는 열쇠** (같은 Secret Key 하나를 둘이 나눠 가짐). 대표: **AES**

| 장점 | 한계 |
|---|---|
| 빠르다 | Key를 **안전하게 나눠 갖는 방법**이 문제 (전달하다 털리면 끝) |
| 큰 데이터 암호화에 적합 | 사용자가 늘수록 Key 관리 복잡 |
| CPU · 네트워크 장비에서 효율적 | 하나의 Key를 다 같이 쓰면 한 명만 털려도 전체 위험 |

> 💡 TLS와 VPN도 **실제 데이터는 대칭키로** 암호화한다. 빠르니까. 문제는 "그 대칭키를 어떻게 안전하게 나눠 갖나"인데, 그걸 비대칭키(5절)가 해결한다.

### 🔬 블록 암호와 Mode ⭐

AES는 정해진 크기(블록)씩 자르는 **Block Cipher**라서, 긴 데이터를 이어 붙이는 방식(Mode)이 필요하다.

| Mode | 방식 | 주의 |
|---|---|---|
| **ECB** | 블록마다 따로 암호화 | ❌ 같은 평문 블록 → 같은 암호문 → **패턴이 그대로 보임** (쓰지 말 것) |
| CBC | 앞 블록 결과와 연결 | IV 필요, **무결성은 따로** 챙겨야 함 |
| CTR | 카운터로 스트림처럼 | 같은 Key + Nonce 조합 **재사용 금지** |
| **GCM** | 암호화 + 무결성 검증 **같이** | Nonce 재사용 금지 |

- 요즘은 기밀성과 무결성을 한 번에 주는 **AEAD** 방식을 쓴다 → **AES-GCM**, **ChaCha20-Poly1305**
- 🍼 ECB의 문제 = 같은 단어를 항상 같은 암호로 바꾸는 암호책. 내용은 몰라도 "이 단어가 여기 또 나왔네"는 보인다. (유명한 예: ECB로 암호화한 펭귄 그림은 윤곽이 그대로 보인다)

### 🔬 IV · Nonce · Salt 구분

| 값 | 목적 | 비밀이어야? | 핵심 조건 |
|---|---|---|---|
| IV | 같은 평문 + 같은 Key여도 결과가 매번 달라지게 | 아님 | 예측 불가능해야 하는 경우가 많음 |
| Nonce | "한 번만 쓰는 수" | 아님 | 같은 Key에서 **절대 재사용 금지** |
| Salt | 비밀번호에서 Key·해시 만들 때 같은 비밀번호가 같은 결과 안 나오게 | 아님 | 사용자(비밀번호)마다 **고유하게** |

> ⚠️ 셋 다 "추가로 섞는 값"이지만 **같은 개념이 아니다.** 시험에서 구분 문제로 나오기 좋다.

---

## 🟢 5. 비대칭키 암호화

**Key가 두 개인 한 쌍(Key Pair)**

| Key | 누가 갖나 | 🍼 비유 |
|---|---|---|
| **Public Key** (공개키) | 누구에게나 공개 | 누구나 넣을 수 있는 **우체통 투입구** |
| **Private Key** (개인키) | **소유자만** 보관 | 우체통을 여는 **열쇠** |

- 둘은 수학적으로 연결돼 있지만, 공개키로 개인키를 알아내는 건 현실적으로 불가능하게 설계됨
- 대표 알고리즘: **RSA**, **ECC** 계열
- 용도: **안전한 Key 교환**, **전자서명**, **인증서 신원 확인**, 작은 데이터 암호화

| 장점 | 한계 |
|---|---|
| 공개키는 공개해도 돼서 **미리 비밀 Key를 나눠 가질 필요가 줄어듦** | 대칭키보다 **느림** → 대용량 데이터 전체를 비대칭키로 암호화하지 않음 |

> 💡 **오늘 한 SSH 키 실습이 바로 이것!** 서버의 `~/.ssh/authorized_keys` 에 넣은 건 **공개키**(우체통 투입구), MobaXterm에 지정한 `.pem` 파일은 **개인키**(열쇠). 그래서 개인키는 `chmod 600` 으로 나만 읽게 하고 절대 커밋하지 않는다. (wiki README 규칙: .pem 파일 커밋 금지)

### 🔬 대칭키 + 비대칭키 결합 (TLS가 하는 일) ⭐

1. **인증서 + 전자서명**으로 서버가 진짜인지 확인 (비대칭키)
2. **Key Exchange**로 이번 세션에서 쓸 Key를 안전하게 만듦 (비대칭키)
3. 실제 데이터는 **빠른 대칭키**로 보호

| | TLS 1.2 RSA Key Exchange | TLS 1.3 (EC)DHE |
|---|---|---|
| 방식 | 클라이언트가 만든 키 재료를 **서버 공개키로 암호화해서 보냄** (전통적 Hybrid Encryption) | 키를 보내지 않고 **양쪽이 각자 같은 Key를 계산** |
| 서버 개인키가 나중에 털리면 | 과거 트래픽 **복호화 가능** ❌ | 과거 트래픽 안전 ✅ (Forward Secrecy, 15절) |

> 🔬 요즘 문서에서 "Hybrid"는 위의 하이브리드 암호화가 아니라, 기존 알고리즘 + 양자내성 알고리즘을 섞은 **Hybrid Key Exchange**(예: X25519MLKEM768)를 뜻하기도 한다. 문맥으로 구분.

---

## 🔬 6. Hash

입력이 아무리 길어도 **고정 길이 결과**를 만드는 함수.

- 입력이 **한 글자만 달라져도 결과가 완전히 달라짐** (눈사태 효과)
- 결과로 원문을 되돌리기 어려움
- 같은 결과가 나오는 다른 입력을 찾기 어려움 (충돌 저항)
- **SHA-256** = 256비트 = 16진수 **64자리**

```bash
sha256sum message.txt message-modified.txt   # 'data' vs 'Data' 한 글자 차이 → 해시 전체가 다름
```

### Hash가 못 하는 것 ⚠️

공격자가 **파일과 해시값을 둘 다** 바꿔치기하면 단순 해시 비교로는 못 잡는다. → 해시값 자체를 믿을 수 있는 곳에서 받아야 하고, **보낸 사람까지 확인**하려면 **HMAC이나 전자서명**이 필요하다.

> 💡 리눅스 ISO 다운로드 페이지에 SHA256 값이 같이 있는 이유 = 다운로드 중 파일이 깨지거나 바뀌지 않았는지 확인용. 그런데 그 해시값도 같은 서버에 있으면 서버가 털렸을 때 같이 바뀔 수 있어서, 배포처는 보통 **서명(GPG)** 도 같이 제공한다.

### 비밀번호 저장 🔬

- ❌ 단순 SHA-256으로 저장 → 짧은 비밀번호는 미리 계산한 표(레인보우 테이블)나 고속 대입으로 금방 뚫림
- ✅ **Salt + 반복 처리**가 들어간 전용 함수 사용: **Argon2, scrypt, bcrypt, PBKDF2**
- Salt는 비밀이 아니어도 되지만 **비밀번호마다 고유**해야 함

> 💡 2장 실습의 **John the Ripper**가 바로 이 해시를 대입 공격으로 푸는 도구였다. 약한 비밀번호 + 약한 해시면 금방 깨진다.

---

## 🔬 7. HMAC

**Hash + 둘이 공유한 Secret Key** → 무결성 + "이 Key 가진 사람이 만들었다"(메시지 인증)

1. 송신자: 메시지 + Secret Key로 HMAC 계산 → 메시지와 같이 보냄
2. 수신자: 같은 Key로 다시 계산 → 값이 같으면 변조 없음 + Key 가진 쪽이 보냄

| 항목 | 일반 Hash | HMAC |
|---|---|---|
| Secret Key | 안 씀 | 공유 Key 씀 |
| 무결성 | ✅ | ✅ |
| 메시지 인증 | ❌ | ✅ |
| 대표 사용 | 파일 동일성 확인 | API 요청 서명, 프로토콜 메시지 인증 |

⚠️ **부인방지는 안 된다.** 둘이 같은 Key를 가지니까 "둘 중 누가 만들었는지"를 제3자에게 증명할 수 없다. → 그건 전자서명(8절)의 몫.

---

## 🟢 8. 전자서명

**개인키로 서명 → 공개키로 검증**

1. 송신자가 데이터의 **Hash**를 계산
2. 자기 **Private Key**로 서명값 생성
3. 수신자가 받은 데이터의 Hash를 다시 계산하고, 송신자의 **Public Key**로 서명과 대조
4. 맞으면 → **데이터가 안 바뀌었고 + 그 개인키 주인이 서명했다**

| 제공 ✅ | 제공 안 함 ❌ |
|---|---|
| 무결성 · 인증 · **부인방지** | **기밀성** (원문은 그대로 보내니까) → 숨기려면 암호화를 **같이** 써야 함 (TLS, S/MIME이 그렇게 함) |

### 암호화 vs 전자서명 — Key 방향 헷갈림 주의 ⭐

| | 잠그는(만드는) Key | 여는(검증하는) Key | 목적 |
|---|---|---|---|
| 비대칭 **암호화** | **받는 사람의 공개키** | 받는 사람의 개인키 | 받는 사람만 읽게 |
| **전자서명** | **보내는 사람의 개인키** | 보내는 사람의 공개키 | 보낸 사람이 맞는지 누구나 확인 |

> 🍼 암호화 = 상대 우체통에 넣기 (상대만 열 수 있음). 서명 = 내 인감 도장 찍기 (누구나 내 도장인지 확인 가능, 하지만 찍는 건 나만 가능).

> ⚠️ "전자서명 = 문서를 개인키로 암호화한 것"이라고 외우면 안 된다. 실제로는 정해진 서명 규칙에 따라 Hash와 개인키를 쓰는 별도 연산이다.

### 그런데 그 공개키가 진짜 그 사람 거야? ⚠️

서명 검증 성공 = "이 개인키와 이 공개키가 한 쌍이다"까지만 증명. **그 공개키가 실제로 네이버 거인지, 공격자 건지는 모른다.** → 공개키와 실제 신원을 묶어 주는 게 **인증서와 PKI** (9~10절).

---

## 🟢 9. 인증서

**공개키 + 그 주인의 정보**를 묶어서 **CA(인증기관)가 전자서명한 전자 문서** (형식 이름: X.509)

> 🍼 인증서 = **신분증**. 사진(공개키)과 이름(주체 정보)이 있고, 발급 기관(CA)의 직인(서명)이 찍혀 있다. 직인을 믿으니까 신분증을 믿는다.

| 항목 | 뜻 |
|---|---|
| **Subject** | 인증서 주인 (누구 신분증인가) |
| **Issuer** | 발급한 CA (어디서 발급했나) |
| Public Key | 주인의 공개키 |
| Serial Number | 일련번호 |
| 유효기간 | **Not Before** (시작) ~ **Not After** (만료) |
| **SAN** (Subject Alternative Name) | 이 인증서를 쓸 수 있는 **도메인 이름 · IP 목록** |
| Key Usage / Extended Key Usage | 이 키를 **어디에 써도 되는지** (서명, 키 암호화, 인증서 서명 / TLS 서버 인증, 클라이언트 인증 등) |
| Signature Algorithm + CA 서명 | CA의 직인 |

⚠️ **인증서에 개인키는 들어 있지 않다.** 인증서는 공개해도 된다.

### SAN이 중요한 이유 ⭐

- 클라이언트는 **접속한 주소가 SAN 목록에 있는지** 확인한다
- 최신 브라우저 · TLS 라이브러리는 **Subject의 CN은 안 보고 SAN만 본다** → CN이 맞아도 SAN에 없으면 이름 불일치 에러
- 예: DNS 이름으로만 발급받은 인증서에 **IP로 접속**하면 불일치

### 유효기간 함정

클라이언트(내 PC/VM)의 **시스템 시간이 틀리면** 멀쩡한 인증서도 "만료됨" 또는 "아직 유효하지 않음"으로 판단한다. → VM 시간 꼬였을 때 HTTPS 에러 나는 흔한 원인. `timedatectl` 로 확인.

---

## 🟢 10. PKI와 신뢰 체인

**PKI (Public Key Infrastructure)** = 공개키 · 인증서 · CA · 정책 · 절차로 **신뢰 관계를 관리하는 체계 전체**. 인증서 파일 하나가 아니다.

포함되는 것: Root CA · Intermediate CA, 발급 대상, 등록 · 신원 확인 절차, 발급 · 배포, **개인키 보호**, 갱신, **폐기**, 신뢰 저장소(Trust Store) 관리

### CA 계층 구조

| 구분 | 역할 | 🍼 비유 |
|---|---|---|
| **Root CA** | 최상위 신뢰 기준. OS · 브라우저의 **Trust Store**에 미리 들어 있음 | 정부 |
| **Intermediate CA** | Root CA의 서명을 받아 **실제 발급 업무** 담당 | 동사무소 |
| **Server 인증서** | 특정 서버와 공개키를 묶음 | 내 신분증 |

> 🔬 **왜 중간 단계를 두나?** Root CA 개인키는 **오프라인 금고**에 넣어 두고, 평소 발급은 Intermediate CA가 한다. Intermediate가 털려도 그것만 폐기하면 되니까 **피해 범위가 줄어든다.**

### 신뢰 체인 검증 3단계 ⭐

1. Server 인증서 ← **Intermediate CA**가 서명했나?
2. Intermediate CA 인증서 ← **Root CA**가 서명했나?
3. Root CA가 **내 Trust Store**에 있나?

- 서버는 보통 **자기 인증서 + Intermediate 인증서**를 같이 보낸다
- **Root 인증서는 보통 안 보낸다** → 클라이언트가 이미 갖고 있으니까
- ⚠️ 서버가 **Intermediate를 빠뜨리면** 체인이 안 이어져서 "신뢰할 수 없음" 에러 (흔한 설정 실수)

### 인증서 폐기

유효기간이 남았어도 **개인키 노출 · 발급 정보 오류**면 폐기해야 한다.

| 방식 | 동작 |
|---|---|
| **CRL** | CA가 폐기된 인증서 **목록**을 배포 |
| **OCSP** | 클라이언트가 "이 인증서 괜찮아?" 하고 **실시간 질의** |

🔬 최근 흐름: OCSP는 개인정보 노출(어느 사이트 가는지 CA가 알게 됨) · 가용성 문제로 **CRL 중심으로 회귀** 중. Let's Encrypt는 2025년 8월 OCSP를 종료하고 CRL만 제공. 브라우저는 CRL을 모아 자체 배포 (Chrome CRLSets, Firefox CRLite).

---

## 🔬 11. 인증서 검증 과정

클라이언트가 서버 인증서를 받으면 확인하는 것:

| # | 확인 항목 | 실패하면 |
|---|---|---|
| 1 | **유효기간** (현재 시각이 Not Before ~ Not After 안인가) | 만료 / 아직 유효하지 않음 |
| 2 | **Hostname** (접속 주소가 SAN에 있나) | 이름 불일치 |
| 3 | **서명과 신뢰 체인** (Root까지 이어지나) | 신뢰할 수 없는 발급자 |
| 4 | **사용 목적** (Key Usage · EKU가 TLS 서버 인증에 맞나) | 용도 불일치 |
| 5 | **폐기 상태 · 정책** (CRL/OCSP, 알고리즘 안전성) | 폐기된 인증서 |

### ⚠️ 인증서 에러를 무시하면 안 되는 이유 ⭐⭐

`curl -k` (`--insecure`) = 인증서 검증을 **꺼버림**. 암호화 연결은 되지만 **상대가 누군지 확인을 안 한다** → **공격자 서버와 아주 안전하게 암호화된 대화**를 하고 있을 수도 있다 (중간자 공격, MITM).

> 🍼 신분증 확인 없이 문 열어주기. 문(암호화)은 튼튼한데 들어온 사람이 강도일 수 있다.

테스트 중 원인 파악용으로 잠깐은 OK, **운영에서 해결책으로 쓰면 절대 안 됨.**

---

## 🔬 12. 인증서 파일 형식

| 형식 | 생김새 | 확인 |
|---|---|---|
| **PEM** | Base64 텍스트 + `-----BEGIN CERTIFICATE-----` / `-----END ...-----` | `cat` 으로 보임 |
| **DER** | 바이너리 | `openssl x509 -inform DER -in 파일 -text -noout` |

- ⚠️ PEM이 "알아보기 힘든 문자열"이라고 **암호화된 게 아니다** (2절: Base64는 인코딩). `-----BEGIN PRIVATE KEY-----` 파일은 그냥 열면 개인키 그대로일 수 있으니 **파일 권한으로 보호**
- 확장자(`.crt` `.cer` `.pem`)만 보고 형식을 단정하지 말고 `file` 명령 · OpenSSL로 실제 확인

| 파일 | 내용 | 공개해도? |
|---|---|---|
| 인증서 (`.crt`) | 공개키 + 신원정보 | ✅ |
| **Private Key** (`.key`) | 서버만 보관하는 비밀 | ❌ 절대 |
| CSR (`.csr`) | 발급 요청서 (공개키 + Subject) | ✅ (개인키 없음) |
| CA Bundle | 체인 검증용 CA 인증서 모음 | ✅ |

---

## 🔬 13. OpenSSL 실습

> 실습 위치: Ubuntu Server (`admin1@ser`), 작업 폴더 `~/security-lab/`. 먼저 `openssl version -a` 로 설치 · 버전 확인.

### 13-1. 대칭키 암호화 (AES-256-CBC)

```bash
mkdir -p ~/security-lab/crypto && cd ~/security-lab/crypto
printf 'Network security training data\n' > message.txt

# 암호화 (비밀번호는 프롬프트에서 입력 — 명령줄에 쓰면 history에 남음)
openssl enc -aes-256-cbc -salt -pbkdf2 -iter 100000 -in message.txt -out message.enc
file message.enc && xxd -l 64 message.enc    # 바이너리라 cat 대신

# 복호화 후 원본과 비교
openssl enc -d -aes-256-cbc -pbkdf2 -iter 100000 -in message.enc -out message.dec.txt
cmp message.txt message.dec.txt              # 아무 출력 없으면 같음 (no news = good news)
```

| 옵션 | 의미 |
|---|---|
| `-aes-256-cbc` | AES 256비트 Key + CBC Mode |
| `-salt` | 비밀번호 → Key 만들 때 Salt 사용 |
| `-pbkdf2 -iter 100000` | PBKDF2로 10만 번 반복해서 Key 유도 (대입 공격 느리게) |
| `-d` | 복호화 |

> 🔬 이건 개념 확인용. 실제 서비스에서는 검증된 라이브러리 · 프로토콜을 쓰고, Mode · 인증 Tag · Key 관리를 직접 설계하지 않는다.

### 13-2. Hash · HMAC

```bash
openssl dgst -sha256 message.txt
sha256sum message.txt
openssl dgst -sha256 -hmac '학습용키' message.txt   # 운영에선 Key를 명령줄에 쓰지 말 것
```

### 13-3. 전자서명

```bash
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out signer-private.key
chmod 600 signer-private.key
openssl pkey -in signer-private.key -pubout -out signer-public.pem

openssl dgst -sha256 -sign signer-private.key -out message.sig message.txt          # 서명
openssl dgst -sha256 -verify signer-public.pem -signature message.sig message.txt   # 검증 → Verified OK
```

원본을 한 글자라도 바꾸거나 다른 공개키로 검증하면 → 실패

### 13-4. 자체 CA 만들고 Server 인증서 발급 ⭐

> 교육용 구성이다. 실제 조직 CA는 Key 보호 · 접근통제 · 감사 · 백업 · 폐기 정책이 추가로 필요하다.

```bash
mkdir -p ~/security-lab/pki && cd ~/security-lab/pki
umask 077            # 이후 만드는 파일은 그룹·기타 권한 없이 생성

# ① Root CA 개인키 + 자체 서명 인증서
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out ca.key
chmod 600 ca.key
openssl req -x509 -new -sha256 -key ca.key -days 3650 \
  -subj '/C=KR/O=Security Lab/CN=Security Lab Root CA' \
  -addext 'basicConstraints=critical,CA:TRUE' \
  -addext 'keyUsage=critical,keyCertSign,cRLSign' \
  -out ca.crt
openssl x509 -in ca.crt -subject -issuer -dates -noout    # 자체 서명이라 Subject = Issuer

# ② Server 개인키 + CSR(발급 요청서)
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out server.key
chmod 600 server.key
openssl req -new -sha256 -key server.key -subj '/C=KR/O=Security Lab/CN=localhost' -out server.csr
openssl req -in server.csr -text -noout

# ③ 확장 설정 파일 (nano server-ext.cnf)
#   basicConstraints=critical,CA:FALSE
#   keyUsage=critical,digitalSignature,keyEncipherment
#   extendedKeyUsage=serverAuth
#   subjectAltName=DNS:localhost,IP:127.0.0.1

# ④ CA로 서명해서 Server 인증서 발급
openssl x509 -req -sha256 -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -days 365 -extfile server-ext.cnf -out server.crt

# ⑤ 검증
openssl verify -CAfile ca.crt server.crt                  # → server.crt: OK
openssl x509 -in server.crt -ext subjectAltName -noout
ls -l ca.key server.key ca.crt server.crt server.csr       # 개인키 권한 확인
```

| 옵션 | 의미 |
|---|---|
| `-x509` | CSR 대신 바로 자체 서명 인증서 생성 |
| `-addext basicConstraints=CA:TRUE` | "나는 CA다" 표시 |
| `-req` | 입력이 CSR |
| `-CA` / `-CAkey` | 발급자 인증서 / 발급자 개인키 |
| `-CAcreateserial` | 일련번호 관리 파일 생성 |
| `-extfile` | SAN 등 확장 설정 읽기 |

> 🍼 흐름: **CA가 도장(ca.key) 만들기 → 서버가 신청서(CSR) 작성 → CA가 도장 찍어 신분증(server.crt) 발급 → 진짜 도장인지 확인(verify)**

### 13-5. 인증서 ↔ 개인키 짝 맞는지 확인

```bash
openssl pkey -in server.key -pubout -outform PEM | sha256sum
openssl x509 -in server.crt -pubkey -noout | sha256sum
# 두 해시가 같으면 짝이 맞음 — 개인키 내용을 화면에 띄우지 않고 비교 가능
```

### 13-6. 내 인증서로 TLS 서버 띄워 보기

```bash
# 터미널 1: 테스트 서버
openssl s_server -accept 8443 -cert server.crt -key server.key -www

# 터미널 2
ss -ntlp | grep ':8443'                                          # 리스닝 확인
curl -v https://localhost:8443                                   # ❌ 신뢰할 수 없는 발급자 (내 CA가 Trust Store에 없음)
curl -v --cacert ~/security-lab/pki/ca.crt https://localhost:8443   # ✅ 이번 요청만 내 CA를 믿음
openssl s_client -connect localhost:8443 -servername localhost \
  -CAfile ~/security-lab/pki/ca.crt \
  -verify_hostname localhost -verify_return_error </dev/null     # Verify return code: 0 (ok)
```

`-verify_hostname www.example.com` 으로 바꿔 보면 SAN에 없으니 실패 → **Hostname 검증이 실제로 동작함을 확인**. 끝나면 서버 터미널에서 `Ctrl+C`.

---

## 🟢 14. TLS

**TLS** = 애플리케이션 사이 네트워크 통신을 보호하는 프로토콜. **HTTPS = HTTP + TLS**

TLS가 주는 것: 서버 인증 · (선택) 클라이언트 인증 · 세션 Key 설정 · 기밀성 · 무결성

### SSL vs TLS

- **SSL은 TLS의 옛날 버전**이고 지금은 안전하지 않아서 안 쓴다
- 그런데 실무에선 "SSL 인증서", "SSL VPN"이라는 말을 여전히 씀 → 실제로는 대부분 TLS
- 제품 문서에 SSL이라고 써 있으면 **실제 지원 버전과 Cipher를 확인**할 것

### 계층 위치

```text
HTTP      ← 애플리케이션
TLS       ← 여기서 암호화
TCP       ← 먼저 3-way handshake
IP
Ethernet
```

순서: **TCP 연결 → TLS Handshake → 암호화된 HTTP 전송**

🔬 **HTTP/3**는 TCP 대신 **UDP 기반 QUIC**을 쓰고, TLS 1.3이 QUIC 안에 통합돼 있다.

TLS 세션이 정하는 값: 프로토콜 버전, Cipher Suite, Key Exchange 정보, 서버 인증서, 세션 Key, Nonce/IV, 인증 Tag

---

## 🔬 15. TLS 1.3 Handshake

| 단계 | 누가 | 내용 |
|---|---|---|
| **ClientHello** | 클라이언트 → | 지원 TLS 버전 · Cipher Suite 목록, **Key Share**, Random, **SNI**, **ALPN** |
| **ServerHello** | ← 서버 | 고른 버전 · Cipher Suite · Key Share → 양쪽이 **각자 같은 Key 계산** |
| EncryptedExtensions | ← 서버 | (여기부터 **암호화됨**) |
| **Certificate** | ← 서버 | 서버 인증서 + Intermediate 인증서 |
| **CertificateVerify** | ← 서버 | 지금까지 대화 내용에 **서버 개인키로 서명** → "인증서 속 공개키의 짝인 개인키를 내가 진짜 갖고 있다" 증명 |
| **Finished** | 양쪽 | 지금까지 주고받은 메시지가 변조 안 됐는지 확인하고 완료 |
| 데이터 전송 | 양쪽 | 이후 HTTP 데이터는 **대칭키로 암호화** |

- **SNI**: "나 www.example.com 가려고 해요" — 한 IP에 여러 HTTPS 사이트가 있을 때 서버가 맞는 인증서를 고르는 데 씀
- **ALPN**: TLS 위에서 HTTP/1.1을 쓸지 HTTP/2를 쓸지 협상
- ⚠️ 세션 Key를 **네트워크로 직접 보내는 게 아니다.** 양쪽이 Key Exchange 결과로 각자 계산한다
- 🔬 TLS 1.3은 ServerHello 이후가 암호화돼서 **중간 장비가 서버 인증서를 볼 수 없다.** TLS 1.2는 인증서가 평문으로 보인다

### Forward Secrecy (전방 비밀성) ⭐

- TLS 1.3은 매번 **임시 Key**로 Key Exchange (ECDHE)
- → 나중에 **서버 개인키가 털려도 과거에 녹화해 둔 트래픽은 못 푼다**
- TLS 1.2의 RSA Key Exchange는 이게 없어서, TLS 1.3에서 **RSA Key Exchange는 제거됨**
- 서버 인증서의 개인키는 **신원 증명용**이지 실제 데이터를 암호화하는 Key가 아니다

> 🍼 매번 새 일회용 열쇠로 대화하고 버리는 것. 집 마스터키를 나중에 잃어버려도, 지난 대화를 잠갔던 일회용 열쇠는 이미 없어서 못 연다.

### 🔬 양자내성(Post-Quantum) Key Exchange

- 대형 양자컴퓨터가 나오면 RSA · ECDHE가 깨질 수 있음
- **Harvest Now, Decrypt Later**: 지금 암호화된 트래픽을 저장해 뒀다가 나중에 양자컴퓨터로 푸는 위협
- 대응: 기존 X25519 + NIST 표준 **ML-KEM**(FIPS 203)을 섞은 **X25519MLKEM768**을 주요 브라우저 · CDN이 TLS 1.3에 적용 중. 둘 중 하나만 안전해도 세션 Key 보호. OpenSSL 3.5부터 ML-KEM 지원

---

## 🔬 16. Cipher Suite

TLS 연결에서 쓸 **암호 알고리즘 조합 이름**

```text
TLS_AES_256_GCM_SHA384
    └─ AES_256_GCM : 데이터 보호용 AEAD 알고리즘
                └─ SHA384 : TLS 내부 Key 생성 · Hash 처리용
```

- TLS 1.3은 Key Exchange · 인증 알고리즘이 **이름에서 빠져서** 짧다. TLS 1.2 이름은 Key Exchange · 인증 · 대칭키 · Hash가 다 들어가서 길다 (예: `ECDHE-RSA-AES256-GCM-SHA384`)

```bash
openssl ciphers -v                # OpenSSL이 아는 전체
openssl ciphers -s -v -tls1_3     # 지금 설정에서 실제 쓸 수 있는 TLS 1.3 것만 (-s와 같이 써야 버전 옵션이 먹힘)
```

목록에 많이 보인다고 서버가 다 쓰는 게 아니다. 서버 설정 + 클라이언트 제안이 맞아야 선택된다.

---

## 🔬 17. TLS 연결 확인 명령

### openssl s_client

```bash
openssl s_client -connect example.com:443 -servername example.com </dev/null
```

| 옵션 | 의미 |
|---|---|
| `s_client` | TLS 클라이언트로 접속 |
| `-connect host:443` | 접속 대상 |
| `-servername` | SNI로 보낼 이름 (IP로 접속하거나 다른 이름을 보낼 때 필수) |
| `</dev/null` | 입력을 바로 닫아서 대기 상태로 멈추지 않게 |

출력에서 볼 것: Certificate chain · Subject/Issuer · Protocol 버전 · Cipher · **Verify return code: 0 (ok)**

> ⚠️ **함정**: `s_client` 는 기본적으로 **Hostname(SAN) 확인을 안 하고**, 검증이 실패해도 **연결을 계속한다.** `Verify return code: 0 (ok)` 는 "체인 검증 성공"일 뿐 "주소가 맞다"는 뜻이 아니다. → `-verify_hostname 이름 -verify_return_error` 를 붙여야 진짜 검증.

```bash
# 인증서 정보만 뽑기 (파이프로 x509에 넘김)
openssl s_client -connect example.com:443 -servername example.com </dev/null 2>/dev/null \
  | openssl x509 -subject -issuer -dates -ext subjectAltName -noout

# TLS 1.3으로만 시도
openssl s_client -connect example.com:443 -servername example.com -tls1_3 </dev/null
```

`2>/dev/null` 은 연결 메시지(표준에러)를 숨긴다. **장애 분석 중에는 처음부터 숨기지 말 것** (에러가 단서). — 2장 7절 리다이렉션과 연결

### curl

```bash
curl -I https://example.com                    # 헤더만 (상태코드 보이면 DNS→TCP→TLS→HTTP 다 통과)
curl -v https://example.com -o /dev/null       # 과정 자세히, 본문은 버림
```

`-v` 에서 볼 것: DNS 결과 · 접속 IP/Port · TLS 버전 · Cipher · 서버 인증서 Subject/Issuer · **검증 결과** · HTTP 요청/응답 헤더

---

## 🔬 18. TLS 연결 오류 분석

| 증상 | 흔한 원인 | 확인 명령 | 올바른 해결 |
|---|---|---|---|
| **신뢰할 수 없는 인증서** | 자체 서명 / CA가 Trust Store에 없음 / **Intermediate 누락** | `openssl s_client -connect 서버:443 -servername 이름 -showcerts </dev/null` | CA 등록 · 체인 수정 (❌ `-k` 로 덮기) |
| **Hostname 불일치** | 접속 주소가 SAN에 없음 (DNS로 발급, IP로 접속 등) | `openssl x509 -in server.crt -ext subjectAltName -noout` | 맞는 이름으로 접속 or SAN 추가 재발급 |
| **만료 / 아직 유효하지 않음** | 진짜 만료 or **클라이언트 시간 틀림** | `openssl x509 -in server.crt -dates -noout` · `date` · `timedatectl` | 갱신 or 시간 동기화 |
| **인증서 ↔ 개인키 불일치** | 다른 Key Pair 파일을 짝지음 | 13-5의 공개키 해시 비교 | 맞는 짝으로 교체 |
| **TLS 버전 / Cipher 불일치** | 공통 지원 버전·Cipher 없음 | `openssl s_client ... -tls1_3` | 안전한 공통 설정 (❌ 옛날 취약 버전 켜기) |
| **애초에 TCP 연결 실패** | DNS · 라우팅 · ACL · 방화벽 · 서비스 미기동 | 아래 참고 | 아래 순서로 좁히기 |

```bash
# 만료까지 30일(2592000초) 남았나?
openssl x509 -in server.crt -checkend 2592000 -noout; echo $?   # 0 = 30일 뒤에도 유효, 1 = 그 전에 만료

# TLS 문제처럼 보여도 TCP부터 의심
dig +short 호스트이름
ip route get 서버IP
nc -vz 서버IP 443                   # ping 막힌 환경 많음 → ping 실패만으로 판단 X
sudo ss -ntlp | grep ':443'         # (서버) 리스닝 중인가
sudo journalctl -u 서비스이름 --since '10 minutes ago'
```

> 💡 **트러블슈팅 순서: DNS → Routing → ACL → Firewall → Listening Port → TLS.** 2장에서 텔넷 안 될 때 `status` → 로그 순서로 본 것과 같은 사고방식. 아래 계층부터 하나씩 지운다.

---

## 🟢 19. TLS와 네트워크 보안의 관계

### 중간 장비(방화벽 · 프록시 · 라우터)가 볼 수 있는 것 vs 없는 것 ⭐

| 👀 보임 (메타데이터) | 🔒 안 보임 |
|---|---|
| 출발지 · 목적지 IP | 애플리케이션 데이터 (HTTP 본문, URL 경로, 쿠키, 비밀번호) |
| TCP Port | |
| 패킷 크기 · 시각 · 방향 · 전송량 | |
| **ClientHello의 SNI** (접속 도메인) | |
| TLS 1.2라면 서버 인증서 | |

- 라우터는 IP 헤더를 봐야 패킷을 보낼 수 있으니 **IP는 항상 보인다**
- 방화벽 · 프록시는 평문 **SNI**를 보고 "이 도메인 차단" 같은 정책을 건다
- 🔬 **ECH (Encrypted Client Hello)** 가 퍼지면 SNI까지 암호화돼서 SNI 기반 탐지 · 차단이 어려워진다 → 중간평가 범위의 "AI 이용한 강력 방화벽"과도 연결되는 주제

### TLS가 못 막는 것 ⚠️

- 탈취된 **정상 계정**으로 로그인
- 서버 안의 **취약한 애플리케이션** (SQL 인젝션 등은 암호화된 채로 들어옴)
- 클라이언트 · 서버 자체의 **악성코드 감염**
- 잘못된 접근 권한
- 발급 이후 **개인키 노출**
- 허용된 HTTPS 연결을 통한 **악성 요청**

→ TLS는 중요한 한 겹일 뿐. **접근제어 · 패치 · 인증 · 로깅 · 모니터링**을 같이 해야 한다. (1장 "보안 통제는 여러 겹")

### VPN vs TLS

| | TLS | VPN (IPsec 등) |
|---|---|---|
| 보호 단위 | 주로 **애플리케이션 연결 하나** | 장치 · 네트워크 사이 **터널** → 여러 종류 트래픽을 한꺼번에 |
| 계층 | TCP 위 | IPsec은 **네트워크 계층(L3)** |

다음 장(4장)에서 IPsec · Site-to-Site VPN이 인증 · Key Exchange · 암호화 · 무결성을 어떻게 적용하는지 배운다.

---

## 🔬 20. Key와 인증서 관리 원칙

1. **개인키 보호**: Git · 소스코드에 넣지 않기, 권한 최소화(`600`), 백업도 원본만큼 보호, 노출되면 **인증서 폐기 + 새 Key Pair**
2. **Key 공유 금지**: 여러 서버가 같은 개인키를 쓰면 하나 털릴 때 전부 위험
3. **만료 사전 관리**: 만료 당일 수동 확인 ❌ → 자동 모니터링 · 갱신
4. **알고리즘 · 버전 주기적 검토**: 예전에 안전했던 것도 시간이 지나면 약해진다
5. **파일 구분**: 인증서 · 개인키 · CSR · CA Bundle을 이름만 믿지 말고 OpenSSL로 내용 확인

### 🔬 공개 TLS 인증서 유효기간 단축 (CA/Browser Forum 결정)

| 적용 시점 | 최대 유효기간 |
|---|---|
| 2026-03-15부터 | 200일 |
| 2027-03-15부터 | 100일 |
| 2029-03-15부터 | **47일** |

→ 수동 갱신은 감당 불가. **ACME**(Let's Encrypt가 쓰는 자동 발급 · 갱신 프로토콜, 예: certbot) 같은 **자동화가 사실상 필수**. DevOps 관점에서 중요한 포인트.

> 💡 **오늘 실습과 연결**: SSH 개인키(`.pem`)도 같은 원칙. 권한 600, 커밋 금지, 학원 PC에 남겨 두지 않기. wiki README 규칙 "키, 비밀번호, .pem 파일은 절대 커밋하지 않기"가 바로 20-1번.

---

## 21. 명령어 치트시트

| 목적 | 명령 |
|---|---|
| 버전 확인 | `openssl version -a` |
| SHA-256 해시 | `openssl dgst -sha256 파일` / `sha256sum 파일` |
| HMAC | `openssl dgst -sha256 -hmac '키' 파일` |
| 대칭키 암호화 / 복호화 | `openssl enc -aes-256-cbc -salt -pbkdf2 -iter 100000 -in 평문 -out 암호문` / `enc -d ...` |
| RSA 개인키 생성 | `openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out private.key` |
| 공개키 추출 | `openssl pkey -in private.key -pubout -out public.pem` |
| 서명 / 검증 | `openssl dgst -sha256 -sign private.key -out data.sig data.txt` / `-verify public.pem -signature data.sig data.txt` |
| CSR 확인 | `openssl req -in server.csr -text -noout` |
| 인증서 전체 | `openssl x509 -in server.crt -text -noout` |
| Subject · Issuer | `openssl x509 -in server.crt -subject -issuer -noout` |
| 유효기간 | `openssl x509 -in server.crt -dates -noout` |
| SAN | `openssl x509 -in server.crt -ext subjectAltName -noout` |
| 지문(Fingerprint) | `openssl x509 -in server.crt -fingerprint -sha256 -noout` |
| 체인 검증 | `openssl verify -CAfile ca.crt server.crt` |
| 만료 임박 확인 | `openssl x509 -in server.crt -checkend 2592000 -noout` |
| TLS 접속 (제대로 검증) | `openssl s_client -connect host:443 -servername host -verify_hostname host -verify_return_error </dev/null` |
| 서버가 보낸 체인 보기 | `openssl s_client ... -showcerts` |
| 테스트 TLS 서버 | `openssl s_server -accept 8443 -cert server.crt -key server.key -www` |
| 지원 Cipher | `openssl ciphers -s -v -tls1_3` |
| HTTPS 헤더 / 상세 | `curl -I https://주소` / `curl -v https://주소 -o /dev/null` |
| 내 CA로 검증 | `curl --cacert ca.crt https://주소` |
| TCP 443 확인 | `nc -vz IP 443` |

## 22. 🧠 자기 점검 문제

**Q1.** 비밀번호를 Base64로 바꿔서 설정 파일에 저장했다. 안전한가?
<details><summary>정답</summary>

안전하지 않다. Base64는 **인코딩**이라 비밀(Key) 없이 누구나 `base64 -d` 로 원문 복원 가능. 보안 기능이 없다.
</details>

**Q2.** 보안 4요소(기밀성 · 무결성 · 인증 · 부인방지)와 각각의 대표 기술을 하나씩 대라.
<details><summary>정답</summary>

기밀성 = 대칭키 암호화/TLS, 무결성 = Hash/HMAC, 인증 = 인증서, 부인방지 = 전자서명
</details>

**Q3.** ECB Mode를 쓰면 안 되는 이유는?
<details><summary>정답</summary>

같은 평문 블록이 항상 같은 암호문 블록이 되어 **데이터의 패턴이 그대로 드러난다.** 대신 AES-GCM 같은 AEAD 사용.
</details>

**Q4.** TLS는 비대칭키도 쓰는데, 실제 HTTP 데이터는 왜 대칭키로 암호화하나?
<details><summary>정답</summary>

대칭키가 훨씬 **빠르기** 때문. 비대칭키는 서버 인증과 Key Exchange(대칭키를 안전하게 만드는 일)에만 쓴다.
</details>

**Q5.** 전자서명이 제공하지 **않는** 보안 기능은? 필요하면 어떻게 하나?
<details><summary>정답</summary>

**기밀성.** 원문은 그대로 전달된다. 내용을 숨기려면 암호화를 함께 적용한다 (TLS, S/MIME처럼).
</details>

**Q6.** Hash와 HMAC의 차이는? HMAC으로 부인방지가 안 되는 이유는?
<details><summary>정답</summary>

HMAC은 **공유 Secret Key**를 섞어서 무결성 + 메시지 인증(Key 가진 쪽이 만들었음)까지 준다. 하지만 양쪽이 같은 Key를 가지므로 **둘 중 누가 만들었는지 제3자에게 증명할 수 없어서** 부인방지는 안 된다.
</details>

**Q7.** 전자서명 검증이 성공했다. 그래도 인증서가 필요한 이유는?
<details><summary>정답</summary>

서명 검증은 "이 공개키와 개인키가 짝"이라는 것만 증명한다. **그 공개키가 실제로 누구 것인지**는 모른다(공격자 공개키일 수도). 공개키와 신원을 묶어 CA가 보증하는 게 인증서다.
</details>

**Q8.** 인증서 신뢰 체인 검증 3단계를 쓰고, 서버가 Root CA 인증서를 보통 안 보내는 이유를 말하라.
<details><summary>정답</summary>

① 서버 인증서를 Intermediate CA가 서명했나 ② Intermediate를 Root CA가 서명했나 ③ Root CA가 내 Trust Store에 있나. Root는 **클라이언트가 이미 Trust Store에 갖고 있어서** 보낼 필요가 없다.
</details>

**Q9.** `curl -k` 로 인증서 에러를 없앴다. 무엇이 위험한가?
<details><summary>정답</summary>

암호화는 되지만 **상대 서버의 신원을 확인하지 않는다.** 공격자 서버와 암호화된 통신을 할 수 있다(중간자 공격). 원인 분석용으로 잠깐만 쓰고 운영 해결책으로 쓰면 안 된다.
</details>

**Q10.** Forward Secrecy란? TLS 1.2 RSA Key Exchange엔 왜 없나?
<details><summary>정답</summary>

서버의 장기 개인키가 나중에 노출돼도 **과거 세션 트래픽은 복호화할 수 없는** 성질. TLS 1.3은 매번 임시 Key(ECDHE)를 써서 제공한다. TLS 1.2 RSA 방식은 Key 재료를 서버 공개키로 암호화해 보내므로, 서버 개인키가 털리면 녹화해 둔 과거 트래픽을 풀 수 있다.
</details>

**Q11.** 인증서는 유효한데 "이름 불일치" 에러가 난다. 무엇을 확인하나?
<details><summary>정답</summary>

`openssl x509 -in server.crt -ext subjectAltName -noout` 으로 **SAN 목록**과 실제 접속 주소를 비교. 최신 클라이언트는 CN이 아니라 SAN만 본다. DNS 이름으로 발급한 인증서에 IP로 접속했는지도 확인.
</details>

**Q12.** HTTPS를 써도 방화벽이 알 수 있는 정보 3가지 이상, 알 수 없는 정보 1가지는?
<details><summary>정답</summary>

알 수 있음: 출발지/목적지 IP, Port, 패킷 크기 · 시각 · 전송량, **SNI(접속 도메인)**, (TLS 1.2면) 서버 인증서. 알 수 없음: HTTP 본문 · URL 경로 · 쿠키 · 비밀번호 같은 애플리케이션 데이터.
</details>

**Q13.** `openssl s_client` 결과가 `Verify return code: 0 (ok)` 였다. 접속한 도메인과 인증서가 맞는다고 확신해도 되나?
<details><summary>정답</summary>

아니다. s_client는 기본적으로 **Hostname 검증을 안 한다.** 0(ok)는 체인 검증 성공일 뿐. `-verify_hostname 이름 -verify_return_error` 를 붙여야 한다.
</details>

## 23. 📄 한 장 요약

- **Encoding**(형식 변환, 보안 X) ≠ **암호화**(Key로 기밀성) ≠ **Hash**(고정 길이, 무결성)
- 보안 4요소: 기밀성 · 무결성 · 인증 · 부인방지 — 암호화 하나로 다 해결 안 됨
- **대칭키**(AES): 빠름, Key 공유가 문제 / **비대칭키**(RSA · ECC): 느림, Key 교환 · 서명에 사용
- Mode: **ECB 금지**, 요즘은 **AEAD(AES-GCM, ChaCha20-Poly1305)**. Nonce 재사용 금지
- IV · Nonce · Salt는 다른 개념. 비밀번호 저장은 **Argon2 · bcrypt · scrypt · PBKDF2 + Salt**
- **HMAC** = Hash + 공유 Key → 무결성 + 메시지 인증 (부인방지 X)
- **전자서명** = 개인키로 서명, 공개키로 검증 → 무결성 · 인증 · 부인방지 (기밀성 X)
- **인증서** = 공개키 + 신원 + CA 서명. 개인키는 없음. 이름 확인은 **SAN**
- **신뢰 체인**: Server ← Intermediate ← Root(Trust Store). Intermediate 누락 = 흔한 에러
- 폐기: CRL(목록) · OCSP(실시간) → 요즘 CRL 중심
- **TLS 1.3**: ClientHello(SNI · Key Share) → ServerHello → Certificate · CertificateVerify · Finished → 대칭키 데이터. **Forward Secrecy**, RSA Key Exchange 제거
- `curl -k` = 신분증 확인 없이 문 열기 → 운영 금지
- 오류는 **DNS → Routing → ACL → Firewall → Port → TLS** 순서로
- TLS로도 IP · Port · **SNI**는 보인다. 계정 탈취 · 앱 취약점 · 악성코드는 못 막는다
- 개인키: 600 권한, 커밋 금지, 공유 금지, 노출 시 폐기 + 재발급. 인증서 수명 47일 시대 → **ACME 자동화**

## 📎 강의 자료 3장 체크 포인트

- [ ] Encoding, 암호화 및 Hash의 차이
- [ ] 평문, 암호문, Algorithm 및 Key
- [ ] 대칭키 암호화와 비대칭키 암호화
- [ ] Block Cipher, Mode, IV 및 Nonce
- [ ] Hash와 HMAC
- [ ] 전자서명
- [ ] 인증서와 인증기관 · PKI · 신뢰 체인 · 폐기
- [ ] 인증서 형식(PEM · DER)과 OpenSSL 확인
- [ ] 자체 CA와 Server 인증서 구성 (실습)
- [ ] TLS · Handshake · Cipher Suite
- [ ] OpenSSL · curl로 TLS 연결 확인 (실습)
- [ ] TLS 연결 오류 분석
- [ ] Key와 인증서 관리 원칙

## 24. 배운 점 / 경력기술서용 메모

**배운 점**

- 오늘 서버에 SSH 공개키를 `authorized_keys` 에 넣고 MobaXterm에 개인키를 지정한 게 정확히 비대칭키 구조였다. "공개키는 줘도 되고, 개인키는 나만"이 왜 그런지 이번 장에서 이해됐다.
- 📝 수업 후 채우기:

**경력기술서용 메모 (내 역할 / 결과 / 수치)**

- 📝 실습 후 채우기: (예: OpenSSL로 자체 Root CA 구성 및 SAN 포함 서버 인증서 발급 · 체인 검증, TLS 연결 오류 6종 원인별 진단 절차 문서화)
