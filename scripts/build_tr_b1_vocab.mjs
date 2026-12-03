#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { TR_A2_PRON_OVERRIDES, turkishA2ToPersianPron } from './build_tr_a2_vocab.mjs';
import { TR_B1_PART_1 } from './vocab_data/tr_b1_part1.mjs';
import { TR_B1_PART_2 } from './vocab_data/tr_b1_part2.mjs';
import { TR_B1_PART_3 } from './vocab_data/tr_b1_part3.mjs';
import { TR_B1_TOPUP } from './vocab_data/tr_b1_topup.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a2.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/tr');
const OUT_FILE = path.join(OUT_DIR, 'b1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'b1.json');

export const TR_B1_PRON_OVERRIDES = {
  ...TR_A2_PRON_OVERRIDES,
  'rağmen': 'رامِن',
  'check-in': 'چِک-این',
  'podcast': 'پادکِست',
  'dron': 'درُن',
  'strateji': 'ستراتِژی',
  'standart': 'ستاندارت',
  'steril': 'ستِریل',
  'sterilizasyon': 'ستِریلیزاسیُن',
  'kriter': 'کریتِر',
  'kronik': 'کرُنیک',
  'kriz': 'کریز',
  'prototip': 'پرُتُتیپ',
  'protein': 'پرُتِئین',
  'programcı': 'پرُگرامجی',
  'plato': 'پلاتو',
  'platform': 'پلاتفُرم',
  'plastik poşet': 'پلاستیک پُشِت',
  'prim': 'پریم',
  'prova': 'پرُوا',
  'güzergâh': 'گوزِرگیاه',
  'ikametgâh': 'ایکامِتگیاه',
  'fedakâr': 'فِداکیار',
  'fedakârlık': 'فِداکیارلِک',
  'hâkim': 'هاکیم',
  'zekâ': 'زِکیا',
  'yapay zekâ': 'یاپای زِکیا',
  'ağaçlandırma': 'آچلاندِرما',
  'bağlılık': 'بالِلِک',
  'bağlam': 'بالام',
  'bağış': 'بایِش',
  'bağışıklık': 'بایِشِکلِک',
  'bağışıklık sistemi': 'بایِشِکلِک سیستِمی',
  'bağlantı': 'بالانتِ',
  'bağımlılık': 'بامِلِلِک',
  'bağımsız': 'بامسِز',
  'boğaz': 'بُوآز',
  'çığır açmak': 'چییر آچماک',
  'dağ evi': 'دا اِوی',
  'dağınık': 'دانِک',
  'doğal': 'دُوآل',
  'doğa': 'دُوا',
  'doğrulamak': 'دورولاماک',
  'doğalgaz kombisi': 'دُوآلگاز کُمبیسی',
  'eğitim': 'اِییتیم',
  'eğlence': 'اِیلِنجِه',
  'sağlamak': 'سالاماک',
  'sağlık ocağı': 'سالِک اُجایی',
  'sağlıklı alışkanlık': 'سالِکلی آلِشکانلِک',
  'soğutma': 'سوئوتما',
  'yağış miktarı': 'یایِش میکتاری',
  'yağmur suyu': 'یامور سویو',
  'yoğun bakım': 'یوئون باکِم',
  'yoğunluk': 'یوئونلوک',
  'yoğun saatler': 'یوئون ساآتلِر',
  'öğretim görevlisi': 'اُیرِتیم گُرِولیسی',
  'öğrenci değişimi': 'اُیرِنجی دِییشیمی',
  'değişim': 'دِییشیم',
  'değer yargısı': 'دِیِر یارگِسی',
  'değerlendirmek': 'دِیِرلِندیرمِک',
  'değerlendirme': 'دِیِرلِندیرمِه',
  'değer kazanmak': 'دِیِر کازانماک',
  'beğeni': 'بِیِنی',
  'sığmak': 'سِماک',
  'sığınak': 'سِناک',
  'ağrı kesici': 'آری کِسیجی',
  'coğrafya': 'جُغرافیا',
  'fotoğrafçılık': 'فُتُغرافچِلِک',
  'rüzgâr enerjisi': 'روزگار اِنِرجیسی',
  'stres yönetimi': 'سترِس یُنِتیمی',
  'kredi kartı': 'کرِدی کارتی',
  'kredi puanı': 'کرِدی پوآنی',
  'grafik': 'گرافیک',
  'dramatik': 'دراماتیک',
  'grev': 'گرِو',
  'frekans': 'فرِکانس',
  'spora': 'سپُرا',
  'spor tesisi': 'سپُر تِسیسی',
  'psikolojik destek': 'پسیکُلُژیک دِستِک',
  'editör': 'اِدیتُر',
  'sektör': 'سِکتُر',
  'faktör': 'فاکتُر',
  'küratör': 'کوراتُر',
  'asansör': 'آسانسُر',
  'sensör': 'سِنسُر',
  'türbin': 'توربین',
  'staj yapmak': 'ستاج یاپماک',
  'sözleşme imzalamak': 'سُزلِشمِه ایمزالاماک',
  'gizlilik sözleşmesi': 'گیزلیک سُزلِشمِسی',
  'kira sözleşmesi': 'کیرا سُزلِشمِسی',
  'yüksek lisans': 'یوکسِک لیسانس',
  'üç boyutlu yazıcı': 'اوچ بُیوتلو یازِجی',
  'içindekiler': 'ایچیندِکیلِر',
  'ilgi çekici': 'ایلگی چِکیجی',
  'iş birliği': 'ایش بیرلییی',
  'iş bölümü': 'ایش بُلومو',
  'iş gücü': 'ایش گوجو',
  'iş güvenliği': 'ایش گووِنلییی',
  'iş yükü': 'ایش یوکو',
  'kişisel alan': 'کیشیسِل آلان',
  'köşe yazısı': 'کُشِه یازِسی',
  'kültürel miras': 'کولتورِل میراس',
  'kültürel etkinlik': 'کولتورِل اِتکینلیک',
  'kültür merkezi': 'کولتور مِرکِزی',
  'kültür şoku': 'کولتور شُکو',
  'gönüllülük': 'گُنولّولوک',
  'gönüllü katılım': 'گُنولّو کاتِلِم',
  'gözlemevi': 'گُزلِمِوی',
  'gözlemlemek': 'گُزلِملِمِک',
  'göz önünde bulundurmak': 'گُز اُنونده بولوندورماک',
  'gözaltı': 'گُزآلتی',
  'göz muayenesi': 'گُز موآیِنِسی',
  'göçmen': 'گُچمِن',
  'göç etmek': 'گُچ اِتمِک',
  'göç': 'گُچ',
  'gölet': 'گُلِت',
  'gökdelen': 'گُکدِلِن',
  'gösterim': 'گُستِریم',
  'görenek': 'گُرِنِک',
  'görüş bildirmek': 'گُروش بیلدیرمِک',
  'görünüşe göre': 'گُرونوشِه گُرِه',
  'görülecek yerler': 'گُرولِجِک یِرلِر',
  'söyleşi': 'سُیلِشی',
  'söylenti': 'سُیلِنتی',
  'söz konusu': 'سُز کُنوسو',
  'sözünü kesmek': 'سُزونو کِسمِک',
  'özgüven': 'اُزگووِن',
  'özgeçmiş': 'اُزگِچمیش',
  'özgün': 'اُزگون',
  'özgürlük': 'اُزگورلوک',
  'özeleştiri': 'اُزِلِشتیری',
  'özellikle': 'اُزِلّیکلِه',
  'özetlemek': 'اُزِتلِمِک',
  'özlem': 'اُزلِم',
  'öznel': 'اُزنِل',
  'öfke': 'اُفکِه',
  'öfkeli': 'اُفکِلی',
  'öykü': 'اُیکو',
  'ölçüm': 'اُلچوم',
  'ölçmek': 'اُلچمِک',
  'ölçüt': 'اُلچوت',
  'önceden': 'اُنجِدِن',
  'öncelik': 'اُنجِلیک',
  'önermek': 'اُنِرمِک',
  'önlemek': 'اُنلِمِک',
  'önsöz': 'اُنسُز',
  'önyargı': 'اُنیارگی',
  'önyargılı': 'اُنیارگِلی',
  'önyargısız': 'اُنیارگِسِز',
  'örnek olmak': 'اُرنِک اُلماک',
  'örgün eğitim': 'اُرگون اِییتیم',
  'öte yandan': 'اُتِه یاندان',
  'övmek': 'اُومِک',
  'ödeme': 'اُدِمِه',
  'ödemek': 'اُدِمِک',
  'ödül töreni': 'اُدول تُرِنی',
  'ödev teslimi': 'اُدِو تِسلیمی',
  'üslup': 'اوسلوپ',
  'üstelik': 'اوستِلیک',
  'üst geçit': 'اوست گِچیت',
  'üretici': 'اورِتیجی',
  'üretken': 'اورِتکِن',
  'üretkenlik': 'اورِتکِنلیک',
  'üretim hattı': 'اورِتیم هاتّی',
  'üyelik iptali': 'اویِلیک ایپتالی',
  'zanaatkâr': 'زاناآتکیار',
  'bağırsak sağlığı': 'بایِرساک سالِیی',
  'bağışıklık güçlendirmek': 'بایِشِکلِک گوچلِندیرمِک',
  'soğukkanlı': 'سوئوکّانلی',
  'soğukkanlılık': 'سوئوکّانلِلِک',
  'duygusal zekâ': 'دویگوسال زِکیا',
  'dağ geçidi': 'دا گِچیدی',
  'doğrudan uçuş': 'دورودان اوچوش',
  'doğal beslenme': 'دُوآل بِسلِنمِه',
  'doğal güzellik': 'دُوآل گوزِلّیک',
  'sağlık taraması': 'سالِک تاراماسی',
  'sağlıklı yaşlanma': 'سالِکلی یاشلانما',
  'ağrı dindirmek': 'آری دیندیرمِک',
  'kalp sağlığı': 'کالپ سالِیی',
  'kemik sağlığı': 'کِمیک سالِیی',
  'öğrenme süreci': 'اُیرِنمِه سورِجی',
  'öğrenim ücreti': 'اُیرِنیم اوجرِتی',
};

export function turkishB1ToPersianPron(word) {
  const norm = String(word || '')
    .trim()
    .toLocaleLowerCase('tr-TR')
    .replace(/’/g, "'");
  if (TR_B1_PRON_OVERRIDES[norm]) {
    return TR_B1_PRON_OVERRIDES[norm].replace(/ـ/g, '');
  }
  const parts = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .split(/\s+/);
  const mapped = parts.map((piece) => {
    const low = piece.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
    if (TR_B1_PRON_OVERRIDES[low]) return TR_B1_PRON_OVERRIDES[low].replace(/ـ/g, '');
    return turkishA2ToPersianPron(piece);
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
  const prevWords = new Set([
    ...(a1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(a2.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
  ]);

  const all = [...TR_B1_PART_1, ...TR_B1_PART_2, ...TR_B1_PART_3, ...TR_B1_TOPUP];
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
    if (bucket.length >= 100) continue;

    seen.add(key);

    const pr = turkishB1ToPersianPron(w);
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
    if (count < 100) deficits.push(`${t}: ${count}/100 (need ${100 - count})`);
  }

  if (issues.length > 0 || topicNames.length !== 15 || deficits.length > 0) {
    console.error(`TOPIC COUNT=${topicNames.length} (expected 15)`);
    console.error('TOPIC DEFICITS:', deficits);
    console.error('Skipped vs A1+A2:', skippedPrev);
    console.error('Skipped internal duplicates:', skippedDup);
    process.exit(1);
  }

  const entries = [];
  for (const t of topicNames) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `tr_b1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 1500) {
    console.error(`EXPECTED 1500 unique TR B1 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'tr',
    level: 'b1',
    standard: 'TÖMER · B1',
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
    `Built ${OUT_FILE}: ${entries.length} unique TR B1 words across ${topicNames.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped vs A1+A2:', JSON.stringify(skippedPrev));
  console.log('Skipped internal dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 12).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
