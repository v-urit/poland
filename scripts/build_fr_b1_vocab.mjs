#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { frenchToPersianPron } from './build_fr_a1_vocab.mjs';
import { FR_B1_PART_1 } from './vocab_data/fr_b1_part1.mjs';
import { FR_B1_PART_2 } from './vocab_data/fr_b1_part2.mjs';
import { FR_B1_PART_3 } from './vocab_data/fr_b1_part3.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/a2.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/fr');
const OUT_FILE = path.join(OUT_DIR, 'b1.json');

const FR_B1_PRON_OVERRIDES = {
  'point de vue': 'پوآن دُ وو',
  'accueil': 'آکُی',
  'orgueil': 'اُرگُی',
  'écureuil': 'اِکورُی',
  'chef-d\'œuvre': 'شِف‌دُور',
  'œuvre': 'اُور',
  'start-up': 'ستارت‌آپ',
  'clé usb': 'کلِه او‌اِس‌بِه',
  'gps': 'ژِه‌پِه‌اِس',
  'bug': 'بُگ',
  'podcast': 'پُدکاست',
  'streaming': 'ستریمینگ',
  'webcam': 'وِب‌کام',
  'scanner': 'سکانِر',
  'match nul': 'ماچ نول',
  'score': 'سکُر',
  'record': 'رُکُر',
  'puzzle': 'پُزل',
  'club': 'کلُب',
  'baskets': 'باسکِت',
  'parfum': 'پارفَن',
  'cerf': 'سِر',
  'poids': 'پوآ',
  'gîte': 'ژیت',
  'bail': 'بای',
  'outil': 'اوتی',
  'vis': 'ویس',
  'clou': 'کلو',
  'seau': 'سو',
  'bijou': 'بیژو',
  'bague': 'باگ',
  'foulard': 'فولار',
  'chœur': 'کُر',
  'héros': 'اِرو',
  'suspense': 'سوسپانس',
  'album': 'آلبُم',
  'secondaire': 'سُگُندِر',
  'seconde main': 'سُگُند مَن',
  'bien-être': 'بیَن‌اِتر',
  'sédentarité': 'سِدانتاریتِه',
  'asthme': 'آسم',
  'baleine': 'بالِن',
  'aigle': 'اِگل',
  'oignon': 'اُنیُن',
  'moyen': 'موآیَن',
  'citoyen': 'سیتوآیَن',
  'citoyenneté': 'سیتوآیِن‌تِه',
  'droit': 'دروآ',
  'paix': 'پِه',
  'impôt': 'اَنپو',
  'voix': 'وآ',
  'but': 'بوت',
  'aspect': 'آسپِه',
  'respect': 'رِسپِه',
  'compétent': 'کُمپِتان',
  'franc': 'فران',
  'sec': 'سِک',
  'bref': 'برِف',
  'naïf': 'نائیف',
  'mûr': 'مور',
  'épais': 'اِپِه',
  'frais': 'فرِه',
  'amer': 'آمِر',
  'bas': 'با',
  'exactement': 'اِگزاکتُمان',
  'notamment': 'نُتامان',
  'récemment': 'رِسامان',
  'fréquemment': 'فرِکامان',
  'évidemment': 'اِویدامان',
  'apparemment': 'آپارامان',
  'suffisant': 'سوفیزان',
  'insuffisant': 'اَنسوفیزان',
  'paysage peint': 'پِییزاژ پَن',
  'paysage naturel': 'پِییزاژ ناتورِل',
  'compte rendu': 'کُنت راندو',
  'compteur': 'کُنتُر',
  'compter': 'کُنتِه',
  'symptôme': 'سَمپتُم',
  'taux d\'intérêt': 'تو دَنتِرِه',
  'pouvoir d\'achat': 'پوووآر داشا',
  'chiffre d\'affaires': 'شیفر دافِر',
  'offre d\'emploi': 'اُفر دامپلوآ',
  'bourse d\'études': 'بورس دِتود',
  'invité d\'honneur': 'اَنویتِه دُنُر',
  'capture d\'écran': 'کاپتور دِکران',
  'maison d\'édition': 'مِزُن دِدیسیُن',
  'chef d\'orchestre': 'شِف دُرکِستر',
  'film d\'animation': 'فیلم دانیماسیُن',
  'salle d\'attente': 'سال داتانت',
  'service d\'urgence': 'سِرویس دورژانس',
  'économie d\'énergie': 'اِکُنُمی دِنِرژی',
  'source d\'eau': 'سورس دو',
  'couche d\'ozone': 'کوش دُزُن',
  'qualité de l\'air': 'کالیتِه دُ لِر',
  'carte d\'embarquement': 'کارت دانبارکُمان',
  'porte d\'embarquement': 'پُرت دانبارکُمان',
  'plante d\'intérieur': 'پلانت دَنتِریُر',
  'boucle d\'oreille': 'بوکل دُرِی',
  'bon d\'achat': 'بُن داشا',
  'panne d\'électricité': 'پان دِلِکتریسیتِه',
  'd\'abord': 'دابُر',
  'd\'après': 'داپرِه',
  'c\'est pourquoi': 'سِه پورکوآ',
  's\'excuser': 'سِکسکوزِه',
  's\'inquiéter': 'سَنکیِتِه',
  's\'habituer': 'سابیتوِه',
  's\'adapter': 'ساداپتِه',
  's\'entendre': 'سانتاندر',
  's\'installer': 'سَنستالِه',
  's\'entraîner': 'سانترِنِه',
};

function getFrB1Pron(word) {
  const norm = String(word || '').trim().toLowerCase().replace(/’/g, "'");
  if (FR_B1_PRON_OVERRIDES[norm]) return FR_B1_PRON_OVERRIDES[norm];
  return frenchToPersianPron(word);
}

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2 = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const prevWords = new Set([
    ...a1.entries.map((e) => e.w.trim().toLowerCase()),
    ...a2.entries.map((e) => e.w.trim().toLowerCase()),
  ]);

  const all = [...FR_B1_PART_1, ...FR_B1_PART_2, ...FR_B1_PART_3];
  const seen = new Set();
  const duplicates = [];
  const overlaps = [];
  const entries = [];
  const topicCounts = {};

  const validFrenchRe = /^[A-Za-z0-9À-ÿŒœÆæ’'\-\s,]+$/;
  const latinRe = /[A-Za-z0-9]/;
  const leakRe = /[A-Za-z\u0400-\u04FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const row of all) {
    const [rawW, p, t, m, ex, exFa] = row;
    const w = String(rawW || '').trim();
    const key = w.toLowerCase();
    if (!validFrenchRe.test(w)) {
      throw new Error(`Invalid French headword: "${w}"`);
    }
    if (prevWords.has(key)) {
      overlaps.push(`${key} [${t}]`);
      continue;
    }
    if (seen.has(key)) {
      duplicates.push(`${key} [${t}]`);
      continue;
    }
    seen.add(key);

    const pr = getFrB1Pron(w);
    if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      throw new Error(`Invalid Persian pronunciation for "${w}": "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      throw new Error(`Missing meaning/example for "${w}"`);
    }
    if (leakRe.test(m) || leakRe.test(exFa)) {
      throw new Error(`Latin/Cyrillic leak in Persian text for "${w}": m="${m}" exFa="${exFa}"`);
    }

    topicCounts[t] = (topicCounts[t] || 0) + 1;
    entries.push({
      id: `fr_b1_${String(entries.length + 1).padStart(4, '0')}`,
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
    console.error(`OVERLAPS WITH FR A1/A2 (${overlaps.length}):`, overlaps);
    process.exit(1);
  }
  if (duplicates.length > 0) {
    console.error(`DUPLICATES FOUND (${duplicates.length}):`, duplicates);
    process.exit(1);
  }
  if (entries.length !== 1500) {
    console.error(`EXPECTED 1500 unique FR B1 words, got ${entries.length}`);
    console.error('Topic breakdown:', topicCounts);
    process.exit(1);
  }

  const topicNames = Object.keys(topicCounts);
  if (topicNames.length !== 15 || !topicNames.every((k) => topicCounts[k] === 100)) {
    console.error('TOPIC BREAKDOWN NOT 15x100:', topicCounts);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'fr',
    level: 'b1',
    standard: 'DELF B1 · FLELex',
    totalWords: entries.length,
    cumulativeWords: a1.entries.length + a2.entries.length + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique FR B1 words (cumulative ${payload.cumulativeWords}) across ${topicNames.length} topics`);
  console.log('Topic breakdown:', topicCounts);
}

build();
