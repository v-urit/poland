#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { ES_B2_PART_1 } from './vocab_data/es_b2_part1.mjs';
import { ES_B2_PART_2 } from './vocab_data/es_b2_part2.mjs';
import { ES_B2_PART_3 } from './vocab_data/es_b2_part3.mjs';
import { ES_B2_PART_4 } from './vocab_data/es_b2_part4.mjs';
import { ES_B2_PART_5 } from './vocab_data/es_b2_part5.mjs';
import { ES_B2_PART_6 } from './vocab_data/es_b2_part6.mjs';
import { ES_B2_PART_7 } from './vocab_data/es_b2_part7.mjs';
import { ES_B2_PART_8 } from './vocab_data/es_b2_part8.mjs';
import { spanishToPersianPron } from './build_es_a1_vocab.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/es');
const OUT_FILE = path.join(OUT_DIR, 'b2.json');

const priorWords = new Set();
for (const lvl of ['a1', 'a2', 'b1']) {
  const data = JSON.parse(fs.readFileSync(path.join(OUT_DIR, `${lvl}.json`), 'utf8'));
  for (const e of data.entries || []) {
    priorWords.add(e.w.trim().toLowerCase());
  }
}

function build() {
  const all = [
    ...ES_B2_PART_1,
    ...ES_B2_PART_2,
    ...ES_B2_PART_3,
    ...ES_B2_PART_4,
    ...ES_B2_PART_5,
    ...ES_B2_PART_6,
    ...ES_B2_PART_7,
    ...ES_B2_PART_8,
  ];
  const seen = new Set();
  const duplicates = [];
  const overlaps = [];
  const entries = [];
  const topicCounts = {};

  for (const row of all) {
    const [w, p, t, m, ex, exFa] = row;
    const key = w.trim().toLowerCase();
    if (priorWords.has(key)) {
      overlaps.push({ w: key, t });
      continue;
    }
    if (seen.has(key)) {
      duplicates.push({ w: key, t });
      continue;
    }
    seen.add(key);

    const pr = spanishToPersianPron(key);
    if (!pr || /[a-zA-Z]/.test(pr) || /(^|\s)[\u064E\u064F\u0650]/.test(pr) || /[\u064E\u064F\u0650]{2}/.test(pr)) {
      throw new Error(`Invalid Persian pronunciation for "${key}": "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      throw new Error(`Missing meaning/example for "${key}"`);
    }

    topicCounts[t] = (topicCounts[t] || 0) + 1;
    entries.push({
      id: `es_b2_${String(entries.length + 1).padStart(4, '0')}`,
      w: key,
      p,
      t,
      m,
      pr,
      ex,
      exFa,
    });
  }

  if (overlaps.length > 0 || duplicates.length > 0) {
    console.error(JSON.stringify({ overlapCount: overlaps.length, dupCount: duplicates.length, overlaps, duplicates, topicCounts }, null, 2));
    process.exit(1);
  }
  const topics = Object.keys(topicCounts);
  if (entries.length !== 2000 || topics.length !== 16 || Object.values(topicCounts).some((c) => c !== 125)) {
    console.error(`EXPECTED 2000 unique ES B2 words across 16x125 topics, got ${entries.length} across ${topics.length} topics`);
    console.error('Topic counts:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'es',
    level: 'b2',
    standard: 'Instituto Cervantes · DELE B2',
    totalWords: entries.length,
    topics,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique ES B2 words across ${topics.length} topics (cumulative ${priorWords.size + entries.length})`);
}

build();
