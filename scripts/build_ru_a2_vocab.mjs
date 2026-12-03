#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { normalizeRussianKey, russianToPersianPron } from './ru_pron.mjs';
import { RU_A2_P01 } from './vocab_data/ru_a2_p01.mjs';
import { RU_A2_P02 } from './vocab_data/ru_a2_p02.mjs';
import { RU_A2_P03 } from './vocab_data/ru_a2_p03.mjs';
import { RU_A2_P04 } from './vocab_data/ru_a2_p04.mjs';
import { RU_A2_P05 } from './vocab_data/ru_a2_p05.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ru');
const PRIOR_FILES = ['a1.json'].map((f) => path.join(OUT_DIR, f));
const OUT_FILE = path.join(OUT_DIR, 'a2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'a2.json');

const TOPIC_BLOCKS = [
  ...RU_A2_P01,
  ...RU_A2_P02,
  ...RU_A2_P03,
  ...RU_A2_P04,
  ...RU_A2_P05,
];

const PER_TOPIC = 50;

function build() {
  const priorEntries = PRIOR_FILES.flatMap((f) => JSON.parse(fs.readFileSync(f, 'utf8')).entries);
  const seenExact = new Set(priorEntries.map((e) => e.w));
  const seenNorm = new Set(priorEntries.map((e) => normalizeRussianKey(e.w)));

  const topicOrder = TOPIC_BLOCKS.map((b) => b.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validRussianRe = /^[\u0400-\u04FF\s\-.,!?;:«»"()—–]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const cyrillicRe = /[\u0400-\u04FF]/;
  const arabicOnlyInPersianRe = /[كي]/;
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

      if (!validRussianRe.test(w) || !cyrillicRe.test(w) || !validRussianRe.test(ex) || latinOrDigitRe.test(w) || latinOrDigitRe.test(ex)) {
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
        cyrillicRe.test(m) ||
        cyrillicRe.test(exFa) ||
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

  if (issues.length > 0 || topicOrder.length !== 10 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/500 | TOPIC COUNT=${topicOrder.length} (expected 10)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ru_a2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ru',
    level: 'a2',
    standard: 'ТРКИ ТБУ · CEFR A2',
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
    `Built ${OUT_FILE}: ${entries.length} unique RU A2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Sample pronunciations:', entries.slice(0, 10).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
