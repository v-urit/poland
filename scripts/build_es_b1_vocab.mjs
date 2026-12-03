#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { ES_B1_PART_1 } from './vocab_data/es_b1_part1.mjs';
import { ES_B1_PART_2 } from './vocab_data/es_b1_part2.mjs';
import { ES_B1_PART_3 } from './vocab_data/es_b1_part3.mjs';
import { ES_B1_PART_4 } from './vocab_data/es_b1_part4.mjs';
import { ES_B1_PART_5 } from './vocab_data/es_b1_part5.mjs';
import { spanishToPersianPron } from './build_es_a1_vocab.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/es');
const OUT_FILE = path.join(OUT_DIR, 'b1.json');

const priorWords = new Set();
for (const lvl of ['a1', 'a2']) {
  const data = JSON.parse(fs.readFileSync(path.join(OUT_DIR, `${lvl}.json`), 'utf8'));
  for (const e of data.entries || []) {
    priorWords.add(e.w.trim().toLowerCase());
  }
}

function build() {
  const all = [
    ...ES_B1_PART_1,
    ...ES_B1_PART_2,
    ...ES_B1_PART_3,
    ...ES_B1_PART_4,
    ...ES_B1_PART_5,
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
    if (!pr || /[a-zA-Z]/.test(pr)) {
      throw new Error(`Invalid Persian pronunciation for "${key}": "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      throw new Error(`Missing meaning/example for "${key}"`);
    }

    topicCounts[t] = (topicCounts[t] || 0) + 1;
    entries.push({
      id: `es_b1_${String(entries.length + 1).padStart(4, '0')}`,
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
    console.error(JSON.stringify({ overlapCount: overlaps.length, dupCount: duplicates.length, overlaps, duplicates }, null, 2));
    process.exit(1);
  }
  if (entries.length !== 1500) {
    console.error(`EXPECTED 1500 unique ES B1 words, got ${entries.length}`);
    console.error('Topic counts:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'es',
    level: 'b1',
    standard: 'Instituto Cervantes · DELE B1',
    totalWords: entries.length,
    topics: Object.keys(topicCounts),
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique ES B1 words across ${Object.keys(topicCounts).length} topics (cumulative ${priorWords.size + entries.length})`);
}

build();
