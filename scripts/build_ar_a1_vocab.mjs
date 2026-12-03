#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { AR_A1_T01, AR_A1_T02 } from './vocab_data/ar_a1_p1.mjs';
import { AR_A1_T03, AR_A1_T04 } from './vocab_data/ar_a1_p2.mjs';
import { AR_A1_T05, AR_A1_T06 } from './vocab_data/ar_a1_p3.mjs';
import { AR_A1_T07, AR_A1_T08 } from './vocab_data/ar_a1_p4.mjs';
import { AR_A1_T09, AR_A1_T10 } from './vocab_data/ar_a1_p5.mjs';
import { AR_A1_T11, AR_A1_T12 } from './vocab_data/ar_a1_p6.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ar');
const OUT_FILE = path.join(OUT_DIR, 'a1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'a1.json');

export const AR_A1_PRON_OVERRIDES = {
  'السَّلامُ عَلَيْكُمْ': 'اَلسَّلامُ عَلَیکُم',
  'وَعَلَيْكُمُ السَّلامُ': 'وَعَلَیکُمُ السَّلام',
  'أَهْلاً وَسَهْلاً': 'اَهلَن وَ سَهلَن',
  'صَباحُ الخَيْر': 'صَباحُ الخَیر',
  'صَباحُ النّور': 'صَباحُ النّور',
  'مَساءُ الخَيْر': 'مَساءُ الخَیر',
  'مَساءُ النّور': 'مَساءُ النّور',
  'تُصْبِحُ عَلى خَيْر': 'تُصبِحُ عَلا خَیر',
  'مَعَ السَّلامة': 'مَعَ السَّلامِه',
  'إِلى اللِّقاء': 'اِلا اللِّقاء',
  'شُكْراً جَزيلاً': 'شُکرَن جَزیلَن',
  'مِنْ فَضْلِكَ': 'مِن فَضلِکَ',
  'مِنْ فَضْلِكِ': 'مِن فَضلِکِ',
  'لَوْ سَمَحْتَ': 'لَو سَمَحتَ',
  'لا بَأْسَ': 'لا بَأسَ',
  'كَيْفَ حالُكَ': 'کَیفَ حالُکَ',
  'كَيْفَ حالُكِ': 'کَیفَ حالُکِ',
  'أَنا بِخَيْر': 'اَنا بِخَیر',
  'الحَمْدُ لِلّهِ': 'اَلحَمدُ لِلّاه',
  'ما اسْمُكَ': 'مَسمُکَ',
  'تَشَرَّفْتُ بِمَعْرِفَتِكَ': 'تَشَرَّفتُ بِمَعرِفَتِکَ',
  'فُرْصةٌ سَعيدةٌ': 'فُرصَتُن سَعیدِه',
  'مِنْ أَيْنَ أَنْتَ': 'مِن اَینَ اَنتَ',
  'بِالتَّأْكيد': 'بِالتَّأکید',
  'لا أَعْرِف': 'لا اَعرِف',
  'بِالهَناءِ وَالشِّفاءِ': 'بِالهَناءِ وَ الشِّفاء',
  'إِنْ شاءَ اللّهُ': 'اِن شاءَ اللّاه',
  'ما شاءَ اللّهُ': 'ما شاءَ اللّاه',
  'لَحْظةً واحِدةً': 'لَحظَتَن واحِدَتَن',
  'اِنْتَظِرْ قَليلاً': 'اِنتَظِر قَلیلَن',
  'بِكُلِّ سُرور': 'بِکُلِّ سُرور',
  'هذا': 'هاذا',
  'هذِهِ': 'هاذِهی',
  'ذلِكَ': 'ذالِکَ',
  'تِلْكَ': 'تِلکَ',
  'هؤُلاءِ': 'هائولاء',
  'أُولئِكَ': 'اولائِکَ',
  'لكِنْ': 'لاکِن',
  'مِئة': 'مِئِه',
  'ثانٍ': 'ثانِن',
  'اِبْنُ العَمّ': 'اِبنُ العَمّ',
  'عيدُ ميلاد': 'عیدُ میلاد',
  'غُرْفةُ النَّوْم': 'غُرفَتُ النَّوم',
  'غُرْفةُ الجُلوس': 'غُرفَتُ الجُلوس',
  'حَديقةُ البَيْت': 'حَدیقَتُ البَیت',
  'فُرْشاةُ أَسْنان': 'فُرشاتُ اَسنان',
  'قائِمةُ الطَّعام': 'قائِمَتُ الطَّعام',
  'سَيّارةُ أُجْرة': 'سَیّارَتُ اُجرِه',
  'جَوازُ سَفَر': 'جَوازُ سَفَر',
  'حَقيبةُ سَفَر': 'حَقیبَتُ سَفَر',
  'إِشارةُ المُرور': 'اِشارَتُ المُرور',
  'قَلَمُ رَصاص': 'قَلَمُ رَصاص',
  'بَريد إِليكْترونِيّ': 'بَرید اِلِکترونِیّ',
  'ساعةُ يَد': 'ساعَتُ یَد',
  'بِطاقةٌ مَصْرِفِيّة': 'بِطاقَتُن مَصرِفِیِّه',
  'كُرةُ القَدَم': 'کُرَتُ القَدَم',
};

export function stripArabicHarakat(s) {
  return String(s || '')
    .replace(/[\u064B-\u065F\u0670]/g, '')
    .replace(/[أإآ]/g, 'ا')
    .replace(/ة/g, 'ه')
    .replace(/ى/g, 'ي')
    .trim();
}

function convertArabicTokenToPersianPron(tok) {
  const clean = String(tok || '').trim();
  if (!clean) return '';
  if (AR_A1_PRON_OVERRIDES[clean]) return AR_A1_PRON_OVERRIDES[clean];

  let s = clean;

  // Handle tanwin endings cleanly before stripping sukun
  s = s.replace(/ةً$/u, 'تَن');
  s = s.replace(/ةٌ$/u, 'تُن');
  s = s.replace(/ةٍ$/u, 'تِن');
  s = s.replace(/اً$/u, 'َن');
  s = s.replace(/ً$/u, 'َن');
  s = s.replace(/ٌ$/u, 'ُن');
  s = s.replace(/ٍ$/u, 'ِن');

  // Construct-state taa marbuta followed by short vowel (e.g., غُرْفةُ -> غُرفَتُ)
  s = s.replace(/ة([\u064E\u064F\u0650])/gu, 'ت$1');
  // Pausal taa marbuta at end of word -> Persian ه with soft e sound if preceded by consonant/fatha
  s = s.replace(/ة$/u, 'ِه');

  // Alif maqsura at end -> alif
  s = s.replace(/ى$/u, 'ا');

  // Remove sukun (ْ) and superscript alif
  s = s.replace(/\u0652/g, '');

  // Leading hamza-alif forms -> Persian alef with vowel
  s = s.replace(/^أ/u, 'ا');
  s = s.replace(/^إ/u, 'ا');
  // Leading ال -> اَل (if no vowel after ا)
  s = s.replace(/^ال(?![\u064E\u064F\u0650])/u, 'اَل');

  // Arabic letter forms -> Persian letter forms
  s = s
    .replace(/ك/g, 'ک')
    .replace(/ي/g, 'ی')
    .replace(/ى/g, 'ا')
    .replace(/ة/g, 'ه');

  // Normalize fatha before final ِه -> just ِه (avoid stacked diacritics)
  s = s.replace(/([\u064E\u064F\u0650])([\u064E\u064F\u0650]+)/g, '$2');
  // Prevent shadda + stacked vowels
  s = s.replace(/\u0651([\u064E\u064F\u0650])[\u064E\u064F\u0650]+/g, '\u0651$1');
  // Fix ِه after long vowel ا (e.g., حياة -> حَیاتِه / مِمْحاة -> مِمحات or مِمحاه)
  s = s.replace(/اِه$/u, 'اه');
  // Avoid vowel directly on ا in middle of word (e.g., اَن after long vowel)
  s = s.replace(/([\u064E\u064F\u0650]){2,}/g, '$1');
  s = s.replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1');

  return s.trim();
}

export function arabicA1ToPersianPron(word) {
  const clean = String(word || '').trim();
  if (!clean) return '';
  if (AR_A1_PRON_OVERRIDES[clean]) return AR_A1_PRON_OVERRIDES[clean];

  const parts = clean.split(/\s+/);
  const mapped = parts.map((p) => convertArabicTokenToPersianPron(p));
  return mapped
    .filter(Boolean)
    .join(' ')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

const TOPIC_MODULES = [
  AR_A1_T01,
  AR_A1_T02,
  AR_A1_T03,
  AR_A1_T04,
  AR_A1_T05,
  AR_A1_T06,
  AR_A1_T07,
  AR_A1_T08,
  AR_A1_T09,
  AR_A1_T10,
  AR_A1_T11,
  AR_A1_T12,
];

function build() {
  const topicOrder = TOPIC_MODULES.map((m) => m.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));
  const seenExact = new Set();
  const seenBase = new Set();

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

      if (!validArabicRe.test(w) || persianOnlyInArabicRe.test(w) || persianOnlyInArabicRe.test(ex) || latinOrDigitRe.test(w) || latinOrDigitRe.test(ex)) {
        issues.push(`Invalid Arabic script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }
      if (seenExact.has(w) || seenBase.has(baseKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= 50) continue;

      seenExact.add(w);
      seenBase.add(baseKey);

      const pr = arabicA1ToPersianPron(w);
      if (!pr || latinOrDigitRe.test(pr) || arabicOnlyInPersianRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
        issues.push(`Invalid Persian pron for "${w}" (${t}): "${pr}"`);
      }
      if (!p || !m || !ex || !exFa) {
        issues.push(`Missing field for "${w}" (${t})`);
      }
      if (latinOrDigitRe.test(m) || latinOrDigitRe.test(exFa) || latinOrDigitRe.test(p) || latinOrDigitRe.test(t)) {
        issues.push(`Latin/digit leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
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
    if (count < 50) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/50 (need ${50 - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== 12 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/600 | TOPIC COUNT=${topicOrder.length} (expected 12)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ar_a1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ar',
    level: 'a1',
    standard: 'ALPT · CEFR A1',
    totalWords: entries.length,
    cumulativeWords: entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique AR A1 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 14).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
