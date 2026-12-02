#!/bin/bash
# tsc-on-ts-edit.sh — PostToolUse(Edit|Write): .ts/.tsx 를 고쳤을 때만 `tsc --noEmit`
#
# 2026-12-02: 옛 인라인 버전은 md·mdx·json 등 모든 Edit/Write 마다 전체 tsc 를 돌렸다
# (편집 1회당 수 초). 타입에 영향 없는 파일은 건너뛴다.
# 타입 에러가 있으면 exit 2 + stderr → 에이전트에게 전달된다.

source "$(dirname "$0")/lib-hook-input.sh"
hook_read_input
FILE=$(hook_field file_path)

case "$FILE" in
  *.ts|*.tsx) ;;
  *) exit 0 ;;
esac

# 편집된 파일이 속한 체크아웃(worktree 포함)에서 검사
ROOT=$(git -C "$(dirname "$FILE")" rev-parse --show-toplevel 2>/dev/null || echo "$CLAUDE_PROJECT_DIR")
cd "$ROOT" 2>/dev/null || exit 0
[ -d node_modules ] || exit 0

OUT=$(npx tsc --noEmit 2>&1)
if [ $? -ne 0 ]; then
  echo "❌ TypeScript 에러 — 수정 필요" >&2
  printf '%s\n' "$OUT" | grep -E 'error TS' | head -10 >&2
  exit 2
fi
exit 0
