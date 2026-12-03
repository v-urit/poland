#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { stripArabicHarakat } from './build_ar_a1_vocab.mjs';
import { arabicB1ToPersianPron } from './build_ar_b1_vocab.mjs';
import { AR_B2_T01A } from './vocab_data/ar_b2_t01a.mjs';
import { AR_B2_T01B } from './vocab_data/ar_b2_t01b.mjs';
import { AR_B2_T02A } from './vocab_data/ar_b2_t02a.mjs';
import { AR_B2_T02B } from './vocab_data/ar_b2_t02b.mjs';
import { AR_B2_T03A } from './vocab_data/ar_b2_t03a.mjs';
import { AR_B2_T03B } from './vocab_data/ar_b2_t03b.mjs';
import { AR_B2_T04A } from './vocab_data/ar_b2_t04a.mjs';
import { AR_B2_T04B } from './vocab_data/ar_b2_t04b.mjs';
import { AR_B2_T05A } from './vocab_data/ar_b2_t05a.mjs';
import { AR_B2_T05B } from './vocab_data/ar_b2_t05b.mjs';
import { AR_B2_T06A } from './vocab_data/ar_b2_t06a.mjs';
import { AR_B2_T06B } from './vocab_data/ar_b2_t06b.mjs';
import { AR_B2_T07A } from './vocab_data/ar_b2_t07a.mjs';
import { AR_B2_T07B } from './vocab_data/ar_b2_t07b.mjs';
import { AR_B2_T08A } from './vocab_data/ar_b2_t08a.mjs';
import { AR_B2_T08B } from './vocab_data/ar_b2_t08b.mjs';
import { AR_B2_T09A } from './vocab_data/ar_b2_t09a.mjs';
import { AR_B2_T09B } from './vocab_data/ar_b2_t09b.mjs';
import { AR_B2_T10A } from './vocab_data/ar_b2_t10a.mjs';
import { AR_B2_T10B } from './vocab_data/ar_b2_t10b.mjs';
import { AR_B2_T11A } from './vocab_data/ar_b2_t11a.mjs';
import { AR_B2_T11B } from './vocab_data/ar_b2_t11b.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ar');
const A1_FILE = path.join(OUT_DIR, 'a1.json');
const A2_FILE = path.join(OUT_DIR, 'a2.json');
const B1_FILE = path.join(OUT_DIR, 'b1.json');
const OUT_FILE = path.join(OUT_DIR, 'b2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'b2.json');

export const AR_B2_PRON_OVERRIDES = {
  'نَظَراً لِذلِكَ': 'نَظَرَن لِذالِکَ',
  'تَبَعاً لِذلِكَ': 'تَبَعَن لِذالِکَ',
  'وَفْقاً لِذلِكَ': 'وَفقَن لِذالِکَ',
  'مُقارَنةً بِذلِكَ': 'مُقارَنَتَن بِذالِکَ',
  'فَضْلاً عَنْ ذلِكَ': 'فَضلَن عَن ذالِکَ',
  'عِلاوةً عَلى ذلِكَ': 'عِلاوَتَن عَلا ذالِکَ',
  'عَلى ضَوْءِ ذلِكَ': 'عَلا ضَوءِ ذالِکَ',
  'عَلى غِرارِ ذلِكَ': 'عَلا غِرارِ ذالِکَ',
  'تَسَامٍ نَفْسِيّ': 'تَسامِن نَفسِیّ',
  'نَقْد ذاتِيّ قاسٍ': 'نَقد ذاتِیّ قاسِن',
  'أَراضٍ رَطْبة': 'اَراضِن رَطبِه',
  'مُدَّعٍ عامّ': 'مُدَّعِن عامّ',
  'ذَوُو الِاحْتِياجاتِ الخاصّة': 'ذَوُوالاحتِیاجاتِ الخاصِّه',
  'لِسوءِ الحَظّ': 'لِسوءِ الحَظّ',
  'لِحُسْنِ الحَظّ': 'لِحُسنِ الحَظّ',
  'عَلى أَيّةِ حال': 'عَلا اَیَّتِ حال',
  'عَلى وَشْكِ أَنْ': 'عَلا وَشکِ اَن',
  'بِما لا يَدَعُ مَجالاً لِلشَّكّ': 'بِما لا یَدَعُ مَجالَن لِلشَّکّ',
  'عَلى وَجْهِ التَّحْديد': 'عَلا وَجهِ التَّحدید',
  'عَلى وَجْهِ التَّقْريب': 'عَلا وَجهِ التَّقریب',
  'عَلى أَكمَلِ وَجْه': 'عَلا اَکمَلِ وَجه',
  'بِغَضِّ النَّظَرِ عَنْ': 'بِغَضِّ النَّظَرِ عَن',
  'خَطّ أَحْمَر': 'خَطّ اَحمَر',
  'سِلاح ذو حَدَّيْن': 'سِلاح ذو حَدَّین',
};

export function arabicB2ToPersianPron(word) {
  const clean = String(word || '').trim();
  if (!clean) return '';
  if (AR_B2_PRON_OVERRIDES[clean]) return AR_B2_PRON_OVERRIDES[clean];

  const prepared = clean
    .replace(/ذلِكَ/g, 'ذالِكَ')
    .replace(/هذه/g, 'هاذِهِ')
    .replace(/هذا/g, 'هاذا')
    .replace(/(^|\s)إِلى(?=\s|$)/g, '$1إِلا')
    .replace(/(^|\s)عَلى(?=\s|$)/g, '$1عَلا');

  return arabicB1ToPersianPron(prepared)
    .replace(/([َُِ]){2,}/g, '$1')
    .replace(/(^|\s)[َُِ]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

const TOPIC_PAIRS = [
  [AR_B2_T01A, AR_B2_T01B],
  [AR_B2_T02A, AR_B2_T02B],
  [AR_B2_T03A, AR_B2_T03B],
  [AR_B2_T04A, AR_B2_T04B],
  [AR_B2_T05A, AR_B2_T05B],
  [AR_B2_T06A, AR_B2_T06B],
  [AR_B2_T07A, AR_B2_T07B],
  [AR_B2_T08A, AR_B2_T08B],
  [AR_B2_T09A, AR_B2_T09B],
  [AR_B2_T10A, AR_B2_T10B],
  [AR_B2_T11A, AR_B2_T11B],
];

const PER_TOPIC = 200;

function build() {
  const a1Data = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2Data = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const b1Data = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));
  const priorEntries = [...a1Data.entries, ...a2Data.entries, ...b1Data.entries];

  const seenExact = new Set(priorEntries.map((e) => e.w));
  const seenBase = new Set(priorEntries.map((e) => stripArabicHarakat(e.w)));

  const topicOrder = TOPIC_PAIRS.map(([a]) => a.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validArabicRe = /^[\u0621-\u063F\u0641-\u0655\u0670\s،؟.\-]+$/;
  const persianOnlyInArabicRe = /[پچژگک\u06CC]/;
  const arabicOnlyInPersianRe = /[كي]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const [modA, modB] of TOPIC_PAIRS) {
    const t = modA.topic;
    if (modB.topic !== t) {
      issues.push(`Topic mismatch: "${modA.topic}" vs "${modB.topic}"`);
    }
    const bucket = byTopic.get(t);
    const rows = [...(modA.entries ?? modA.items ?? []), ...(modB.entries ?? modB.items ?? [])];

    for (const row of rows) {
      const [rawW, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const baseKey = stripArabicHarakat(w);

      if (
        !validArabicRe.test(w) ||
        persianOnlyInArabicRe.test(w) ||
        persianOnlyInArabicRe.test(ex) ||
        latinOrDigitRe.test(w) ||
        latinOrDigitRe.test(ex)
      ) {
        issues.push(`Invalid Arabic script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }
      if (seenExact.has(w) || seenBase.has(baseKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= PER_TOPIC) continue;

      seenExact.add(w);
      seenBase.add(baseKey);

      const pr = arabicB2ToPersianPron(w);
      if (
        !pr ||
        latinOrDigitRe.test(pr) ||
        arabicOnlyInPersianRe.test(pr) ||
        leadingDiacRe.test(pr) ||
        stackedDiacRe.test(pr)
      ) {
        issues.push(`Invalid Persian pron for "${w}" (${t}): "${pr}"`);
      }
      if (!p || !m || !ex || !exFa) {
        issues.push(`Missing field for "${w}" (${t})`);
      }
      if (
        latinOrDigitRe.test(m) ||
        latinOrDigitRe.test(exFa) ||
        latinOrDigitRe.test(p) ||
        latinOrDigitRe.test(t) ||
        arabicOnlyInPersianRe.test(m) ||
        arabicOnlyInPersianRe.test(exFa)
      ) {
        issues.push(`Leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
      }

      bucket.push({ w, p, t, m, pr, ex, exFa });
    }
  }

  if (issues.length > 0) {
    console.error(`FOUND ${issues.length} VALIDATION ISSUES:`);
    for (const err of issues.slice(0, 80)) console.error('  -', err);
  }

  const deficits = [];
  let totalAccepted = 0;
  for (let i = 0; i < topicOrder.length; i++) {
    const t = topicOrder[i];
    const count = byTopic.get(t).length;
    totalAccepted += count;
    if (count < PER_TOPIC) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/${PER_TOPIC} (need ${PER_TOPIC - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== 11 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/2200 | TOPIC COUNT=${topicOrder.length} (expected 11)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ar_b2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ar',
    level: 'b2',
    standard: 'ALPT · CEFR B2',
    totalWords: entries.length,
    cumulativeWords: priorEntries.length + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique AR B2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 14).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
