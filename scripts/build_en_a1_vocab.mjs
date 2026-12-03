import fs from 'node:fs';
import path from 'node:path';
import { EN_A1_PART_1 } from './vocab_data/en_a1_part1.mjs';
import { EN_A1_PART_2 } from './vocab_data/en_a1_part2.mjs';
import { EN_A1_PART_3 } from './vocab_data/en_a1_part3.mjs';
import { EN_A1_PART_4 } from './vocab_data/en_a1_part4.mjs';

const ROOT = process.cwd();
const LEXICON_PATH = path.join(ROOT, 'flutter_app/assets/pronunciation/lexicons.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/en');
const OUT_FILE = path.join(OUT_DIR, 'a1.json');

const lexicons = JSON.parse(fs.readFileSync(LEXICON_PATH, 'utf8'));
const enLex = lexicons.en || {};

// Additional accurate vocalized Persian pronunciations for CEFR A1 words not yet in lexicons.json
const EXTRA_EN_PRON = {
  't-shirt': 'تی‌شِرت',
  'mom': 'مام',
  'dad': 'دَد',
  'okay': 'اُکِی',
  'greeting': 'گریتینگ',
  'teenager': 'تین‌اِیجِر',
  'couple': 'کاپِل',
  'king': 'کینگ',
  'queen': 'کوئین',
  'jam': 'جَم',
  'grape': 'گرِیپ',
  'carrot': 'کَرِت',
  'bean': 'بین',
  'cookie': 'کوکی',
  'yogurt': 'یُوگِرت',
  'flat': 'فلَت',
  'yard': 'یارد',
  'roof': 'روف',
  'stairs': 'ستِرز',
  'hall': 'هال',
  'balcony': 'بَلکُنی',
  'shelf': 'شِلف',
  'cupboard': 'کابِرد',
  'oven': 'آوِن',
  'sink': 'سینک',
  'bath': 'بَث',
  'mirror': 'میرِر',
  'carpet': 'کارپِت',
  'curtain': 'کِرتِن',
  'pillow': 'پیلُو',
  'blanket': 'بلَنکِت',
  'towel': 'تاوِل',
  'soap': 'سُوپ',
  'radio': 'رِیدیُو',
  'umbrella': 'آمبرِلا',
  'object': 'آبجِکت',
  'toy': 'تُی',
  'stamp': 'ستَمپ',
  'basket': 'بَسکِت',
  'brush': 'براش',
  'comb': 'کُوم',
  'bell': 'بِل',
  'lock': 'لاک',
  'midnight': 'میدنایت',
  'noon': 'نون',
  'calendar': 'کَلِندِر',
  'vacation': 'وِیکِیشِن',
  'fall': 'فال',
  'eraser': 'ایرِیسِر',
  'ruler': 'رولِر',
  'board': 'بُرد',
  'grade': 'گرِید',
  'mark': 'مارک',
  'math': 'مَث',
  'boss': 'باس',
  'worker': 'وُرکِر',
  'nurse': 'نِرس',
  'chef': 'شِف',
  'waiter': 'وِیتِر',
  'farmer': 'فارمِر',
  'artist': 'آرتیست',
  'singer': 'سینگِر',
  'actor': 'اَکتِر',
  'writer': 'رایتِر',
  'pilot': 'پایلِت',
  'salary': 'سَلِری',
  'village': 'ویلِج',
  'bridge': 'بریج',
  'square': 'سکوئِر',
  'bakery': 'بِیکِری',
  'pharmacy': 'فارمَسی',
  'theater': 'ثیِتِر',
  'stadium': 'ستِیدیِم',
  'zoo': 'زو',
  'gym': 'جیم',
  'pool': 'پول',
  'island': 'آیلَند',
  'bicycle': 'بایسیکِل',
  'boat': 'بُوت',
  'ship': 'شیپ',
  'subway': 'ساب‌وِی',
  'truck': 'تراک',
  'suitcase': 'سوت‌کِیس',
  'luggage': 'لاگِج',
  'entrance': 'اِنترَنس',
  'exit': 'اِگزیت',
  'gate': 'گِیت',
  'neck': 'نِک',
  'shoulder': 'شُلدِر',
  'finger': 'فینگِر',
  'knee': 'نی',
  'stomach': 'ستامِک',
  'blood': 'بلاد',
  'skin': 'سکین',
  'headache': 'هِدِیک',
  'fever': 'فیوِر',
  'cough': 'کاف',
  'dentist': 'دِنتیست',
  'tear': 'تیِر',
  'breath': 'برِث',
  'ill': 'ایل',
  'awake': 'اَوِیک',
  'asleep': 'اَسلیپ',
  'fit': 'فیت',
  'skirt': 'سکِرت',
  'pants': 'پَنتس',
  'trousers': 'تراوزِرز',
  'jeans': 'جینز',
  'sweater': 'سوِتِر',
  'suit': 'سوت',
  'boot': 'بوت',
  'sock': 'ساک',
  'cap': 'کَپ',
  'scarf': 'سکارف',
  'glove': 'گلاو',
  'belt': 'بِلت',
  'pocket': 'پاکِت',
  'ring': 'رینگ',
  'coin': 'کُین',
  'dollar': 'دالِر',
  'euro': 'یورُو',
  'receipt': 'ریسیت',
  'earth': 'اِرث',
  'moon': 'مون',
  'star': 'ستار',
  'cloud': 'کلاود',
  'storm': 'ستُرم',
  'ocean': 'اُوشِن',
  'hill': 'هیل',
  'desert': 'دِزِرت',
  'leaf': 'لیف',
  'grass': 'گرَس',
  'wood': 'وود',
  'stone': 'ستُون',
  'rock': 'راک',
  'sand': 'سَند',
  'field': 'فیلد',
  'farm': 'فارم',
  'pet': 'پِت',
  'horse': 'هُرس',
  'cow': 'کاو',
  'sheep': 'شیپ',
  'duck': 'داک',
  'bear': 'بِر',
  'lion': 'لایِن',
  'elephant': 'اِلِفِنت',
  'monkey': 'مانکی',
  'rabbit': 'رَبیت',
  'mouse': 'ماوس',
  'bee': 'بی',
  'butterfly': 'باتِرفلای',
  'snowy': 'سنُویی',
  'tablet': 'تَبلِت',
  'keyboard': 'کیبُرد',
  'battery': 'بَتِری',
  'password': 'پَسوُرد',
  'offline': 'آفلاین',
  'soccer': 'ساکِر',
  'basketball': 'بَسکِت‌بال',
  'tennis': 'تِنیس',
  'swimming': 'سویمینگ',
  'running': 'رانینگ',
  'walking': 'واکینگ',
  'hobby': 'هابی',
  'dance': 'دَنس',
  'concert': 'کانسِرت',
  'guitar': 'گیتار',
  'piano': 'پیانُو',
  'painting': 'پِینتینگ',
  'drawing': 'درائینگ',
  'club': 'کلاب',
  'prize': 'پرایز',
  'newspaper': 'نوزپِیپِر',
  'magazine': 'مَگِزین',
  'blog': 'بلاگ',
  'reply': 'ریپلای',
  'spell': 'سپِل',
  'count': 'کاونت',
  'hate': 'هِیت',
  'wish': 'ویش',
  'carry': 'کَری',
  'bake': 'بِیک',
  'mix': 'میکس',
  'boil': 'بُیل',
  'jump': 'جامپ',
  'lie': 'لای',
  'climb': 'کلایم',
  'pack': 'پَک',
  'paint': 'پِینت',
  'laugh': 'لَف',
  'cry': 'کرای',
  'push': 'پوش',
  'pull': 'پول',
  'touch': 'تاچ',
  'drop': 'دراپ',
  'catch': 'کَچ',
  'throw': 'ثرُو',
  'hit': 'هیت',
  'fix': 'فیکس',
  'repair': 'ریپِر',
  'pour': 'پُر',
  'smell': 'سمِل',
  'relax': 'ریلَکس',
  'borrow': 'بارُو',
  'lend': 'لِند',
  'repeat': 'ریپیت',
  'translate': 'ترَنزلِیت',
  'compare': 'کَمپِر',
  'belong': 'بیلُنگ',
  'depend': 'دیپِند',
  'collect': 'کِلِکت',
  'deliver': 'دیلیوِر',
  'download': 'داونلُود',
  'upload': 'آپلُود',
  'click': 'کلیک',
  'type': 'تایپ',
  'print': 'پرینت',
  'record': 'ریکُرد',
  'solve': 'سالو',
  'pick': 'پیک',
  'burn': 'بِرن',
  'freeze': 'فریز',
  'melt': 'مِلت',
  'shine': 'شاین',
  'blow': 'بلُو',
  'knock': 'ناک',
  'shave': 'شِیو',
  'hurry': 'هَری',
  'celebrate': 'سِلِبرِیت',
  'promise': 'پرامِس',
  'refuse': 'ریفیوز',
  'hide': 'هاید',
  'shake': 'شِیک',
  'wave': 'وِیو',
  'clap': 'کلَپ',
  'shout': 'شاوت',
  'whisper': 'ویسپِر',
  'tie': 'تای',
  'fold': 'فُلد',
  'hang': 'هَنگ',
  'unlock': 'آنلاک',
  'switch': 'سوییچ',
  'charge': 'چارج',
  'narrow': 'نَرُو',
  'thick': 'ثیک',
  'thin': 'ثین',
  'noisy': 'نُیزی',
  'sour': 'ساوِر',
  'salty': 'سالتی',
  'tasty': 'تِیستی',
  'handsome': 'هَنسِم',
  'cute': 'کیوت',
  'ugly': 'آگلی',
  'glad': 'گلَد',
  'scared': 'سکِرد',
  'bored': 'بُرد',
  'proud': 'پراود',
  'polite': 'پِلایت',
  'clever': 'کلِوِر',
  'brave': 'برِیو',
  'lazy': 'لِیزی',
  'boring': 'بُرینگ',
  'married': 'مَرید',
  'pink': 'پینک',
  'purple': 'پِرپِل',
  'gray': 'گرِی',
  'gold': 'گُلد',
  'silver': 'سیلوِر',
  'zero': 'زیرُو',
  'thirteen': 'ثِرتین',
  'fourteen': 'فُرتین',
  'fifteen': 'فیفتین',
  'sixteen': 'سیکستین',
  'seventeen': 'سِوِنتین',
  'eighteen': 'اِیتین',
  'nineteen': 'ناینتین',
  'forty': 'فُرتی',
  'sixty': 'سیکستی',
  'seventy': 'سِوِنتی',
  'eighty': 'اِیتی',
  'ninety': 'ناینتی',
  'million': 'میلیِن',
  'quarter': 'کُوارتِر',
  'pair': 'پِر',
  'bit': 'بیت',
  'nobody': 'نُوبادی',
  'everywhere': 'اِوری‌وِر',
  'somewhere': 'سام‌وِر',
  'perhaps': 'پِرهَپس',
  'certainly': 'سِرتِنلی',
  'cake': 'کِیک',
  'plate': 'پلِیت',
  'space': 'سپِیس',
  'date': 'دِیت',
  'future': 'فیوچِر',
  'bike': 'بایک',
  'nose': 'نُوز',
  'size': 'سایز',
  'lake': 'لِیک',
  'website': 'وِبسایت',
  'online': 'آنلاین',
  'invite': 'اینوایت',
  'ride': 'راید',
  'wide': 'واید',
  'phone': 'فُون',
  'home': 'هُوم',
  'hope': 'هُوپ',
  'close': 'کلُوز',
  'whole': 'هُول',
};

// Clean rule-based English-to-Persian vocalized fallback (guaranteed 0 Latin chars!)
function fallbackEnToFa(word) {
  let s = word.toLowerCase().replace(/[^a-z-]/g, '');
  if (!s) return '';
  if (s.includes('-')) {
    return s.split('-').map(fallbackEnToFa).join('‌');
  }
  const rules = [
    ['tion', 'شِن'],
    ['sion', 'ژِن'],
    ['igh', 'ای'],
    ['ch', 'چ'],
    ['sh', 'ش'],
    ['th', 'ث'],
    ['ph', 'ف'],
    ['ck', 'ک'],
    ['ng', 'نگ'],
    ['qu', 'کو'],
    ['ee', 'ی'],
    ['oo', 'و'],
    ['ea', 'ی'],
    ['ou', 'او'],
    ['ow', 'او'],
    ['ai', 'ِی'],
    ['ay', 'ِی'],
    ['oi', 'ُی'],
    ['oy', 'ُی'],
    ['er', 'ِر'],
    ['ar', 'ار'],
    ['or', 'ُر'],
    ['ir', 'ِر'],
    ['ur', 'ِر'],
  ];
  let out = '';
  let i = 0;
  while (i < s.length) {
    let matched = false;
    for (const [pat, rep] of rules) {
      if (s.startsWith(pat, i)) {
        out += rep;
        i += pat.length;
        matched = true;
        break;
      }
    }
    if (matched) continue;
    const ch = s[i];
    const map = {
      a: i === 0 ? 'اَ' : 'َ',
      b: 'ب',
      c: (s[i + 1] === 'e' || s[i + 1] === 'i' || s[i + 1] === 'y') ? 'س' : 'ک',
      d: 'د',
      e: i === s.length - 1 && s.length > 2 ? '' : (i === 0 ? 'اِ' : 'ِ'),
      f: 'ف',
      g: 'گ',
      h: 'ه',
      i: i === 0 ? 'ای' : 'ی',
      j: 'ج',
      k: 'ک',
      l: 'ل',
      m: 'م',
      n: 'ن',
      o: i === 0 ? 'اُ' : 'ُ',
      p: 'پ',
      q: 'ک',
      r: 'ر',
      s: 'س',
      t: 'ت',
      u: i === 0 ? 'آ' : 'و',
      v: 'و',
      w: 'و',
      x: 'کس',
      y: i === 0 ? 'ی' : 'ی',
      z: 'ز',
    };
    out += map[ch] ?? '';
    i++;
  }
  return out
    .replace(/^[\u064E\u064F\u0650]/, 'ا')
    .replace(/\u064E$/, 'ا')
    .replace(/\u064F$/, 'و')
    .replace(/\u0650$/, 'ِه');
}

function getPronunciation(word) {
  const key = word.trim().toLowerCase();
  const raw = EXTRA_EN_PRON[key] || enLex[key] || fallbackEnToFa(key);
  return raw
    .replace(/\u064E$/, 'ا')
    .replace(/\u064F$/, 'و')
    .replace(/\u0650$/, 'ِه');
}

const rawAll = [
  ...EN_A1_PART_1,
  ...EN_A1_PART_2,
  ...EN_A1_PART_3,
  ...EN_A1_PART_4,
];

const seen = new Set();
const entries = [];
let lexiconAdded = 0;

for (const row of rawAll) {
  const [wordRaw, posFa, topicFa, meaningFa, exampleEn, exampleFa] = row;
  const word = wordRaw.trim();
  const key = word.toLowerCase();
  if (!word || seen.has(key)) continue;
  seen.add(key);

  const pr = getPronunciation(word);
  if (pr && !/[A-Za-z]/.test(pr) && enLex[key] !== pr) {
    enLex[key] = pr;
    lexiconAdded++;
  }

  entries.push({
    id: `en_a1_${String(entries.length + 1).padStart(4, '0')}`,
    w: word,
    p: posFa.trim(),
    t: topicFa.trim() === 'اعداد و توصیف' ? 'اعداد و مقدار' : topicFa.trim(),
    m: meaningFa.trim(),
    pr: pr.trim(),
    ex: (exampleEn || '').trim(),
    exFa: (exampleFa || '').trim(),
  });

  if (entries.length === 1000) break;
}

// Strict validation gates
if (entries.length !== 1000) {
  throw new Error(`Expected exactly 1000 unique English A1 entries, got ${entries.length}`);
}

const latinRegex = /[A-Za-z]/;
const uniqueCheck = new Set();
for (const e of entries) {
  const k = e.w.toLowerCase();
  if (uniqueCheck.has(k)) throw new Error(`Duplicate word detected: ${e.w}`);
  uniqueCheck.add(k);
  if (!e.w || !e.p || !e.t || !e.m || !e.pr || !e.ex || !e.exFa) {
    throw new Error(`Incomplete entry for word "${e.w}": ${JSON.stringify(e)}`);
  }
  if (latinRegex.test(e.pr)) {
    throw new Error(`Latin leakage in Persian pronunciation for "${e.w}": "${e.pr}"`);
  }
}

fs.mkdirSync(OUT_DIR, { recursive: true });
const shard = {
  courseId: 'en',
  levelCode: 'a1',
  standard: 'Oxford 3000 · CEFR A1',
  totalWords: entries.length,
  version: 1,
  entries,
};
fs.writeFileSync(OUT_FILE, JSON.stringify(shard), 'utf8');

// Clean any dangling trailing short vowels in enLex before writing
for (const [k, v] of Object.entries(enLex)) {
  if (typeof v === 'string' && /[\u064E\u064F\u0650]$/.test(v)) {
    enLex[k] = v.replace(/\u064E$/, 'ا').replace(/\u064F$/, 'و').replace(/\u0650$/, 'ِه');
    lexiconAdded++;
  }
}

// Sync newly added vocalized English A1 pronunciations into lexicons.json
if (lexiconAdded > 0) {
  lexicons.en = enLex;
  fs.writeFileSync(LEXICON_PATH, JSON.stringify(lexicons), 'utf8');
}

const topics = [...new Set(entries.map((e) => e.t))];
console.log(
  `✅ Built ${OUT_FILE}: ${entries.length} unique authentic Oxford/CEFR A1 words across ${topics.length} topics ` +
    `(size: ${(fs.statSync(OUT_FILE).size / 1024).toFixed(1)} KB, synced +${lexiconAdded} vocalized pronunciations into lexicons.json).`
);
