#!/bin/bash
# session-start.sh — Claude Code 세션 시작 시 ai-study 컨텍스트 요약
# .claude/settings.json의 SessionStart 훅에서 호출됨
# SessionStart 는 stdout 만 에이전트 컨텍스트에 들어간다 (2026-12-02: 전부 stderr 라 안 보이던 것 수정)

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || echo "${CLAUDE_PROJECT_DIR:-$PWD}")
BRANCH=$(git -C "$REPO_ROOT" branch --show-current 2>/dev/null || echo "unknown")
ENTRY_COUNT=$(find "$REPO_ROOT/content" -name "*.mdx" 2>/dev/null | wc -l | tr -d ' ')

echo "📚 ai-study | $BRANCH | 엔트리 $ENTRY_COUNT개"
echo ""

# NEXT.md 최우선 큐 1개 표시
if [ -f "$REPO_ROOT/NEXT.md" ]; then
  FIRST_TASK=$(grep -m1 -E '^1순위' "$REPO_ROOT/NEXT.md" 2>/dev/null | sed -E 's/^1순위[[:space:]]+//')
  if [ -n "$FIRST_TASK" ]; then
    echo "🎯 최우선: $FIRST_TASK"
  fi
fi

# JIT 검색 색인 존재 확인 (2026-12-02: 정본 클론에 색인이 없어 "검색 먼저" 규약이 조용히 깨져 있었다)
if [ ! -f "$REPO_ROOT/public/embeddings.json" ]; then
  echo "⚠️  JIT 검색 색인 없음 (public/embeddings.json) — npm run search 는 실패한다."
  echo "   색인 생성: npm run embed-content (~100s, huggingface.co 모델 다운로드 필요 — SSL 검사 프록시가 있는 망에선 실패)"
  echo "   생성 전까지는 jit-search-first 권장을 무시하고 MDX 를 직접 읽어도 된다."
fi

# Git 동기화 상태 빠른 확인
AHEAD_BEHIND=$(git -C "$REPO_ROOT" rev-list --left-right --count HEAD...origin/main 2>/dev/null)
if [ -n "$AHEAD_BEHIND" ] && [ "$AHEAD_BEHIND" != "0	0" ]; then
  echo "⚠️  Git: ahead/behind = $AHEAD_BEHIND"
fi

echo ""
echo "💡 워크플로: /wt-branch → 작업 → main 머지 → /compound"

exit 0
