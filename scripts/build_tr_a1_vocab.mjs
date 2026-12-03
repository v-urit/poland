#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { TR_A1_PART_1 } from './vocab_data/tr_a1_part1.mjs';
import { TR_A1_PART_2 } from './vocab_data/tr_a1_part2.mjs';

const ROOT = process.cwd();
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/tr');
const OUT_FILE = path.join(OUT_DIR, 'a1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'a1.json');

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const trLexRaw = lexicons.tr || {};
const trLex = Object.fromEntries(
  Object.entries(trLexRaw).map(([k, v]) => [
    k.toLocaleLowerCase('tr-TR'),
    String(v)
      .replace(/([بپتثجچحخدذرزژسشصضطظعغفقکگلمنهوی])آ/g, '$1ا')
      .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
      .trim(),
  ]),
);

export const TR_PRON_OVERRIDES = {
  ...trLex,
  'merhaba': 'مِرحابا',
  'selam': 'سِلام',
  'günaydın': 'گونایدِن',
  'evet': 'اِوِت',
  'hayır': 'هایِر',
  'lütfen': 'لوتفِن',
  'teşekkürler': 'تِشِکّورلِر',
  'teşekkür': 'تِشِکّور',
  'ederim': 'اِدِریم',
  'sağ': 'سا',
  'değil': 'دِییل',
  'öğle': 'اُیلِه',
  'öğrenmek': 'اُیرِنمِک',
  'öğretmek': 'اُیرِتمِک',
  'öğretmen': 'اُیرِتمِن',
  'öğrenci': 'اُیرِنجی',
  'ağlamak': 'آلاماک',
  'ağrı': 'آری',
  'ağır': 'آیر',
  'ağaç': 'آچ',
  'doğru': 'دورو',
  'doğu': 'دوئو',
  'doğa': 'دُوا',
  'doğum': 'دوئوم',
  'soğuk': 'سوئوک',
  'soğan': 'سُوآن',
  'yoğurt': 'یوئورت',
  'boğaz': 'بُوآز',
  'oğul': 'اوئول',
  'düğün': 'دویون',
  'yağmur': 'یامور',
  'dağ': 'دا',
  'göğüs': 'گُیوس',
  'eğer': 'اِیِر',
  'kağıt': 'کیات',
  'kâğıt': 'کیات',
  'tereyağı': 'تِرِیایی',
  'zeytinyağı': 'زِیتین‌یایی',
  'fotoğraf': 'فُتُغراف',
  'mağaza': 'ماآزا',
  'sağlık': 'سالِک',
  'beğenmek': 'بِیِنمِک',
  'değişmek': 'دِییشمِک',
  'değişik': 'دِییشیک',
  'değer': 'دِیِر',
  'değerli': 'دِیِرلی',
  'iğne': 'اینِه',
  'çiğ': 'چی',
  'diğer': 'دییِر',
  'ciğer': 'جییِر',
  'eğitim': 'اِییتیم',
  'eğlence': 'اِیلِنجِه',
  'eğlenceli': 'اِیلِنجِلی',
  'eğilmek': 'اِییلمِک',
  'sığmak': 'سِماک',
  'bağlamak': 'بالاماک',
  'bağlı': 'بالِ',
  'çağ': 'چا',
  'çağdaş': 'چاداش',
  'çağırmak': 'چایرماک',
  'dağıtmak': 'داتماک',
  'dağınık': 'دانِک',
  'mağara': 'ماآرا',
  'yağ': 'یا',
  'yağmak': 'یاماک',
  'yağlı': 'یالی',
  'sığınak': 'سِناک',
  'uğramak': 'اوراماک',
  'uğraşmak': 'اوراشماک',
  'tuğla': 'تولا',
  'buğday': 'بودای',
  'düğme': 'دویمِه',
  'gökkuşağı': 'گُک‌کوشایی',
  'bekâr': 'بِکیار',
  'rüzgar': 'روزگار',
  'rüzgâr': 'روزگار',
  'hikâye': 'هیکایِه',
  'kâse': 'کاسِه',
  'saat': 'ساآت',
  'maalesef': 'ماآلِسِف',
  'tabii': 'تابی',
  'aile': 'آیلِه',
  'daire': 'دایرِه',
  'tuvalet': 'تووالِت',
  'kuaför': 'کوافُر',
  'muayene': 'موآیِنِه',
  'tiyatro': 'تییاترو',
  'cami': 'جامی',
  'kedi': 'کِدی',
  'köpek': 'کُپِک',
  'televizyon': 'تِلِویزیُن',
  'radyo': 'رادیو',
  'metro': 'مِترو',
  'banyo': 'بانیو',
  'palto': 'پالتو',
  'stresli': 'سترِسلی',
  'spor': 'سپُر',
  'tren': 'ترِن',
  'tramvay': 'تراموای',
  'trafik': 'ترافیک',
  'plaj': 'پلاژ',
  'grip': 'گریپ',
  'gri': 'گری',
  'kredi': 'کرِدی',
  'klavye': 'کلاویِه',
  'klima': 'کلیما',
  'piknik': 'پیکنیک',
  'e-posta': 'اِ-پُستا',
};

const CONS_MAP = {
  b: 'ب',
  c: 'ج',
  ç: 'چ',
  d: 'د',
  f: 'ف',
  g: 'گ',
  h: 'ه',
  j: 'ژ',
  k: 'ک',
  l: 'ل',
  m: 'م',
  n: 'ن',
  p: 'پ',
  r: 'ر',
  s: 'س',
  ş: 'ش',
  t: 'ت',
  v: 'و',
  y: 'ی',
  z: 'ز',
};

const VOWELS = new Set(['a', 'â', 'e', 'i', 'î', 'ı', 'o', 'ö', 'u', 'û', 'ü']);
const FRONT_VOWELS = new Set(['e', 'i', 'î', 'ö', 'ü']);

function translitTurkishToken(rawTok) {
  const tok = String(rawTok || '')
    .toLocaleLowerCase('tr-TR')
    .replace(/[’'«».,:;!?()]/g, '')
    .trim();
  if (!tok) return '';
  if (TR_PRON_OVERRIDES[tok]) return TR_PRON_OVERRIDES[tok];

  let out = '';
  const chars = [...tok];
  for (let i = 0; i < chars.length; i++) {
    const ch = chars[i];
    const prev = i > 0 ? chars[i - 1] : '';
    const next = i + 1 < chars.length ? chars[i + 1] : '';

    if (ch === 'ğ') {
      if (FRONT_VOWELS.has(prev) || FRONT_VOWELS.has(next)) {
        out += 'ی';
      } else if (prev === 'o' || prev === 'u' || prev === 'û') {
        if (next && VOWELS.has(next)) out += 'ئ';
      } else if (prev === 'a' || prev === 'â') {
        if (next && VOWELS.has(next)) out += 'ئ';
      } else if (prev === 'ı') {
        if (next && VOWELS.has(next)) out += 'ی';
      }
      continue;
    }

    if (CONS_MAP[ch]) {
      out += CONS_MAP[ch];
      continue;
    }

    // Vowels
    if (i === 0) {
      if (ch === 'a' || ch === 'â') out += 'آ';
      else if (ch === 'e') out += 'اِ';
      else if (ch === 'i' || ch === 'î') out += 'ای';
      else if (ch === 'ı') out += 'اِ';
      else if (ch === 'o' || ch === 'ö') out += 'اُ';
      else if (ch === 'u' || ch === 'û' || ch === 'ü') out += 'او';
      continue;
    }

    const prevIsVowel = VOWELS.has(prev) && prev !== '';
    const isLast = i === chars.length - 1;

    if (ch === 'a' || ch === 'â') {
      out += prevIsVowel ? 'آ' : 'ا';
    } else if (ch === 'e') {
      if (isLast) out += prevIsVowel ? 'یِه' : 'ِه';
      else out += prevIsVowel ? 'ئِ' : 'ِ';
    } else if (ch === 'i' || ch === 'î') {
      out += prevIsVowel ? 'یی' : 'ی';
    } else if (ch === 'ı') {
      if (isLast) out += 'ی';
      else out += prevIsVowel ? 'یِ' : 'ِ';
    } else if (ch === 'o' || ch === 'ö') {
      if (isLast) out += 'و';
      else out += prevIsVowel ? 'اُ' : 'ُ';
    } else if (ch === 'u' || ch === 'û' || ch === 'ü') {
      out += 'و';
    }
  }

  return out
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .trim();
}

export function turkishToPersianPron(word) {
  const norm = String(word || '')
    .trim()
    .toLocaleLowerCase('tr-TR')
    .replace(/’/g, "'");
  if (TR_PRON_OVERRIDES[norm]) return TR_PRON_OVERRIDES[norm];

  const cleaned = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();

  const parts = cleaned.split(/\s+/).map((piece) => {
    const low = piece.toLocaleLowerCase('tr-TR');
    if (TR_PRON_OVERRIDES[low]) return TR_PRON_OVERRIDES[low];
    if (piece.includes('-')) {
      return piece
        .split('-')
        .map((sub) => translitTurkishToken(sub))
        .filter(Boolean)
        .join('-');
    }
    return translitTurkishToken(piece);
  });

  return parts
    .filter(Boolean)
    .join(' ')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

function build() {
  const all = [...TR_A1_PART_1, ...TR_A1_PART_2];
  const seen = new Set();
  const byTopic = new Map();

  const validTurkishRe = /^[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû’'\-\s,]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const persianRe = /[\u0600-\u06FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const row of all) {
    const [rawW, p, rawT, m, ex, exFa] = row;
    const w = String(rawW || '').trim();
    const t = String(rawT || '').trim();
    const key = w.toLocaleLowerCase('tr-TR');

    if (!validTurkishRe.test(w) || persianRe.test(w) || persianRe.test(ex)) {
      issues.push(`Invalid Turkish text: "${w}" (${t})`);
      continue;
    }
    if (seen.has(key)) {
      skippedDup[t] = (skippedDup[t] || 0) + 1;
      continue;
    }
    if (!byTopic.has(t)) byTopic.set(t, []);
    const bucket = byTopic.get(t);
    if (bucket.length >= 50) continue;

    seen.add(key);

    const pr = turkishToPersianPron(w);
    if (!pr || latinOrDigitRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      issues.push(`Invalid Persian pronunciation for "${w}" (${t}): "${pr}"`);
    }
    if (!p || !m || !ex || !exFa) {
      issues.push(`Missing field for "${w}" (${t})`);
    }
    if (latinOrDigitRe.test(m) || latinOrDigitRe.test(exFa) || latinOrDigitRe.test(p) || latinOrDigitRe.test(t)) {
      issues.push(`Latin/digit leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
    }

    bucket.push({ w, p, t, m, pr, ex, exFa });
  }

  if (issues.length > 0) {
    console.error(`FOUND ${issues.length} VALIDATION ISSUES:`);
    for (const err of issues.slice(0, 50)) console.error('  -', err);
  }

  const topicNames = Array.from(byTopic.keys());
  const topicCounts = {};
  const deficits = [];
  for (const t of topicNames) {
    const count = byTopic.get(t).length;
    topicCounts[t] = count;
    if (count < 50) deficits.push(`${t}: ${count}/50 (need ${50 - count})`);
  }

  if (issues.length > 0 || topicNames.length !== 14 || deficits.length > 0) {
    console.error(`TOPIC COUNT=${topicNames.length} (expected 14)`);
    console.error('TOPIC DEFICITS:', deficits);
    console.error('Skipped duplicates:', skippedDup);
    process.exit(1);
  }

  const entries = [];
  for (const t of topicNames) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `tr_a1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 700) {
    console.error(`EXPECTED 700 unique TR A1 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'tr',
    level: 'a1',
    standard: 'TÖMER · A1',
    totalWords: entries.length,
    cumulativeWords: entries.length,
    topics: topicNames,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(`Built ${OUT_FILE}: ${entries.length} unique TR A1 words across ${topicNames.length} topics`);
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Sample pronunciations:', entries.slice(0, 12).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
