#!/bin/bash
# push-compound-reminder.sh — PostToolUse(Bash): git push 직후 /compound 리마인더
# 2026-12-02: 옛 인라인 버전은 CLAUDE_TOOL_INPUT(옛 스키마)을 읽어 한 번도 안 떴고,
# PostToolUse 의 plain stdout 은 에이전트에게 안 보인다 → additionalContext JSON 으로 낸다.
source "$(dirname "$0")/lib-hook-input.sh"
hook_read_input
# 명령 *시작* 위치의 git push 만 (문자열 안에 'git push' 글자가 든 python/echo 오탐 방지 — 2026-12-02)
hook_field command | grep -qE '(^|[;&|][[:space:]]*)git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+push' || exit 0
printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"📦 COMPOUND: push 완료 — 의미 있는 작업이었다면 /compound 로 changelog·회고·솔루션을 정리할 것."}}'
exit 0
