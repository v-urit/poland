#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { ES_A1_PART_1 } from './vocab_data/es_a1_part1.mjs';
import { ES_A1_PART_2 } from './vocab_data/es_a1_part2.mjs';

const ROOT = process.cwd();
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/es');
const OUT_FILE = path.join(OUT_DIR, 'a1.json');

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const esLex = lexicons.es || {};

/**
 * High-accuracy phonological Spanish -> Vocalized Persian G2P engine.
 * Spanish orthography is nearly 100% phonemic, so every word maps cleanly with zero Latin leakage.
 */
export function spanishToPersianPron(rawWord) {
  const lower = String(rawWord || '').trim().toLowerCase();
  if (!lower) return '';
  if (esLex[lower]) return esLex[lower];

  // Multi-word phrases
  if (lower.includes(' ')) {
    return lower.split(/\s+/).map((w) => spanishToPersianPron(w)).join(' ');
  }

  let s = lower;
  let out = '';
  let i = 0;

  while (i < s.length) {
    const ch = s[i];
    const next = s[i + 1] || '';
    const next2 = s[i + 2] || '';
    const isStart = out.length === 0;
    const isEnd = i === s.length - 1;
    const afterShortVowel = out.endsWith('ِ') || out.endsWith('ُ');

    // Digraphs & trigraphs first
    if (ch === 'c' && next === 'h') {
      out += 'چ';
      i += 2;
      continue;
    }
    if (ch === 'l' && next === 'l') {
      out += 'ی';
      i += 2;
      continue;
    }
    if (ch === 'r' && next === 'r') {
      out += 'ر';
      i += 2;
      continue;
    }
    if (ch === 'q' && next === 'u' && (next2 === 'e' || next2 === 'é' || next2 === 'i' || next2 === 'í')) {
      out += 'ک';
      i += 2;
      continue;
    }
    if (ch === 'g' && next === 'u' && (next2 === 'e' || next2 === 'é' || next2 === 'i' || next2 === 'í')) {
      out += 'گ';
      i += 2;
      continue;
    }
    if (ch === 'g' && next === 'ü') {
      out += 'گو';
      i += 2;
      continue;
    }
    if (ch === 'h') {
      // Silent h in Spanish
      i += 1;
      continue;
    }
    if (ch === 'ñ') {
      out += 'نی';
      i += 1;
      continue;
    }

    // Vowels
    if (ch === 'a' || ch === 'á') {
      out += (isStart || afterShortVowel) ? 'آ' : 'ا';
      i += 1;
      continue;
    }
    if (ch === 'e' || ch === 'é') {
      if (isStart) out += isEnd ? 'اِه' : 'اِ';
      else if (afterShortVowel) out += isEnd ? 'اِه' : 'اِ';
      else if (isEnd) out += 'ِه';
      else out += 'ِ';
      i += 1;
      continue;
    }
    if (ch === 'i' || ch === 'í') {
      out += (isStart || afterShortVowel) ? 'ای' : 'ی';
      i += 1;
      continue;
    }
    if (ch === 'o' || ch === 'ó') {
      if (isStart) out += 'اُ';
      else if (afterShortVowel) out += isEnd ? 'او' : 'اُ';
      else if (isEnd) out += 'و';
      else out += 'ُ';
      i += 1;
      continue;
    }
    if (ch === 'u' || ch === 'ú' || ch === 'ü') {
      out += (isStart || afterShortVowel) ? 'او' : 'و';
      i += 1;
      continue;
    }

    // Consonants
    if (ch === 'c') {
      out += (next === 'e' || next === 'é' || next === 'i' || next === 'í') ? 'س' : 'ک';
    } else if (ch === 'g') {
      out += (next === 'e' || next === 'é' || next === 'i' || next === 'í') ? 'خ' : 'گ';
    } else if (ch === 'j') {
      out += 'خ';
    } else if (ch === 'z') {
      out += 'س';
    } else if (ch === 'b' || ch === 'v') {
      out += 'ب';
    } else if (ch === 'd') {
      out += 'د';
    } else if (ch === 'f') {
      out += 'ف';
    } else if (ch === 'k') {
      out += 'ک';
    } else if (ch === 'l') {
      out += 'ل';
    } else if (ch === 'm') {
      out += 'م';
    } else if (ch === 'n') {
      out += 'ن';
    } else if (ch === 'p') {
      out += 'پ';
    } else if (ch === 'r') {
      out += 'ر';
    } else if (ch === 's') {
      out += 'س';
    } else if (ch === 't') {
      out += 'ت';
    } else if (ch === 'w') {
      out += 'و';
    } else if (ch === 'x') {
      out += 'کس';
    } else if (ch === 'y') {
      out += isEnd ? 'ی' : 'ی';
    }
    i += 1;
  }

  // Clean up any accidental double vowels/diacritics
  return out
    .replace(/یی+/g, 'یی')
    .replace(/ِِ+/g, 'ِ')
    .replace(/ُُ+/g, 'ُ')
    .trim();
}

function build() {
  const all = [...ES_A1_PART_1, ...ES_A1_PART_2];
  const seen = new Set();
  const duplicates = [];
  const entries = [];
  const topicCounts = {};

  for (const row of all) {
    const [w, p, t, m, ex, exFa] = row;
    const key = w.trim().toLowerCase();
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
      id: `es_a1_${String(entries.length + 1).padStart(4, '0')}`,
      w: key,
      p,
      t,
      m,
      pr,
      ex,
      exFa,
    });
  }

  if (duplicates.length > 0) {
    console.error('DUPLICATES FOUND:', duplicates);
    process.exit(1);
  }
  if (entries.length !== 700) {
    console.error(`EXPECTED 700 unique ES A1 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'es',
    level: 'a1',
    standard: 'Instituto Cervantes · DELE A1',
    totalWords: entries.length,
    topics: Object.keys(topicCounts),
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique ES A1 words across ${Object.keys(topicCounts).length} topics`);
  console.log('Topic breakdown:', topicCounts);
}

build();
