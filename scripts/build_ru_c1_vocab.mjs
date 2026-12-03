#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { normalizeRussianKey, russianToPersianPron } from './ru_pron.mjs';

import { RU_C1_T01A } from './vocab_data/ru_c1_t01a.mjs';
import { RU_C1_T01B } from './vocab_data/ru_c1_t01b.mjs';
import { RU_C1_T02A } from './vocab_data/ru_c1_t02a.mjs';
import { RU_C1_T02B } from './vocab_data/ru_c1_t02b.mjs';
import { RU_C1_T03A } from './vocab_data/ru_c1_t03a.mjs';
import { RU_C1_T03B } from './vocab_data/ru_c1_t03b.mjs';
import { RU_C1_T04A } from './vocab_data/ru_c1_t04a.mjs';
import { RU_C1_T04B } from './vocab_data/ru_c1_t04b.mjs';
import { RU_C1_T05A } from './vocab_data/ru_c1_t05a.mjs';
import { RU_C1_T05B } from './vocab_data/ru_c1_t05b.mjs';
import { RU_C1_T06A } from './vocab_data/ru_c1_t06a.mjs';
import { RU_C1_T06B } from './vocab_data/ru_c1_t06b.mjs';
import { RU_C1_T07A } from './vocab_data/ru_c1_t07a.mjs';
import { RU_C1_T07B } from './vocab_data/ru_c1_t07b.mjs';
import { RU_C1_T08A } from './vocab_data/ru_c1_t08a.mjs';
import { RU_C1_T08B } from './vocab_data/ru_c1_t08b.mjs';
import { RU_C1_T09A } from './vocab_data/ru_c1_t09a.mjs';
import { RU_C1_T09B } from './vocab_data/ru_c1_t09b.mjs';
import { RU_C1_T10A } from './vocab_data/ru_c1_t10a.mjs';
import { RU_C1_T10B } from './vocab_data/ru_c1_t10b.mjs';
import { RU_C1_T11A } from './vocab_data/ru_c1_t11a.mjs';
import { RU_C1_T11B } from './vocab_data/ru_c1_t11b.mjs';
import { RU_C1_T12A } from './vocab_data/ru_c1_t12a.mjs';
import { RU_C1_T12B } from './vocab_data/ru_c1_t12b.mjs';
import { RU_C1_T13A } from './vocab_data/ru_c1_t13a.mjs';
import { RU_C1_T13B } from './vocab_data/ru_c1_t13b.mjs';
import { RU_C1_T14A } from './vocab_data/ru_c1_t14a.mjs';
import { RU_C1_T14B } from './vocab_data/ru_c1_t14b.mjs';
import { RU_C1_T15A } from './vocab_data/ru_c1_t15a.mjs';
import { RU_C1_T15B } from './vocab_data/ru_c1_t15b.mjs';
import { RU_C1_T16A } from './vocab_data/ru_c1_t16a.mjs';
import { RU_C1_T16B } from './vocab_data/ru_c1_t16b.mjs';
import { RU_C1_T17A } from './vocab_data/ru_c1_t17a.mjs';
import { RU_C1_T17B } from './vocab_data/ru_c1_t17b.mjs';
import { RU_C1_T18A } from './vocab_data/ru_c1_t18a.mjs';
import { RU_C1_T18B } from './vocab_data/ru_c1_t18b.mjs';
import { RU_C1_T19A } from './vocab_data/ru_c1_t19a.mjs';
import { RU_C1_T19B } from './vocab_data/ru_c1_t19b.mjs';
import { RU_C1_T20A } from './vocab_data/ru_c1_t20a.mjs';
import { RU_C1_T20B } from './vocab_data/ru_c1_t20b.mjs';
import { RU_C1_T21A } from './vocab_data/ru_c1_t21a.mjs';
import { RU_C1_T21B } from './vocab_data/ru_c1_t21b.mjs';
import { RU_C1_T22A } from './vocab_data/ru_c1_t22a.mjs';
import { RU_C1_T22B } from './vocab_data/ru_c1_t22b.mjs';
import { RU_C1_T23A } from './vocab_data/ru_c1_t23a.mjs';
import { RU_C1_T23B } from './vocab_data/ru_c1_t23b.mjs';
import { RU_C1_T24A } from './vocab_data/ru_c1_t24a.mjs';
import { RU_C1_T24B } from './vocab_data/ru_c1_t24b.mjs';
import { RU_C1_T25A } from './vocab_data/ru_c1_t25a.mjs';
import { RU_C1_T25B } from './vocab_data/ru_c1_t25b.mjs';
import { RU_C1_T26A } from './vocab_data/ru_c1_t26a.mjs';
import { RU_C1_T26B } from './vocab_data/ru_c1_t26b.mjs';
import { RU_C1_T27A } from './vocab_data/ru_c1_t27a.mjs';
import { RU_C1_T27B } from './vocab_data/ru_c1_t27b.mjs';
import { RU_C1_T28A } from './vocab_data/ru_c1_t28a.mjs';
import { RU_C1_T28B } from './vocab_data/ru_c1_t28b.mjs';
import { RU_C1_T29A } from './vocab_data/ru_c1_t29a.mjs';
import { RU_C1_T29B } from './vocab_data/ru_c1_t29b.mjs';
import { RU_C1_T30A } from './vocab_data/ru_c1_t30a.mjs';
import { RU_C1_T30B } from './vocab_data/ru_c1_t30b.mjs';
import { RU_C1_TOPUP_1 } from './vocab_data/ru_c1_topup_1.mjs';
import { RU_C1_TOPUP_2 } from './vocab_data/ru_c1_topup_2.mjs';
import { RU_C1_TOPUP_3 } from './vocab_data/ru_c1_topup_3.mjs';
import { RU_C1_TOPUP_4 } from './vocab_data/ru_c1_topup_4.mjs';
import { RU_C1_TOPUP_5 } from './vocab_data/ru_c1_topup_5.mjs';
import { RU_C1_TOPUP_6 } from './vocab_data/ru_c1_topup_6.mjs';

const TOPUPS = {};
for (const src of [RU_C1_TOPUP_1, RU_C1_TOPUP_2, RU_C1_TOPUP_3, RU_C1_TOPUP_4, RU_C1_TOPUP_5, RU_C1_TOPUP_6]) {
  for (const [topic, rows] of Object.entries(src)) {
    TOPUPS[topic] = [...(TOPUPS[topic] || []), ...rows];
  }
}

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ru');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json', 'b2.json'].map((f) => path.join(OUT_DIR, f));
const OUT_FILE = path.join(OUT_DIR, 'c1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c1.json');

function mergeTopic(a, b) {
  if (a.topic !== b.topic) {
    throw new Error(`Topic mismatch: "${a.topic}" !== "${b.topic}"`);
  }
  const extra = TOPUPS[a.topic] || [];
  return {
    topic: a.topic,
    entries: [...a.entries, ...b.entries, ...extra],
  };
}

const TOPIC_BLOCKS = [
  mergeTopic(RU_C1_T01A, RU_C1_T01B),
  mergeTopic(RU_C1_T02A, RU_C1_T02B),
  mergeTopic(RU_C1_T03A, RU_C1_T03B),
  mergeTopic(RU_C1_T04A, RU_C1_T04B),
  mergeTopic(RU_C1_T05A, RU_C1_T05B),
  mergeTopic(RU_C1_T06A, RU_C1_T06B),
  mergeTopic(RU_C1_T07A, RU_C1_T07B),
  mergeTopic(RU_C1_T08A, RU_C1_T08B),
  mergeTopic(RU_C1_T09A, RU_C1_T09B),
  mergeTopic(RU_C1_T10A, RU_C1_T10B),
  mergeTopic(RU_C1_T11A, RU_C1_T11B),
  mergeTopic(RU_C1_T12A, RU_C1_T12B),
  mergeTopic(RU_C1_T13A, RU_C1_T13B),
  mergeTopic(RU_C1_T14A, RU_C1_T14B),
  mergeTopic(RU_C1_T15A, RU_C1_T15B),
  mergeTopic(RU_C1_T16A, RU_C1_T16B),
  mergeTopic(RU_C1_T17A, RU_C1_T17B),
  mergeTopic(RU_C1_T18A, RU_C1_T18B),
  mergeTopic(RU_C1_T19A, RU_C1_T19B),
  mergeTopic(RU_C1_T20A, RU_C1_T20B),
  mergeTopic(RU_C1_T21A, RU_C1_T21B),
  mergeTopic(RU_C1_T22A, RU_C1_T22B),
  mergeTopic(RU_C1_T23A, RU_C1_T23B),
  mergeTopic(RU_C1_T24A, RU_C1_T24B),
  mergeTopic(RU_C1_T25A, RU_C1_T25B),
  mergeTopic(RU_C1_T26A, RU_C1_T26B),
  mergeTopic(RU_C1_T27A, RU_C1_T27B),
  mergeTopic(RU_C1_T28A, RU_C1_T28B),
  mergeTopic(RU_C1_T29A, RU_C1_T29B),
  mergeTopic(RU_C1_T30A, RU_C1_T30B),
];

const PER_TOPIC = 200;
const EXPECTED_TOPICS = 30;

function build() {
  const priorEntries = PRIOR_FILES.flatMap((f) => JSON.parse(fs.readFileSync(f, 'utf8')).entries);
  const seenExact = new Set(priorEntries.map((e) => e.w));
  const seenNorm = new Set(priorEntries.map((e) => normalizeRussianKey(e.w)));

  const topicOrder = TOPIC_BLOCKS.map((b) => b.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validRussianRe = /^[\u0400-\u04FF\s\-.,!?;:«»"()—–]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const cyrillicRe = /[\u0400-\u04FF]/;
  const nonPersianCharRe = /[\u0643\u064A\u06C1\u06C0\u06D2\u06BE]/;
  const combiningStressRe = /\u0301/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const block of TOPIC_BLOCKS) {
    const t = block.topic;
    const bucket = byTopic.get(t);

    for (const row of block.entries) {
      const [rawW, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const normKey = normalizeRussianKey(w);

      if (
        !validRussianRe.test(w) ||
        !cyrillicRe.test(w) ||
        !validRussianRe.test(ex) ||
        latinOrDigitRe.test(w) ||
        latinOrDigitRe.test(ex) ||
        combiningStressRe.test(w) ||
        combiningStressRe.test(ex)
      ) {
        issues.push(`Invalid Russian script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }
      if (seenExact.has(w) || seenNorm.has(normKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= PER_TOPIC) continue;

      seenExact.add(w);
      seenNorm.add(normKey);

      const pr = russianToPersianPron(w);
      if (
        !pr ||
        latinOrDigitRe.test(pr) ||
        cyrillicRe.test(pr) ||
        nonPersianCharRe.test(pr) ||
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
        cyrillicRe.test(m) ||
        cyrillicRe.test(exFa) ||
        nonPersianCharRe.test(p) ||
        nonPersianCharRe.test(m) ||
        nonPersianCharRe.test(exFa) ||
        nonPersianCharRe.test(t)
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

  if (issues.length > 0 || topicOrder.length !== EXPECTED_TOPICS || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/${PER_TOPIC * EXPECTED_TOPICS} | TOPIC COUNT=${topicOrder.length} (expected ${EXPECTED_TOPICS})`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ru_c1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ru',
    level: 'c1',
    standard: 'ТРКИ-III · CEFR C1',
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
    `Built ${OUT_FILE}: ${entries.length} unique RU C1 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Sample pronunciations:', entries.slice(0, 10).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
