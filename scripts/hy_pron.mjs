// Eastern Armenian (Հայերեն · YSU CEFR) → vocalized Persian phonetic transliterator

const SPECIAL_WORDS = new Map([
  ['ով', 'اُو'],
  ['ովքեր', 'اُوکِر'],
  ['եմ', 'اِم'],
  ['ես', 'اِس'],
  ['է', 'اِه'],
  ['ենք', 'اِنک'],
  ['եք', 'اِک'],
  ['են', 'اِن'],
  ['էի', 'اِیی'],
  ['էիր', 'اِییر'],
  ['էր', 'اِر'],
  ['էինք', 'اِیینک'],
  ['էիք', 'اِییک'],
  ['էին', 'اِیین'],
  ['և', 'یِو'],
  ['եւ', 'یِو'],
  ['ոչ', 'وُچ'],
  ['որ', 'وُر'],
  ['որը', 'وُرِه'],
  ['որոնք', 'وُرُنک'],
  ['որտեղ', 'وُرتِغ'],
  ['որովհետև', 'وُرُوهِتِو'],
  ['բարև', 'بارِو'],
  ['բարև ձեզ', 'بارِو دزِز'],
  ['շնորհակալություն', 'شنُرهَکالوتیون'],
  ['խնդրեմ', 'خِندرِم'],
  ['ներեցեք', 'نِرِتسِک'],
  ['ցտեսություն', 'تسِتِسوتیون'],
  ['այո', 'آیُو'],
  ['մարդ', 'مارت'],
  ['հայաստան', 'هایاستان'],
  ['հայերեն', 'هایِرِن'],
  ['երևան', 'یِرِوان'],
  ['եղբայր', 'یِغبایر'],
  ['ընտանիք', 'اِنتانیک'],
  ['ընկեր', 'اِنگِر'],
  ['օր', 'اُر'],
  ['ջուր', 'جور'],
  ['հաց', 'هاتس'],
  ['տուն', 'تون'],
  ['գիրք', 'گیرک'],
  ['դպրոց', 'دِپرُتس'],
  ['համալսարան', 'هامالساران'],
]);

const HY_VOWELS = new Set(['ա', 'ե', 'է', 'ը', 'ի', 'ո', 'օ', 'ւ']);

export function normalizeArmenianKey(text) {
  return String(text || '')
    .normalize('NFC')
    .toLowerCase()
    .replace(/[՞՜՛՝։֊.,!?;:«»"()—–]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

function transliterateArmenianWord(rawWord) {
  const clean = rawWord
    .normalize('NFC')
    .toLowerCase()
    .replace(/[՞՜՛՝։֊.,!?;:«»"()—–]/g, '');
  if (!clean) return '';
  if (SPECIAL_WORDS.has(clean)) return SPECIAL_WORDS.get(clean);

  if (clean.includes('-')) {
    return clean
      .split('-')
      .map((part) => transliterateArmenianWord(part))
      .filter(Boolean)
      .join(' ');
  }

  let out = '';
  let i = 0;
  const n = clean.length;

  while (i < n) {
    const atStart = i === 0;
    const atEnd = i === n - 1;
    const prev = i > 0 ? clean[i - 1] : '';
    const next = i + 1 < n ? clean[i + 1] : '';

    // Digraph ու -> "u" (او / و)
    if (clean[i] === 'ո' && next === 'ւ') {
      out += atStart ? 'او' : 'و';
      i += 2;
      continue;
    }

    // Digraph եւ -> "yev" / "ev"
    if (clean[i] === 'ե' && next === 'ւ') {
      out += atStart || HY_VOWELS.has(prev) ? 'یِو' : 'ِو';
      i += 2;
      continue;
    }

    // Suffix / syllable -յուն (e.g., -ություն -> وتیون)
    if (clean[i] === 'յ' && next === 'ո' && i + 2 < n && clean[i + 2] === 'ւ') {
      out += 'یو';
      i += 3;
      continue;
    }

    // յա -> یا
    if (clean[i] === 'յ' && next === 'ա') {
      out += 'یا';
      i += 2;
      continue;
    }

    // յո -> یُ (or یو at end)
    if (clean[i] === 'յ' && next === 'ո' && clean[i + 2] !== 'ւ') {
      out += i + 2 === n ? 'یُو' : 'یُ';
      i += 2;
      continue;
    }

    // յե -> یِ (or یِه at end)
    if (clean[i] === 'յ' && next === 'ե') {
      out += i + 2 === n ? 'یِه' : 'یِ';
      i += 2;
      continue;
    }

    const ch = clean[i];
    switch (ch) {
      case 'ա':
        out += atStart ? 'آ' : 'ا';
        break;
      case 'բ':
        out += 'ب';
        break;
      case 'գ':
        out += 'گ';
        break;
      case 'դ':
        out += 'د';
        break;
      case 'ե':
        if (atStart) out += 'یِ';
        else if (atEnd) out += 'ِه';
        else if (HY_VOWELS.has(prev)) out += 'یِ';
        else out += 'ِ';
        break;
      case 'զ':
        out += 'ز';
        break;
      case 'է':
        if (atStart) out += 'اِ';
        else if (atEnd) out += 'ِه';
        else out += 'ِ';
        break;
      case 'ը':
        if (atStart) out += 'اِ';
        else if (atEnd) out += 'ِه';
        else out += 'ِ';
        break;
      case 'թ':
      case 'տ':
        out += 'ت';
        break;
      case 'ժ':
        out += 'ژ';
        break;
      case 'ի':
        out += atStart ? 'ای' : 'ی';
        break;
      case 'լ':
        out += 'ل';
        break;
      case 'խ':
        out += 'خ';
        break;
      case 'ծ':
      case 'ց':
        out += 'تس';
        break;
      case 'կ':
      case 'ք':
        out += 'ک';
        break;
      case 'հ':
        out += 'ه';
        break;
      case 'ձ':
        out += 'دز';
        break;
      case 'ղ':
        out += 'غ';
        break;
      case 'ճ':
      case 'չ':
        out += 'چ';
        break;
      case 'մ':
        out += 'م';
        break;
      case 'յ':
        out += 'ی';
        break;
      case 'ն':
        out += 'ن';
        break;
      case 'շ':
        out += 'ش';
        break;
      case 'ո':
        if (atStart) out += atEnd ? 'وُو' : 'وُ';
        else if (atEnd) out += 'ُو';
        else out += 'ُ';
        break;
      case 'պ':
      case 'փ':
        out += 'پ';
        break;
      case 'ջ':
        out += 'ج';
        break;
      case 'ռ':
      case 'ր':
        out += 'ر';
        break;
      case 'ս':
        out += 'س';
        break;
      case 'վ':
      case 'ւ':
        out += 'و';
        break;
      case 'և':
        out += atStart || HY_VOWELS.has(prev) ? 'یِو' : 'ِو';
        break;
      case 'օ':
        if (atStart) out += atEnd ? 'اُو' : 'اُ';
        else if (atEnd) out += 'ُو';
        else out += 'ُ';
        break;
      case 'ֆ':
        out += 'ف';
        break;
      default:
        break;
    }
    i += 1;
  }

  // Finish trailing bare short vowels and sanitize diacritics
  if (out.endsWith('ِ') || out.endsWith('َ')) out += 'ه';
  else if (out.endsWith('ُ')) out += 'و';

  out = out
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/^[\u064E\u064F\u0650]+/, (m) => 'ا' + m[0])
    .replace(/([آ])[\u064E\u064F\u0650]/g, '$1')
    .replace(/(?<=.)ا[\u064E\u064F\u0650]/g, 'ا')
    .replace(/ییی+/g, 'یی');

  return out;
}

export function armenianToPersianPron(text) {
  const cleaned = String(text || '').normalize('NFC').trim();
  if (!cleaned) return '';

  const lowerFull = normalizeArmenianKey(cleaned);
  if (SPECIAL_WORDS.has(lowerFull)) return SPECIAL_WORDS.get(lowerFull);

  const tokens = cleaned.split(/\s+/);
  const parts = [];
  for (const tok of tokens) {
    const p = transliterateArmenianWord(tok);
    if (p) parts.push(p);
  }

  return parts
    .join(' ')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1اِ')
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/\s+/g, ' ')
    .trim();
}
