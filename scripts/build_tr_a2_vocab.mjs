#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { TR_PRON_OVERRIDES, turkishToPersianPron } from './build_tr_a1_vocab.mjs';
import { TR_A2_PART_1 } from './vocab_data/tr_a2_part1.mjs';
import { TR_A2_PART_2 } from './vocab_data/tr_a2_part2.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a1.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/tr');
const OUT_FILE = path.join(OUT_DIR, 'a2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'a2.json');

export const TR_A2_PRON_OVERRIDES = {
  ...TR_PRON_OVERRIDES,
  'yoğurmak': 'یوئورماک',
  'doğramak': 'دُئراماک',
  'sağlıklı': 'سالِکلی',
  'sağlıksız': 'سالِکسِز',
  'bağışıklık': 'بایِشِکلِک',
  'bağlama': 'بالاما',
  'bağ': 'با',
  'bağış': 'بایِش',
  'bağışlamak': 'بایِشلاماک',
  'bağlantı': 'بالانتِ',
  'çığ': 'چی',
  'yanardağ': 'یاناردا',
  'uğurlamak': 'اوئورلاماک',
  'söğüş': 'سُیوش',
  'öğün': 'اُیون',
  'öğrenim': 'اُیرِنیم',
  'öğretim': 'اُیرِتیم',
  'soğutmak': 'سوئوتماک',
  'soğutucu': 'سوئوتوجو',
  'doğal': 'دُوآل',
  'doğrudan': 'دورودان',
  'doğurmak': 'دوئورماک',
  'ağrımak': 'آرِماک',
  'ağrı kesici': 'آری کِسیجی',
  'boğulmak': 'بوئولماک',
  'boğaz ağrısı': 'بُوآز آرِسی',
  'yağmurluk': 'یامورلوک',
  'yağış': 'یایِش',
  'yağışlı': 'یایِشلی',
  'değiştirmek': 'دِیشتیرمِک',
  'değişim': 'دِییشیم',
  'eğlenmek': 'اِیلِنمِک',
  'eğitmen': 'اِییتمِن',
  'beğeni': 'بِیِنی',
  'düğün salonu': 'دویون سالُنو',
  'sığınmak': 'سِنماک',
  'dağılmak': 'دالماک',
  'çağrı': 'چاری',
  'ağ': 'آ',
  'kâr': 'کیار',
  'nikâh': 'نیکیاه',
  'hâlâ': 'هالا',
  'imkân': 'ایمکیان',
  'dükkân': 'دوکّیان',
  'staj': 'ستاج',
  'stajyer': 'ستاجیِر',
  'röntgen': 'رُنتگِن',
  'plastik': 'پلاستیک',
  'pratik': 'پراتیک',
  'profesör': 'پرُفِسُر',
  'proje': 'پرُژِه',
  'profil': 'پرُفیل',
  'program': 'پرُگرام',
  'priz': 'پریز',
  'krem': 'کرِم',
  'kravat': 'کراوات',
  'dram': 'درام',
  'stres': 'سترِس',
  'stadyum': 'ستادیوم',
  'plan': 'پلان',
  'planlamak': 'پلانلاماک',
  'plaka': 'پلاکا',
  'problem': 'پرُبلِم',
  'protesto': 'پرُتِستو',
  'psikoloji': 'پسیکُلُژی',
  'psikolog': 'پسیکُلُگ',
  'tören': 'تُرِن',
  'sözlü': 'سُزلو',
  'sözleşme': 'سُزلِشمِه',
  'sözlük': 'سُزلوک',
  'görev': 'گُرِو',
  'görevli': 'گُرِولی',
  'gösteri': 'گُستِری',
  'gösteriş': 'گُستِریش',
  'gözlem': 'گُزلِم',
  'gözlük': 'گُزلوک',
  'gönüllü': 'گُنولّو',
  'görüşme': 'گُروشمِه',
  'görüşmek': 'گُروشمِک',
  'görüntü': 'گُرونتو',
  'köprü': 'کُپرو',
  'köy': 'کُی',
  'köylü': 'کُیلو',
  'kök': 'کُک',
  'kötümser': 'کُتومسِر',
  'iyimser': 'اییمسِر',
  'şoför': 'شُفُر',
  'şömine': 'شُمینِه',
  'asansör': 'آسانسُر',
  'kuaför': 'کوافُر',
  'aktör': 'آکتُر',
  'aktris': 'آکتریـس',
  'senaryo': 'سِناریو',
  'stüdyo': 'ستودیو',
  'albüm': 'آلبوم',
  'müze': 'موزِه',
  'müzisyen': 'موزیسـیِن',
  'mühendis': 'موهِندیس',
  'müdür': 'مودور',
  'müşteri': 'موشتِری',
  'mümkün': 'مومکون',
  'mükemmel': 'موکِمّـِل',
  'bütçe': 'بوتچِه',
  'cüzdan': 'جوزدان',
  'düşünce': 'دوشونجِه',
  'düşünmek': 'دوشونمِک',
  'düşük': 'دوشوک',
  'yüksek': 'یوکسِک',
  'yükselmek': 'یوکسِلمِک',
  'yüzey': 'یوزِی',
  'yüzde': 'یوزدِه',
  'yüzyıl': 'یوزـیِل',
  'ücret': 'اوجرِت',
  'ücretsiz': 'اوجرِتسِز',
  'üretmek': 'اورِتمِک',
  'üretim': 'اورِتیم',
  'ürün': 'اورون',
  'üyelik': 'اویِلیک',
  'üye': 'اویِه',
  'üniversite': 'اونیوِرسیتِه',
  'ünlü': 'اونلو',
  'üzgün': 'اوزگون',
  'üzülmek': 'اوزولمِک',
  'güncel': 'گونجِل',
  'gündem': 'گوندِم',
  'günlük': 'گونلوک',
  'güven': 'گووِن',
  'güvenli': 'گووِنلی',
  'güvenlik': 'گووِنلیک',
  'güvenmek': 'گووِنمِک',
  'güçlü': 'گوچلو',
  'gürültü': 'گورولتو',
  'gürültülü': 'گورولتولو',
};

export function turkishA2ToPersianPron(word) {
  const norm = String(word || '')
    .trim()
    .toLocaleLowerCase('tr-TR')
    .replace(/’/g, "'");
  if (TR_A2_PRON_OVERRIDES[norm]) {
    return TR_A2_PRON_OVERRIDES[norm].replace(/ـ/g, '');
  }
  const parts = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .split(/\s+/);
  const mapped = parts.map((piece) => {
    const low = piece.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
    if (TR_A2_PRON_OVERRIDES[low]) return TR_A2_PRON_OVERRIDES[low].replace(/ـ/g, '');
    return turkishToPersianPron(piece);
  });
  return mapped
    .filter(Boolean)
    .join(' ')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const prevWords = new Set(
    (a1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
  );

  const all = [...TR_A2_PART_1, ...TR_A2_PART_2];
  const seen = new Set();
  const byTopic = new Map();

  const validTurkishRe = /^[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû’'\-\s,]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const persianRe = /[\u0600-\u06FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedPrev = {};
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
    if (prevWords.has(key)) {
      skippedPrev[t] = (skippedPrev[t] || 0) + 1;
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

    const pr = turkishA2ToPersianPron(w);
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
  const deficits = [];
  for (const t of topicNames) {
    const count = byTopic.get(t).length;
    if (count < 50) deficits.push(`${t}: ${count}/50 (need ${50 - count})`);
  }

  if (issues.length > 0 || topicNames.length !== 16 || deficits.length > 0) {
    console.error(`TOPIC COUNT=${topicNames.length} (expected 16)`);
    console.error('TOPIC DEFICITS:', deficits);
    console.error('Skipped vs A1:', skippedPrev);
    console.error('Skipped internal duplicates:', skippedDup);
    process.exit(1);
  }

  const entries = [];
  for (const t of topicNames) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `tr_a2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 800) {
    console.error(`EXPECTED 800 unique TR A2 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'tr',
    level: 'a2',
    standard: 'TÖMER · A2',
    totalWords: entries.length,
    cumulativeWords: prevWords.size + entries.length,
    topics: topicNames,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique TR A2 words across ${topicNames.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped vs A1:', JSON.stringify(skippedPrev));
  console.log('Skipped internal dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 12).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
