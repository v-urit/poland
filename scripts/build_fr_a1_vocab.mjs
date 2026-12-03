#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { FR_A1_PART_1 } from './vocab_data/fr_a1_part1.mjs';
import { FR_A1_PART_2 } from './vocab_data/fr_a1_part2.mjs';

const ROOT = process.cwd();
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/fr');
const OUT_FILE = path.join(OUT_DIR, 'a1.json');

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const frLexRaw = lexicons.fr || {};
const frLex = Object.fromEntries(
  Object.entries(frLexRaw).map(([k, v]) => [
    k,
    String(v).replace(/([بپتثجچحخدذرزژسشصضطظعغفقکگلمن])آ/g, '$1ا'),
  ]),
);

export const FR_PRON_OVERRIDES = {
  ...frLex,
  'de': 'دُ',
  'du': 'دو',
  'des': 'دِه',
  'le': 'لُ',
  'la': 'لا',
  'les': 'لِه',
  'se': 'سُ',
  'ce': 'سُ',
  'ces': 'سِه',
  'me': 'مُ',
  'te': 'تُ',
  'ne': 'نُ',
  'je': 'ژُ',
  'en': 'آن',
  'au': 'اُ',
  'aux': 'اُ',
  'une': 'اون',
  'mes': 'مِه',
  'tes': 'تِه',
  'ses': 'سِه',
  'monsieur': 'مُسیو',
  'madame': 'مادام',
  'mademoiselle': 'مادموآزِل',
  'femme': 'فام',
  'homme': 'اُم',
  'enfant': 'آنفان',
  'fille': 'فی',
  'fils': 'فیس',
  'famille': 'فامی',
  'sœur': 'سُر',
  'cœur': 'کُر',
  'œil': 'اُی',
  'yeux': 'یو',
  'œuf': 'اُف',
  'bœuf': 'بُف',
  'eau': 'اُو',
  'oiseau': 'وآزو',
  'beaucoup': 'بُکو',
  'aujourd\'hui': 'اُژوردویی',
  'aujourd’hui': 'اُژوردویی',
  'hier': 'یِر',
  'demain': 'دُمَن',
  'maintenant': 'مَنتُنان',
  'temps': 'تان',
  'printemps': 'پرَنتان',
  'automne': 'اُتُن',
  'hiver': 'ایوِر',
  'été': 'اِتِه',
  'un': 'اَن',
  'deux': 'دو',
  'trois': 'تروآ',
  'quatre': 'کاتر',
  'cinq': 'سَنک',
  'six': 'سیس',
  'sept': 'سِت',
  'huit': 'ویت',
  'neuf': 'نُف',
  'dix': 'دیس',
  'onze': 'اُنز',
  'douze': 'دوز',
  'treize': 'ترِز',
  'quatorze': 'کاتُرز',
  'quinze': 'کَنز',
  'seize': 'سِز',
  'vingt': 'وَن',
  'trente': 'ترانت',
  'quarante': 'کارانت',
  'cinquante': 'سَنکانت',
  'soixante': 'سوآسانت',
  'cent': 'سان',
  'mille': 'میل',
  'zéro': 'زِرو',
  'ville': 'ویل',
  'village': 'ویلاژ',
  'tranquille': 'ترانکیل',
  'pays': 'پِیی',
  'paysage': 'پِییزاژ',
  'boulangerie': 'بولانژُری',
  'pharmacie': 'فارماسی',
  'bibliothèque': 'بیبلیُتِک',
  'restaurant': 'رِستُران',
  'appartement': 'آپارتُمان',
  'vêtement': 'وِتمان',
  'médicament': 'مِدیکامان',
  'hôpital': 'اُپیتال',
  'hôtel': 'اُتِل',
  'heure': 'اُر',
  'heureux': 'اُرو',
  'heureuse': 'اُروز',
  'château': 'شاتو',
  'gâteau': 'گاتو',
  'bateau': 'باتو',
  'manteau': 'مانتو',
  'chapeau': 'شاپو',
  'bureau': 'بورو',
  'couteau': 'کوتو',
  'tableau': 'تابلو',
  'cadeau': 'کادو',
  'nouveau': 'نووو',
  'beau': 'بو',
  'chaud': 'شو',
  'froid': 'فروآ',
  'droit': 'دروآ',
  'droite': 'دروآت',
  'gauche': 'گُش',
  'voiture': 'وآتور',
  'voyage': 'وآیاژ',
  'voyager': 'وآیاژِه',
  'moyen': 'موآیَن',
  'citoyen': 'سیتوآیَن',
  'examen': 'اِگزامَن',
  'exercice': 'اِگزِرسیس',
  'exemple': 'اِگزانپل',
  'exact': 'اِگزاکت',
  'taxi': 'تاکسی',
  'bus': 'بوس',
  'autobus': 'اُتُبوس',
  'métro': 'مِترو',
  'train': 'ترَن',
  'avion': 'آویُن',
  'vélo': 'وِلو',
  'billet': 'بییِه',
  'ticket': 'تیکِه',
  'buffet': 'بوفِه',
  'poulet': 'پولِه',
  'beignet': 'بِنیِه',
  'guichet': 'گیشِه',
  'projet': 'پرُژِه',
  'objet': 'اُبژِه',
  'sujet': 'سوژِه',
  'budget': 'بودژِه',
  'secret': 'سُکرِه',
  'complet': 'کُمپلِه',
  'forêt': 'فُرِه',
  'arrêt': 'آرِه',
  'prêt': 'پرِه',
  'intérêt': 'اَنتِرِه',
  'être': 'اِتر',
  'avoir': 'آووآر',
  'faire': 'فِر',
  'aller': 'آلِه',
  'venir': 'وُنیر',
  'voir': 'ووآر',
  'savoir': 'ساووآر',
  'pouvoir': 'پوووآر',
  'vouloir': 'وولوآر',
  'devoir': 'دُووآر',
  'boire': 'بوآر',
  'croire': 'کروآر',
  'lire': 'لیر',
  'écrire': 'اِکریر',
  'dire': 'دیر',
  'rire': 'ریر',
  'sourire': 'سورییر',
  'prendre': 'پراندْر',
  'comprendre': 'کُمپراندْر',
  'apprendre': 'آپراندْر',
  'attendre': 'آتاندْر',
  'entendre': 'آنتاندْر',
  'vendre': 'واندْر',
  'répondre': 'رِپُندْر',
  'connaître': 'کُنِتر',
  'mettre': 'مِتر',
  'permettre': 'پِرمِتر',
  'promettre': 'پرُمِتر',
  'vivre': 'ویور',
  'suivre': 'سویور',
  'ouvrir': 'اووْریر',
  'offrir': 'اُفریر',
  'dormir': 'دُرمیر',
  'partir': 'پارتیر',
  'sortir': 'سُرتیر',
  'servir': 'سِرویر',
  'sentir': 'سانتیر',
  'finir': 'فینیر',
  'choisir': 'شوآزیر',
  'réussir': 'رِئوسیر',
  'remplir': 'رامپلیر',
  'grandir': 'گراندیر',
  'payer': 'پِییِه',
  'essayer': 'اِسِییِه',
  'envoyer': 'آنوآیِه',
  'nettoyer': 'نِتوآیِه',
  'ennuyer': 'آنوییِه',
  'appuyer': 'آپوییِه',
  'habiter': 'آبیتِه',
  'heureux': 'اُرو',
  'gentil': 'ژانتی',
  'outil': 'اوتی',
  'fusil': 'فوزی',
  'persil': 'پِرسی',
  'août': 'اوت',
  'yaourt': 'یائورت',
  'week-end': 'ویک‌اِند',
  'football': 'فوتبال',
  'tennis': 'تِنیس',
  'sandwich': 'ساندویچ',
  'téléphone': 'تِلِفُن',
  'télévision': 'تِلِویزیُن',
  'ordinateur': 'اُردیناتُر',
  'internet': 'اَنتِرنِت',
  'email': 'ایمِیل',
  'photo': 'فُتو',
  'cinéma': 'سینِما',
  'musique': 'موزیک',
  'théâtre': 'تِآتر',
  'musée': 'موزِه',
  'lycée': 'لیسِه',
  'idée': 'ایدِه',
  'année': 'آنِه',
  'journée': 'ژورنِه',
  'soirée': 'سوآرِه',
  'matinée': 'ماتینِه',
  'entrée': 'آنترِه',
  'sortie': 'سُرتی',
  'vie': 'وی',
  'pluie': 'پلویی',
  'nuit': 'نویی',
  'bruit': 'برویی',
  'fruit': 'فرویی',
  'cuisine': 'کویزین',
  'cuillère': 'کوییِر',
  'juillet': 'ژوییِه',
  'juin': 'ژوئَن',
  'février': 'فِوریِه',
  'janvier': 'ژانویِه',
  'mars': 'مارس',
  'avril': 'آوریل',
  'mai': 'مِه',
  'septembre': 'سِپتامبر',
  'octobre': 'اُکتُبر',
  'novembre': 'نُوامبر',
  'décembre': 'دِسامبر',
  'lundi': 'لَندی',
  'mardi': 'ماردی',
  'mercredi': 'مِرکرُدی',
  'jeudi': 'ژُدی',
  'vendredi': 'واندرُدی',
  'samedi': 'سامدی',
  'dimanche': 'دیمانش',
  'avec': 'آوِک',
  'sans': 'سان',
  'dans': 'دان',
  'sur': 'سور',
  'sous': 'سو',
  'chez': 'شِه',
  'vers': 'وِر',
  'pour': 'پور',
  'par': 'پار',
  'mais': 'مِه',
  'ou': 'او',
  'et': 'اِه',
  'donc': 'دُنک',
  'car': 'کار',
  'parce que': 'پارس کُ',
  'très': 'ترِه',
  'trop': 'ترو',
  'plus': 'پلو',
  'moins': 'موآن',
  'bien': 'بیَن',
  'mal': 'مال',
  'toujours': 'توژور',
  'jamais': 'ژامِه',
  'souvent': 'سووان',
  'parfois': 'پارفوآ',
  'aussi': 'اُسی',
  'encore': 'آنکُر',
  'déjà': 'دِژا',
  'bientôt': 'بیَنتو',
  'tard': 'تار',
  'tôt': 'تو',
  'vite': 'ویت',
  'lentement': 'لانتُمان',
  'ici': 'ایسی',
  'là': 'لا',
  'là-bas': 'لابا',
  'partout': 'پارتو',
  'rien': 'ریَن',
  'tout': 'تو',
  'tous': 'توس',
  'quelque': 'کِلکُ',
  'chaque': 'شاک',
  'autre': 'اُتر',
  'même': 'مِم',
  'seul': 'سُل',
  'ensemble': 'آنسامبل',
  'beaucoup de': 'بُکو دُ',
  'peu': 'پو',
  'assez': 'آسِه',
  'combien': 'کُمبیَن',
  'comment': 'کُمان',
  'pourquoi': 'پورکوآ',
  'quand': 'کان',
  'qui': 'کی',
  'que': 'کُ',
  'quoi': 'کوآ',
  'quel': 'کِل',
  'quelle': 'کِل',
  'est-ce que': 'اِس کُ',
  'il y a': 'ایل یا',
  's\'il vous plaît': 'سیل وو پلِه',
  's’il vous plaît': 'سیل وو پلِه',
  's\'il te plaît': 'سیل تُ پلِه',
  'de rien': 'دُ ریَن',
  'à bientôt': 'آ بیَنتو',
  'à demain': 'آ دُمَن',
  'à tout à l\'heure': 'آ توت آ لُر',
  'bonne journée': 'بُن ژورنِه',
  'bonne soirée': 'بُن سوآرِه',
  'bonne nuit': 'بُن نویی',
  'bon appétit': 'بُن آپِتی',
  'bon voyage': 'بُن وآیاژ',
  'bon courage': 'بُن کوراژ',
  'bienvenue': 'بیَن‌وُنو',
  'enchanté': 'آنشانتِه',
  'excusez-moi': 'اِکسکوزِه موآ',
  'je vous en prie': 'ژُ ووز آن پری',
  'ça va': 'سا وا',
  'd\'accord': 'داکُر',
  'bien sûr': 'بیَن سور',
  'peut-être': 'پُتِتر',
  'tout de suite': 'تود سویت',
  'en retard': 'آن رُتار',
  'à l\'heure': 'آ لُر',
  'en avance': 'آن آوانس',
  'au revoir': 'اُو رُووآر',
  'au secours': 'اُو سُکور',
  'félicitations': 'فِلیسیتاسیُن',
  'joyeux anniversaire': 'ژوآیو آنیوِرسِر',
  'bonne année': 'بُن آنِه',
  'bonne chance': 'بُن شانس',
  'à bientôt': 'آ بیَنتو',
  'à plus tard': 'آ پلو تار',
  'pas de problème': 'پا دُ پرُبلِم',
  'je ne sais pas': 'ژُ نُ سِه پا',
  'je suis désolé': 'ژُ سوی دِزُلِه',
  'corps': 'کُر',
  'doigt': 'دوآ',
  'blanc': 'بلان',
  'oignon': 'اُنیُن',
  'sud': 'سود',
  'est': 'اِست',
  'cher': 'شِر',
  'mer': 'مِر',
  'fer': 'فِر',
  'tee-shirt': 'تی‌شِرت',
  'salle de bains': 'سال دُ بَن',
  'petit-déjeuner': 'پُتی‌دِژُنِه',
};

function frConsonant(ch, next, prev) {
  switch (ch) {
    case 'b': return 'ب';
    case 'c': return (next && 'eiyéèêëîï'.includes(next)) ? 'س' : 'ک';
    case 'd': return 'د';
    case 'f': return 'ف';
    case 'g': return (next && 'eiyéèêëîï'.includes(next)) ? 'ژ' : 'گ';
    case 'j': return 'ژ';
    case 'k': return 'ک';
    case 'l': return 'ل';
    case 'm': return 'م';
    case 'n': return 'ن';
    case 'p': return 'پ';
    case 'q': return 'ک';
    case 'r': return 'ر';
    case 's': {
      const vowels = 'aeiouyéèêëàâôöùûüîïœ';
      return (prev && next && vowels.includes(prev) && vowels.includes(next)) ? 'ز' : 'س';
    }
    case 't': return 'ت';
    case 'v':
    case 'w': return 'و';
    case 'x': return 'کس';
    case 'z': return 'ز';
    default: return '';
  }
}

function finishPersianEndVowel(s) {
  let out = s
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/^[\u064E\u064F\u0650]+/, '')
    .replace(/نن/g, 'ن');
  if (out.endsWith('ِ')) out = `${out.slice(0, -1)}ِه`;
  else if (out.endsWith('ُ')) out = `${out.slice(0, -1)}و`;
  else if (out.endsWith('َ')) out = `${out.slice(0, -1)}ا`;
  return out;
}

function transcribeFrenchSingle(raw) {
  const norm = raw.trim().toLowerCase().replace(/’/g, "'");
  if (!norm) return '';
  if (FR_PRON_OVERRIDES[norm]) return FR_PRON_OVERRIDES[norm];

  // Handle hyphenated words
  if (norm.includes('-')) {
    return norm.split('-').map((p) => transcribeFrenchSingle(p)).filter(Boolean).join('‌');
  }

  // Handle French apostrophe elisions (l', d', j', s', n', m', t', c', qu')
  const apo = norm.indexOf("'");
  if (apo >= 1 && apo <= 2 && apo < norm.length - 1) {
    const pfx = norm.slice(0, apo);
    const rest = norm.slice(apo + 1);
    const pfxMap = {
      l: 'ل', d: 'د', j: 'ژ', m: 'م',
      t: 'ت', s: 'س', n: 'ن', c: 'س', qu: 'ک',
    };
    const pfxFa = pfxMap[pfx] || '';
    const restFa = FR_PRON_OVERRIDES[rest] || transcribeFrenchSingle(rest);
    if (restFa.startsWith('آ')) return `${pfxFa}ا${restFa.slice(1)}`;
    if (restFa.startsWith('اِ')) return `${pfxFa}ِ${restFa.slice(2)}`;
    if (restFa.startsWith('اُ')) return `${pfxFa}ُ${restFa.slice(2)}`;
    if (restFa.startsWith('اَ')) return `${pfxFa}َ${restFa.slice(2)}`;
    if (restFa.startsWith('ای')) return `${pfxFa}ی${restFa.slice(2)}`;
    if (restFa.startsWith('او')) return `${pfxFa}و${restFa.slice(2)}`;
    return `${pfxFa}${restFa}`;
  }

  const w = norm.replace(/[^a-zàâäéèêëîïôöùûüÿçœæ]/g, '');
  if (!w) return '';

  let endLimit = w.length;
  if (w.length >= 4 && w.endsWith('ent') && !w.endsWith('ment')) {
    // Keep -ent for nouns/adjectives/adverbs; only silent on 3pl verbs (rare as lemma)
  }
  if (w.length >= 3 && w.endsWith('es') && w !== 'les' && w !== 'des' && w !== 'mes' && w !== 'tes' && w !== 'ses' && w !== 'ces') {
    endLimit = w.length - 2;
  } else if (w.length >= 3 && w.endsWith('e') && !w.endsWith('ée')) {
    endLimit = w.length - 1;
  } else if (w.length >= 3 && w.endsWith('ée')) {
    endLimit = w.length - 1;
  } else if (w.length >= 3 && 'stdpxz'.includes(w[w.length - 1]) && !w.endsWith('st') && !w.endsWith('ct')) {
    endLimit = w.length - 1;
  }

  let out = '';
  let i = 0;
  const vowelsAll = 'aeiouyàâäéèêëîïôöùûüÿœæ';
  const afterShort = () => out.endsWith('ِ') || out.endsWith('ُ') || out.endsWith('َ');

  while (i < endLimit) {
    const rem = w.slice(i, endLimit);
    const isStart = out.length === 0;
    const needCarrier = isStart || afterShort();
    const nextAfter = (len) => (i + len < w.length ? w[i + len] : null);
    const notFollowedByVowelOrNasal = (len) => {
      const na = nextAfter(len);
      return !na || !(vowelsAll + 'nm').includes(na);
    };

    if (rem.startsWith('eau')) { out += needCarrier ? 'اُ' : 'ُ'; i += 3; }
    else if (rem.startsWith('ss')) { out += 'س'; i += 2; }
    else if (rem.startsWith('cc') && nextAfter(2) && 'eiyéèêëîï'.includes(nextAfter(2))) { out += 'کس'; i += 2; }
    else if (rem.startsWith('sc') && nextAfter(2) && 'eiyéèêëîï'.includes(nextAfter(2))) { out += 'س'; i += 2; }
    else if (rem.startsWith('tion')) { out += 'سیُن'; i += 4; }
    else if (rem.startsWith('sion')) { out += 'زیُن'; i += 4; }
    else if (w.slice(i).startsWith('tient') && i > 0 && vowelsAll.includes(w[i - 1])) { out += 'سیان'; i += Math.min(5, endLimit - i); }
    else if (rem.startsWith('tience') && i > 0 && vowelsAll.includes(w[i - 1])) { out += 'سیانس'; i += 6; }
    else if (rem.startsWith('tiel') && i > 0 && vowelsAll.includes(w[i - 1])) { out += 'سیِل'; i += 4; }
    else if (rem.startsWith('tial') && i > 0 && vowelsAll.includes(w[i - 1])) { out += 'سیال'; i += 4; }
    else if (rem.startsWith('ien') && notFollowedByVowelOrNasal(3) && nextAfter(3) !== 't') { out += 'یَن'; i += 3; }
    else if (rem.startsWith('euill')) { out += needCarrier ? 'اُی' : 'ُی'; i += 5; }
    else if (rem.startsWith('euil') && i + 4 === endLimit) { out += needCarrier ? 'اُی' : 'ُی'; i += 4; }
    else if (rem.startsWith('eill')) { out += needCarrier ? 'اِی' : 'ِی'; i += 4; }
    else if (rem.startsWith('eil') && i + 3 === endLimit) { out += needCarrier ? 'اِی' : 'ِی'; i += 3; }
    else if (rem.startsWith('aill')) { out += needCarrier ? 'آی' : 'ای'; i += 4; }
    else if (rem.startsWith('ail') && i + 3 === endLimit) { out += needCarrier ? 'آی' : 'ای'; i += 3; }
    else if (rem.startsWith('ille')) { out += 'ی'; i += 4; }
    else if (rem.startsWith('ill') && i > 0) { out += 'ی'; i += 3; }
    else if (rem.startsWith('ch') && nextAfter(2) && !vowelsAll.includes(nextAfter(2))) { out += 'ک'; i += 2; }
    else if (rem.startsWith('ch')) { out += 'ش'; i += 2; }
    else if (rem.startsWith('ph')) { out += 'ف'; i += 2; }
    else if (rem.startsWith('gn')) { out += 'نی'; i += 2; }
    else if (rem.startsWith('qu')) { out += 'ک'; i += 2; }
    else if (rem.startsWith('gu') && nextAfter(2) && 'eiéèêëîï'.includes(nextAfter(2))) {
      out += 'گ'; i += 2;
    } else if (rem.startsWith('ou') || rem.startsWith('où') || rem.startsWith('oû')) {
      out += needCarrier ? 'او' : 'و'; i += 2;
    } else if (rem.startsWith('oy') && nextAfter(2) && vowelsAll.includes(nextAfter(2))) {
      out += 'وآی'; i += 2;
    } else if (rem.startsWith('ay') && nextAfter(2) && vowelsAll.includes(nextAfter(2))) {
      out += needCarrier ? 'اِی' : 'ِی'; i += 2;
    } else if (rem.startsWith('oi') || rem.startsWith('oy')) {
      out += 'وآ'; i += 2;
    } else if (rem.startsWith('au') || rem.startsWith('eu') || rem.startsWith('œu')) {
      out += needCarrier ? 'اُ' : 'ُ'; i += 2;
    } else if ((rem.startsWith('ain') || rem.startsWith('ein') || rem.startsWith('aim')) && notFollowedByVowelOrNasal(3)) {
      out += needCarrier ? 'اَن' : 'َن'; i += 3;
    } else if (rem.startsWith('ai') || rem.startsWith('ei') || rem.startsWith('aî')) {
      out += needCarrier ? 'اِ' : 'ِ'; i += 2;
    } else if (rem === 'er' && i > 0 && w.endsWith('er') && w.length >= 4) {
      out += 'ِه'; i += 2;
    } else if (rem === 'ez' && i > 0) {
      out += 'ِه'; i += 2;
    } else if (
      (rem.startsWith('an') || rem.startsWith('am') || rem.startsWith('en') || rem.startsWith('em')) &&
      notFollowedByVowelOrNasal(2)
    ) {
      out += needCarrier ? 'آن' : 'ان'; i += 2;
    } else if ((rem.startsWith('on') || rem.startsWith('om')) && notFollowedByVowelOrNasal(2)) {
      out += needCarrier ? 'اُن' : 'ُن'; i += 2;
    } else if (
      (rem.startsWith('in') || rem.startsWith('im') || rem.startsWith('yn') || rem.startsWith('ym') || rem.startsWith('un') || rem.startsWith('um')) &&
      notFollowedByVowelOrNasal(2)
    ) {
      out += needCarrier ? 'اَن' : 'َن'; i += 2;
    } else if (rem.length >= 2 && rem[0] === rem[1] && !vowelsAll.includes(rem[0])) {
      out += frConsonant(rem[0], rem.length > 2 ? rem[2] : null, i > 0 ? w[i - 1] : null);
      i += 2;
    } else {
      const ch = w[i];
      const next = i + 1 < w.length ? w[i + 1] : null;
      const prev = i > 0 ? w[i - 1] : null;
      switch (ch) {
        case 'h': break;
        case 'a': case 'à': case 'â': case 'ä':
          out += needCarrier ? 'آ' : 'ا';
          break;
        case 'é': case 'è': case 'ê': case 'ë':
          out += needCarrier ? 'اِ' : 'ِ';
          break;
        case 'e':
          out += needCarrier ? 'اِ' : 'ِ';
          break;
        case 'i': case 'î': case 'ï': case 'y': case 'ÿ':
          out += needCarrier ? 'ای' : 'ی';
          break;
        case 'o': case 'ô': case 'ö': case 'œ':
          out += needCarrier ? 'اُ' : 'ُ';
          break;
        case 'u': case 'ù': case 'û': case 'ü':
          out += needCarrier ? 'او' : 'و';
          break;
        case 'æ':
          out += needCarrier ? 'اِ' : 'ِ';
          break;
        case 'ç':
          out += 'س';
          break;
        default:
          out += frConsonant(ch, next, prev);
      }
      i += 1;
    }
  }

  return finishPersianEndVowel(out);
}

export function frenchToPersianPron(rawWord) {
  const norm = String(rawWord || '').trim().toLowerCase().replace(/’/g, "'");
  if (!norm) return '';
  if (FR_PRON_OVERRIDES[norm]) return FR_PRON_OVERRIDES[norm];

  const parts = norm.split(/\s+/).filter(Boolean);
  const pr = parts.map((p) => transcribeFrenchSingle(p)).filter(Boolean).join(' ');
  return pr
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .trim();
}

function build() {
  const all = [...FR_A1_PART_1, ...FR_A1_PART_2];
  const seen = new Set();
  const duplicates = [];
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
    if (seen.has(key)) {
      duplicates.push(key);
      continue;
    }
    seen.add(key);

    const pr = frenchToPersianPron(w);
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
      id: `fr_a1_${String(entries.length + 1).padStart(4, '0')}`,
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
  if (entries.length !== 600) {
    console.error(`EXPECTED 600 unique FR A1 words, got ${entries.length}`);
    console.error('Topic breakdown:', topicCounts);
    process.exit(1);
  }

  const topicNames = Object.keys(topicCounts);
  if (topicNames.length !== 12 || !topicNames.every((k) => topicCounts[k] === 50)) {
    console.error('TOPIC BREAKDOWN NOT 12x50:', topicCounts);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'fr',
    level: 'a1',
    standard: 'DELF A1 · FLELex',
    totalWords: entries.length,
    cumulativeWords: entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique FR A1 words across ${topicNames.length} topics`);
  console.log('Topic breakdown:', topicCounts);
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
