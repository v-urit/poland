#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { ES_A2_PART_1 } from './vocab_data/es_a2_part1.mjs';
import { ES_A2_PART_2 } from './vocab_data/es_a2_part2.mjs';
import { spanishToPersianPron } from './build_es_a1_vocab.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/es');
const A1_FILE = path.join(OUT_DIR, 'a1.json');
const OUT_FILE = path.join(OUT_DIR, 'a2.json');

const a1Json = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
const priorWords = new Set((a1Json.entries || []).map((e) => e.w.trim().toLowerCase()));

function build() {
  const all = [...ES_A2_PART_1, ...ES_A2_PART_2];
  const seen = new Set();
  const duplicates = [];
  const overlaps = [];
  const entries = [];
  const topicCounts = {};

  for (const row of all) {
    const [w, p, t, m, ex, exFa] = row;
    const key = w.trim().toLowerCase();
    if (priorWords.has(key)) {
      overlaps.push(key);
      continue;
    }
    if (seen.has(key)) {
      duplicates.push(key);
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
      id: `es_a2_${String(entries.length + 1).padStart(4, '0')}`,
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
    console.error({ overlaps, duplicates });
    process.exit(1);
  }
  if (entries.length !== 800) {
    console.error(`EXPECTED 800 unique ES A2 words, got ${entries.length}`);
    process.exit(1);
  }

  const payload = {
    courseId: 'es',
    level: 'a2',
    standard: 'Instituto Cervantes · DELE A2',
    totalWords: entries.length,
    topics: Object.keys(topicCounts),
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique ES A2 words across ${Object.keys(topicCounts).length} topics (cumulative ${priorWords.size + entries.length})`);
}

build();
