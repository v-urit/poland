#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { arabicToPersianPron, stripArabicHarakat } from './ar_pron.mjs';
import { AR_C1_T01A } from './vocab_data/ar_c1_t01a.mjs';
import { AR_C1_T01B } from './vocab_data/ar_c1_t01b.mjs';
import { AR_C1_T02A } from './vocab_data/ar_c1_t02a.mjs';
import { AR_C1_T02B } from './vocab_data/ar_c1_t02b.mjs';
import { AR_C1_T03A } from './vocab_data/ar_c1_t03a.mjs';
import { AR_C1_T03B } from './vocab_data/ar_c1_t03b.mjs';
import { AR_C1_T04A } from './vocab_data/ar_c1_t04a.mjs';
import { AR_C1_T04B } from './vocab_data/ar_c1_t04b.mjs';
import { AR_C1_T05A } from './vocab_data/ar_c1_t05a.mjs';
import { AR_C1_T05B } from './vocab_data/ar_c1_t05b.mjs';
import { AR_C1_T06A } from './vocab_data/ar_c1_t06a.mjs';
import { AR_C1_T06B } from './vocab_data/ar_c1_t06b.mjs';
import { AR_C1_T07A } from './vocab_data/ar_c1_t07a.mjs';
import { AR_C1_T07B } from './vocab_data/ar_c1_t07b.mjs';
import { AR_C1_T08A } from './vocab_data/ar_c1_t08a.mjs';
import { AR_C1_T08B } from './vocab_data/ar_c1_t08b.mjs';
import { AR_C1_T09A } from './vocab_data/ar_c1_t09a.mjs';
import { AR_C1_T09B } from './vocab_data/ar_c1_t09b.mjs';
import { AR_C1_T10A } from './vocab_data/ar_c1_t10a.mjs';
import { AR_C1_T10B } from './vocab_data/ar_c1_t10b.mjs';
import { AR_C1_T11A } from './vocab_data/ar_c1_t11a.mjs';
import { AR_C1_T11B } from './vocab_data/ar_c1_t11b.mjs';
import { AR_C1_T12A } from './vocab_data/ar_c1_t12a.mjs';
import { AR_C1_T12B } from './vocab_data/ar_c1_t12b.mjs';
import { AR_C1_T13A } from './vocab_data/ar_c1_t13a.mjs';
import { AR_C1_T13B } from './vocab_data/ar_c1_t13b.mjs';
import { AR_C1_T14A } from './vocab_data/ar_c1_t14a.mjs';
import { AR_C1_T14B } from './vocab_data/ar_c1_t14b.mjs';
import { AR_C1_T15A } from './vocab_data/ar_c1_t15a.mjs';
import { AR_C1_T15B } from './vocab_data/ar_c1_t15b.mjs';
import { AR_C1_TOPUP } from './vocab_data/ar_c1_topup.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ar');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json', 'b2.json'].map((f) => path.join(OUT_DIR, f));
const OUT_FILE = path.join(OUT_DIR, 'c1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c1.json');

const TOPIC_PAIRS = [
  [AR_C1_T01A, AR_C1_T01B],
  [AR_C1_T02A, AR_C1_T02B],
  [AR_C1_T03A, AR_C1_T03B],
  [AR_C1_T04A, AR_C1_T04B],
  [AR_C1_T05A, AR_C1_T05B],
  [AR_C1_T06A, AR_C1_T06B],
  [AR_C1_T07A, AR_C1_T07B],
  [AR_C1_T08A, AR_C1_T08B],
  [AR_C1_T09A, AR_C1_T09B],
  [AR_C1_T10A, AR_C1_T10B],
  [AR_C1_T11A, AR_C1_T11B],
  [AR_C1_T12A, AR_C1_T12B],
  [AR_C1_T13A, AR_C1_T13B],
  [AR_C1_T14A, AR_C1_T14B],
  [AR_C1_T15A, AR_C1_T15B],
];

const PER_TOPIC = 200;

function build() {
  const priorEntries = PRIOR_FILES.flatMap((f) => JSON.parse(fs.readFileSync(f, 'utf8')).entries);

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
    const rows = [
      ...(modA.entries ?? modA.items ?? []),
      ...(modB.entries ?? modB.items ?? []),
      ...(AR_C1_TOPUP[t] ?? []),
    ];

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

      const pr = arabicToPersianPron(w);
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

  if (issues.length > 0 || topicOrder.length !== 15 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/3000 | TOPIC COUNT=${topicOrder.length} (expected 15)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ar_c1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ar',
    level: 'c1',
    standard: 'ALPT · CEFR C1',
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
    `Built ${OUT_FILE}: ${entries.length} unique AR C1 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 10).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
