#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { germanToPersianPron } from './build_de_a1_vocab.mjs';
import { DE_A2_PART_1 } from './vocab_data/de_a2_part1.mjs';
import { DE_A2_PART_2 } from './vocab_data/de_a2_part2.mjs';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/de');
const A1_FILE = path.join(VOCAB_DIR, 'a1.json');
const OUT_FILE = path.join(VOCAB_DIR, 'a2.json');

const DE_A2_PRON_OVERRIDES = {
  'chaotisch': 'کائُتیش',
  'chaos': 'کائُس',
  'cousin': 'کوزَن',
  'cousine': 'کوزینِه',
  'portemonnaie': 'پُرتمُنِه',
  'garage': 'گاراژِه',
  'service': 'سِرویس',
  'lkw': 'اِل‌کا‌وِه',
  'wlan': 'وِه‌لان',
  'app': 'اَپ',
  'laptop': 'لَپتاپ',
  'tablet': 'تَبلِت',
  'team': 'تیم',
  'training': 'ترِینینگ',
  'fitnessstudio': 'فیتنِس‌شتودیو',
  'shampoo': 'شامپو',
  'hobby': 'هابی',
  'band': 'بَند',
  'recycling': 'ریسیکلینگ',
  'yoga': 'یوگا',
  'video': 'ویدِئو',
  'joghurt': 'یُگورت',
  'orange': 'اُرانژِه',
  'allergie': 'آلِرگی',
  'operation': 'اُپِراتسیُن',
  'generation': 'گِنِراتسیُن',
  'interview': 'اینتِرویو',
  'picknick': 'پیکنیک',
  'zirkus': 'تسیرکوس',
  'zoo': 'تسو',
  'champignon': 'شامپینیُن',
  'restaurant': 'رِستوران',
  'kiosk': 'کیُسک',
  'friseur': 'فریزُور',
  'ingenieur': 'اینژِنیور',
  'journalist': 'ژورنالیست',
  'architekt': 'آرشیتِکت',
  'mechaniker': 'مِشانیکِر',
  'charakter': 'کاراکتِر',
  'niveau': 'نیوو',
  'sympathisch': 'زیمپاتیش',
  'nervös': 'نِروُس',
  'schüchtern': 'شوشتِرن',
  'e-book': 'ای‌بوک',
};

function pronDeA2(word) {
  const norm = String(word || '').trim().toLowerCase();
  if (DE_A2_PRON_OVERRIDES[norm]) return DE_A2_PRON_OVERRIDES[norm];
  return germanToPersianPron(word);
}

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const priorSet = new Set((a1.entries || []).map((e) => String(e.w || '').trim().toLowerCase()));

  const all = [...DE_A2_PART_1, ...DE_A2_PART_2];
  const seen = new Set();
  const overlaps = [];
  const duplicates = [];
  const entries = [];
  const topicCounts = {};

  const validGermanRe = /^[A-Za-zÄÖÜäöüßéÉ\-\s]+$/;
  const latinRe = /[A-Za-z]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const row of all) {
    const [rawW, p, t, m, ex, exFa] = row;
    const w = rawW.trim();
    const norm = w.toLowerCase();
    if (!validGermanRe.test(w)) {
      throw new Error(`Invalid German characters in word: "${w}"`);
    }
    if (priorSet.has(norm)) {
      overlaps.push(w);
      continue;
    }
    if (seen.has(norm)) {
      duplicates.push(w);
      continue;
    }
    seen.add(norm);

    const pr = pronDeA2(w);
    if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      throw new Error(`Invalid Persian pronunciation for "${w}": "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      throw new Error(`Missing meaning/example for "${w}"`);
    }

    topicCounts[t] = (topicCounts[t] || 0) + 1;
    entries.push({
      id: `de_a2_${String(entries.length + 1).padStart(4, '0')}`,
      w,
      p,
      t,
      m,
      pr,
      ex,
      exFa,
    });
  }

  if (overlaps.length > 0) {
    console.error('OVERLAPS WITH A1 FOUND:', overlaps);
    process.exit(1);
  }
  if (duplicates.length > 0) {
    console.error('DUPLICATES FOUND:', duplicates);
    process.exit(1);
  }
  if (entries.length !== 650) {
    console.error(`EXPECTED 650 unique DE A2 words, got ${entries.length}`);
    process.exit(1);
  }
  const topicNames = Object.keys(topicCounts);
  if (topicNames.length !== 13 || !topicNames.every((k) => topicCounts[k] === 50)) {
    console.error('TOPIC BREAKDOWN NOT 13x50:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'de',
    level: 'a2',
    standard: 'Goethe-Institut · A2',
    totalWords: entries.length,
    cumulativeWords: priorSet.size + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique DE A2 words across ${topicNames.length} topics (cumulative ${priorSet.size + entries.length})`);
  console.log('Topic breakdown:', topicCounts);
}

build();
