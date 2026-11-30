#!/usr/bin/env node
/**
 * SRS 만기 카드 조회 — docs/job-prep/REVIEW.md 파싱
 *
 * 사용:
 *   node scripts/srs-due.mjs                 # 만기 카드 요약 + 오늘 추천분
 *   node scripts/srs-due.mjs --limit 20      # 추천 장수 변경 (기본 15)
 *   node scripts/srs-due.mjs --all           # 만기 카드 전체 출력
 *   node scripts/srs-due.mjs --json          # 기계 판독용
 *
 * 선정 우선순위 (공백 복귀 대응):
 *   1. 박스 1 (틀렸던 카드)
 *   2. 만기일이 오래 밀린 순
 *   3. 박스 낮은 순
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';

const __dirname = dirname(fileURLToPath(import.meta.url));
const REVIEW = resolve(__dirname, '../docs/job-prep/REVIEW.md');

const argv = process.argv.slice(2);
const has = (f) => argv.includes(f);
const val = (f, d) => {
  const i = argv.indexOf(f);
  return i >= 0 && argv[i + 1] ? argv[i + 1] : d;
};

const LIMIT = parseInt(val('--limit', '15'), 10);
const TODAY = new Date().toISOString().slice(0, 10);

/** REVIEW.md 의 카드 표를 파싱한다. 표 헤더: 카드 | 질문 | 박스 | 최초학습 | 다음복습 | 출처 */
function parseCards(md) {
  const cards = [];
  for (const line of md.split('\n')) {
    if (!line.startsWith('|')) continue;
    const cells = line.split('|').slice(1, -1).map((c) => c.trim());
    if (cells.length < 6) continue;
    const [name, question, box, first, next, source] = cells;
    // 헤더/구분선 스킵
    if (name === '카드' || /^[-:]+$/.test(name)) continue;
    if (!/^\d{4}-\d{2}-\d{2}$/.test(next)) continue;
    cards.push({
      name,
      question,
      box: parseInt(box, 10) || 1,
      first,
      next,
      source,
      overdueDays: Math.floor((Date.parse(TODAY) - Date.parse(next)) / 86400000),
    });
  }
  return cards;
}

const md = readFileSync(REVIEW, 'utf8');
const all = parseCards(md);
const due = all.filter((c) => c.next <= TODAY);

// 우선순위 정렬: 박스1 먼저 → 오래 밀린 순 → 박스 낮은 순
due.sort((a, b) => {
  const aB1 = a.box === 1 ? 0 : 1;
  const bB1 = b.box === 1 ? 0 : 1;
  if (aB1 !== bB1) return aB1 - bB1;
  if (a.overdueDays !== b.overdueDays) return b.overdueDays - a.overdueDays;
  return a.box - b.box;
});

const picked = has('--all') ? due : due.slice(0, LIMIT);

if (has('--json')) {
  console.log(JSON.stringify({ today: TODAY, total: all.length, due: due.length, picked }, null, 2));
  process.exit(0);
}

const byBox = {};
for (const c of due) byBox[c.box] = (byBox[c.box] || 0) + 1;
const maxOverdue = due.length ? Math.max(...due.map((c) => c.overdueDays)) : 0;

console.log(`\n🔁 SRS 현황 (${TODAY})`);
console.log(`   전체 ${all.length}장 · 만기 ${due.length}장 · 최장 지연 ${maxOverdue}일`);
console.log(`   박스 분포: ${Object.entries(byBox).sort().map(([b, n]) => `box${b}=${n}`).join(' · ') || '없음'}`);

if (!due.length) {
  console.log('\n✅ 만기 카드 없음.\n');
  process.exit(0);
}

if (due.length > 40) {
  console.log(`\n⚠️  만기 ${due.length}장 — 전량 복습하려 하지 말 것.`);
  console.log(`   공백 복귀 규약: 하루 ${LIMIT}~20장 상한, 박스1 + 약점 카드 우선.`);
}

console.log(`\n📋 오늘 추천 ${picked.length}장 (박스1 우선 → 오래 밀린 순)\n`);
picked.forEach((c, i) => {
  console.log(`${String(i + 1).padStart(2)}. [box${c.box}·+${c.overdueDays}d] ${c.name}`);
  console.log(`    Q: ${c.question}`);
  console.log(`    → ${c.source}\n`);
});

console.log(`💡 인출은 interviewer 에이전트로: 질문을 변형해서 던지고 채점 → REVIEW.md 갱신\n`);
