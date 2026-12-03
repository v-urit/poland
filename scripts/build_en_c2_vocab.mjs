#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/en');
const OUT_FILE = path.join(VOCAB_DIR, 'c2.json');
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');
const DATA_DIR = path.join(ROOT, 'scripts/vocab_data');

const PRIOR_LEVELS = ['a1', 'a2', 'b1', 'b2', 'c1'];
const priorSet = new Set();
for (const lvl of PRIOR_LEVELS) {
  const shard = JSON.parse(fs.readFileSync(path.join(VOCAB_DIR, `${lvl}.json`), 'utf8'));
  for (const e of shard.entries) {
    priorSet.add(e.w.trim().toLowerCase());
  }
}

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const enLex = lexicons.en || {};

// 16 balanced Cambridge CPE · CEFR C2 topics × 375 words each = EXACTLY 6,000 authentic words
export const C2_TOPICS = [
  'مابعدالطبیعه، منطق صوری و اخلاق عالی',
  'روان‌شناسی ژرف‌نگر، شخصیت و حالات درونی',
  'بلاغت، سبک‌شناسی ادبی و زبان‌شناسی عالی',
  'حقوق تطبیقی، فقه قضایی و دیپلماسی عالی',
  'اقتصاد کلان، بانکداری تخصصی و مدیریت دارایی',
  'فیزیک نظری، نجوم، ریاضیات و مهندسی عالی',
  'شیمی پیشرفته، کانی‌شناسی و علوم مواد',
  'زیست‌شناسی تکاملی، گیاه‌شناسی و جانورشناسی',
  'پزشکی تخصصی، کالبدشناسی و داروشناسی',
  'تاریخ باستان، تمدن‌شناسی، اسطوره و فرهنگ',
  'هنرهای زیبا، معماری کلاسیک و موسیقی‌شناسی',
  'جغرافیا، زمین‌شناسی، دریانوردی و اقلیم',
  'نهادهای اجتماعی، سیاست، نظامی‌گری و حکمرانی',
  'افعال ادبی، رسمی و دانشگاهی C2',
  'صفات دقیق، ادبی و فاخر C2',
  'قیدها، حالات بیانی و واژگان نادر C2',
];

const TOPIC_QUOTAS = Object.fromEntries(C2_TOPICS.map((t) => [t, 375]));

// Optional curated pronunciation overrides (populated only if needed during audit)
const PRON_OVERRIDES = {};

const c2Files = fs
  .readdirSync(DATA_DIR)
  .filter((f) => /^en_c2_.*\.mjs$/.test(f))
  .sort();

const rawAll = [];
for (const fname of c2Files) {
  const mod = await import(`./vocab_data/${fname}`);
  const exported = mod.default || Object.values(mod)[0];
  if (Array.isArray(exported)) {
    for (const row of exported) rawAll.push(row);
  } else if (exported && exported.topic && Array.isArray(exported.entries)) {
    for (const row of exported.entries) {
      rawAll.push([row[0], row[1], exported.topic, row[2], row[3], row[4], row[5]]);
    }
  }
}

function normalizePron(wordKey, rawPron) {
  let base = (PRON_OVERRIDES[wordKey] || rawPron || '').trim();
  base = base
    .replace(/ـ+/g, '')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/[\u064E\u064F\u0650]+$/g, '')
    .trim();
  return base;
}

const latinRegex = /[A-Za-z]/;
const trailingVowelRegex = /[\u064E\u064F\u0650]$/;
const doubleConsRegex = /([بپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی])\1/;
const tatweelRegex = /ـ/;

const seen = new Set();
const topicCounts = {};
const skippedPrior = [];
const skippedDup = [];
const skippedInvalid = [];
const pronIssues = [];
const entries = [];
let lexiconAdded = 0;

for (const row of rawAll) {
  if (!Array.isArray(row) || row.length !== 7) {
    skippedInvalid.push(JSON.stringify(row).slice(0, 80));
    continue;
  }
  const [wordRaw, posFa, topicFa, meaningFa, pronRaw, exampleEn, exampleFa] = row;
  const word = String(wordRaw || '').trim();
  const key = word.toLowerCase();
  const topic = String(topicFa || '').trim();
  const ex = String(exampleEn || '').trim();
  const exFa = String(exampleFa || '').trim();
  const meaning = String(meaningFa || '').trim();
  const pos = String(posFa || '').trim();

  const isSingleWord = /^[a-zA-Z]+$/.test(word);

  if (
    !word ||
    !isSingleWord ||
    !pos ||
    !meaning ||
    !ex ||
    ex === 'Wait' ||
    ex.split(/\s+/).length < 4 ||
    !exFa
  ) {
    skippedInvalid.push(word || '(empty)');
    continue;
  }
  if (priorSet.has(key)) {
    skippedPrior.push(word);
    continue;
  }
  if (seen.has(key)) {
    skippedDup.push(word);
    continue;
  }
  const quota = TOPIC_QUOTAS[topic] ?? 0;
  const current = topicCounts[topic] ?? 0;
  if (quota === 0) {
    skippedInvalid.push(`${word} (unknown topic: ${topic})`);
    continue;
  }
  if (current >= quota) continue;

  const pr = normalizePron(key, pronRaw);
  if (!pr) {
    skippedInvalid.push(`${word} (empty pron)`);
    continue;
  }

  if (latinRegex.test(pr)) pronIssues.push({ w: word, pr, reason: 'latin' });
  if (trailingVowelRegex.test(pr)) pronIssues.push({ w: word, pr, reason: 'trailingVowel' });
  if (doubleConsRegex.test(pr)) pronIssues.push({ w: word, pr, reason: 'doubleCons' });
  if (tatweelRegex.test(pr)) pronIssues.push({ w: word, pr, reason: 'tatweel' });

  seen.add(key);
  topicCounts[topic] = current + 1;

  if (!priorSet.has(key) && !enLex[key] && !latinRegex.test(pr)) {
    enLex[key] = pr;
    lexiconAdded++;
  }

  entries.push({
    id: `en_c2_${String(entries.length + 1).padStart(4, '0')}`,
    w: word,
    p: pos,
    t: topic,
    m: meaning,
    pr,
    ex,
    exFa,
  });
}

console.log(
  `Loaded ${c2Files.length} C2 modules | Prior EN words (A1..C1): ${priorSet.size} | Raw C2 rows: ${rawAll.length} | ` +
    `Clean unique non-A1..C1: ${entries.length} | Skipped prior overlaps: ${skippedPrior.length} | ` +
    `Skipped intra-C2 dups: ${skippedDup.length} | Skipped invalid: ${skippedInvalid.length}`
);

let totalDeficit = 0;
let idx = 1;
for (const [t, q] of Object.entries(TOPIC_QUOTAS)) {
  const got = topicCounts[t] ?? 0;
  const def = q - got;
  totalDeficit += def;
  const mark = def === 0 ? '✅' : '⚠️';
  console.log(`  ${mark} T${String(idx).padStart(2, '0')} "${t}": ${got}/${q}${def > 0 ? ` (need +${def})` : ''}`);
  idx++;
}

if (pronIssues.length > 0) {
  console.log(`\n❌ Found ${pronIssues.length} pronunciation issues:`);
  for (const issue of pronIssues.slice(0, 60)) {
    console.log(`  [${issue.reason}] ${issue.w}: "${issue.pr}"`);
  }
  if (pronIssues.length > 60) console.log(`  ... and ${pronIssues.length - 60} more`);
}

if (totalDeficit > 0 || entries.length !== 6000) {
  console.error(`\n⚠️ Total deficit: ${totalDeficit} words (currently ${entries.length}/6000).`);
  process.exit(1);
}

if (pronIssues.length > 0) {
  console.error(`\n❌ Fix all ${pronIssues.length} pronunciation issues before emitting c2.json.`);
  process.exit(1);
}

// Strict Post-Build Verification
const uniqueCheck = new Set();
for (const e of entries) {
  const k = e.w.toLowerCase();
  if (priorSet.has(k)) throw new Error(`Prior A1..C1 overlap detected: ${e.w}`);
  if (uniqueCheck.has(k)) throw new Error(`Duplicate C2 word detected: ${e.w}`);
  uniqueCheck.add(k);
  if (!e.w || !e.p || !e.t || !e.m || !e.pr || !e.ex || !e.exFa) {
    throw new Error(`Incomplete entry for word "${e.w}"`);
  }
}

fs.mkdirSync(VOCAB_DIR, { recursive: true });
const shard = {
  courseId: 'en',
  levelCode: 'c2',
  standard: 'Cambridge CPE · CEFR C2',
  totalWords: entries.length,
  version: 1,
  entries,
};
fs.writeFileSync(OUT_FILE, JSON.stringify(shard), 'utf8');

if (lexiconAdded > 0) {
  if (enLex['headache'] !== 'هِدِیک') {
    throw new Error(`Safety check failed: headache lexicon entry mutated to "${enLex['headache']}"`);
  }
  lexicons.en = enLex;
  fs.writeFileSync(LEXICON_PATH, JSON.stringify(lexicons), 'utf8');
}

const topics = [...new Set(entries.map((e) => e.t))];
console.log(
  `\n✅ Built ${OUT_FILE}: ${entries.length} unique authentic Cambridge CPE CEFR C2 words across ${topics.length} topics ` +
    `(cumulative EN: ${priorSet.size + entries.length}, size: ${(fs.statSync(OUT_FILE).size / 1024).toFixed(1)} KB, synced +${lexiconAdded} new pronunciations into lexicons.json).`
);
