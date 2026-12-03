#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { EN_C1_T01 } from './vocab_data/en_c1_t01.mjs';
import { EN_C1_T02 } from './vocab_data/en_c1_t02.mjs';
import { EN_C1_T03 } from './vocab_data/en_c1_t03.mjs';
import { EN_C1_T04 } from './vocab_data/en_c1_t04.mjs';
import { EN_C1_T05 } from './vocab_data/en_c1_t05.mjs';
import { EN_C1_T06 } from './vocab_data/en_c1_t06.mjs';
import { EN_C1_T07 } from './vocab_data/en_c1_t07.mjs';
import { EN_C1_T08 } from './vocab_data/en_c1_t08.mjs';
import { EN_C1_T09 } from './vocab_data/en_c1_t09.mjs';
import { EN_C1_T10 } from './vocab_data/en_c1_t10.mjs';
import { EN_C1_T11 } from './vocab_data/en_c1_t11.mjs';
import { EN_C1_T12 } from './vocab_data/en_c1_t12.mjs';
import { EN_C1_T13 } from './vocab_data/en_c1_t13.mjs';
import { EN_C1_T14 } from './vocab_data/en_c1_t14.mjs';
import { EN_C1_T15 } from './vocab_data/en_c1_t15.mjs';
import { EN_C1_T16 } from './vocab_data/en_c1_t16.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/a2.json');
const B1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/b1.json');
const B2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/en/b2.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/en');
const OUT_FILE = path.join(OUT_DIR, 'c1.json');
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');

const a1Shard = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
const a2Shard = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
const b1Shard = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));
const b2Shard = JSON.parse(fs.readFileSync(B2_FILE, 'utf8'));

const priorSet = new Set([
  ...a1Shard.entries.map((e) => e.w.trim().toLowerCase()),
  ...a2Shard.entries.map((e) => e.w.trim().toLowerCase()),
  ...b1Shard.entries.map((e) => e.w.trim().toLowerCase()),
  ...b2Shard.entries.map((e) => e.w.trim().toLowerCase()),
]);

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const enLex = lexicons.en || {};

// Curated vocalized Persian pronunciation fixes (eliminates doubled consonants, trailing vowels, & typos)
const PRON_OVERRIDES = {
  intuitionism: 'اِنتوئیشِنِزِم',
  joviality: 'جُوی‌اَلِتی',
  keenness: 'کین‌نِس',
  chauvinism: 'شُوِنِزِم',
  cronyism: 'کرُنی‌اِزِم',
  nouveau: 'نُوُو',
  lobbying: 'لابی‌اینگ',
  maneuvering: 'مَنُورینگ',
  albedo: 'اَلبیدُو',
  avogadro: 'آوُگادرُو',
  dynamo: 'داینَمُو',
  nebula: 'نِبیولا',
  neutrino: 'نیوترینُو',
  failover: 'فِیل‌اُوِر',
  anaphora: 'اَنَفِرا',
  argot: 'آرگُو',
  onomatopoeia: 'انِمَتِپیا',
  portmanteau: 'پُرتمَنتُو',
  biota: 'بایُتا',
  caldera: 'کالدِرا',
  fluvial: 'فلُویِل',
  magma: 'مَگما',
  playa: 'پلایا',
  rainshadow: 'رِینشَدُو',
  taiga: 'تایگا',
  alopecia: 'اَلِپیشا',
  analgesia: 'اَنِلجیژا',
  aorta: 'اِیُرتا',
  aphasia: 'اَفِیژا',
  bradycardia: 'برَدی‌کاردیا',
  carcinoma: 'کارسِنُما',
  cochlea: 'کاکلیا',
  dysplasia: 'دِسپلِیژا',
  dyspnea: 'دِسپنیا',
  glioma: 'گلایُما',
  glycemia: 'گلایسیمیا',
  hematoma: 'هیمِتُما',
  hyperglycemia: 'هایپِرگلایسیمیا',
  hypoglycemia: 'هایپُگلایسیمیا',
  ischemia: 'اِسکیمیا',
  mitochondria: 'مایتِکاندریا',
  sarcoma: 'سارکُما',
  tachycardia: 'تَکی‌کاردیا',
  adagio: 'اَداجیُو',
  alcove: 'اَلکُو',
  allegro: 'اَلِگرُو',
  arpeggio: 'آرپِجیُو',
  cadenza: 'کِدِنزا',
  coda: 'کُدا',
  coloratura: 'کالِرِتورا',
  cupola: 'کیوپِلا',
  diorama: 'دایِرَما',
  falsetto: 'فالسِتُو',
  fortissimo: 'فُرتیسِمُو',
  gazebo: 'گِزیبُو',
  glissando: 'گلِسَندُو',
  intermezzo: 'اِنتِرمِتسُو',
  intaglio: 'اِنتَلیُو',
  loggia: 'لُجا',
  melisma: 'مِلِزما',
  oratorio: 'اُرِتُریُو',
  ostinato: 'استِناتُو',
  pergola: 'پِرگِلا',
  pianissimo: 'پیَنیسِمُو',
  pizzicato: 'پیتسِکاتُو',
  portico: 'پُرتِکُو',
  rococo: 'رُکُکُو',
  rotunda: 'رُتَندا',
  scherzo: 'سکِرتسُو',
  sfumato: 'سفوماتُو',
  solfeggio: 'سالِفِجیُو',
  soprano: 'سِپرانُو',
  staccato: 'ستِکاتُو',
  stilllife: 'ستِل‌لایف',
  tempera: 'تِمپِرا',
  amphora: 'اَمفِرا',
  mythopoeia: 'مِثِپیا',
  edifying: 'اِدِفای‌اینگ',
  ersatz: 'اِرزَتس',
  guileless: 'گایل‌لِس',
  mollifying: 'مالِفای‌اینگ',
  consignee: 'کَنسای‌نی',
  cloying: 'کلُی‌اینگ',
  antediluvian: 'اَنتیدِلُویِن',
  emolument: 'اِمالیومِنت',
};

// 16 balanced CEFR C1 topics × 250 words each = EXACTLY 4,000 authentic words
const TOPIC_MODULES = [
  EN_C1_T01,
  EN_C1_T02,
  EN_C1_T03,
  EN_C1_T04,
  EN_C1_T05,
  EN_C1_T06,
  EN_C1_T07,
  EN_C1_T08,
  EN_C1_T09,
  EN_C1_T10,
  EN_C1_T11,
  EN_C1_T12,
  EN_C1_T13,
  EN_C1_T14,
  EN_C1_T15,
  EN_C1_T16,
];

const TOPIC_QUOTAS = Object.fromEntries(TOPIC_MODULES.map((m) => [m.topic, 250]));

const rawAll = [];
for (const mod of TOPIC_MODULES) {
  for (const row of mod.entries) {
    rawAll.push([row[0], row[1], mod.topic, row[2], row[3], row[4], row[5]]);
  }
}

// Optional top-up modules if present on disk
for (const topupName of [
  'en_c1_topup1.mjs',
  'en_c1_topup2.mjs',
  'en_c1_topup3.mjs',
  'en_c1_topup4.mjs',
  'en_c1_topup5.mjs',
  'en_c1_topup6.mjs',
  'en_c1_topup7.mjs',
  'en_c1_topup8.mjs',
]) {
  const topupPath = path.join(ROOT, 'scripts/vocab_data', topupName);
  if (fs.existsSync(topupPath)) {
    const mod = await import(`./vocab_data/${topupName}`);
    const list = mod.default || Object.values(mod)[0];
    if (Array.isArray(list)) {
      for (const row of list) rawAll.push(row);
    }
  }
}

function normalizePron(wordKey, rawPron) {
  const base = (PRON_OVERRIDES[wordKey] || rawPron || '').trim();
  return base
    .replace(/ـ+/g, '')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .trim();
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
    id: `en_c1_${String(entries.length + 1).padStart(4, '0')}`,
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
  `Prior EN words (A1+A2+B1+B2): ${priorSet.size} | Raw C1 rows: ${rawAll.length} | ` +
    `Clean unique non-A1..B2: ${entries.length} | Skipped prior overlaps: ${skippedPrior.length} | ` +
    `Skipped intra-C1 dups: ${skippedDup.length} | Skipped invalid: ${skippedInvalid.length}`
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
  for (const issue of pronIssues) {
    console.log(`  [${issue.reason}] ${issue.w}: "${issue.pr}"`);
  }
}

if (totalDeficit > 0 || entries.length !== 4000) {
  console.error(`\n⚠️ Total deficit: ${totalDeficit} words (currently ${entries.length}/4000).`);
  process.exit(1);
}

if (pronIssues.length > 0) {
  console.error(`\n❌ Fix all ${pronIssues.length} pronunciation issues before emitting c1.json.`);
  process.exit(1);
}

// Strict Post-Build Verification
const uniqueCheck = new Set();
for (const e of entries) {
  const k = e.w.toLowerCase();
  if (priorSet.has(k)) throw new Error(`Prior A1..B2 overlap detected: ${e.w}`);
  if (uniqueCheck.has(k)) throw new Error(`Duplicate C1 word detected: ${e.w}`);
  uniqueCheck.add(k);
  if (!e.w || !e.p || !e.t || !e.m || !e.pr || !e.ex || !e.exFa) {
    throw new Error(`Incomplete entry for word "${e.w}"`);
  }
}

fs.mkdirSync(OUT_DIR, { recursive: true });
const shard = {
  courseId: 'en',
  levelCode: 'c1',
  standard: 'Cambridge CAE · CEFR C1',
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
  `\n✅ Built ${OUT_FILE}: ${entries.length} unique authentic Cambridge CAE CEFR C1 words across ${topics.length} topics ` +
    `(cumulative EN: ${priorSet.size + entries.length}, size: ${(fs.statSync(OUT_FILE).size / 1024).toFixed(1)} KB, synced +${lexiconAdded} new pronunciations into lexicons.json).`
);
