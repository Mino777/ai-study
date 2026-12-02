# NEXT — 다음 세션 계획 문서

> **다음 세션의 AI 에이전트가 가장 먼저 읽을 계획 문서.**
> 세션 시작 시 3 파일 로드 순서(CLAUDE.md → SPEC.md → ai-agent-start-here) *다음*에 이 문서를 읽고 작업 재개.
>
> **운영 원칙**: 이 문서는 *append-only* 가 아니라 **세션 경계에서 교체** 한다. 완료된 큐 즉시 제거 · 갱신 로그 최근 1개만 유지 · 재사용 학습은 `docs/retros/` · `docs/solutions/` · memory 로 승격.

---

## 작성 시점

- **작성 일시**: **2026-08-06 (세션9 마감 — 갱신)** / 최초 전면교체 2026-08-03 / 하네스 현황 갱신 2026-10-12 (자동화 전면 삭제) / **하네스·앱 전수 점검 2026-12-02** (죽은 훅 4종 부활 · 의존성 보안 · 일방향 백필)
- **작성 주체**: Claude (세션9: 능동인출 18문항 + Swift 착지 규약 도입)
- **이유**: 직전 판본이 **2026-05-21 작성 후 2개월 방치**(50+ 커밋 경과)되어 실제 작업 스트림과 완전히 어긋나 있었음. 재발 방지 조치를 아래 ⚠️ 에 명시.

---

## ⚠️ 직전 판본이 stale 했던 원인 (재발 방지)

```
NEXT.md 는 "위키 콘텐츠 큐"만 담고 있었다.
그런데 실제 활성 작업 스트림은 job-prep 브랜치(면접 준비)였다.
→ 위키 큐는 진행이 없었으니 NEXT.md 도 갱신될 이유가 없었고, 그대로 화석이 됐다.

✅ 교정: 이 문서는 **활성 스트림을 먼저 명시**한다. 위키 큐는 그 아래 둔다.
✅ job-prep 스트림의 상세 진도는 이 파일이 아니라 docs/job-prep/PROGRESS.md 가 SoT.
   여기서는 "지금 어느 스트림이 살아있는지 + 내일 첫 행동"만 가리킨다.
```

---

## 🔴 활성 스트림 — `job-prep` 브랜치 (면접 준비)

**이게 현재 유일한 활성 스트림이다.** 위키 자동화는 2026-10-12 전부 삭제됐고(아래 📚 절), 사람/에이전트 주도 작업은 전부 job-prep 이다.

- **SoT**: `docs/job-prep/PROGRESS.md` (진도·세션로그·약점) · `GAME.md` (스탯) · `REVIEW.md` (SRS) · `CHEATSHEET.md` (1분 복습) · `MOCK-INTERVIEW.md` (능동인출)
- **데드라인**: ~~2026-10-22~~ 경과. 실학습 세션은 2026-08-06(세션9)이 마지막이고, 2026-11-30 프로세스 v2(에이전트 4·커맨드 5·지원 파이프라인), 2026-12-02 시장 리서치 v2 커밋이 있음 → **최신 계획은 `job-prep` 브랜치 `PROGRESS.md` 가 SoT** (아래 '내일 첫 행동'은 8/06 기준이라 v2 와 어긋날 수 있음)
- **현재**: 🥇 **Lv.11** · lessons **22개** · SRS **125장** · Top20 커버 19/20 (2026-08-06 세션9 기준)

### 🎯 내일 첫 행동 (이것만 하면 된다)

```
세션9에서 진단이 확정됐다. 이제 처방을 실행할 차례다.

🔬 확정된 진단 (2회 독립 재현)
   위험 감지 ✅ 강함   ← 실무 5년 자산
   해결 구조 ❌ 약함   ← "그럼 어떻게 설계?"에서 막힌다 = 합격선

1순위  🍎 Swift 착지 카드 10장 인출  (REVIEW.md 🍎 카드)
        lessons/ios-06 이 처방이다. actor / AsyncStream / enum / ContinuousClock
        → T1/T2 로. "어떤 Swift 타입으로?" 까지 답해야 정답

2순위  🍎 기존 lessons 소급 착지 (sd-m1 · sd-m2 · sd-m3-m5 · sd-m4-m6)
        도메인만 두껍고 Swift 구현 절이 없다 = 2차 질문 대비 미완

3순위  🔁 밀린 SRS 96장  (세션9에서 111장 중 15장만 처리)
```

> ⚠️ **에이전트 주의:** 유저가 *"다 안다"* 고 하면 **정답을 펼치지 말고 T1(숫자 1자)로 강등해서 확인**한다. 2026-08-03·08-06 두 번 실측에서 자평과 실제가 갈렸다(1차 41%). 자평 ≠ 인출.
> 🍎 **Swift 착지 규약 (2026-08-06 유저 지시):** 도메인 개념을 설명·채점할 때 **3층**으로 — ① 도메인 원리 → ② **Swift 구현**(실제 타입·API 이름) → ③ iOS 함정. 도메인만 맞고 구현이 비면 **부분정답**. 상세는 `PROGRESS.md` 세션 규약 + `lessons/ios-06`.
> ⛔ **T3(음성) 사용 불가 — 회사에서 음성 안 됨** (2026-08-06 유저 확정). **T1(숫자·1자) + T2(3~5어)** 가 실질 기본값. 긴 서술 요구 금지. 음성 리허설은 집·주말로.

### 🔎 실무 확인 큐 (유저가 출근했을 때만 가능 — 전부 면접 소재 직결)

```
⓪ ⭐ ATS 전역 해제(NSAllowsArbitraryLoads=true) 이유 확인
     → 웹뷰? 레거시 서버? 알면 NSExceptionDomains 축소 제안 가능 = "발견하고 제안했다" 서사
① reconcile 루틴(미확정 결제 조회) 존재 여부 ⭐ 없으면 이것도 개선 제안 소재
② 서킷브레이커·재시도 실패 분류 실제 구현 여부
③ 서드파티 SDK 레벨 cert pinning 유무
④ 최소 배포 타깃 iOS 버전 (@Observable 방어 답변에 필요)
⑤ 서버 측 반납 구역 재검증 존재 여부
```

### 남은 학습 큐 (우선순위 순)

```
🏛️ A6 모듈 네비게이션(Coordinator·딥링크) · A9 테스트 전략 · A10 Swift 6.2 동시성
🍎 iOS 갭: ⑥ QoS · ⑦ Core Data 마이그레이션
🅱️ B5 실시간 채팅 · B3 무한스크롤
🤖 AI: 연습 프로토콜 ② 오버커뮤니케이션(녹음) · ③ 무-AI 분해 드릴
🎤 07 AI 스토리 2분판 리허설 (유저가 2026-08-03 보류 — 문서는 완성돼 있음)
```

---

## 📚 위키 스트림 (자동화 중단 · 수동 운영)

### 현재 상태 스냅샷 (2026-12-02 실측)

| 항목 | 값 | 비고 |
|---|---|---|
| MDX 엔트리 | **315** | 봇 파이프라인 8월 이후 정지, 수동 +2 |
| 일방향 연결 | **0건** | 2026-12-02 105건 백필 (의미 대조: 본문·타 필드 변경 0) |
| 테스트 | **96/96 통과** | vitest |
| 린트 에러 | **0** (경고 37) | 20→0. `set-state-in-effect` 는 SSG 하이드레이션 패턴이라 warn 으로 조정(근거는 `eslint.config.mjs` 주석) |
| npm audit | **7건 (high 5 · low 2)** | 12→7. critical(next) 해소. 남은 high 는 임베딩 스크립트용 `@xenova/transformers` 경로 |
| job-prep lessons | **22개** | 2026-07-22 시작 |
| SRS 카드 | **125장** | 2026-08-06 기준 |
| 커밋 | 722 | main 기준 |

### 자동화 현황 — 전부 삭제됨 (2026-10-12)
- GitHub Actions 워크플로 13개(데일리 레슨·Blake/긱뉴스 스카우트·주간 리포트/벤치마크·auto-merge·CI) 전부 삭제 (PR #365). ~~6월부터 대부분 disabled_inactivity~~ → **정정(2026-10-14 실측):** 스케줄은 10월까지 월 140회씩 계속 돌았고, 데일리 스카우트 3개는 6/28부터 301회 연속 실패였다. 상세: Harness Journal 040
- 2026-10-14 저장소 설정에서 Actions 자체 비활성화 (ai-study + aidy 4개). 옛 브랜치(`job-prep` 에 워크플로 13개 잔존) push로 auto-merge가 부활하는 경로 차단
- 봇이 남긴 원격 브랜치 92개 + 열린 PR #300 정리 완료. aidy 4개 저장소 워크플로·브랜치도 같은 날 정리.
- 콘텐츠 생성이 필요하면 로컬 수동 실행: `npm run generate-lesson` · `node scripts/scout-geeknews.mjs --dry-run` 등
- 하네스 인프라 상세: `docs/HARNESS.md`

### P1 위키 유지보수 (급하지 않음 — job-prep 우선)

- [x] ~~일방향 연결 105건 일괄 백필~~ — 2026-12-02 단독 커밋 완료. ⚠️ 이 스크립트는 frontmatter 를 통째로 재직렬화해서 diff 가 크게 나온다(105링크에 +1026/−575). 다음에 돌릴 땐 gray-matter 로 전후 의미 대조부터
- [ ] **린트 경고 `set-state-in-effect` 12건 (선택)** — 2026-12-02 error→warn. 고치려면 화면별로 `useSyncExternalStore` 전환 + 하이드레이션 불일치 확인
- [ ] **🔴 JIT 검색 색인이 이 머신에 없음** — `public/embeddings.json` 미생성이라 `npm run search` 가 실패한다(세션 시작 훅이 경고). 개인 네트워크에서 `npm run embed-content` 1회 실행 필요. 회사 망은 SSL 검사 프록시 때문에 모델 다운로드 불가
- [ ] **`@xenova/transformers` → `@huggingface/transformers@^4` 이전 (개인 네트워크에서)** — 남은 high 취약점 5건의 출처. 2026-12-02 시도: v4 로 바꾸면 audit 이 katex low 2건만 남는 것까지 확인. 하지만 회사 망에서는 모델을 못 받아 벡터 동일성 검증을 못 해서 되돌렸다. ⚠️ v2 는 기본이 양자화 모델(`model_quantized.onnx`), v3·v4 는 fp32 → 옮길 때 `pipeline(..., { dtype: "q8" })` 를 명시해야 기존 색인과 맞는다. 검증: 같은 문장 4개를 두 라이브러리로 임베딩해 cos≈1 확인 → `embed-content` 재생성 → shadow-benchmark
- [ ] **mermaid 12 메이저 업그레이드** — katex low 2건. 렌더링 회귀 확인 필요
- [ ] **`/stock` 페이지 CLAUDE.md 등재 판단** — `/resume`·`/interview` 는 등재됐는데 `/stock` 만 누락. 의도적 비공개인지 정책 판단 후 등재 또는 명시적 누락 처리
- [ ] **next-patterns(3) 스킬 승격 검토** — N≥3 도달, 전용 check 스킬 부재. `/promote-solution` (github-actions 카테고리는 워크플로 삭제로 승격 대상에서 제외)
- [ ] **Gemini Search grounding 퀄리티 실측 비교** (carry-over from 2026-05-09)

### Backlog
- 🐛 **2026-12-02 코드 리딩 글에서 드러난 앱·하네스 결함** (근거: 해당 위키 글)
  - 엔트리 페이지 `CATEGORY_COLORS` 13개 중 10개만 정의 / 카테고리 목록 3곳 수동 동기화 (`frontend-ai/ai-study-content-pipeline-flow-map`)
  - 스트릭 계산이 빌드 머신 시간대 의존 — KST 에서 하루 밀림 / zod `frontmatterSchema` 가 빌드 경로에 없음 (quiz `answer` 범위 오류도 통과)
  - JIT 검색: `--inject` 가 쿼리 라우터 우회, 한글에 `\b` 경계 무효, e5 `query:`/`passage:` 접두사 누락, 색인 메타에 dtype 미기록 (`rag/local-embedding-jit-search-implementation-walkthrough`)
  - 퀴즈 SRS 는 SM-2 가 아니라 고정 간격 Leitner 계열 — CLAUDE.md "SM-2" 표기는 `/compound` Phase 3 에서 정정 (Frozen Snapshot), 문항 순서 변경 시 옛 선택 오매칭·`quiz-storage.ts` 단위 테스트 없음 (`frontend-ai/quiz-srs-sm2-localstorage-implementation`)
- auto-trade JIT 검색 실제 테스트
- `/interview` 실전 모의면접 모드 (Quiz + Flashcard 랜덤 출제)
- 직장인 사이드 7개 프로젝트 솔루션 cross-pollination 점검
- ⚠️ `interview-stories/09`·`12` 에 실제 모듈 코드네임 잔존 (저위험이나 치환 권장 — `12` 자체에 평가 기재됨)
- ✅ ~~CLAUDE.md 238줄~~ → **2026-10-12 190줄로 해소.** `.claude/ 인프라`·Compound Engineering·Components·API Routes 를 `docs/HARNESS.md` 로 분리

---

## 이번 스프린트 KPI

| 지표 | baseline | target | direction | **actual** |
|------|----------|--------|-----------|-----------|
| 엔트리 수 | 262 | 280 | higher | **313** ✅ 초과 |
| 일방향 연결 | 113 | 80 | lower | **0** ✅ (2026-12-02 백필) |
| Mermaid 렌더링 에러 | 0 | 0 | lower | **0** ✅ |
| 테스트 통과 | 71 | 71 | — | **96/96** ✅ |

**판정:** 엔트리 262→313 (+51 vs target +18 = **2.8× planned delta** → exceeded, 봇 파이프라인 기여 — 봇은 2026-10-12 삭제됐으니 다음 target 은 수동 기준으로 재설정할 것). 일방향 연결은 **target 미달** — 원인은 단독 PR 작업이 큐에 남아있고 실행되지 않았음(작업 자체는 1커맨드). 다음 스프린트에 **실행 우선순위 상향**.

**다음 baseline**: 엔트리 313 / 일방향 105. 다음 target: 엔트리 330 · 일방향 **0**(백필 실행).

> 📌 **KPI 자체에 대한 관찰:** 위키 엔트리 수는 (봇이 있던 시절엔) 봇이 올렸으므로 *내 노력 지표가 아니다*. 2026-08-03 에 "능동 인출 횟수를 주 KPI로 승격 검토"라고 적었고 — **2026-08-06 세션9에서 승격 실행**했다(아래).

### 🎤 job-prep 주 KPI (2026-08-06 승격 — 이게 진짜 지표다)

| 지표 | 2026-08-03 | **2026-08-06 실측** | 다음 target |
|---|---|---|---|
| **능동 인출 문항 수** ⭐ | 6 (T1 1회) | **18 (4라운드)** | 누적 60 |
| **1차 정답률** ⭐ | 3.5/6 (58%) | **4.5/11 (41%)** | 60% |
| 재시험 정답률 | — | **9.5/10 (95%)** | 90% 유지 |
| 🔴 미해결 플래그 | 4 | **0** ✅ | 0 유지 |
| 만기 SRS 미복습 | 111 | **96** 🔶 | 40 이하 |
| lessons | 21 | **22** (+ios-06) | 26 (기존 4개 Swift 착지) |
| SRS 카드 | 111 | **125** (+🍎 10 +신규 4) | 140 |

> ⚠️ **1차 정답률이 58%→41% 로 떨어진 건 후퇴가 아니다.** 8/03 은 6문항 선택형이었고 8/06 은 11문항 서술형 + 오답 이력 카드 직격이었다. **표본이 커지고 난이도가 올라간 결과** — 41% 가 실제 수준에 더 가깝다.
> 🔴 **진짜 병목 지표 = 「해결 구조 명명률」.** 위험 감지는 거의 다 맞고 해법 이름은 거의 다 틀린다(2회 재현). 다음 세션부터 이걸 별도로 셀 것: *위험만 맞음 = 부분정답 / 위험+Swift 구현 = 정답*.

---

## 다음 세션 시작 체크리스트

```
1. ⓪ rebase-first (2분)
   git fetch origin && git rebase --empty=drop origin/job-prep
   ⚠️ job-prep 은 PR squash-merge + force-push 로 갱신된다. 갈라지면:
      · 트리 비교로 방향 확인:  git diff HEAD..origin/job-prep --stat
      · origin 이 내 콘텐츠를 삭제하는 방향이면 로컬이 상위집합
      · git merge -s ours origin/job-prep  (트리 유지 + 히스토리 통합)
      · ⛔ git reset --hard 는 쓰지 말 것 (2026-08-03 유저가 거부, 옳은 판단)

   🔴 **rebase vs merge -s ours 구분 (2026-08-06 세션9 실측 — 반드시 지킬 것)**
   ```
   상황                          쓸 것              이유
   ─────────────────────────────────────────────────────────────────
   세션 맨 처음 (로컬 커밋 0)     rebase --empty=drop  중복 커밋 자동 drop, 안전
   로컬 작업이 쌓인 뒤 push       merge -s ours        ← 세션9에서 이걸로 해결
   reject
   ```
   **왜 갈리나:** `rebase` 는 로컬 커밋 전체를 origin 위에 재적용한다. 로컬에
   커밋이 쌓여 있으면 **오래된 커밋(세션7 등)까지 되감으며 add/add 충돌**이 난다
   (세션9 실측: `sd-mobility-scenarios.md` 충돌 → abort). squash-merge 된 원격은
   내 옛 커밋들과 계보가 끊겨 있어서 재적용 자체가 무의미하다.
   **처방:** 세션 중 push reject 가 나면 rebase 를 시도하지 말고 곧장
   ① `git diff HEAD..origin/job-prep --stat` 으로 방향 확인
   ② origin 이 내 작업을 지우는 방향이면 `git merge -s ours --no-edit origin/job-prep`
   ③ **양방향 유실 0 검증**: `git diff origin/job-prep..HEAD --diff-filter=D --name-only`
      (출력이 비어야 한다 = origin 에만 있는 파일 없음)
   ④ push
   ⛔ 충돌 난 rebase 를 손으로 해결하려 들지 말 것 — 되감긴 옛 커밋의 충돌을
      푸는 건 최신 트리와 무관한 작업이고, 유실 위험만 만든다. `--abort` 가 정답.

2. CLAUDE.md → SPEC.md → ai-agent-start-here 로드 (3분)
3. 이 파일(NEXT.md) 읽기 (2분)
4. docs/job-prep/PROGRESS.md + GAME.md 로드 → 캐릭터 시트 표시 (3분)
5. ⭐ REVIEW.md 에서 다음복습 ≤ 오늘 인 카드 1~2개 능동인출 (T1/T3) (5분)
6. 위 "🎯 내일 첫 행동" 1순위 실행
```

> 💾 **커밋·푸시는 자율** (유저 명시: "묻지 말고 자율적으로", "ai-study 는 push 도 해도 돼"). 커밋 메시지: `docs(job-prep): 세션 N — <요약>`. ⛔ 이 규약은 개인 ai-study/job-prep 전용.

### 🔧 에이전트가 막히기 쉬운 지점 (미리 알려둠)

```
① scripts/measure-harness-stats.sh 는 HARNESS_DIR / APP_DIR 를 env var 로 받는다
   → 회사 경로라 저장소에 하드코딩할 수 없다(가드가 차단). 경로를 모르면 유저에게 묻는다.
   → 안 물어도 이 저장소 지표(엔트리/lessons/SRS/커밋)는 인자 없이 측정된다.

② 실무 코드 근거가 필요한 작업은 앱 레포 읽기가 필요하다
   → 익명화 규약: 회사 식별자·파일 경로·와이어 프로토콜은 박제 금지. **패턴만** 쓰고
     "재확인 grep" 명령을 함께 남긴다 (세션 8 방식). 가드가 Edit/Write 를 차단한다.

③ 코드 탐색 시 줄 단위 grep 을 믿지 말 것
   여러 줄 제네릭 선언은 `: Protocol` 매칭을 빠져나간다(세션 8 실제 오판).
   → 심볼 사용(메서드명)으로 교차검증. 모순되는 두 신호 = 측정 오류 신호.
   ⚠️ `git grep -E` 의 `\s`·`\b` 는 POSIX ERE 밖이라 조용히 오작동한다.
```
> 🔒 **회사 식별자 금지** — `.claude/hooks/no-company-names.sh` 가 Edit/Write 를 차단한다. 실무 코드를 근거로 쓸 때는 **패턴만 익명화**해서 쓰고, 재확인용 grep 명령을 함께 남긴다 (세션 8 방식).
