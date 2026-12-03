#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { stripArabicHarakat } from './build_ar_a1_vocab.mjs';
import { arabicA2ToPersianPron } from './build_ar_a2_vocab.mjs';
import { AR_B1_T01 } from './vocab_data/ar_b1_t01.mjs';
import { AR_B1_T02 } from './vocab_data/ar_b1_t02.mjs';
import { AR_B1_T03 } from './vocab_data/ar_b1_t03.mjs';
import { AR_B1_T04 } from './vocab_data/ar_b1_t04.mjs';
import { AR_B1_T05 } from './vocab_data/ar_b1_t05.mjs';
import { AR_B1_T06 } from './vocab_data/ar_b1_t06.mjs';
import { AR_B1_T07 } from './vocab_data/ar_b1_t07.mjs';
import { AR_B1_T08 } from './vocab_data/ar_b1_t08.mjs';
import { AR_B1_T09 } from './vocab_data/ar_b1_t09.mjs';
import { AR_B1_T10 } from './vocab_data/ar_b1_t10.mjs';
import { AR_B1_T11 } from './vocab_data/ar_b1_t11.mjs';
import { AR_B1_T12 } from './vocab_data/ar_b1_t12.mjs';
import { AR_B1_T13 } from './vocab_data/ar_b1_t13.mjs';
import { AR_B1_T14 } from './vocab_data/ar_b1_t14.mjs';
import { AR_B1_T15 } from './vocab_data/ar_b1_t15.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ar');
const A1_FILE = path.join(OUT_DIR, 'a1.json');
const A2_FILE = path.join(OUT_DIR, 'a2.json');
const OUT_FILE = path.join(OUT_DIR, 'b1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'b1.json');

export const AR_B1_PRON_OVERRIDES = {
  'عَلى قَدَمٍ وَساق': 'عَلا قَدَمِن وَ ساق',
  'بِكُلِّ سُرور': 'بِکُلِّ سُرور',
  'مِنْ حُسْنِ الحَظّ': 'مِن حُسنِ الحَظّ',
  'مِنْ سوءِ الحَظّ': 'مِن سوءِ الحَظّ',
  'بِغَضِّ النَّظَرِ عَنْ': 'بِغَضِّ النَّظَرِ عَن',
  'بِناءً عَلى': 'بِناءَن عَلا',
  'في نِهايةِ المَطاف': 'فی نِهایَتِ المَطاف',
  'خُطْوةً بِخُطْوة': 'خُطوَتَن بِخُطوِه',
  'يَداً بِيَد': 'یَدَن بِیَد',
  'وَجْهاً لِوَجْه': 'وَجهَن لِوَجه',
  'عَلى نِطاقٍ واسِع': 'عَلا نِطاقِن واسِع',
  'عَلى المَدى الطَّويل': 'عَلا المَدَا الطَّویل',
  'عَلى المَدى القَصير': 'عَلا المَدَا القَصیر',
  'بِشَكْلٍ مَلْحوظ': 'بِشَکلِن مَلحوظ',
  'بِصِفةٍ عامّة': 'بِصِفَتِن عامِّه',
  'عَلى وَجْهِ الخُصوص': 'عَلا وَجهِ الخُصوص',
  'في الوَقْتِ نَفْسِهِ': 'فِی الوَقتِ نَفسِهِ',
  'إِلى حَدٍّ كَبير': 'اِلا حَدِّن کَبیر',
  'إِلى حَدٍّ ما': 'اِلا حَدِّن ما',
  'عَلى الأَقَلّ': 'عَلا الاَقَلّ',
  'عَلى الأَكْثَر': 'عَلا الاَکثَر',
  'مِنْ ناحِيةٍ أُخْرى': 'مِن ناحِیَتِن اُخرا',
  'عَلى الرَّغْمِ مِنْ': 'عَلا الرَّغمِ مِن',
  'بِفَضْلِ ذلِكَ': 'بِفَضلِ ذالِکَ',
  'عَلى أَساسِ ذلِكَ': 'عَلا اَساسِ ذالِکَ',
  'في ظِلِّ ذلِكَ': 'فی ظِلِّ ذالِکَ',
  'مِنْ تِلْقاءِ نَفْسِهِ': 'مِن تِلقاءِ نَفسِهِ',
  'بَيْنَ الفَيْنةِ وَالأُخْرى': 'بَینَ الفَینَتِ وَ الاُخرا',
  'في وَقْتٍ قِياسِيّ': 'فی وَقتِن قِیاسِیّ',
  'عَلى حَدٍّ سَواء': 'عَلا حَدِّن سَواء',
  'مِراراً وَتِكْراراً': 'مِرارَن وَ تِکرارَن',
  'لا بُدَّ مِنْ': 'لا بُدَّ مِن',
  'لا يَسَعُني إِلّا': 'لا یَسَعُنی اِلّا',
  'مِنْ دونِ شَكّ': 'مِن دونِ شَکّ',
  'بِكُلِّ تَأْكيد': 'بِکُلِّ تَأکید',
  'في كُلِّ الأَحْوال': 'فی کُلِّ الاَحوال',
  'حَسَبَ الظُّروف': 'حَسَبَ الظُّروف',
  'بِقَدْرِ الإِمْكان': 'بِقَدرِ الاِمکان',
  'عَلى أَتَمِّ اسْتِعْداد': 'عَلا اَتَمِّ استِعداد',
  'مَضى قُدُماً': 'مَضا قُدُمَن',
  'ذو أَهَمِّيّة': 'ذو اَهَمِّیِّه',
  'نادٍ لِلْقِراءة': 'نادِن لِلقِراءِه',
  'راوٍ': 'راوِن',
};

export function arabicB1ToPersianPron(word) {
  const clean = String(word || '').trim();
  if (!clean) return '';
  if (AR_B1_PRON_OVERRIDES[clean]) return AR_B1_PRON_OVERRIDES[clean];

  // Convert explicit construct-state taa marbuta (ةُ / ةِ / ةَ followed by another word) before base conversion
  const prepared = clean
    .replace(/([^َُِاوى\s])ة([َُِ])(?=\s)/g, '$1َت$2')
    .replace(/ة([َُِ])(?=\s)/g, 'ت$1')
    .replace(/([^َُِاوى\s])ةً(?=\s)/g, '$1َتاً')
    .replace(/ةً(?=\s)/g, 'تاً')
    .replace(/([^َُِاوى\s])ةٍ(?=\s)/g, '$1َتٍ')
    .replace(/ةٍ(?=\s)/g, 'تٍ')
    .replace(/(^|\s)عَلى(?=\s)/g, '$1عَلا')
    .replace(/(^|\s)إِلى(?=\s)/g, '$1إِلا');

  return arabicA2ToPersianPron(prepared)
    .replace(/([َُِ]){2,}/g, '$1')
    .replace(/(^|\s)[َُِ]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

const TOPIC_MODULES = [
  AR_B1_T01,
  AR_B1_T02,
  AR_B1_T03,
  AR_B1_T04,
  AR_B1_T05,
  AR_B1_T06,
  AR_B1_T07,
  AR_B1_T08,
  AR_B1_T09,
  AR_B1_T10,
  AR_B1_T11,
  AR_B1_T12,
  AR_B1_T13,
  AR_B1_T14,
  AR_B1_T15,
];

function build() {
  const a1Data = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2Data = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const priorEntries = [...a1Data.entries, ...a2Data.entries];

  const seenExact = new Set(priorEntries.map((e) => e.w));
  const seenBase = new Set(priorEntries.map((e) => stripArabicHarakat(e.w)));

  const topicOrder = TOPIC_MODULES.map((m) => m.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validArabicRe = /^[\u0621-\u0655\u0670\s،؟.\-]+$/;
  const persianOnlyInArabicRe = /[پچژگک\u06CC]/;
  const arabicOnlyInPersianRe = /[كي]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const mod of TOPIC_MODULES) {
    const t = mod.topic;
    const bucket = byTopic.get(t);
    for (const row of mod.entries) {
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
      if (bucket.length >= 100) continue;

      seenExact.add(w);
      seenBase.add(baseKey);

      const pr = arabicB1ToPersianPron(w);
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
    for (const err of issues.slice(0, 60)) console.error('  -', err);
  }

  const deficits = [];
  let totalAccepted = 0;
  for (let i = 0; i < topicOrder.length; i++) {
    const t = topicOrder[i];
    const count = byTopic.get(t).length;
    totalAccepted += count;
    if (count < 100) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/100 (need ${100 - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== 15 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/1500 | TOPIC COUNT=${topicOrder.length} (expected 15)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ar_b1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ar',
    level: 'b1',
    standard: 'ALPT · CEFR B1',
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
    `Built ${OUT_FILE}: ${entries.length} unique AR B1 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 14).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
