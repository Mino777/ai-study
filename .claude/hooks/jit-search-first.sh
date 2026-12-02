#!/bin/bash
# JIT Search First Guard
# Trigger: PreToolUse(Read) — ai-study content/*.mdx 직접 읽기 전 JIT 검색 권장 (경고만, 차단 X)
# 행동 가드 > 메모리 가드 원칙 적용
#
# 2026-12-02: 옛 버전은 CLAUDE_TOOL_INPUT(옛 스키마)만 읽어 항상 빈 경로 → 한 번도 안 떴고,
# 떴더라도 exit 0 + stderr 는 에이전트에게 안 보였다. stdin JSON 을 읽고
# additionalContext 로 권장 문구를 전달한다. 경로는 정본 클론뿐 아니라 worktree 도 잡는다.

source "$(dirname "$0")/lib-hook-input.sh"
hook_read_input
FILE_PATH=$(hook_field file_path)

case "$FILE_PATH" in
  */content/*.mdx) ;;
  *) exit 0 ;;
esac
# ai-study 체크아웃(정본 또는 worktree)인지 확인
ROOT="${FILE_PATH%%/content/*}"
[ -f "$ROOT/scripts/search.mjs" ] || [ -f "$ROOT/scripts/search.ts" ] || [ -f "$ROOT/SPEC.md" ] || exit 0

# 색인이 없으면 검색 자체가 불가능 → 권장하지 않는다
[ -f "$ROOT/public/embeddings.json" ] || exit 0

case "$(basename "$FILE_PATH")" in
  ai-agent-start-here.mdx) exit 0 ;;
esac

printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"💡 JIT_SEARCH: 위키 MDX 를 통째로 읽기 전에 `npm run search -- \"<질문>\" 3 --inject` 로 관련 청크만 먼저 확인하는 게 규약이다 (전체 위키 대비 ~99% 토큰 절감). 이미 검색했거나 이 파일 전체가 필요하면 그대로 진행."}}'
exit 0
