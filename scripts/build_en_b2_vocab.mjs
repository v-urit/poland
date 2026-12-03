#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { EN_B2_PART_1 } from './vocab_data/en_b2_part1.mjs';
import { EN_B2_PART_2 } from './vocab_data/en_b2_part2.mjs';
import { EN_B2_PART_3 } from './vocab_data/en_b2_part3.mjs';
import { EN_B2_PART_4 } from './vocab_data/en_b2_part4.mjs';
import { EN_B2_PART_5 } from './vocab_data/en_b2_part5.mjs';
import { EN_B2_PART_6 } from './vocab_data/en_b2_part6.mjs';
import { EN_B2_PART_7 } from './vocab_data/en_b2_part7.mjs';
import { EN_B2_PART_8 } from './vocab_data/en_b2_part8.mjs';
import { EN_B2_PART_9 } from './vocab_data/en_b2_part9.mjs';
import { EN_B2_PART_10 } from './vocab_data/en_b2_part10.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/a2.json');
const B1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/b1.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/en');
const OUT_FILE = path.join(OUT_DIR, 'b2.json');
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');

const a1Shard = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
const a2Shard = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
const b1Shard = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));

const a1Set = new Set(a1Shard.entries.map((e) => e.w.trim().toLowerCase()));
const a2Set = new Set(a2Shard.entries.map((e) => e.w.trim().toLowerCase()));
const b1Set = new Set(b1Shard.entries.map((e) => e.w.trim().toLowerCase()));
const priorSet = new Set([...a1Set, ...a2Set, ...b1Set]);

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const enLex = lexicons.en || {};

// Strict allowlist of genuine dictionary hyphenated terms (all other hyphenations are rejected)
const ALLOWED_HYPHENATED = new Set([
  'self-awareness',
  'self-discipline',
  'self-efficacy',
  'well-being',
  'melting-pot',
  'public-spirited',
  'audit-trail',
  'prime-time',
  'asylum-seeker',
  'cross-examine',
  'due-process',
  'clean-tech',
  'fuel-cell',
  'avant-garde',
  'bas-relief',
  'still-life',
  'city-state',
  'silk-road',
]);

// Curated vocalized Persian pronunciation fixes (eliminates doubled consonants, trailing vowel, & typos)
const PRON_OVERRIDES = {
  disprove: 'دیسپرو',
  overwhelm: 'اُوِروِلم',
  'well-being': 'وِل‌بی‌اینگ',
  oversight: 'اُوِرسایت',
  overhaul: 'اُوِرهال',
  override: 'اُوِراید',
  underwrite: 'آندِرایت',
  allude: 'اَلود',
  whistleblower: 'ویسِل‌بلُوِر',
  alluvial: 'اَلُویِل',
  mangrove: 'مَنگرُو',
  overfishing: 'اُوِرفیشینگ',
  photovoltaic: 'فُوتُوُلتِیک',
  apnea: 'اَپنی‌آ',
  bravura: 'برِوُرا',
  overture: 'اُوِرچِر',
  woodcut: 'وُدکات',
  rejuvenate: 'ریجوِنِیت',
  subside: 'سَبساید',
  covert: 'کُوِرت',
  overwhelmingly: 'اُوِروِلمینگلی',
  solely: 'سُولی',
};

// 16 balanced CEFR B2 topics × 125 words each = EXACTLY 2,000 authentic words
const TOPIC_QUOTAS = {
  'استدلال، منطق و پژوهش': 125,
  'روانشناسی، انگیزه و رفتار': 125,
  'جامعه، فرهنگ و روابط انسانی': 125,
  'رهبری، راهبرد و مدیریت سازمان': 125,
  'اقتصاد کلان، سرمایه‌گذاری و تجارت': 125,
  'علم، فناوری و مهندسی پیشرفته': 125,
  'رسانه، گفتمان و ارتباطات حرفه‌ای': 125,
  'حقوق، عدالت و حکمرانی': 125,
  'محیط زیست، انرژی و پایداری': 125,
  'پزشکی، عصب‌شناسی و سلامت': 125,
  'هنر، نقد ادبی و زیبایی‌شناسی': 125,
  'تاریخ، تمدن و جغرافیای انسانی': 125,
  'افعال پیشرفته و دقیق B2': 125,
  'افعال فکری، اجتماعی و اجرایی B2': 125,
  'صفات دقیق و توصیفی B2': 125,
  'قیدها، پیونددهنده‌ها و سبک بیان': 125,
};

function normalizePron(wordKey, rawPron) {
  const base = (PRON_OVERRIDES[wordKey] || rawPron || '').trim();
  return base
    .replace(/ـ+/g, '') // Remove stray tatweel characters
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .trim();
}

const rawAll = [
  ...EN_B2_PART_1,
  ...EN_B2_PART_2,
  ...EN_B2_PART_3,
  ...EN_B2_PART_4,
  ...EN_B2_PART_5,
  ...EN_B2_PART_6,
  ...EN_B2_PART_7,
  ...EN_B2_PART_8,
  ...EN_B2_PART_9,
  ...EN_B2_PART_10,
];

const seen = new Set();
const topicCounts = {};
const skippedPrior = [];
const skippedDup = [];
const skippedInvalid = [];
const entries = [];
let lexiconAdded = 0;

for (const row of rawAll) {
  if (!Array.isArray(row) || row.length !== 7) {
    skippedInvalid.push(JSON.stringify(row));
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
  const isAllowedHyphen = /^[a-zA-Z]+-[a-zA-Z]+$/.test(word) && ALLOWED_HYPHENATED.has(key);

  if (
    !word ||
    (!isSingleWord && !isAllowedHyphen) ||
    !pos ||
    !meaning ||
    !ex ||
    ex.split(/\s+/).length < 4 ||
    !exFa
  ) {
    skippedInvalid.push(word);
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
  if (current >= quota) continue;

  const pr = normalizePron(key, pronRaw);
  if (!pr) {
    skippedInvalid.push(`${word} (empty pron)`);
    continue;
  }

  seen.add(key);
  topicCounts[topic] = current + 1;

  // Safely append ONLY new B2 pronunciations to lexicons.json (NEVER overwriting existing entries!)
  if (!priorSet.has(key) && !enLex[key] && !/[A-Za-z]/.test(pr)) {
    enLex[key] = pr;
    lexiconAdded++;
  }

  entries.push({
    id: `en_b2_${String(entries.length + 1).padStart(4, '0')}`,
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
  `Raw rows: ${rawAll.length} | Balanced unique non-A1/A2/B1: ${entries.length} | ` +
    `Skipped A1/A2/B1 overlaps: ${skippedPrior.length} | Skipped dups: ${skippedDup.length} | ` +
    `Skipped invalid/synthetic: ${skippedInvalid.length}`
);

let hasDeficit = false;
for (const [t, q] of Object.entries(TOPIC_QUOTAS)) {
  const got = topicCounts[t] ?? 0;
  if (got !== q) {
    hasDeficit = true;
    console.log(`  ⚠️ Topic "${t}": ${got}/${q} (deficit: ${q - got})`);
  }
}

if (hasDeficit || entries.length !== 2000) {
  throw new Error(
    `Expected exactly 2000 unique non-A1/A2/B1 English B2 entries across 16×125 topics, got ${entries.length}`
  );
}

// Strict Post-Build Quality Verification
const latinRegex = /[A-Za-z]/;
const trailingVowelRegex = /[\u064E\u064F\u0650]$/;
const doubleConsRegex = /([بپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی])\1/;
const tatweelRegex = /ـ/;
const uniqueCheck = new Set();

for (const e of entries) {
  const k = e.w.toLowerCase();
  if (priorSet.has(k)) throw new Error(`Prior A1/A2/B1 overlap detected: ${e.w}`);
  if (uniqueCheck.has(k)) throw new Error(`Duplicate B2 word detected: ${e.w}`);
  uniqueCheck.add(k);
  if (!e.w || !e.p || !e.t || !e.m || !e.pr || !e.ex || !e.exFa) {
    throw new Error(`Incomplete entry for word "${e.w}": ${JSON.stringify(e)}`);
  }
  if (latinRegex.test(e.pr)) {
    throw new Error(`Latin leakage in Persian pronunciation for "${e.w}": "${e.pr}"`);
  }
  if (trailingVowelRegex.test(e.pr)) {
    throw new Error(`Dangling trailing vowel in pronunciation for "${e.w}": "${e.pr}"`);
  }
  if (doubleConsRegex.test(e.pr)) {
    throw new Error(`Doubled Persian consonant in pronunciation for "${e.w}": "${e.pr}"`);
  }
  if (tatweelRegex.test(e.pr)) {
    throw new Error(`Stray tatweel in pronunciation for "${e.w}": "${e.pr}"`);
  }
}

fs.mkdirSync(OUT_DIR, { recursive: true });
const shard = {
  courseId: 'en',
  levelCode: 'b2',
  standard: 'Oxford 5000 · CEFR B2',
  totalWords: entries.length,
  version: 1,
  entries,
};
fs.writeFileSync(OUT_FILE, JSON.stringify(shard), 'utf8');

if (lexiconAdded > 0) {
  // Verify existing curriculum entries were never touched
  if (enLex['headache'] !== 'هِدِیک') {
    throw new Error(`Safety check failed: headache lexicon entry mutated to "${enLex['headache']}"`);
  }
  lexicons.en = enLex;
  fs.writeFileSync(LEXICON_PATH, JSON.stringify(lexicons), 'utf8');
}

const topics = [...new Set(entries.map((e) => e.t))];
console.log(
  `✅ Built ${OUT_FILE}: ${entries.length} unique authentic Oxford 5000 CEFR B2 words across ${topics.length} topics ` +
    `(cumulative EN: ${priorSet.size + entries.length}, size: ${(fs.statSync(OUT_FILE).size / 1024).toFixed(1)} KB, synced +${lexiconAdded} new pronunciations into lexicons.json).`
);
