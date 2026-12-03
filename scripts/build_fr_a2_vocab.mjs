#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { frenchToPersianPron } from './build_fr_a1_vocab.mjs';
import { FR_A2_PART_1 } from './vocab_data/fr_a2_part1.mjs';
import { FR_A2_PART_2 } from './vocab_data/fr_a2_part2.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/a1.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/fr');
const OUT_FILE = path.join(OUT_DIR, 'a2.json');

const FR_A2_PRON_OVERRIDES = {
  'hier': 'یِر',
  'demain': 'دُمَن',
  'maintenant': 'مَنتُنان',
  'seconde': 'سُگُند',
  'siècle': 'سیِکل',
  'calendrier': 'کالانْدریِه',
  'avis': 'آوی',
  'conseil': 'کُنسِی',
  'explication': 'اِکسپلیکاسیُن',
  'exemple': 'اِگزانپل',
  'accueil': 'آکُی',
  'orgueil': 'اُرگُی',
  'fauteuil': 'فُتُی',
  'écureuil': 'اِکورُی',
  'jumeau': 'ژومو',
  'veuf': 'وُف',
  'fiancé': 'فیانسِه',
  'compagnon': 'کُمپانیُن',
  'gentil': 'ژانتی',
  'sympathique': 'سَمپاتیک',
  'égoïste': 'اِگُئیست',
  'honnête': 'اُنِت',
  'paresseux': 'پارِسو',
  'drôle': 'درُل',
  'ennui': 'آنویی',
  'inquiétude': 'اَنکیِتود',
  'inquiet': 'اَنکیِه',
  'fier': 'فیِر',
  'fierté': 'فیِرتِه',
  'épuisé': 'اِپوییزِه',
  'miel': 'میِل',
  'bœuf': 'بُف',
  'porc': 'پُر',
  'agneau': 'آنیو',
  'thon': 'تُن',
  'saumon': 'سُمُن',
  'petit pois': 'پُتی پوآ',
  'ail': 'آی',
  'persil': 'پِرسی',
  'poêle': 'پوآل',
  'nappe': 'ناپ',
  'immeuble': 'ایمُبل',
  'studio': 'ستودیو',
  'boîte aux lettres': 'بوآت اُ لِتر',
  'lave-linge': 'لاو‌لَنژ',
  'lave-vaisselle': 'لاو‌وِسِل',
  'micro-ondes': 'میکرو‌اُند',
  'grille-pain': 'گریی‌‌پَن',
  'fer à repasser': 'فِر آ رُپاسِه',
  'vaisselle': 'وِسِل',
  'compte': 'کُنت',
  'espèces': 'اِسپِس',
  'carte bancaire': 'کارت بانکِر',
  'reçu': 'رُسو',
  'coût': 'کو',
  'budget': 'بودژِه',
  'cuir': 'کوییر',
  'soie': 'سوآ',
  'colis': 'کُلی',
  'guichet': 'گیشِه',
  'pressing': 'پرِسینگ',
  'camping': 'کامپینگ',
  'chambre d\'hôtes': 'شانبر دُت',
  'carte postale': 'کارت پُستال',
  'aller-retour': 'آلِه رُتور',
  'aller simple': 'آلِه سَمپل',
  'piéton': 'پیِتُن',
  'permis': 'پِرمی',
  'station-service': 'ستاسیُن سِرویس',
  'parking': 'پارکینگ',
  'embouteillage': 'آمبوتِییاژ',
  'feu rouge': 'فو روژ',
  'rond-point': 'رُن‌پوآن',
  'ceinture de sécurité': 'سَنتور دُ سِکوریتِه',
  'pneu': 'پنو',
  'emploi': 'آمپلوآ',
  'curriculum vitae': 'کوریکولُم ویتِه',
  'temps plein': 'تان پلَن',
  'temps partiel': 'تان پارسیِل',
  'chômage': 'شُماژ',
  'comptable': 'کُنتابل',
  'informaticien': 'اَنفُرماتیسیَن',
  'pharmacien': 'فارماسیَن',
  'mécanicien': 'مِکانیسیَن',
  'électricité': 'اِلِکتریسیتِه',
  'emploi du temps': 'آمپلوآ دو تان',
  'salle de classe': 'سال دُ کلاس',
  'amphithéâtre': 'آنفی‌تِآتر',
  'mathématiques': 'ماتِماتیک',
  'physique': 'فیزیک',
  'chimie': 'شیمی',
  'savoir-faire': 'ساووآر فِر',
  'examen': 'اِگزامَن',
  'os': 'اُس',
  'poignet': 'پوآنیِه',
  'cheville': 'شُوی',
  'ongle': 'اُنگل',
  'allergie': 'آلِرژی',
  'kinésithérapeute': 'کینِزیتِراپُت',
  'ophtalmologue': 'اُفتالمُلُگ',
  'hygiène': 'ایژیِن',
  'brosse à dents': 'برُس آ دان',
  'shampooing': 'شامپوآن',
  'smartphone': 'سمارتفُن',
  'wi-fi': 'وی‌فی',
  'mot de passe': 'مُ دُ پاس',
  'pièce jointe': 'پیِس ژوآنت',
  'réseau social': 'رِزو سُسیال',
  'interview': 'اَنتِرویو',
  'bande dessinée': 'باند دِسینِه',
  'pièce de théâtre': 'پیِس دُ تِآتر',
  'guitare': 'گیتار',
  'violon': 'ویُلُن',
  'météo': 'مِتِئو',
  'brouillard': 'بروییار',
  'île': 'ایل',
  'champ': 'شان',
  'coq': 'کُک',
  'loup': 'لو',
  'ours': 'اورس',
  'abeille': 'آبِی',
  'ski': 'سکی',
  'basket': 'باسکِت',
  'volley': 'وُلِه',
  'rugby': 'روگبی',
  'yoga': 'یُگا',
  'match': 'ماچ',
  'se souvenir': 'سُ سووُنیر',
  'essayer': 'اِسِییِه',
  'réussir': 'رِئوسیر',
  'envoyer': 'آنوآیِه',
  'suivre': 'سویور',
  'exact': 'اِگزاکت',
  'tranquille': 'ترانکیل',
  'bruyant': 'بروییان',
  'puis': 'پویی',
  'donc': 'دُنک',
  'alors': 'آلُر',
  'sûr': 'سور',
  'faux': 'فو',
  'vrai': 'ورِه',
  'entier': 'آنتیِه',
  'complet': 'کُمپلِه',
  'mou': 'مو',
  'doux': 'دو',
  'léger': 'لِژِه',
  'lourd': 'لور',
  'master': 'ماستِر',
  'environnement': 'آنویرُنمان',
};

function getFrA2Pron(word) {
  const norm = String(word || '').trim().toLowerCase().replace(/’/g, "'");
  if (FR_A2_PRON_OVERRIDES[norm]) return FR_A2_PRON_OVERRIDES[norm];
  return frenchToPersianPron(word);
}

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const prevWords = new Set(a1.entries.map((e) => e.w.trim().toLowerCase()));

  const all = [...FR_A2_PART_1, ...FR_A2_PART_2];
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
      overlaps.push(key);
      continue;
    }
    if (seen.has(key)) {
      duplicates.push(key);
      continue;
    }
    seen.add(key);

    const pr = getFrA2Pron(w);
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
      id: `fr_a2_${String(entries.length + 1).padStart(4, '0')}`,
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
    console.error('OVERLAPS WITH FR A1:', overlaps);
    process.exit(1);
  }
  if (duplicates.length > 0) {
    console.error('DUPLICATES FOUND:', duplicates);
    process.exit(1);
  }
  if (entries.length !== 700) {
    console.error(`EXPECTED 700 unique FR A2 words, got ${entries.length}`);
    console.error('Topic breakdown:', topicCounts);
    process.exit(1);
  }

  const topicNames = Object.keys(topicCounts);
  if (topicNames.length !== 14 || !topicNames.every((k) => topicCounts[k] === 50)) {
    console.error('TOPIC BREAKDOWN NOT 14x50:', topicCounts);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'fr',
    level: 'a2',
    standard: 'DELF A2 · FLELex',
    totalWords: entries.length,
    cumulativeWords: a1.entries.length + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique FR A2 words (cumulative ${payload.cumulativeWords}) across ${topicNames.length} topics`);
  console.log('Topic breakdown:', topicCounts);
}

build();
