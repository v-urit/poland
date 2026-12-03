#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { frenchToPersianPron } from './build_fr_a1_vocab.mjs';
import { FR_C2_T01 } from './vocab_data/fr_c2_t01.mjs';
import { FR_C2_T02 } from './vocab_data/fr_c2_t02.mjs';
import { FR_C2_T03 } from './vocab_data/fr_c2_t03.mjs';
import { FR_C2_T04 } from './vocab_data/fr_c2_t04.mjs';
import { FR_C2_T05 } from './vocab_data/fr_c2_t05.mjs';
import { FR_C2_T06 } from './vocab_data/fr_c2_t06.mjs';
import { FR_C2_T07 } from './vocab_data/fr_c2_t07.mjs';
import { FR_C2_T08 } from './vocab_data/fr_c2_t08.mjs';
import { FR_C2_T09 } from './vocab_data/fr_c2_t09.mjs';
import { FR_C2_T10 } from './vocab_data/fr_c2_t10.mjs';
import { FR_C2_T11 } from './vocab_data/fr_c2_t11.mjs';
import { FR_C2_T12 } from './vocab_data/fr_c2_t12.mjs';
import { FR_C2_T13 } from './vocab_data/fr_c2_t13.mjs';
import { FR_C2_T14 } from './vocab_data/fr_c2_t14.mjs';
import { FR_C2_T15 } from './vocab_data/fr_c2_t15.mjs';
import { FR_C2_T16 } from './vocab_data/fr_c2_t16.mjs';
import { FR_C2_T17 } from './vocab_data/fr_c2_t17.mjs';
import { FR_C2_T18 } from './vocab_data/fr_c2_t18.mjs';
import { FR_C2_T19 } from './vocab_data/fr_c2_t19.mjs';
import { FR_C2_T20 } from './vocab_data/fr_c2_t20.mjs';
import { FR_C2_T21 } from './vocab_data/fr_c2_t21.mjs';
import { FR_C2_T22 } from './vocab_data/fr_c2_t22.mjs';
import { FR_C2_T23 } from './vocab_data/fr_c2_t23.mjs';
import { FR_C2_T24 } from './vocab_data/fr_c2_t24.mjs';
import { FR_C2_T25 } from './vocab_data/fr_c2_t25.mjs';
import { FR_C2_T26 } from './vocab_data/fr_c2_t26.mjs';
import { FR_C2_T27 } from './vocab_data/fr_c2_t27.mjs';
import { FR_C2_T28 } from './vocab_data/fr_c2_t28.mjs';
import { FR_C2_T29 } from './vocab_data/fr_c2_t29.mjs';
import { FR_C2_T30 } from './vocab_data/fr_c2_t30.mjs';

const ROOT = process.cwd();
const PREV_FILES = [
  path.join(ROOT, 'flutter_app/assets/vocab/fr/a1.json'),
  path.join(ROOT, 'flutter_app/assets/vocab/fr/a2.json'),
  path.join(ROOT, 'flutter_app/assets/vocab/fr/b1.json'),
  path.join(ROOT, 'flutter_app/assets/vocab/fr/b2.json'),
  path.join(ROOT, 'flutter_app/assets/vocab/fr/c1.json'),
];
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/fr');
const OUT_FILE = path.join(OUT_DIR, 'c2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/fr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c2.json');

const FR_C2_PRON_OVERRIDES = {
  'discontinuité de mohorovičić': 'دیسکُنتینوییتِه دُ مُهُرُویچیچ',
  'a priori': 'آ پریُری',
  'a posteriori': 'آ پُستِریُری',
  'mutatis mutandis': 'موتاتیس موتاندیس',
  'sine qua non': 'سینِه کوا نُن',
  'in extenso': 'این اِکستَنسو',
  'ab initio': 'آب اینیسیو',
  'ad valorem': 'آد والُرِم',
  'sub judice': 'سوب ژودیسِه',
  'ultra vires': 'اولترا ویرِس',
  'pro bono': 'پرو بُنو',
  'de profundis': 'دُ پرُفُندیس',
  'ex cathedra': 'اِکس کاتِدرا',
  'sui generis': 'سویی ژِنِریس',
  'habeas corpus': 'آبِآس کُرپوس',
  'pacta sunt servanda': 'پاکتا سونت سِرواندا',
  'rebus sic stantibus': 'رِبوس سیک ستانتیبوس',
  'lex specialis': 'لِکس سپِسیالیس',
  'jus cogens': 'ژوس کُژَنس',
  'erga omnes': 'اِرگا اُمنِس',
  'non bis in idem': 'نُن بیس این ایدِم',
  'in dubio pro reo': 'این دوبیو پرو رِئو',
  'ceteris paribus': 'سِتِریس پاریبوس',
};

const SPECIAL_TOKEN_PRON = {
  'mohorovičić': 'مُهُرُویچیچ',
  'osint': 'اُزینت',
  'haccp': 'اَش‌آسِسِپِه',
  'nova': 'نُوا',
  'rss': 'اِر-اِس-اِس',
  'low-tech': 'لو-تِک',
  'backcasting': 'بَک‌کَستینگ',
  'kintsugi': 'کینتسوگی',
  'kaiseki': 'کایسِکی',
  'umami': 'اومامی',
  'tahdig': 'تَهدیگ',
  'burn-out': 'بِرن‌آوت',
  'tapering': 'تِیپِرینگ',
  'slackline': 'اسلاک‌لاین',
  'fablabs': 'فَب‌لَب',
  'fablab': 'فَب‌لَب',
  'qubits': 'کیوبیت',
  'qubit': 'کیوبیت',
  'mooks': 'موک',
  'stretching': 'استرِچینگ',
  'borg': 'بُرگ',
  'magnus': 'ماگنوس',
  'illich': 'ایلیچ',
  'stand-up': 'استَندآپ',
  'paddle': 'پَدِل',
  'slow': 'اسلو',
  'food': 'فود',
  'fast': 'فَست',
  'fashion': 'فَشِن',
  'creative': 'کری‌اِیتیو',
  'commons': 'کامِنز',
  'world': 'وُرلد',
  'wide': 'واید',
  'web': 'وِب',
  'dark': 'دارک',
  'patterns': 'پَتِرن',
  'edge': 'اِج',
  'computing': 'کُمپیوتینگ',
  'calm': 'کالم',
  'technology': 'تِکنُلوژی',
  'learning': 'لِرنینگ',
  'analytics': 'آنالیتیکس',
  'open': 'اُپِن',
  'source': 'سورس',
  'blockchain': 'بلُک‌چِین',
  'deepfake': 'دیپ‌فِیک',
  'deepfakes': 'دیپ‌فِیک',
  'podcast': 'پُدکَست',
  'podcasts': 'پُدکَست',
  'streaming': 'استریمینگ',
  'feedback': 'فیدبَک',
  'workflow': 'وُرک‌فلو',
  'design': 'دیزاین',
  'thinking': 'تینکینگ',
  'greenwashing': 'گرین‌واشینگ',
  'fair-play': 'فِرپِلِی',
  'coaching': 'کوچینگ',
  'doping': 'دوپینگ',
  'pacing': 'پِیسینگ',
  'flow': 'فلو',
  'sprint': 'اسپرینت',
  'trail': 'ترِیل',
  'vélo-cargo': 'وِلو-کارگو',
};

function getFrC2Pron(word) {
  const norm = String(word || '').trim().toLowerCase().replace(/’/g, "'");
  if (FR_C2_PRON_OVERRIDES[norm]) return FR_C2_PRON_OVERRIDES[norm];

  const cleaned = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();

  // Check if any token needs a loanword/proper-noun override
  const tokens = cleaned.split(/\s+/);
  const hasSpecial = tokens.some((tok) => {
    const bare = tok.toLowerCase().replace(/^[,']+|[,']+$/g, '');
    return Boolean(SPECIAL_TOKEN_PRON[bare]);
  });

  if (hasSpecial) {
    const parts = tokens.map((tok) => {
      const bare = tok.toLowerCase().replace(/^[,']+|[,']+$/g, '');
      if (SPECIAL_TOKEN_PRON[bare]) return SPECIAL_TOKEN_PRON[bare];
      return frenchToPersianPron(tok);
    });
    return parts
      .join(' ')
      .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
      .replace(/\s+/g, ' ')
      .trim();
  }

  return frenchToPersianPron(cleaned);
}

function cleanTopicTitle(t) {
  return String(t || '').replace(/\s+C2\s*$/i, '').trim();
}

function build() {
  const prevWords = new Set();
  let prevTotalCount = 0;
  for (const file of PREV_FILES) {
    const parsed = JSON.parse(fs.readFileSync(file, 'utf8'));
    prevTotalCount += parsed.entries.length;
    for (const e of parsed.entries) {
      prevWords.add(e.w.trim().toLowerCase());
    }
  }

  const allTopics = [
    FR_C2_T01, FR_C2_T02, FR_C2_T03, FR_C2_T04, FR_C2_T05,
    FR_C2_T06, FR_C2_T07, FR_C2_T08, FR_C2_T09, FR_C2_T10,
    FR_C2_T11, FR_C2_T12, FR_C2_T13, FR_C2_T14, FR_C2_T15,
    FR_C2_T16, FR_C2_T17, FR_C2_T18, FR_C2_T19, FR_C2_T20,
    FR_C2_T21, FR_C2_T22, FR_C2_T23, FR_C2_T24, FR_C2_T25,
    FR_C2_T26, FR_C2_T27, FR_C2_T28, FR_C2_T29, FR_C2_T30,
  ];
  const all = allTopics.flat();

  const seen = new Set();
  const byTopic = new Map();

  const validFrenchRe = /^[A-Za-z0-9À-ɏŒœÆæ’'\-\s,«»:.]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const persianRe = /[\u0600-\u06FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedPrev = {};
  const skippedDup = {};

  for (const row of all) {
    const [rawW, p, rawT, m, ex, exFa] = row;
    const w = String(rawW || '').trim();
    const t = cleanTopicTitle(rawT);
    const key = w.toLowerCase();

    if (!validFrenchRe.test(w) || persianRe.test(w) || persianRe.test(ex)) {
      issues.push(`Invalid French text: w="${w}" (${t})`);
      continue;
    }
    if (prevWords.has(key)) {
      skippedPrev[t] = (skippedPrev[t] || 0) + 1;
      continue;
    }
    if (seen.has(key)) {
      skippedDup[t] = (skippedDup[t] || 0) + 1;
      continue;
    }
    if (!byTopic.has(t)) byTopic.set(t, []);
    const bucket = byTopic.get(t);
    if (bucket.length >= 250) continue;

    seen.add(key);

    const pr = getFrC2Pron(w);
    if (!pr || latinOrDigitRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      issues.push(`Invalid Persian pronunciation for "${w}" (${t}): "${pr}"`);
    }
    if (!p || !m || !ex || !exFa) {
      issues.push(`Missing field for "${w}" (${t})`);
    }
    if (latinOrDigitRe.test(m) || latinOrDigitRe.test(exFa) || latinOrDigitRe.test(p) || latinOrDigitRe.test(t)) {
      issues.push(`Latin/digit leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
    }

    bucket.push({ w, p, t, m, pr, ex, exFa });
  }

  if (issues.length > 0) {
    console.error(`FOUND ${issues.length} VALIDATION ISSUES:`);
    for (const err of issues.slice(0, 50)) console.error('  -', err);
  }

  const topicNames = Array.from(byTopic.keys());
  const topicCounts = {};
  const deficits = [];
  for (const t of topicNames) {
    const count = byTopic.get(t).length;
    topicCounts[t] = count;
    if (count < 250) {
      deficits.push(`${t}: ${count}/250 (need ${250 - count})`);
    }
  }

  if (issues.length > 0 || topicNames.length !== 30 || deficits.length > 0) {
    console.error(`TOPIC COUNT=${topicNames.length} (expected 30)`);
    console.error('TOPIC DEFICITS:', deficits);
    console.error('Topic breakdown:', topicCounts);
    console.error('Skipped (overlap with A1..C1):', skippedPrev);
    console.error('Skipped (internal duplicates):', skippedDup);
    process.exit(1);
  }

  const entries = [];
  for (const t of topicNames) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `fr_c2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 7500) {
    console.error(`EXPECTED 7500 unique FR C2 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'fr',
    level: 'c2',
    standard: 'DALF C2 · FLELex',
    totalWords: entries.length,
    cumulativeWords: prevTotalCount + entries.length,
    topics: topicNames,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  if (fs.existsSync(WEB_DIST_OUT_DIR)) {
    fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');
  }

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique FR C2 words (cumulative ${payload.cumulativeWords}) across ${topicNames.length} topics`
  );
  if (fs.existsSync(WEB_DIST_OUT_FILE)) {
    console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  }
}

build();
