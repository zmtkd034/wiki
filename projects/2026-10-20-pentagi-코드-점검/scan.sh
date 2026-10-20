#!/usr/bin/env bash
# PentAGI 코드 자체 점검 파이프라인 (로컬 Docker)
# 대상 코드를 읽기 전용으로 내려받아 정적 분석만 한다. PentAGI를 실행하지 않는다.
# 사용법: ./scan.sh [저장소URL] [브랜치나태그]
set -uo pipefail

REPO_URL="${1:-https://github.com/vxcontrol/pentagi.git}"
REF="${2:-}"
BASE_DIR="${BASE_DIR:-$PWD}"
SRC_DIR="$BASE_DIR/work/src"
OUT_DIR="$BASE_DIR/reports/$(date +%Y%m%d-%H%M%S)"

GITLEAKS_IMG="${GITLEAKS_IMG:-ghcr.io/gitleaks/gitleaks:latest}"
TRIVY_IMG="${TRIVY_IMG:-aquasec/trivy:latest}"
SEMGREP_IMG="${SEMGREP_IMG:-semgrep/semgrep:latest}"
HADOLINT_IMG="${HADOLINT_IMG:-hadolint/hadolint:latest}"
HARDEN="--rm --cap-drop ALL --security-opt no-new-privileges"

for c in docker git; do
command -v "$c" >/dev/null 2>&1 || { echo "[오류] $c 가 필요합니다"; exit 1; }
done

mkdir -p "$BASE_DIR/work" "$OUT_DIR"

echo "[1/6] 소스 내려받기 (얕은 복제, 실행 안 함)"
rm -rf "$SRC_DIR"
if [ -n "$REF" ]; then
git clone --depth 1 --branch "$REF" "$REPO_URL" "$SRC_DIR" || exit 1
else
git clone --depth 1 "$REPO_URL" "$SRC_DIR" || exit 1
fi
git -C "$SRC_DIR" rev-parse HEAD > "$OUT_DIR/commit.txt"

echo "[2/6] 시크릿 노출 검사 (gitleaks)"
docker run $HARDEN -v "$SRC_DIR:/src:ro" -v "$OUT_DIR:/out" "$GITLEAKS_IMG" \
detect --no-git --source /src --report-format json --report-path /out/gitleaks.json --no-banner \
> "$OUT_DIR/gitleaks.log" 2>&1
echo "gitleaks 종료코드: $? (0=발견 없음, 1=발견)"

echo "[3/6] 의존성, 설정 취약점 검사 (trivy fs)"
docker run $HARDEN -v trivy-cache:/root/.cache -v "$SRC_DIR:/src:ro" -v "$OUT_DIR:/out" "$TRIVY_IMG" \
fs --scanners vuln,secret,misconfig --format json --output /out/trivy-fs.json /src \
> "$OUT_DIR/trivy.log" 2>&1
docker run $HARDEN -v trivy-cache:/root/.cache -v "$SRC_DIR:/src:ro" -v "$OUT_DIR:/out" "$TRIVY_IMG" \
fs --scanners vuln,secret,misconfig --severity HIGH,CRITICAL --format table --output /out/trivy-high.txt /src \
>> "$OUT_DIR/trivy.log" 2>&1

echo "[4/6] 코드 취약 패턴 검사 (semgrep)"
docker run $HARDEN -v "$SRC_DIR:/src:ro" -v "$OUT_DIR:/out" "$SEMGREP_IMG" \
semgrep scan --metrics=off --config p/default --config p/golang --config p/typescript \
--json --output /out/semgrep.json /src \
> "$OUT_DIR/semgrep.log" 2>&1

echo "[5/6] Dockerfile 점검 (hadolint)"
: > "$OUT_DIR/hadolint.txt"
find "$SRC_DIR" -type f \( -name 'Dockerfile' -o -name 'Dockerfile.*' \) -not -path '*/node_modules/*' | while read -r f; do
echo "=== $f" >> "$OUT_DIR/hadolint.txt"
docker run --rm -i "$HADOLINT_IMG" < "$f" >> "$OUT_DIR/hadolint.txt" 2>&1
done

echo "[6/6] 요약 만들기"
LEAKS=$(grep -o '"RuleID"' "$OUT_DIR/gitleaks.json" 2>/dev/null | wc -l)
CRIT=$(grep -o '"Severity": *"CRITICAL"' "$OUT_DIR/trivy-fs.json" 2>/dev/null | wc -l)
HIGH=$(grep -o '"Severity": *"HIGH"' "$OUT_DIR/trivy-fs.json" 2>/dev/null | wc -l)
SAST=$(grep -o '"check_id"' "$OUT_DIR/semgrep.json" 2>/dev/null | wc -l)
LINT=$(grep -c '^-:' "$OUT_DIR/hadolint.txt" 2>/dev/null)

cat > "$OUT_DIR/summary.md" <<EOF
# PentAGI 코드 점검 요약

| 구분 | 값 |
|---|---|
| 점검 일시 | $(date '+%Y-%m-%d %H:%M:%S') |
| 대상 | $REPO_URL |
| 커밋 | $(cat "$OUT_DIR/commit.txt") |

| 도구 | 항목 | 건수 |
|---|---|---|
| gitleaks | 시크릿 노출 | $LEAKS |
| trivy | CRITICAL | $CRIT |
| trivy | HIGH | $HIGH |
| semgrep | 취약 패턴 | $SAST |
| hadolint | Dockerfile 경고 | $LINT |

건수는 JSON 안의 키를 센 대략값이다. 정확한 내용은 같은 폴더의 원본 리포트를 확인한다.
EOF

echo "완료: $OUT_DIR/summary.md"
