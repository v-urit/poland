#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { ES_C2_T01 } from './vocab_data/es_c2_t01.mjs';
import { ES_C2_T02 } from './vocab_data/es_c2_t02.mjs';
import { ES_C2_T03 } from './vocab_data/es_c2_t03.mjs';
import { ES_C2_T04 } from './vocab_data/es_c2_t04.mjs';
import { ES_C2_T05 } from './vocab_data/es_c2_t05.mjs';
import { ES_C2_T06 } from './vocab_data/es_c2_t06.mjs';
import { ES_C2_T07 } from './vocab_data/es_c2_t07.mjs';
import { ES_C2_T08 } from './vocab_data/es_c2_t08.mjs';
import { ES_C2_T09 } from './vocab_data/es_c2_t09.mjs';
import { ES_C2_T10 } from './vocab_data/es_c2_t10.mjs';
import { ES_C2_T11 } from './vocab_data/es_c2_t11.mjs';
import { ES_C2_T12 } from './vocab_data/es_c2_t12.mjs';
import { ES_C2_T13 } from './vocab_data/es_c2_t13.mjs';
import { ES_C2_T14 } from './vocab_data/es_c2_t14.mjs';
import { ES_C2_T15 } from './vocab_data/es_c2_t15.mjs';
import { ES_C2_T16 } from './vocab_data/es_c2_t16.mjs';
import { spanishToPersianPron } from './build_es_a1_vocab.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/es');
const OUT_FILE = path.join(OUT_DIR, 'c2.json');

const TARGET_PER_TOPIC = 375;
const TARGET_TOTAL = 6000;

const MODULES = [
  ['t01', ES_C2_T01],
  ['t02', ES_C2_T02],
  ['t03', ES_C2_T03],
  ['t04', ES_C2_T04],
  ['t05', ES_C2_T05],
  ['t06', ES_C2_T06],
  ['t07', ES_C2_T07],
  ['t08', ES_C2_T08],
  ['t09', ES_C2_T09],
  ['t10', ES_C2_T10],
  ['t11', ES_C2_T11],
  ['t12', ES_C2_T12],
  ['t13', ES_C2_T13],
  ['t14', ES_C2_T14],
  ['t15', ES_C2_T15],
  ['t16', ES_C2_T16],
];

const priorWords = new Map();
for (const lvl of ['a1', 'a2', 'b1', 'b2', 'c1']) {
  const data = JSON.parse(fs.readFileSync(path.join(OUT_DIR, `${lvl}.json`), 'utf8'));
  for (const e of data.entries || []) {
    priorWords.set(e.w.trim().toLowerCase(), lvl);
  }
}

const VALID_ES_RE = /^[a-záéíóúüñ0-9\s\-']+$/i;

function build() {
  const seen = new Map();
  const overlaps = [];
  const duplicates = [];
  const invalidChars = [];
  const invalidProns = [];
  const missingFields = [];
  const entries = [];
  const topicCounts = {};
  const moduleStats = [];

  for (const [code, mod] of MODULES) {
    const t = mod.topic;
    let validInTopic = 0;
    const modOverlaps = [];
    const modDups = [];

    for (const row of mod.entries) {
      const [w, p, m, ex, exFa] = row;
      const key = String(w || '').trim().toLowerCase();
      if (!key || !VALID_ES_RE.test(key)) {
        invalidChars.push({ code, w });
        continue;
      }
      if (priorWords.has(key)) {
        overlaps.push({ code, w: key, prior: priorWords.get(key) });
        modOverlaps.push(`${key}(${priorWords.get(key)})`);
        continue;
      }
      if (seen.has(key)) {
        duplicates.push({ code, w: key, firstIn: seen.get(key) });
        modDups.push(`${key}(${seen.get(key)})`);
        continue;
      }
      seen.set(key, code);

      const pr = spanishToPersianPron(key);
      if (!pr || /[a-zA-Z]/.test(pr) || /(^|\s)[\u064E\u064F\u0650]/.test(pr) || /[\u064E\u064F\u0650]{2}/.test(pr)) {
        invalidProns.push({ code, w: key, pr });
        continue;
      }
      if (!p || !m || !ex || !exFa) {
        missingFields.push({ code, w: key });
        continue;
      }

      validInTopic += 1;
      topicCounts[t] = (topicCounts[t] || 0) + 1;
      entries.push({
        id: `es_c2_${String(entries.length + 1).padStart(4, '0')}`,
        w: key,
        p,
        t,
        m,
        pr,
        ex,
        exFa,
      });
    }

    moduleStats.push({
      code,
      raw: mod.entries.length,
      valid: validInTopic,
      delta: validInTopic - TARGET_PER_TOPIC,
      overlaps: modOverlaps,
      dups: modDups,
    });
  }

  const okCounts = entries.length === TARGET_TOTAL
    && Object.keys(topicCounts).length === 16
    && Object.values(topicCounts).every((c) => c === TARGET_PER_TOPIC);

  if (
    overlaps.length > 0
    || duplicates.length > 0
    || invalidChars.length > 0
    || invalidProns.length > 0
    || missingFields.length > 0
    || !okCounts
  ) {
    console.error(`Validation failed: valid=${entries.length}/${TARGET_TOTAL} | overlaps=${overlaps.length} | dups=${duplicates.length} | badChars=${invalidChars.length} | badProns=${invalidProns.length} | missing=${missingFields.length}`);
    for (const s of moduleStats) {
      const flag = s.valid === TARGET_PER_TOPIC && s.overlaps.length === 0 && s.dups.length === 0 ? 'OK' : 'NEED';
      console.error(`  ${s.code} [${flag}] raw=${s.raw} valid=${s.valid} (${s.delta >= 0 ? '+' : ''}${s.delta}) overlaps=${s.overlaps.length} dups=${s.dups.length}`);
      if (s.overlaps.length) console.error(`      overlaps: ${s.overlaps.join(', ')}`);
      if (s.dups.length) console.error(`      dups: ${s.dups.join(', ')}`);
    }
    if (invalidChars.length) console.error('Invalid chars:', invalidChars);
    if (invalidProns.length) console.error('Invalid prons:', invalidProns);
    if (missingFields.length) console.error('Missing fields:', missingFields);
    process.exit(1);
  }

  const payload = {
    courseId: 'es',
    level: 'c2',
    standard: 'Instituto Cervantes · DELE C2',
    totalWords: entries.length,
    topics: Object.keys(topicCounts),
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique ES C2 words across ${payload.topics.length} topics (cumulative ${priorWords.size + entries.length})`);
}

build();
