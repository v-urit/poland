// Mandarin Chinese Hanyu Pinyin → Persian phonetic transliterator for Poland app
// Aligns with flutter_app/assets/pronunciation/lexicons.json zhWords/zhChars conventions.

const TONE_MAP = {
  ā: 'a', á: 'a', ǎ: 'a', à: 'a',
  ē: 'e', é: 'e', ě: 'e', è: 'e',
  ī: 'i', í: 'i', ǐ: 'i', ì: 'i',
  ō: 'o', ó: 'o', ǒ: 'o', ò: 'o',
  ū: 'u', ú: 'u', ǔ: 'u', ù: 'u',
  ǖ: 'ü', ǘ: 'ü', ǚ: 'ü', ǜ: 'ü',
  ê: 'e', ń: 'n', ň: 'n', ǹ: 'n',
};

const SPECIAL_WORDS = new Map([
  ['你好', 'نی هائو'],
  ['您好', 'نین هائو'],
  ['再见', 'زای‌جیِن'],
  ['谢谢', 'شیِه‌شیِه'],
  ['不客气', 'بوکِه‌چی'],
  ['对不起', 'دوئی‌بوچی'],
  ['没关系', 'مِی گوان‌شی'],
  ['请问', 'چینگ‌وِن'],
  ['早上好', 'زائوشانگ هائو'],
  ['晚上好', 'وانشانگ هائو'],
  ['晚安', 'وان‌آن'],
  ['欢迎', 'هوان‌یینگ'],
  ['中国', 'جُنگ‌گوُو'],
  ['中文', 'جُنگ‌وِن'],
  ['汉语', 'هان‌یو'],
  ['伊朗', 'ای‌لانگ'],
  ['伊朗人', 'ای‌لانگ‌رِن'],
  ['朋友', 'پِنگ‌یُو'],
  ['学生', 'شوئِه‌شِنگ'],
  ['老师', 'لائوشی'],
  ['什么', 'شِنمِه'],
  ['怎么', 'زِنمِه'],
  ['为什么', 'وِی شِنمِه'],
  ['多少钱', 'دوُشائو چیِن'],
  ['没问题', 'مِی وِنتی'],
  ['不好意思', 'بوهائو یی‌سی'],
]);

const INITIALS = [
  ['zh', 'ج'],
  ['ch', 'چ'],
  ['sh', 'ش'],
  ['b', 'ب'],
  ['p', 'پ'],
  ['m', 'م'],
  ['f', 'ف'],
  ['d', 'د'],
  ['t', 'ت'],
  ['n', 'ن'],
  ['l', 'ل'],
  ['g', 'گ'],
  ['k', 'ک'],
  ['h', 'ه'],
  ['j', 'ج'],
  ['q', 'چ'],
  ['x', 'ش'],
  ['r', 'ر'],
  ['z', 'ز'],
  ['c', 'تس'],
  ['s', 'س'],
];

// Finals after a consonant initial
const FINALS_WITH_INIT = {
  a: 'ا',
  o: 'ُو',
  e: 'ِه',
  ai: 'ای',
  ei: 'ِی',
  ao: 'ائو',
  ou: 'ُو',
  an: 'ان',
  en: 'ِن',
  ang: 'انگ',
  eng: 'ِنگ',
  ong: 'ُنگ',
  er: 'اِر',
  i: 'ی',
  ia: 'یا',
  ie: 'یِه',
  iao: 'یائو',
  iu: 'یُو',
  iou: 'یُو',
  ian: 'یِن',
  in: 'ین',
  iang: 'یانگ',
  ing: 'ینگ',
  iong: 'یُنگ',
  u: 'و',
  ua: 'وا',
  uo: 'وُو',
  uai: 'وای',
  ui: 'وئی',
  uei: 'وئی',
  uan: 'وان',
  un: 'وِن',
  uen: 'وِن',
  uang: 'وانگ',
  ueng: 'وِنگ',
  ü: 'و',
  v: 'و',
  üe: 'وئِه',
  ve: 'وئِه',
  üan: 'وئن',
  van: 'وئن',
  ün: 'ون',
  vn: 'ون',
};

// Standalone syllables (zero initial or y-/w- onset)
const STANDALONE = {
  a: 'آ',
  o: 'اُو',
  e: 'اِه',
  ai: 'آی',
  ei: 'اِی',
  ao: 'آئو',
  ou: 'اُو',
  an: 'آن',
  en: 'اِن',
  ang: 'آنگ',
  eng: 'اِنگ',
  er: 'اِر',
  yi: 'یی',
  ya: 'یا',
  ye: 'یِه',
  yao: 'یائو',
  you: 'یُو',
  yan: 'یِن',
  yin: 'یین',
  yang: 'یانگ',
  ying: 'یینگ',
  yong: 'یُنگ',
  yo: 'یُو',
  wu: 'وو',
  wa: 'وا',
  wo: 'وُو',
  wai: 'وای',
  wei: 'وِی',
  wan: 'وان',
  wen: 'وِن',
  wang: 'وانگ',
  weng: 'وِنگ',
  yu: 'یو',
  yue: 'یوئِه',
  yuan: 'یوئن',
  yun: 'یون',
  m: 'م',
  n: 'ن',
  ng: 'نگ',
  hm: 'هم',
  hng: 'هنگ',
};

export function normalizeChineseKey(text) {
  return String(text || '')
    .normalize('NFC')
    .replace(/[，。？！、；：「」『』（）《》—…·.,!?;:"'()\[\]\s]/g, '')
    .trim();
}

export function stripPinyinTones(pinyin) {
  return String(pinyin || '')
    .normalize('NFC')
    .toLowerCase()
    .replace(/[āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜêńňǹ]/g, (ch) => TONE_MAP[ch] || ch)
    .replace(/[0-5]/g, '');
}

function transliterateSyllable(rawSyl) {
  const s = stripPinyinTones(rawSyl).replace(/[^a-zü]/g, '');
  if (!s) return '';

  // Handle erhua suffix (-r attached to a syllable, e.g. nar -> na + r, yidiar -> yidian + r)
  if (s.length > 2 && s.endsWith('r') && s !== 'er' && !STANDALONE[s]) {
    const stem = s.slice(0, -1);
    const stemPron = transliterateSyllable(stem);
    if (stemPron) return stemPron + 'ر';
  }

  if (STANDALONE[s]) return STANDALONE[s];

  let initKey = '';
  let initFa = '';
  let rest = s;
  for (const [k, fa] of INITIALS) {
    if (s.startsWith(k)) {
      initKey = k;
      initFa = fa;
      rest = s.slice(k.length);
      break;
    }
  }

  if (!initKey) {
    // Fallback for rare vowel-initial forms
    if (FINALS_WITH_INIT[s]) {
      const f = FINALS_WITH_INIT[s];
      return /^[\u064E\u064F\u0650]/.test(f) ? 'ا' + f : f;
    }
    return '';
  }

  // Handle j/q/x + u/ue/uan/un (which phonetically are ü/üe/üan/ün)
  if ((initKey === 'j' || initKey === 'q' || initKey === 'x') && rest.startsWith('u')) {
    if (rest === 'u') return initFa + 'و';
    if (rest === 'ue') return initFa + 'وئِه';
    if (rest === 'uan') return initFa + 'وئن';
    if (rest === 'un') return initFa + 'ون';
  }

  const finalFa = FINALS_WITH_INIT[rest];
  if (!finalFa) return '';

  // Clean up b/p/m/f + o -> بوُو -> بوُ/بو
  if ((initKey === 'b' || initKey === 'p' || initKey === 'm' || initKey === 'f') && rest === 'o') {
    return initFa + 'وُ';
  }

  return initFa + finalFa;
}

export function pinyinToPersianPron(pinyin, hanzi = '') {
  const cleanHanzi = String(hanzi || '').trim();
  if (cleanHanzi && SPECIAL_WORDS.has(cleanHanzi)) {
    return SPECIAL_WORDS.get(cleanHanzi);
  }

  const normalized = String(pinyin || '')
    .normalize('NFC')
    .replace(/[’']/g, ' ')
    .replace(/[.,!?;:()«»"—–·]/g, ' ')
    .trim();
  if (!normalized) return '';

  // Split by whitespace or hyphen; convert each syllable
  const tokens = normalized.split(/[\s\-]+/).filter(Boolean);
  const parts = [];
  for (const tok of tokens) {
    const p = transliterateSyllable(tok);
    if (!p) {
      throw new Error(`Unable to transliterate Pinyin syllable "${tok}" from "${pinyin}" (${hanzi})`);
    }
    parts.push(p);
  }

  return parts
    .join(' ')
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1اِ')
    .replace(/\s+/g, ' ')
    .trim();
}
