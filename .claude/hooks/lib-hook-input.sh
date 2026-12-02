#!/bin/bash
# lib-hook-input.sh — 훅 입력 JSON 에서 tool_input 필드 하나를 꺼내는 공용 헬퍼
#
# 왜: Claude Code 는 훅 입력을 stdin JSON({"tool_input": {...}})으로 넘긴다.
#     옛 스키마는 CLAUDE_TOOL_INPUT 환경변수였고, 이 저장소의 인라인 훅 3개가
#     그걸 읽고 있어서 2026-04 이후 조용히 아무 일도 안 하고 있었다
#     (빌드 게이트·push 리마인더·JIT 검색 권장 — 2026-12-02 점검에서 발견).
#
# 사용: source 후  VALUE=$(hook_field command)   # 또는 file_path
#       stdin 은 한 번만 읽을 수 있으므로 hook_read_input 을 먼저 한 번 호출한다.

hook_read_input() {
  if [ -t 0 ]; then
    HOOK_INPUT="${CLAUDE_TOOL_INPUT:-}"
  else
    HOOK_INPUT="$(cat)"
    [ -z "$HOOK_INPUT" ] && HOOK_INPUT="${CLAUDE_TOOL_INPUT:-}"
  fi
  export HOOK_INPUT
}

hook_field() {
  printf '%s' "$HOOK_INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    d = d.get('tool_input', d)
    print(d.get(sys.argv[1], ''))
except Exception:
    pass
" "$1" 2>/dev/null
}
