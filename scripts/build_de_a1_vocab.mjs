#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { DE_A1_PART_1 } from './vocab_data/de_a1_part1.mjs';
import { DE_A1_PART_2 } from './vocab_data/de_a1_part2.mjs';

const ROOT = process.cwd();
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/de');
const OUT_FILE = path.join(OUT_DIR, 'a1.json');

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const deLex = lexicons.de || {};

// Curated loanwords / irregular Goethe A1 pronunciations in vocalized Persian
const DE_PRON_OVERRIDES = {
  'okay': 'اُکِی',
  'party': 'پارتی',
  'baby': 'بِیبی',
  'handy': 'هَندی',
  'café': 'کافِه',
  'restaurant': 'رِستوران',
  'jeans': 'جینز',
  't-shirt': 'تی‌شِرت',
  'e-mail': 'ای‌مِیل',
  's-bahn': 'اِس‌بان',
  'u-bahn': 'او‌بان',
  'computer': 'کُمپیوتِر',
  'ticket': 'تیکِت',
  'job': 'جاب',
  'chef': 'شِف',
  'chefin': 'شِفین',
  'orange': 'اُرانژِه',
  'garage': 'گاراژِه',
  'etage': 'اِتاژِه',
  'bagage': 'باگاژِه',
  'cousin': 'کوزَن',
  'cousine': 'کوزینِه',
  'portemonnaie': 'پُرتمُنِه',
  'büro': 'بورو',
  'balkon': 'بالکُن',
  'hotel': 'هُتِل',
  'museum': 'موزِئوم',
  'theater': 'تِئاتِر',
  'bibliothek': 'بیبلیُتِک',
  'apotheke': 'آپُتِکِه',
  'universität': 'اونیوِرزیتِت',
  'station': 'شتاتسیُن',
  'information': 'اینفُرماتسیُن',
  'aktion': 'آکتسیُن',
  'nation': 'ناتسیُن',
  'patient': 'پاتسیِنت',
  'patientin': 'پاتسیِنتین',
  'quittung': 'کویتونگ',
  'couch': 'کاوچ',
  'joggen': 'جاگِن',
  'meeting': 'میتینگ',
  'taxi': 'تاکسی',
  'euro': 'اُیرو',
  'cent': 'سِنت',
  'pullover': 'پولُووِر',
  'familie': 'فامیلیِه',
  'adresse': 'آدرِسِه',
  'praxis': 'پراکسیس',
  'rezept': 'رِتسِپت',
  'zentrum': 'تسِنتـروم',
  'zwiebel': 'تسویبِل',
  'zwei': 'تسوای',
  'zwölf': 'تسوُلف',
  'zwanzig': 'تسوانتسیش',
  'sechs': 'زِکس',
  'sieben': 'زیبِن',
  'vier': 'فیر',
  'vater': 'فاتِر',
  'vogel': 'فُگِل',
  'voll': 'فُل',
  'von': 'فُن',
  'vorname': 'فُرنـامِه',
  'vormittag': 'فُرمیتاگ',
  'verkäufer': 'فِرکُیفِر',
  'verkäuferin': 'فِرکُیفِرین',
  'verheiratet': 'فِرهایراتِت',
  'verspätung': 'فِرشپِتونگ',
  'verstehen': 'فِرشتِئِن',
  'vielleicht': 'فیلایشت',
  'viel': 'فیل',
  'vielen': 'فیلِن',
  'wiedersehen': 'ویدِرزِئِن',
  'tschüss': 'چوس',
  'entschuldigung': 'اِنتشولدیگونگ',
};

/**
 * High-accuracy German -> Vocalized Persian G2P engine.
 * Handles German digraphs/trigraphs (tsch, sch, ch, ck, tz, pf, qu, st/sp onset,
 * ei/ai, ie, eu/äu, au, ä/ö/ü, ß, v, w, z, j, silent lengthening h, final -ig/-er/-e)
 * with zero Latin leakage and clean Persian diacritics.
 */
export function germanToPersianPron(rawWord) {
  const clean = String(rawWord || '').trim();
  if (!clean) return '';
  const lower = clean.toLowerCase();

  if (DE_PRON_OVERRIDES[lower]) return DE_PRON_OVERRIDES[lower].replace(/ـ/g, '');
  if (deLex[lower]) return deLex[lower];

  // Multi-word or hyphenated terms
  if (lower.includes(' ')) {
    return lower.split(/\s+/).map((w) => germanToPersianPron(w)).join(' ');
  }
  if (lower.includes('-')) {
    return lower.split('-').map((w) => germanToPersianPron(w)).join('‌');
  }

  const s = lower;
  let out = '';
  let i = 0;

  const isVowel = (c) => 'aeiouäöüy'.includes(c);
  const isBackVowel = (c) => 'aou'.includes(c);

  while (i < s.length) {
    const ch = s[i];
    const prev = i > 0 ? s[i - 1] : '';
    const next = s[i + 1] || '';
    const next2 = s[i + 2] || '';
    const next3 = s[i + 3] || '';
    const isStart = out.length === 0;
    const isEnd = i === s.length - 1;
    const afterDiac = out.endsWith('َ') || out.endsWith('ِ') || out.endsWith('ُ');

    // Trigraphs / 4-graphs
    if (s.startsWith('tsch', i)) {
      out += 'چ';
      i += 4;
      continue;
    }
    if (s.startsWith('dsch', i)) {
      out += 'ج';
      i += 4;
      continue;
    }
    if (s.startsWith('tion', i)) {
      out += 'تسیُن';
      i += 4;
      continue;
    }
    if (s.startsWith('sch', i)) {
      out += 'ش';
      i += 3;
      continue;
    }
    if (s.startsWith('chs', i)) {
      out += 'کس';
      i += 3;
      continue;
    }

    // Consonant digraphs
    if (ch === 'c' && next === 'h') {
      // Back-vowel ach-laut -> خ ; front-vowel ich-laut -> ش (natural Persian teaching convention)
      if (isBackVowel(prev) || (i >= 2 && s.slice(i - 2, i) === 'au')) {
        out += 'خ';
      } else if (isStart && (next2 === 'e' || next2 === 'i')) {
        out += 'ش';
      } else if (isStart) {
        out += 'ک';
      } else {
        out += 'ش';
      }
      i += 2;
      continue;
    }
    if (ch === 'c' && next === 'k') {
      out += 'ک';
      i += 2;
      continue;
    }
    if (ch === 't' && next === 'z') {
      out += 'تس';
      i += 2;
      continue;
    }
    if (ch === 'p' && next === 'f') {
      out += 'پف';
      i += 2;
      continue;
    }
    if (ch === 'p' && next === 'h') {
      out += 'ف';
      i += 2;
      continue;
    }
    if (ch === 'q' && next === 'u') {
      out += 'کو';
      i += 2;
      continue;
    }
    if (ch === 'n' && next === 'g') {
      out += 'نگ';
      i += 2;
      continue;
    }
    if (ch === 's' && next === 't' && isStart) {
      out += 'شت';
      i += 2;
      continue;
    }
    if (ch === 's' && next === 'p' && isStart) {
      out += 'شپ';
      i += 2;
      continue;
    }
    if (ch === 's' && next === 's') {
      out += 'س';
      i += 2;
      continue;
    }
    if (ch === 'ß') {
      out += 'س';
      i += 1;
      continue;
    }

    // Final -ig -> -یش
    if (ch === 'i' && next === 'g' && i + 2 === s.length && s.length > 3) {
      out += (isStart || afterDiac) ? 'ایش' : 'یش';
      i += 2;
      continue;
    }

    // Vowel digraphs
    if ((ch === 'e' && next === 'i') || (ch === 'a' && next === 'i')) {
      out += (isStart || afterDiac) ? 'آی' : 'ای';
      i += 2;
      continue;
    }
    if (ch === 'i' && next === 'e') {
      out += (isStart || afterDiac) ? 'ای' : 'ی';
      i += 2;
      continue;
    }
    if ((ch === 'e' && next === 'u') || (ch === 'ä' && next === 'u')) {
      out += (isStart || afterDiac) ? 'اُی' : 'ُی';
      i += 2;
      continue;
    }
    if (ch === 'a' && next === 'u') {
      out += (isStart || afterDiac) ? 'آو' : 'او';
      i += 2;
      continue;
    }
    if (ch === 'e' && next === 'e') {
      out += (isStart || afterDiac) ? 'اِ' : 'ِه';
      i += 2;
      continue;
    }
    if (ch === 'a' && next === 'a') {
      out += (isStart || afterDiac) ? 'آ' : 'ا';
      i += 2;
      continue;
    }
    if (ch === 'o' && next === 'o') {
      out += (isStart || afterDiac) ? 'او' : 'و';
      i += 2;
      continue;
    }

    // Lengthening h (Dehnungs-h): silent after a vowel when followed by a consonant or end
    if (ch === 'h' && !isStart && isVowel(prev) && (!next || !isVowel(next))) {
      i += 1;
      continue;
    }
    // Silent h between vowels in gehen/sehen/stehen -> glottal/hiatus or smooth glide
    if (ch === 'h' && !isStart && isVowel(prev) && isVowel(next)) {
      if (prev === 'e' && next === 'e') {
        out += 'ئ';
      }
      i += 1;
      continue;
    }

    // Single vowels
    if (ch === 'a') {
      out += (isStart || afterDiac) ? 'آ' : 'ا';
      i += 1;
      continue;
    }
    if (ch === 'ä') {
      if (isStart || afterDiac) out += 'اِ';
      else if (isEnd) out += 'ِه';
      else out += 'ِ';
      i += 1;
      continue;
    }
    if (ch === 'e') {
      if (isStart) out += isEnd ? 'اِه' : 'اِ';
      else if (afterDiac) out += isEnd ? 'اِه' : 'اِ';
      else if (isEnd) out += 'ِه';
      else out += 'ِ';
      i += 1;
      continue;
    }
    if (ch === 'i') {
      out += (isStart || afterDiac) ? 'ای' : 'ی';
      i += 1;
      continue;
    }
    if (ch === 'o') {
      if (isStart) out += 'اُ';
      else if (afterDiac) out += isEnd ? 'او' : 'اُ';
      else if (isEnd) out += 'و';
      else out += 'ُ';
      i += 1;
      continue;
    }
    if (ch === 'ö') {
      if (isStart || afterDiac) out += 'اُ';
      else if (isEnd) out += 'و';
      else out += 'ُ';
      i += 1;
      continue;
    }
    if (ch === 'u' || ch === 'ü') {
      out += (isStart || afterDiac) ? 'او' : 'و';
      i += 1;
      continue;
    }
    if (ch === 'y') {
      out += (isStart || afterDiac) ? 'ای' : 'ی';
      i += 1;
      continue;
    }

    // Collapse double identical consonants (e.g. mm, nn, ll, tt, pp, ff, rr, dd, bb, gg)
    if (next === ch && 'bcdfgklmnprt'.includes(ch)) {
      i += 1;
      continue;
    }

    // Single consonants
    if (ch === 'b') out += 'ب';
    else if (ch === 'c') out += (next === 'e' || next === 'i' || next === 'ä') ? 'تس' : 'ک';
    else if (ch === 'd') out += 'د';
    else if (ch === 'f') out += 'ف';
    else if (ch === 'g') out += 'گ';
    else if (ch === 'h') out += 'ه';
    else if (ch === 'j') out += 'ی';
    else if (ch === 'k') out += 'ک';
    else if (ch === 'l') out += 'ل';
    else if (ch === 'm') out += 'م';
    else if (ch === 'n') out += 'ن';
    else if (ch === 'p') out += 'پ';
    else if (ch === 'r') out += 'ر';
    else if (ch === 's') {
      // Initial or intervocalic s before a vowel -> ز, otherwise س
      if ((isStart || isVowel(prev)) && isVowel(next)) out += 'ز';
      else out += 'س';
    }
    else if (ch === 't') out += 'ت';
    else if (ch === 'v') out += 'ف';
    else if (ch === 'w') out += 'و';
    else if (ch === 'x') out += 'کس';
    else if (ch === 'z') out += 'تس';

    i += 1;
  }

  return out
    .replace(/یی+/g, 'یی')
    .replace(/([َُِ])([َُِ]+)/g, '$1')
    .replace(/^([َُِ])/, 'ا$1')
    .replace(/(\s)([َُِ])/g, '$1ا$2')
    .trim();
}

function build() {
  const all = [...DE_A1_PART_1, ...DE_A1_PART_2];
  const seen = new Set();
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
    if (seen.has(norm)) {
      duplicates.push(w);
      continue;
    }
    seen.add(norm);

    const pr = germanToPersianPron(w);
    if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      throw new Error(`Invalid Persian pronunciation for "${w}": "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      throw new Error(`Missing meaning/example for "${w}"`);
    }

    topicCounts[t] = (topicCounts[t] || 0) + 1;
    entries.push({
      id: `de_a1_${String(entries.length + 1).padStart(4, '0')}`,
      w,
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
  if (entries.length !== 650) {
    console.error(`EXPECTED 650 unique DE A1 words, got ${entries.length}`);
    process.exit(1);
  }
  const topicNames = Object.keys(topicCounts);
  if (topicNames.length !== 13 || !topicNames.every((k) => topicCounts[k] === 50)) {
    console.error('TOPIC BREAKDOWN NOT 13x50:', topicCounts);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'de',
    level: 'a1',
    standard: 'Goethe-Institut · A1',
    totalWords: entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique DE A1 words across ${topicNames.length} topics`);
  console.log('Topic breakdown:', topicCounts);
}

build();
