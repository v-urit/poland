#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { TR_B1_PRON_OVERRIDES, turkishB1ToPersianPron } from './build_tr_b1_vocab.mjs';
import { TR_B2_PART_1 } from './vocab_data/tr_b2_part1.mjs';
import { TR_B2_PART_2 } from './vocab_data/tr_b2_part2.mjs';
import { TR_B2_PART_3 } from './vocab_data/tr_b2_part3.mjs';
import { TR_B2_PART_4 } from './vocab_data/tr_b2_part4.mjs';
import { TR_B2_TOPUP } from './vocab_data/tr_b2_topup.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a2.json');
const B1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/b1.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/tr');
const OUT_FILE = path.join(OUT_DIR, 'b2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'b2.json');

export const TR_B2_PRON_OVERRIDES = {
  ...TR_B1_PRON_OVERRIDES,
  'ar-ge': 'آر-گِه',
  'oto-sansür': 'اُتُ-سانسور',
  'anne-çocuk sağlığı': 'آنّه‌چُجوک سالِیی',
  'iş-yaşam dengesi': 'ایش-یاشام دِنگِسی',
  'maliyet-fayda analizi': 'مالییِت-فایدا آنالیزی',
  'etki-tepki ilişkisi': 'اِتکی-تِپکی ایلیشکیسی',
  'neden-sonuç analizi': 'نِدِن-سُنوچ آنالیزی',
  'mahkûmiyet': 'ماهکومییِت',
  'kâğıt': 'کیائِت',
  'kâr': 'کیار',
  'hikâye': 'هیکیایِه',
  'şikâyet': 'شیکیایِت',
  'imkân': 'ایمکیان',
  'mekân': 'مِکیان',
  'mekânsal': 'مِکیانسال',
  'rüzgâr': 'روزگار',
  'tezgâh': 'تِزگیاه',
  'ağırbaşlı': 'آئِرباشلِ',
  'ağ': 'آ',
  'ağaçlandırma': 'آچلاندِرما',
  'bağ': 'با',
  'bağlanma': 'بالانما',
  'bağlamsallık': 'بالامسالّیک',
  'bağımsız': 'بامسِز',
  'bağımlılık': 'بامِلِلِک',
  'bağırsak': 'بایِرساک',
  'bağış': 'بایِش',
  'bağışıklık': 'بایِشِکلِک',
  'çağrışım': 'چایرِشِم',
  'çağrıştırmak': 'چایرِشتِرماک',
  'doğa': 'دُوا',
  'doğal': 'دُوآل',
  'doğaçlama': 'دُوآچلاما',
  'doğrulama': 'دورولاما',
  'doğrusal': 'دوروسال',
  'doğalgaz': 'دُوآلگاز',
  'eğilim': 'اِییلیم',
  'sağduyu': 'سادویو',
  'sağduyulu': 'سادویولو',
  'sağlık': 'سالِک',
  'sağlığı': 'سالِیی',
  'soğuk': 'سوئوک',
  'yağmur': 'یامور',
  'yoğun': 'یوئون',
  'yoğunluk': 'یوئونلوک',
  'yoğunluğu': 'یوئونلویو',
  'öğretim': 'اُیرِتیم',
  'öğrenme': 'اُیرِنمِه',
  'değer': 'دِیِر',
  'değerlendirme': 'دِیِرلِندیرمِه',
  'değişim': 'دِییشیم',
  'değişken': 'دِییشکِن',
  'değişkenlik': 'دِییشکِنلیک',
  'düğüm': 'دویوم',
  'sığınmacı': 'سِئِنماجِ',
  'darboğaz': 'داربُوآز',
  'jeopolitik': 'ژِئُپُلیتیک',
  'jeostratejik': 'ژِئُستراتِژیک',
  'jeotermal': 'ژِئُتِرمال',
  'metodoloji': 'مِتُدُلُژی',
  'epistemoloji': 'اِپیستِمُلُژی',
  'epidemiyoloji': 'اِپیدِمییُلُژی',
  'radyoloji': 'رادیُلُژی',
  'patoloji': 'پاتُلُژی',
  'nöroloji': 'نُرُلُژی',
  'kardiyoloji': 'کاردییُلُژی',
  'onkoloji': 'اُنکُلُژی',
  'immünoloji': 'ایمونُلُژی',
  'farmakoloji': 'فارماکُلُژی',
  'biyoteknoloji': 'بییُتِکنُلُژی',
  'teknoloji': 'تِکنُلُژی',
  'terminoloji': 'تِرمینُلُژی',
  'strateji': 'ستراتِژی',
  'stratejik': 'ستراتِژیک',
  'sinerji': 'سینِرجی',
  'enerji': 'اِنِرجی',
  'lojistik': 'لُژیستیک',
  'dramaturji': 'دراماتورژی',
  'rönesans': 'رُنِسانس',
  'plasebo': 'پلاسِبُ',
  'otoimmün': 'اُتُایمون',
  'probiyotik': 'پرُبییُتیک',
  'protokol': 'پرُتُکُل',
  'prototip': 'پرُتُتیپ',
  'blokzincir': 'بلُک‌زینجیر',
  'kuantum': 'کوآنتوم',
  'algoritma': 'آلگُریتما',
  'algoritmik': 'آلگُریتمیک',
  'mikroçip': 'میکرُچیپ',
  'mikromobilite': 'میکرُمُبیلیتِه',
  'mikroplastik': 'میکرُپلاستیک',
  'kompozisyon': 'کُمپُزیسیُن',
  'kompozit': 'کُمپُزیت',
  'konstrüksiyon': 'کُنستروکسیُن',
  'restorasyon': 'رِستُراسیُن',
  'simülasyon': 'سیمولاسیُن',
  'optimizasyon': 'اُپتیمیزاسیُن',
  'entegrasyon': 'اِنتِگراسیُن',
  'dezenformasyon': 'دِزِنفُرماسیُن',
  'enflasyon': 'اِنفلاسیُن',
  'korelasyon': 'کُرِلاسیُن',
  'mutasyon': 'موتاسیُن',
  'kalibrasyon': 'کالیبراسیُن',
  'otomasyon': 'اُتُماسیُن',
  'komplikasyon': 'کُمپلیکاسیُن',
  'rehabilitasyon': 'رِهابیلیتاسیُن',
  'asimilasyon': 'آسیمیلاسیُن',
  'deklarasyon': 'دِکلاراسیُن',
  'konsensüs': 'کُنسِنسوس',
  'statik': 'ستاتیک',
  'standart': 'ستاندارت',
  'standartlaşma': 'ستاندارتلاشما',
  'stres': 'سترِس',
  'kritik': 'کریتیک',
  'kronik': 'کرُنیک',
  'kriz': 'کریز',
  'prensip': 'پرِنسیپ',
  'prefabrik': 'پرِفابریک',
  'plastik': 'پلاستیک',
  'platform': 'پلاتفُرم',
  'planlama': 'پلانلاما',
  'planlaması': 'پلانلاماسی',
  'trafik': 'ترافیک',
  'trafo': 'ترافُ',
  'transit': 'ترانزیت',
  'travma': 'تراوما',
  'trend': 'ترِند',
  'triyaj': 'ترییاژ',
  'grafik': 'گرافیک',
  'grafiksel': 'گرافیکسِل',
  'grup': 'گروپ',
  'kredi': 'کرِدی',
  'sponsorlu': 'سپُنسُرلو',
  'proje': 'پرُژِه',
  'projesi': 'پرُژِسی',
  'program': 'پرُگرام',
  'programı': 'پرُگرامی',
  'problem': 'پرُبلِم',
  'perspektif': 'پِرسپِکتیف',
  'nöroplastisite': 'نُرُپلاستیسیتِه',
  'infografik': 'اینفُگرافیک',
  'biyomedikal': 'بییُمِدیکال',
  'biyokimya': 'بییُکیمیا',
  'biyopsi': 'بییُپسی',
  'biyografi': 'بییُگرافی',
  'diplomasi': 'دیپلُماسی',
  'diplomatik': 'دیپلُماتیک',
  'bürokrasi': 'بورُکراسی',
  'demokrasi': 'دِمُکراسی',
  'demografik': 'دِمُگرافیک',
  'diaspora': 'دیاسپُرا',
  'hümanizm': 'هومانیزم',
  'modernizm': 'مُدِرنیزم',
  'minimalizm': 'مینیمالیزم',
  'minimalist': 'مینیمالیست',
  'retrospektif': 'رِترُسپِکتیف',
  'bienal': 'بییِنال',
  'endoskopi': 'اِندُسکُپی',
  'laparoskopi': 'لاپارُسکُپی',
  'ultrasonografi': 'اولتراسُنُگرافی',
  'tomografi': 'تُمُگرافی',
  'hipertansiyon': 'هیپِرتانسییُن',
  'ergonomi': 'اِرگُنُمی',
  'teletıp': 'تِلِتِپ',
  'türbin': 'توربین',
  'izolatör': 'ایزُلاتُر',
  'katalizör': 'کاتالیزُر',
  'anketör': 'آنکِتُر',
  'küratörlük': 'کوراتُرلوک',
  'şerh': 'شِره',
  'teyit': 'تِییت',
};

export function turkishB2ToPersianPron(word) {
  const norm = String(word || '')
    .trim()
    .toLocaleLowerCase('tr-TR')
    .replace(/’/g, "'");
  if (TR_B2_PRON_OVERRIDES[norm]) {
    return TR_B2_PRON_OVERRIDES[norm].replace(/ـ/g, '');
  }
  const parts = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .split(/\s+/);
  const mapped = parts.map((piece) => {
    const low = piece.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
    if (TR_B2_PRON_OVERRIDES[low]) return TR_B2_PRON_OVERRIDES[low].replace(/ـ/g, '');
    if (low.includes('-')) {
      const sub = piece.split('-').map((s) => {
        const sl = s.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
        return TR_B2_PRON_OVERRIDES[sl]
          ? TR_B2_PRON_OVERRIDES[sl].replace(/ـ/g, '')
          : turkishB1ToPersianPron(s);
      });
      return sub.filter(Boolean).join('-');
    }
    return turkishB1ToPersianPron(piece);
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
  const a2 = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const b1 = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));
  const prevWords = new Set([
    ...(a1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(a2.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(b1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
  ]);

  const all = [...TR_B2_PART_1, ...TR_B2_PART_2, ...TR_B2_PART_3, ...TR_B2_PART_4, ...TR_B2_TOPUP];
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
    if (bucket.length >= 125) continue;

    seen.add(key);

    const pr = turkishB2ToPersianPron(w);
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
    if (count < 125) deficits.push(`${t}: ${count}/125 (need ${125 - count})`);
  }

  if (issues.length > 0 || topicNames.length !== 16 || deficits.length > 0) {
    console.error(`TOPIC COUNT=${topicNames.length} (expected 16)`);
    console.error('TOPIC DEFICITS:', deficits);
    console.error('Skipped vs A1+A2+B1:', skippedPrev);
    console.error('Skipped internal duplicates:', skippedDup);
    process.exit(1);
  }

  const entries = [];
  for (const t of topicNames) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `tr_b2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 2000) {
    console.error(`EXPECTED 2000 unique TR B2 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'tr',
    level: 'b2',
    standard: 'TÖMER · B2',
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
    `Built ${OUT_FILE}: ${entries.length} unique TR B2 words across ${topicNames.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped vs A1+A2+B1:', JSON.stringify(skippedPrev));
  console.log('Skipped internal dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 12).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
