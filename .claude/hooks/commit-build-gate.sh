#!/bin/bash
# commit-build-gate.sh — PreToolUse(Bash): `git commit` 직전 `npm run build`, 실패하면 커밋 차단
#
# 2026-12-02 재작성. 옛 인라인 버전은 두 겹으로 죽어 있었다:
#   ① CLAUDE_TOOL_INPUT 환경변수를 읽음 → 지금 하네스는 stdin JSON → 항상 빈 문자열 → 게이트 미발동
#   ② 발동했더라도 `npm run build | grep | tail; if [ $? -ne 0 ]` → $? 는 tail 의 종료코드(항상 0)
#      → 빌드가 깨져도 "PASSED"
# 성공은 조용히, 실패만 stderr 로 (harness-meta 규칙). exit 2 = 도구 실행 차단.

source "$(dirname "$0")/lib-hook-input.sh"
hook_read_input
CMD=$(hook_field command)

# git commit 이 아닌 명령은 즉시 통과
printf '%s' "$CMD" | grep -qE '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit' || exit 0

# 커밋 대상 트리: `git -C <dir> commit` 이면 그 dir, 아니면 프로젝트 루트
TARGET=$(printf '%s' "$CMD" | sed -nE 's/.*git[[:space:]]+-C[[:space:]]+([^[:space:]]+)[[:space:]]+commit.*/\1/p' | head -1)
TARGET="${TARGET:-$CLAUDE_PROJECT_DIR}"
TARGET="${TARGET/#\~/$HOME}"
cd "$TARGET" 2>/dev/null || exit 0

# staged 변경이 문서·하네스뿐이면 빌드 생략 (빌드는 content/·src/·scripts/ 에만 반응)
STAGED=$(git diff --cached --name-only 2>/dev/null)
if [ -n "$STAGED" ] && ! printf '%s\n' "$STAGED" | grep -qE '^(content|src|scripts|public|messages)/|^(package(-lock)?\.json|next\.config\.ts|tsconfig\.json|middleware\.ts)$'; then
  exit 0
fi

[ -d node_modules ] || { echo "⚠️ QA_GATE: node_modules 없음 — 빌드 검증 생략 ($TARGET)" >&2; exit 0; }

LOG=$(mktemp -t ai-study-build)
if ! npm run build > "$LOG" 2>&1; then
  echo "❌ QA_GATE FAILED: npm run build 실패 — 커밋 차단 ($TARGET)" >&2
  grep -E 'error|Error|Failed' "$LOG" | head -15 >&2
  echo "전체 로그: $LOG" >&2
  exit 2
fi
rm -f "$LOG"
exit 0
