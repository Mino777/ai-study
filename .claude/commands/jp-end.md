---
description: 세션 마감 — PROGRESS/GAME/REVIEW/CHEATSHEET 갱신 + 커밋·푸시 (산출물 5종)
---

# /jp-end — 세션 마감

`coach` 에이전트를 호출한다.

## 산출물 5종 (하나라도 빠지면 미완)

```
1. PROGRESS.md    세션 로그 행 + 약점 노트 갱신 + 다음 세션 큐 갱신
2. GAME.md        XP·레벨·스탯·업적·스트릭   (보상 후하게, 기록 정직하게)
3. REVIEW.md      박스·다음복습 갱신 + 신규 카드
4. CHEATSHEET.md  새 개념 압축 블록
5. git            commit + push origin job-prep  ⭐ 묻지 않는다
                  docs(job-prep): 세션 N — <요약>
```

파이프라인에 변동이 있었으면 `PIPELINE.md` 도 갱신한다.

## 🔴 정직성 규약

```
안 한 건 XP 없음.
자평은 기록하지 않는다 — 인출 결과(실측 정답률)만 기록한다.
미해소 항목은 ⚠️ 로 남긴다. 지우지 않는다.
```

## git 함정 (push reject 시)

```
세션 맨 처음(로컬 커밋 0)        → git rebase --empty=drop origin/job-prep  ✅
세션 중 작업 쌓인 뒤 reject      → ⛔ rebase 금지 (옛 커밋까지 되감아 add/add 충돌)
   ① git diff HEAD..origin/job-prep --stat        ← 방향 확인
   ② origin 이 내 작업을 지우는 방향이면
      git merge -s ours --no-edit origin/job-prep
   ③ 유실 0 검증 (비어야 정상)
      git diff origin/job-prep..HEAD --diff-filter=D --name-only
   ④ push
충돌 난 rebase → 손으로 풀지 말 것. --abort 가 정답
```

## 마감 보고 (유저에게)

- 오늘 한 것 / 실측 정답률 / 🔴 재발 약점
- XP·레벨 변동
- **다음 세션 첫 30분에 할 것** 3줄 — 구체적으로
