#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { TR_C1_PRON_OVERRIDES, turkishC1ToPersianPron } from './build_tr_c1_vocab.mjs';
import { TR_C2_T01 } from './vocab_data/tr_c2_t01.mjs';
import { TR_C2_T02 } from './vocab_data/tr_c2_t02.mjs';
import { TR_C2_T03A } from './vocab_data/tr_c2_t03a.mjs';
import { TR_C2_T03B } from './vocab_data/tr_c2_t03b.mjs';
import { TR_C2_T04A } from './vocab_data/tr_c2_t04a.mjs';
import { TR_C2_T04B } from './vocab_data/tr_c2_t04b.mjs';
import { TR_C2_T05A } from './vocab_data/tr_c2_t05a.mjs';
import { TR_C2_T05B } from './vocab_data/tr_c2_t05b.mjs';
import { TR_C2_T06A } from './vocab_data/tr_c2_t06a.mjs';
import { TR_C2_T06B } from './vocab_data/tr_c2_t06b.mjs';
import { TR_C2_T07A } from './vocab_data/tr_c2_t07a.mjs';
import { TR_C2_T07B } from './vocab_data/tr_c2_t07b.mjs';
import { TR_C2_T08A } from './vocab_data/tr_c2_t08a.mjs';
import { TR_C2_T08B } from './vocab_data/tr_c2_t08b.mjs';
import { TR_C2_T09A } from './vocab_data/tr_c2_t09a.mjs';
import { TR_C2_T09B } from './vocab_data/tr_c2_t09b.mjs';
import { TR_C2_T10A } from './vocab_data/tr_c2_t10a.mjs';
import { TR_C2_T10B } from './vocab_data/tr_c2_t10b.mjs';
import { TR_C2_T11A } from './vocab_data/tr_c2_t11a.mjs';
import { TR_C2_T11B } from './vocab_data/tr_c2_t11b.mjs';
import { TR_C2_T12A } from './vocab_data/tr_c2_t12a.mjs';
import { TR_C2_T12B } from './vocab_data/tr_c2_t12b.mjs';
import { TR_C2_T13A } from './vocab_data/tr_c2_t13a.mjs';
import { TR_C2_T13B } from './vocab_data/tr_c2_t13b.mjs';
import { TR_C2_T14A } from './vocab_data/tr_c2_t14a.mjs';
import { TR_C2_T14B } from './vocab_data/tr_c2_t14b.mjs';
import { TR_C2_TOPUP_1 } from './vocab_data/tr_c2_topup1.mjs';
import { TR_C2_TOPUP_2 } from './vocab_data/tr_c2_topup2.mjs';
import { TR_C2_TOPUP_3 } from './vocab_data/tr_c2_topup3.mjs';
import { TR_C2_TOPUP_4 } from './vocab_data/tr_c2_topup4.mjs';
import { TR_C2_TOPUP_5 } from './vocab_data/tr_c2_topup5.mjs';
import { TR_C2_TOPUP_6 } from './vocab_data/tr_c2_topup6.mjs';
import { TR_C2_TOPUP_7 } from './vocab_data/tr_c2_topup7.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a2.json');
const B1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/b1.json');
const B2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/b2.json');
const C1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/c1.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/tr');
const OUT_FILE = path.join(OUT_DIR, 'c2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c2.json');

export const TR_C2_PRON_OVERRIDES = {
  ...TR_C1_PRON_OVERRIDES,
  'dna': 'دی-اِن-اِی',
  'arge': 'آر-گِه',
  'ar-ge': 'آر-گِه',
  'sharpe': 'شارپ',
  'nash': 'نَش',
  'pareto': 'پارِتُ',
  'gini': 'جینی',
  'monte': 'مُنتِه',
  'carlo': 'کارلُ',
  'hawking': 'هاوکینگ',
  'galois': 'گالوا',
  'riemann': 'ریمان',
  'hilbert': 'هیلبِرت',
  'ramsey': 'رَمزی',
  'leitmotiv': 'لایت‌مُتیف',
  'bose': 'بُز',
  'einstein': 'اینشتاین',
  'schrödinger': 'شرُدینگِر',
  'heisenberg': 'هایزِنبِرگ',
  'maxwell': 'ماکسوِل',
  'boltzmann': 'بُلتزمان',
  'lagrange': 'لاگرانژ',
  'hamilton': 'هامیلتُن',
  'poincaré': 'پوآنکارِه',
  'gauss': 'گاوس',
  'euler': 'اُیلِر',
  'noether': 'نُتِر',
  'planck': 'پلانک',
  'dirac': 'دیراک',
  'fermi': 'فِرمی',
  'pauli': 'پائولی',
  'lorentz': 'لُرِنتس',
  'minkowski': 'مینکُفسکی',
  'cantor': 'کانتُر',
  'gödel': 'گُدِل',
  'turing': 'تورینگ',
  'shannon': 'شَنُن',
  'keynes': 'کِینز',
  'ricardo': 'ریکاردُ',
  'walras': 'والراس',
  'schumpeter': 'شومپِتِر',
  'kuznets': 'کوزنِتس',
  'phillips': 'فیلیپس',
  'lorenz': 'لُرِنتس',
  'black-scholes': 'بلَک-شُلس',
  'coase': 'کُز',
  'habermas': 'هابِرماس',
  'bourdieu': 'بوردییُ',
  'foucault': 'فوکُ',
  'derrida': 'دِریدا',
  'lacan': 'لاکان',
  'freud': 'فرُید',
  'jung': 'یونگ',
  'chomsky': 'چامسکی',
  'saussure': 'سُسور',
  'peirce': 'پیرس',
  'bakhtin': 'باختین',
  'barthes': 'بارت',
  'wittgenstein': 'ویتگِنشتاین',
  'heidegger': 'هایدِگِر',
  'husserl': 'هوسِرل',
  'kant': 'کانت',
  'hegel': 'هِگِل',
  'spinoza': 'سپینُزا',
  'nietzsche': 'نیچِه',
  'rawls': 'رالز',
  'crispr': 'کریسپِر',
  'cas9': 'کَس-نُه',
  'pcr': 'پی-سی-آر',
  'pet': 'پِت',
  'mri': 'اِم-آر-آی',
  'eeg': 'اِ-اِ-گِه',
  'ekg': 'اِ-کِه-گِه',
  'gdp': 'جی-دی-پی',
  'esg': 'اِ-اِس-گِه',
  'yapıbozum': 'یاپِبُزوم',
  'yapısöküm': 'یاپِسُکوم',
  'özbilinç': 'اُزبیلینچ',
  'özdeşlik': 'اُزدِشلیک',
  'aşkınlık': 'آشکِنلِک',
  'içkinlik': 'ایچکینلیک',
  'varoluşçuluk': 'واراُلوشچولوک',
  'epistemoloji': 'اِپیستِمُلُژی',
  'epistemolojik': 'اِپیستِمُلُژیک',
  'aksiyomatik': 'آکسییُماتیک',
  'diyalektik': 'دیالِکتیک',
  'apriori': 'آپرییُری',
  'aposteriori': 'آپُستِرییُری',
  'hermeneutik': 'هِرمِنُتیک',
  'fenomenoloji': 'فِنُمِنُلُژی',
  'metafizik': 'مِتافیزیک',
  'kozmolojik': 'کُزمُلُژیک',
  'jeostratejik': 'ژِئُستراتِژیک',
  'ekonometri': 'اِکُنُمِتری',
  'ekonometrik': 'اِکُنُمِتریک',
  'makroekonomik': 'ماکرُاِکُنُمیک',
  'mikroekonomik': 'میکرُاِکُنُمیک',
  'psikanaliz': 'پسیکانالیز',
  'psikanalitik': 'پسیکانالیتیک',
  'nöropsikoloji': 'نُرُپسیکُلُژی',
  'nörobilim': 'نُرُبیلیم',
  'nöroplastisite': 'نُرُپلاستیسیتِه',
  'semiyotik': 'سِمییُتیک',
  'pragmatik': 'پراگماتیک',
  'sentaktik': 'سِنتاکتیک',
  'semantik': 'سِمانتیک',
  'fonetik': 'فُنِتیک',
  'morfolojik': 'مُرفُلُژیک',
  'stilistik': 'ستیلیستیک',
  'poetika': 'پُئِتیکا',
  'retorik': 'رِتُریک',
  'narratoloji': 'نارراتُلُژی',
  'intertekstüalite': 'اینتِرتِکستوآلیتِه',
  'onkoloji': 'اُنکُلُژی',
  'onkolojik': 'اُنکُلُژیک',
  'genomik': 'ژِنُمیک',
  'epigenetik': 'اِپیژِنِتیک',
  'proteomik': 'پرُتِئُمیک',
  'metabolomik': 'مِتابُلُمیک',
  'immünoloji': 'ایمونُلُژی',
  'kuantum': 'کوآنتوم',
  'relativite': 'رِلاتیویتِه',
  'entropi': 'اِنتروپی',
  'topolojik': 'تُپُلُژیک',
  'diferansiyel': 'دیفِرانسییِل',
  'sibernetik': 'سیبِرنِتیک',
  'aerodinamik': 'آئِرُدینامیک',
  'biyomekanik': 'بییُمِکانیک',
  'jeomorfoloji': 'ژِئُمُرفُلُژی',
  'paleoekoloji': 'پالِئُاِکُلُژی',
  'ito': 'ایتُ',
  'lebesgue': 'لِبِگ',
  'banach': 'باناخ',
  'broca': 'برُکا',
  'wernicke': 'وِرنیکِه',
  'kalman': 'کالمان',
  'p': 'پِ',
  'skopos': 'سکُپُس',
  'zorn': 'زُرن',
  'shannon': 'شَنُن',
};

export function turkishC2ToPersianPron(word) {
  const norm = String(word || '')
    .trim()
    .toLocaleLowerCase('tr-TR')
    .replace(/’/g, "'");
  if (TR_C2_PRON_OVERRIDES[norm]) {
    return TR_C2_PRON_OVERRIDES[norm].replace(/ـ/g, '');
  }
  const parts = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/,/g, ' , ')
    .replace(/\s+/g, ' ')
    .trim()
    .split(/\s+/);
  const mapped = parts.map((piece) => {
    if (piece === ',') return '،';
    const low = piece.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
    if (TR_C2_PRON_OVERRIDES[low]) return TR_C2_PRON_OVERRIDES[low].replace(/ـ/g, '');
    if (low.includes('-')) {
      const sub = piece.split('-').map((s) => {
        const sl = s.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
        return TR_C2_PRON_OVERRIDES[sl]
          ? TR_C2_PRON_OVERRIDES[sl].replace(/ـ/g, '')
          : turkishC1ToPersianPron(s);
      });
      return sub.filter(Boolean).join('-');
    }
    return turkishC1ToPersianPron(piece);
  });
  return mapped
    .filter(Boolean)
    .join(' ')
    .replace(/\s+،/g, '،')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

function interleave(a, b) {
  const out = [];
  const max = Math.max(a.length, b.length);
  for (let i = 0; i < max; i++) {
    if (i < b.length) out.push(b[i]);
    if (i < a.length) out.push(a[i]);
  }
  return out;
}

const TOPIC_MODULES = [
  TR_C2_T01,
  TR_C2_T02,
  { topic: TR_C2_T03A.topic, entries: interleave(TR_C2_T03A.entries, TR_C2_T03B.entries) },
  { topic: TR_C2_T04A.topic, entries: [...TR_C2_T04A.entries, ...TR_C2_T04B.entries] },
  { topic: TR_C2_T05A.topic, entries: [...TR_C2_T05A.entries, ...TR_C2_T05B.entries] },
  { topic: TR_C2_T06A.topic, entries: [...TR_C2_T06A.entries, ...TR_C2_T06B.entries] },
  { topic: TR_C2_T07A.topic, entries: [...TR_C2_T07A.entries, ...TR_C2_T07B.entries] },
  { topic: TR_C2_T08A.topic, entries: [...TR_C2_T08A.entries, ...TR_C2_T08B.entries] },
  { topic: TR_C2_T09A.topic, entries: [...TR_C2_T09A.entries, ...TR_C2_T09B.entries] },
  { topic: TR_C2_T10A.topic, entries: [...TR_C2_T10A.entries, ...TR_C2_T10B.entries] },
  { topic: TR_C2_T11A.topic, entries: [...TR_C2_T11A.entries, ...TR_C2_T11B.entries] },
  { topic: TR_C2_T12A.topic, entries: [...TR_C2_T12A.entries, ...TR_C2_T12B.entries] },
  { topic: TR_C2_T13A.topic, entries: [...TR_C2_T13A.entries, ...TR_C2_T13B.entries] },
  { topic: TR_C2_T14A.topic, entries: [...TR_C2_T14A.entries, ...TR_C2_T14B.entries] },
];

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2 = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const b1 = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));
  const b2 = JSON.parse(fs.readFileSync(B2_FILE, 'utf8'));
  const c1 = JSON.parse(fs.readFileSync(C1_FILE, 'utf8'));
  const prevWords = new Set([
    ...(a1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(a2.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(b1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(b2.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(c1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
  ]);

  const topicOrder = TOPIC_MODULES.map((m) => m.topic);
  const allRows = [];
  for (const mod of TOPIC_MODULES) {
    for (const row of mod.entries) {
      const [w, p, m, ex, exFa] = row;
      allRows.push([w, p, mod.topic, m, ex, exFa]);
    }
  }
  for (const row of [
    ...TR_C2_TOPUP_1,
    ...TR_C2_TOPUP_2,
    ...TR_C2_TOPUP_3,
    ...TR_C2_TOPUP_4,
    ...TR_C2_TOPUP_5,
    ...TR_C2_TOPUP_6,
    ...TR_C2_TOPUP_7,
  ]) {
    allRows.push(row);
  }

  const seen = new Set();
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validTurkishRe = /^[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû’'\-\s,]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const persianRe = /[\u0600-\u06FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedPrev = {};
  const skippedDup = {};

  for (const row of allRows) {
    const [rawW, p, rawT, m, ex, exFa] = row;
    const w = String(rawW || '').trim();
    const t = String(rawT || '').trim();
    const key = w.toLocaleLowerCase('tr-TR');

    if (!byTopic.has(t)) {
      issues.push(`Unknown topic "${t}" for "${w}"`);
      continue;
    }
    if (!validTurkishRe.test(w) || persianRe.test(w) || persianRe.test(ex)) {
      issues.push(`Invalid Turkish text: "${w}" (${t})`);
      continue;
    }
    if (prevWords.has(key)) {
      skippedPrev[t] = (skippedPrev[t] || 0) + 1;
      continue;
    }
    if (seen.has(key)) {
      skippedDup[t] = (skippedDup[t] || 0) + 1;
      continue;
    }
    const bucket = byTopic.get(t);
    if (bucket.length >= 250) continue;

    seen.add(key);

    const pr = turkishC2ToPersianPron(w);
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
    for (const err of issues.slice(0, 80)) console.error('  -', err);
  }

  const deficits = [];
  let totalAccepted = 0;
  for (let i = 0; i < topicOrder.length; i++) {
    const t = topicOrder[i];
    const count = byTopic.get(t).length;
    totalAccepted += count;
    if (count < 250) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/250 (need ${250 - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== 14 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/3500 | TOPIC COUNT=${topicOrder.length} (expected 14)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped vs A1..C1:', JSON.stringify(skippedPrev));
    console.error('Skipped internal duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `tr_c2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 3500) {
    console.error(`EXPECTED 3500 unique TR C2 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'tr',
    level: 'c2',
    standard: 'TÖMER · C2',
    totalWords: entries.length,
    cumulativeWords: prevWords.size + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique TR C2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped vs A1..C1:', JSON.stringify(skippedPrev));
  console.log('Skipped internal dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 12).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
