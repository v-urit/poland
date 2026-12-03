// Russian Cyrillic → Persian phonetic transliterator for Poland app

const SPECIAL_WORDS = new Map([
  ['что', 'شتو'],
  ['чтобы', 'شتوبی'],
  ['что-то', 'شتو-تو'],
  ['что-нибудь', 'شتو-نیبود'],
  ['конечно', 'کانِشنو'],
  ['сегодня', 'سِوودنیا'],
  ['его', 'یِوو'],
  ['него', 'نِوو'],
  ['кого', 'کاوو'],
  ['того', 'تاوو'],
  ['этого', 'اِتاوو'],
  ['одного', 'اَدناوو'],
  ['всего', 'فسِوو'],
  ['ничего', 'نیچِوو'],
  ['здравствуй', 'زدراستووی'],
  ['здравствуйте', 'زدراستوویتِه'],
  ['пожалуйста', 'پَژالوستا'],
  ['солнце', 'سونتسِه'],
  ['сердце', 'سِرتسِه'],
  ['чувство', 'چوستوو'],
  ['чувствовать', 'چوستوُوَت'],
  ['счастье', 'شچاستیِه'],
  ['счастливый', 'شچاسلیوی'],
  ['праздник', 'پرازنیک'],
  ['лестница', 'لِسنیتسا'],
  ['поздно', 'پوزنو'],
  ['честный', 'چِسنی'],
  ['местный', 'مِسنی'],
  ['известный', 'ایزوِسنی'],
  ['грустный', 'گروسنی'],
  ['вкусный', 'فکوسنی'],
  ['скучно', 'سکوشنو'],
  ['яичница', 'یاییچنیتسا'],
  ['коллега', 'کالِگا'],
  ['хорошо', 'خَراشو'],
  ['спасибо', 'سپاسیبو'],
  ['привет', 'پریوِت'],
  ['пока', 'پاکا'],
  ['нет', 'نِت'],
  ['да', 'دا'],
  ['извините', 'ایزوینیتِه'],
  ['до свидания', 'دا سویدانیا'],
  ['доброе утро', 'دوبرایِه اوترو'],
  ['добрый день', 'دوبری دِن'],
  ['добрый вечер', 'دوبری وِچِر'],
  ['спокойной ночи', 'سپاکوینوی نوچی'],
]);

const VOWELS = new Set(['а', 'е', 'ё', 'и', 'о', 'у', 'ы', 'э', 'ю', 'я']);
const SOFT_HARD = new Set(['ь', 'ъ']);

const CONSONANTS = {
  б: 'ب',
  в: 'و',
  г: 'گ',
  д: 'د',
  ж: 'ژ',
  з: 'ز',
  й: 'ی',
  к: 'ک',
  л: 'ل',
  м: 'م',
  н: 'ن',
  п: 'پ',
  р: 'ر',
  с: 'س',
  т: 'ت',
  ф: 'ف',
  х: 'خ',
  ц: 'تس',
  ч: 'چ',
  ш: 'ش',
  щ: 'شچ',
};

export function normalizeRussianKey(text) {
  return String(text || '')
    .normalize('NFC')
    .replace(/\u0301/g, '')
    .toLowerCase()
    .replace(/ё/g, 'е')
    .replace(/[.,!?;:«»"()—–]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

function transliterateWord(rawWord) {
  const lower = rawWord.normalize('NFC').replace(/\u0301/g, '').toLowerCase();
  if (!lower) return '';
  if (SPECIAL_WORDS.has(lower)) return SPECIAL_WORDS.get(lower);

  if (lower.includes('-')) {
    return lower
      .split('-')
      .map((part) => transliterateWord(part))
      .filter(Boolean)
      .join('-');
  }

  let w = lower;
  // Common Russian phonetic assimilations
  w = w.replace(/ться$/g, 'тса').replace(/тся$/g, 'тса');
  w = w.replace(/сч/g, 'щ');
  w = w.replace(/зч/g, 'щ');
  w = w.replace(/жч/g, 'щ');
  w = w.replace(/стн/g, 'сн');
  w = w.replace(/здн/g, 'зн');
  w = w.replace(/рдц/g, 'рц');
  w = w.replace(/лнц/g, 'нц');
  w = w.replace(/вств/g, 'ств');

  // Genitive adjective/pronoun endings -ого / -его -> -ово / -ево (for words >= 5 chars)
  if (w.length >= 5 && (w.endsWith('ого') || w.endsWith('его'))) {
    w = w.slice(0, -2) + 'во';
  }

  let out = '';
  for (let i = 0; i < w.length; i++) {
    const ch = w[i];
    const prev = i > 0 ? w[i - 1] : '';
    const isStart = i === 0;
    const isEnd = i === w.length - 1;
    const afterVowelOrSign = isStart || VOWELS.has(prev) || SOFT_HARD.has(prev);

    if (SOFT_HARD.has(ch)) {
      continue;
    }

    if (VOWELS.has(ch)) {
      if (ch === 'а') {
        out += isStart ? 'آ' : 'ا';
      } else if (ch === 'я') {
        out += 'یا';
      } else if (ch === 'у') {
        out += isStart ? 'او' : 'و';
      } else if (ch === 'ю') {
        out += 'یو';
      } else if (ch === 'о') {
        out += isStart ? 'اُ' : 'و';
      } else if (ch === 'ё') {
        out += 'یو';
      } else if (ch === 'и') {
        if (isStart) out += 'ای';
        else if (prev === 'ь') out += 'یی';
        else out += 'ی';
      } else if (ch === 'ы') {
        out += isStart ? 'ای' : 'ی';
      } else if (ch === 'э') {
        if (isStart) out += 'اِ';
        else if (isEnd) out += 'ِه';
        else out += 'ِ';
      } else if (ch === 'е') {
        if (afterVowelOrSign) {
          out += isEnd ? 'یِه' : 'یِ';
        } else {
          out += isEnd ? 'ِه' : 'ِ';
        }
      }
      continue;
    }

    if (CONSONANTS[ch]) {
      // Collapse double identical consonants when visually noisy? Keep single for clean Persian readability except double н/с/л where natural
      const mapped = CONSONANTS[ch];
      if (i > 0 && ch === prev && mapped.length === 1) {
        continue;
      }
      out += mapped;
    }
  }

  // Sanitize Persian diacritics so zero leading or stacked harakat ever appear
  out = out
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/^[\u064E\u064F\u0650]+/, (m) => 'ا' + m[0])
    .replace(/([ویآ])[\u064E\u064F\u0650]/g, '$1')
    .replace(/(?<=.)ا[\u064E\u064F\u0650]/g, 'ا')
    .replace(/ییی+/g, 'یی');

  return out;
}

export function russianToPersianPron(text) {
  const cleaned = String(text || '')
    .normalize('NFC')
    .replace(/\u0301/g, '')
    .trim();
  if (!cleaned) return '';

  const lowerFull = cleaned.toLowerCase();
  if (SPECIAL_WORDS.has(lowerFull)) return SPECIAL_WORDS.get(lowerFull);

  const tokens = cleaned.split(/\s+/);
  const parts = [];
  for (const tok of tokens) {
    // Strip punctuation at edges
    const stripped = tok.replace(/^[«»"'(]+|[.,!?;:»"')]+$/g, '');
    if (!stripped) continue;
    const p = transliterateWord(stripped);
    if (p) parts.push(p);
  }

  return parts
    .join(' ')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1اِ')
    .replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0])
    .replace(/\s+/g, ' ')
    .trim();
}
