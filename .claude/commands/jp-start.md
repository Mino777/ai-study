---
description: 이직 준비 세션 시작 — 캐릭터 시트 + SRS 만기 + 파이프라인 알림 + 오늘의 퀘스트
---

# /jp-start — 세션 시작

`coach` 에이전트를 호출해 세션을 연다.

## 실행

1. **rebase-first** (로컬 커밋 0일 때만)
   ```bash
   git fetch origin && git rebase --empty=drop origin/job-prep
   ```
2. **SRS 실측**
   ```bash
   node scripts/srs-due.mjs --limit 15
   ```
3. **`coach` 에이전트 호출** — 아래를 전달:
   - 위 SRS 출력
   - 마지막 세션일(`docs/job-prep/PROGRESS.md` 세션 로그 마지막 행)
   - 오늘 날짜

4. coach 가 돌려준 브리핑을 그대로 유저에게 보여준다:
   - 🎮 캐릭터 시트 (GAME.md)
   - 🔁 SRS 만기 현황
   - 🎯 파이프라인 임박 건 (PIPELINE.md)
   - ⚔️ 오늘의 퀘스트 (블록 배분)

5. 퀘스트 제시 후 **바로 인출 워밍업**으로 들어간다 — `interviewer` 호출.
   ⛔ "뭐 할까요?" 하고 멈추지 않는다. 퀘스트는 제시하는 것이다.

## 공백 복귀 판정

마지막 세션에서 **14일 이상** 지났으면 coach 에게 「복귀 모드」를 명시해 넘긴다.
- 만기 전량 복습 시도 ❌ → 박스1 + 약점 카드만, 하루 15~20장 상한
- 스트릭은 정직하게 리셋, 단 **복귀 자체에 XP 지급** (재진입 마찰 ↓ 최우선)
