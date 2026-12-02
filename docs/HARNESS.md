# HARNESS — ai-study 하네스 인프라 레퍼런스

> `CLAUDE.md` 200줄 상한(Frozen Snapshot 원칙)을 지키려고 분리한 상세 문서. 마지막 전수 점검: **2026-12-02**.
> 수정 규칙은 `.claude/rules/harness-meta.md` 를 따른다.

## 자동화 현황 (2026-10-14)

- **GitHub Actions: 없음.** 데일리 레슨·스카우트·주간 리포트/벤치마크·auto-merge(`ai-review.yml`)·CI 를 포함한 워크플로 13개를 전부 삭제했다 (PR #365). aidy 4개 저장소도 같은 날 전부 삭제.
- **저장소 설정에서 Actions 자체를 꺼 둠** (2026-10-14, ai-study + aidy 4개, `actions/permissions enabled=false`). 파일 삭제만으로는 삭제 전에 분기한 브랜치(`job-prep` 등)에 push할 때 옛 워크플로가 되살아난다 — 실제로 auto-merge가 한 번 부활해 PR #369를 봇이 머지했다. 다시 쓰려면 이 설정부터 켠다. 경위: Harness Journal 040
- 남은 자동 검증은 **로컬 Claude Code 훅뿐**이다 (아래 표). 레슨 생성·스카우트·벤치마크 스크립트는 `scripts/` 에 그대로 있고 필요할 때 수동 실행한다.
- 배포는 Vercel GitHub 연동(push = 배포) 그대로.

## 훅 (`.claude/hooks/` + `.claude/settings.json`)

모든 훅은 `"$CLAUDE_PROJECT_DIR"` 기준 경로로 등록돼 있어 클론 위치와 무관합니다.
2026-12-02 에 인라인 훅을 전부 스크립트로 옮겼습니다. 입력 파싱은 `lib-hook-input.sh` 하나로 통일했습니다.

| 시점 | 훅 | 하는 일 | timeout |
|---|---|---|---|
| PreToolUse(Read/Edit/Write/Glob/Grep/Bash) | `project-wall.sh` | **프로젝트 벽** — 허용 목록(ai-study 본체·worktree·이 프로젝트 메모리·~/Downloads) 밖의 홈 경로 접근을 exit 2 로 차단. 비상 해제 `AI_STUDY_WALL_OFF=1` | 5s |
| SessionStart | `session-start.sh` | 브랜치·엔트리 수·NEXT.md 1순위·origin/main 대비 ahead/behind (stdout → 에이전트 컨텍스트) | 5s |
| SessionStart | `gc-drift-detector.sh` | 일방향 연결 50건 초과 · CLAUDE.md 200줄 초과 · 빈 메모리 파일 · deny 규칙 누락 경고 | 10s |
| PreToolUse(Bash) | `commit-build-gate.sh` | `git commit`(`git -C <dir> commit` 포함) 직전 `npm run build`. 실패하면 exit 2 로 커밋 차단. staged 가 문서·하네스뿐이면 생략 | 300s ⚠️ |
| PreToolUse(Edit/Write) | `no-company-names.sh` | 회사 식별자 패턴이 들어간 쓰기 차단 (fail-closed) | 5s |
| PreToolUse(Read) | `jit-search-first.sh` | `content/**/*.mdx` 직접 Read 전에 JIT 검색 권장 (additionalContext, 차단 X). worktree 경로도 인식 | 5s |
| PostToolUse(Edit/Write) | `tsc-on-ts-edit.sh` | `.ts/.tsx` 를 고쳤을 때만 `tsc --noEmit`. 에러면 exit 2 로 에이전트에게 전달 | 30s |
| PostToolUse(Bash) | `push-compound-reminder.sh` | `git push` 직후 `/compound` 리마인더 (additionalContext) | 3s |

⚠️ 빌드 게이트만 harness-meta 의 "timeout 30초 이하" 규칙의 예외입니다. 프로덕션 빌드 자체가 약 30~60초 걸리고, 커밋 시점에만 돌기 때문에 일상 편집은 막지 않습니다.

### 훅 작성 규칙 (2026-12-02 점검에서 얻은 것)

- **입력은 stdin JSON** (`{"tool_input": {...}}`) 입니다. 옛 `CLAUDE_TOOL_INPUT` 환경변수는 더 이상 채워지지 않습니다. `lib-hook-input.sh` 의 `hook_read_input` / `hook_field` 를 쓰면 둘 다 처리합니다.
- **timeout 단위는 초**입니다. 예전 값 `5000`·`300000` 은 밀리초로 착각한 값이었습니다(실제로는 83분·83시간).
- **출력 채널**: SessionStart 는 stdout 만 컨텍스트에 들어갑니다. PreToolUse/PostToolUse 에서 차단하지 않고 에이전트에게 알리려면 `hookSpecificOutput.additionalContext` JSON 을 stdout 으로 냅니다. exit 0 + stderr 는 에이전트에게 안 보입니다.
- **파이프 종료코드**: `cmd | grep | tail; if [ $? -ne 0 ]` 은 `tail` 의 코드만 봅니다. 결과를 파일로 받고 `cmd` 의 종료코드를 직접 확인합니다.
- 검증은 입력 샘플을 stdin 으로 흘려 보는 방식으로 합니다.
  ex) `echo '{"tool_input":{"command":"git commit -m x"}}' | bash .claude/hooks/commit-build-gate.sh; echo $?`

### 회사 하네스와 완전 분리 (2026-12-02 유저 결정)

> "회사랑은 아예 완전히 별개로 가야돼" — ai-study 에는 회사 플러그인·도구·기록이 하나도 닿지 않게 한다.

아래는 전부 **머신 로컬 설정**이라 커밋되지 않습니다. 새 머신에서는 다시 해야 합니다.

| 설정 | 위치 | 값 |
|---|---|---|
| 회사 플러그인 끄기 | `.claude/settings.local.json` | `enabledPlugins`: `gma-harness@gma-ios-claude-harness: false`, `aiqa-progress@local-mods: false` |
| 회사·iOS MCP 끄기 | `~/.claude.json` → `projects["<ai-study 경로>"].disabledMcpServers` | 사용자 범위 MCP 8개 전부 (`/mcp` 에서 토글해도 같은 곳에 저장) |
| 상태줄·추가 디렉터리 | `.claude/settings.local.json` | 회사 하네스 경로를 쓰던 `statusLine`·`additionalDirectories` 제거 |
| git 훅 | `.git/config` | `core.hooksPath = ~/.config/git/hooks` (아래 절) |

▶︎ 왜 필요했나

- 회사 플러그인이 전역으로 켜져 있어서 ai-study 세션에서도 회사 훅이 돌았습니다.
- 플러그인의 autowire 가 이 저장소에 회사용 `verify` 스킬 복사본·스크립트 심링크·사용 로그·위키 색인(`.claude/.wiki-index.json`)을 만들고, `.git/info/exclude` 에 자기 항목을 넣어 두었습니다.
- 세션 종료 채점 훅이 ai-study 세션을 회사 앱 레포의 로컬 로그에 기록하고 있었습니다(git 미추적, 외부 전송 없음). 2026-12-02 에 해당 줄을 지웠습니다.

▶︎ 쓰기 벽 (2026-12-02 결정 → 같은 날 정정: "회사쪽에 쓰기를 하지말라했지 … 읽기는 벽안세워도돼")

읽기는 자유입니다(회사 레포·하네스를 참고해 일반화한 위키 글을 쓰는 게 정상 흐름). 막는 것은 ai-study 밖으로의 **쓰기**뿐입니다.

| 겹 | 어디서 막나 | 무엇을 막나 | 한계 |
|---|---|---|---|
| ① `project-wall.sh` 훅 (커밋됨) | Edit/Write 계열 + 쓰기 동사가 있는 Bash | 벽 밖 홈 경로로의 쓰기(리다이렉트·rm·mv·cp 목적지·sed -i·git 쓰기·패키지 설치 등), 다른 `/tmp/<프로젝트>-*` worktree. Read/Glob/Grep·읽기 셸은 통과. `2>&1`·`/dev/null` 은 쓰기로 안 봄 | 스크립트 내부에서 쓰는 파일은 못 봄 |
| ② `permissions.deny` (local) | Edit 도구 | 다른 저장소·전역 설정·다른 프로젝트 대화기록 쓰기 | Bash 간접 쓰기는 ③ 이 막음 |
| ③ sandbox `allowWrite` (local) | OS(macOS Seatbelt), Bash 와 하위 프로세스 | 쓰기는 프로젝트·`/tmp`·`~/.npm`·`~/Downloads` 만. 읽기 차단은 `~/.ssh` 하나 | `git push`·빌드는 샌드박스 밖 실행(`excludedCommands`) |

회귀 시험 21케이스(허용 13·차단 8)는 커밋 메시지에 기록. git 이력 조회 시 주의: 전역 RTK 훅이 `git log` 출력을 50건 안팎으로 요약하므로, 개수·전체 이력이 필요하면 `rtk proxy git log ...` 로 원문을 본다 (2026-12-02 회사 레포 조사에서 "커밋 50개뿐인 얕은 클론"으로 오인한 사례).

- 전역 `~/.claude/CLAUDE.md` 는 `claudeMdExcludes` 로 제외하고, 개인 규칙만 `CLAUDE.local.md`(커밋 금지)로 옮겼습니다.
- 사용자 범위 스킬 4개(`ios-test`·`orca-cli`·`orca-computer-use`·`orchestration`)는 `skillOverrides: off`.
- sandbox 안에서는 이 저장소의 `.claude/hooks`·`settings*.json` 쓰기와 `git worktree add/remove` 가 막힙니다. 하네스 수정 머지 등은 sandbox 밖 실행이 필요합니다(권한 확인을 거침).

▶︎ sandbox 안에서 알려진 함정 (2026-12-02 실측)

- **`next build` 는 sandbox 밖에서.** Turbopack 이 PostCSS 작업용 프로세스와 로컬 포트를 쓰는데 sandbox 가 막습니다. `excludedCommands` 에 `npm run build*`·`npm run dev*`·`npx next *` 를 넣었습니다(명령이 `cd … &&` 로 시작하면 패턴이 안 맞습니다). `allowLocalBinding: true` 도 켜 두었습니다.
- **sandbox 안에서 실패한 빌드는 `.next` 캐시를 망가뜨립니다.** 그 뒤로는 sandbox 를 꺼도 같은 `Operation not permitted` 로 실패합니다. `rm -r .next` 후 다시 빌드하면 됩니다.
- **Node 내장 `fetch` 는 sandbox 프록시를 안 씁니다.** 허용 도메인이어도 `ENOTFOUND` 가 납니다. `NODE_USE_ENV_PROXY=1` 로 프록시를 쓰게 할 수 있습니다(npm 은 원래 프록시를 따름).
- **SSL 검사 프록시가 있는 망에서는 HuggingFace 모델 다운로드가 안 됩니다.** `npm run embed-content` 와 transformers 라이브러리 교체 검증은 개인 네트워크에서 합니다.

▶︎ 다시 섞이지 않았는지 확인하는 법

- 세션 시작 화면에 `gma-ios 컨텍스트`·`SwiftLint`·시뮬레이터 안내가 뜨면 플러그인이 다시 켜진 것입니다.
- `ls -A .claude` 결과가 `commands hooks rules settings.json settings.local.json` 이 아니면 회사 산출물이 다시 생긴 것입니다.

### git 훅 (`core.hooksPath`)

- 이 저장소의 `.git/config` 는 `core.hooksPath = ~/.config/git/hooks` (개인 pre-push Claude 리뷰 훅) 를 씁니다.
- 2026-12-02 이전에는 회사 하네스 플러그인 훅 폴더를 가리키고 있었습니다. 그래서 개인 레포 커밋에 회사 규약(보호 브랜치 차단, `.claude/` 변경을 별도 브랜치로 자동 라우팅, Claude 기반 MD 중복 검사)이 걸려 있었습니다. 외부 전송은 없었지만 의도한 구성이 아니어서 되돌렸습니다.
- 로컬 설정이라 커밋되지 않습니다. 새 머신에서는 `git config core.hooksPath ~/.config/git/hooks` 를 다시 해야 합니다.

## 슬래시 커맨드 (`.claude/commands/`, 13개)

라우팅 규칙은 `CLAUDE.md` `## Skill routing`. 정합성은 `npm run check:skills` 로 확인한다 (2026-12-02: 로컬 13 / 라우팅 13 / unreachable 0 / orphan 0). 라우팅 정확도는 `npm run eval:resolver` (골든셋 48건, 그중 null 기대 17건).

2026-12-02 에 미설치 gstack 스킬 8종(office-hours·investigate·ship·qa·document-release·design-consultation·design-review·plan-eng-review)을 라우팅에서 뺐습니다. 그 전에는 골든셋 14건이 "없는 스킬로 잘 보내는지"를 채점하고 있어서 정확도 100% 가 의미 없는 숫자였습니다.

| 커맨드 | 용도 |
|---|---|
| `/compound` | 작업 마무리 — CHANGELOG + 회고 + 솔루션 문서 축적 |
| `/autoceo` | 풀 자동 스프린트 루프 (안전 모드, 체크포인트·롤백) |
| `/ingest` | 외부 URL(유튜브/블로그/논문) → 학습 엔트리 가공 |
| `/wt-branch` | worktree 기반 안전한 새 작업 분기 (squash merge 함정 회피) |
| `/review` | 2-Stage pre-landing 리뷰 (Spec compliance + Code quality) |
| `/cross-session-review` | 다른 Claude 세션 결과물 검증 (Journal 019 5단 프로토콜) |
| `/projects-sync` | 워커 프로젝트(moneyflow/tarosaju/aidy) read-only 진단 |
| `/curate-inbound` | 워커가 쏜 `patterns/`·`tips/` PR 분류 + 하네스 박제 |
| `/message` | 허브↔워커 파일 기반 비동기 메시지 (`messages/` JSON) |
| `/consult` | 온디맨드 에페메럴 전문가 소환 + 진실성 가드 |
| `/validate-mdx` | MDX/Mermaid 5대 함정 사전 grep |
| `/validate-ai-output` | AI 생성물 4대 함정 검증 (가짜 인용·YAML·slug) |
| `/promote-solution` | N=3+ 반복 솔루션을 코드 게이트로 승격 |

## 룰 (`.claude/rules/`)

- `harness-meta.md` — 하네스 자체 수정 규칙 (Frozen Snapshot, deny 추가만, hook timeout, exit code)
- `content-mdx.md` — MDX 편집 규칙 (Mermaid 5대 함정, frontmatter 필수 필드, slug)

## 스크립트 게이트

- `scripts/lib/mermaid-fix.mjs` — Mermaid 자동 수정 3규칙(괄호 quoting / `<br/>` → `·` / 콜론 quoting) + subgraph/node ID 충돌 error 감지 + `→` warning
- `scripts/__tests__/validate-content.test.mjs` 등 — `npm test` (vitest, 2026-12-02 기준 96/96 통과)
- 정본 클론은 `~/Personal/ai-study`. 옛 클론 `~/Develop/ai-study` 는 2026-10-12 정리됨 (백업: `.git/old-develop-clone-2026-10-12.bundle`, 로컬 전용)
- `.claude/scripts/` — 런타임에 생성되는 플러그인 스크립트 심링크. 머신별 절대경로라 커밋 금지 (`.gitignore`)

## Compound Engineering 흐름

```
코드 작업 → git commit → 🔒 자동 빌드 체크 (실패시 차단)
                              ↓ 통과
                         git push → 📦 /compound 리마인더
                                         ↓
                              CHANGELOG + 회고 + 솔루션 자동 생성
```

- `git commit` 전 — `npm run build` 자동 실행, 실패하면 커밋 차단
- `git push` 후 — "/compound 실행하세요" 리마인더
- `/compound` 실행 — CHANGELOG + 회고 + 솔루션 문서 자동 생성

### 지식 저장소

| 저장소 | 용도 | 접근 |
|--------|------|------|
| `docs/solutions/` | 구체적 문제 해결 기록 | git (카테고리별 정리) |
| `docs/retros/` | 스프린트 회고 | git (날짜별) |
| Claude 메모리 | 유저 선호/패턴 | Claude Code (개인) |

솔루션 카테고리: build-errors, runtime-errors, next-patterns, mdx, ai-pipeline, performance, workflow, github-actions

## 코드 레퍼런스

### 주요 컴포넌트
- `KnowledgeGraph` — force-directed 그래프 (react-force-graph-2d, ssr:false)
- `SearchDialog` — Cmd+K 검색 + GraphSearchContext. `public/search-index.json` lazy fetch. layout.tsx 글로벌 1회 mount
- `Sidebar` — 카테고리 트리 + `SeriesSubGroup` (frontmatter `series` 기반). 새 시리즈는 `SERIES_LABELS` (schema.ts) 한 줄 추가
- `MermaidRenderer` — 클라이언트 DOM 직접 렌더. `rehypeMermaid` 플러그인과 쌍 (Shiki 간섭 우회)
- `Quiz` / `QuizWidget` — frontmatter quiz 배열 기반 자가 점검 + 고정 간격 SRS 스케줄 (Leitner 계열, SM-2 아님)

### API Routes
- `/api/og` — OG 이미지 자동 생성 (Edge Runtime, next/og, Noto Sans KR)
- `/api/auth/login` — 관리자 로그인 (HMAC-SHA256 쿠키)
- `/api/auth/logout` — 로그아웃
- `/api/admin/entries` — 엔트리 목록(GET) + 생성(POST)
- `/api/admin/entries/[...slug]` — 조회(GET) + 수정(PUT) + 삭제(DELETE)
