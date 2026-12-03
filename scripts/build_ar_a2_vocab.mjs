#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { arabicA1ToPersianPron, stripArabicHarakat } from './build_ar_a1_vocab.mjs';
import { AR_A2_T01, AR_A2_T02 } from './vocab_data/ar_a2_p1.mjs';
import { AR_A2_T03, AR_A2_T04 } from './vocab_data/ar_a2_p2.mjs';
import { AR_A2_T05, AR_A2_T06 } from './vocab_data/ar_a2_p3.mjs';
import { AR_A2_T07, AR_A2_T08 } from './vocab_data/ar_a2_p4.mjs';
import { AR_A2_T09, AR_A2_T10 } from './vocab_data/ar_a2_p5.mjs';
import { AR_A2_T11, AR_A2_T12 } from './vocab_data/ar_a2_p6.mjs';
import { AR_A2_T13, AR_A2_T14 } from './vocab_data/ar_a2_p7.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ar');
const A1_FILE = path.join(OUT_DIR, 'a1.json');
const OUT_FILE = path.join(OUT_DIR, 'a2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'a2.json');

export const AR_A2_PRON_OVERRIDES = {
  'في رَأْيي': 'فی رَأیی',
  'بِالطَّبْع': 'بِالطَّبع',
  'مِنَ المُحْتَمَل': 'مِنَ المُحتَمَل',
  'لِأَنَّ': 'لِاَنَّ',
  'لِذلِكَ': 'لِذالِکَ',
  'كَذلِكَ': 'کَذالِکَ',
  'مَعَ ذلِكَ': 'مَعَ ذالِکَ',
  'في الحَقيقة': 'فِی الحَقیقِه',
  'عَلى أَيِّ حال': 'عَلا اَیِّ حال',
  'بِالنِّسْبة لي': 'بِالنِّسبَتِ لی',
  'لا يَهُمّ': 'لا یَهُمّ',
  'ما المَعْنى': 'مَلمَعنا',
  'عَلى الفَوْر': 'عَلا الفَور',
  'في النِّهاية': 'فِی النِّهایِه',
  'مِنْ جِهة': 'مِن جِهَتِن',
  'مِنْ جِهةٍ أُخْرى': 'مِن جِهَتِن اُخرا',
  'عَلى العَكْس': 'عَلا العَکس',
  'بِاخْتِصار': 'بِاختِصار',
  'بِلا شَكّ': 'بِلا شَکّ',
  'مَعَ الأسَف': 'مَعَ الاَسَف',
  'لِحُسْنِ الحَظّ': 'لِحُسنِ الحَظّ',
  'مَرّةً أُخْرى': 'مَرَّتَن اُخرا',
  'كُلَّ يَوْم': 'کُلَّ یَوم',
  'قَبْلَ قَليل': 'قَبلَ قَلیل',
  'بَعْدَ قَليل': 'بَعدَ قَلیل',
  'في الوَقْتِ المُحَدَّد': 'فِی الوَقتِ المُحَدَّد',
  'مِنْ حِينٍ إِلى آخَر': 'مِن حینِن اِلا آخَر',
  'سَلّةُ المُهْمَلات': 'سَلَّتُ المُهمَلات',
  'مَوْقِفُ سَيّارات': 'مَوقِفُ سَیّارات',
  'نِظام غِذائِيّ': 'نِظام غِذائِیّ',
  'وَجْبة خَفيفة': 'وَجبِه خَفیفِه',
  'مَرْكَز تِجارِيّ': 'مَرکَز تِجارِیّ',
  'عُمْلة وَرَقِيّة': 'عُملِه وَرَقِیِّه',
  'قِطْعة نَقْدِيّة': 'قِطعِه نَقدِیِّه',
  'بِطاقةُ ائْتِمان': 'بِطاقَتُ ائتِمان',
  'حِساب بَنْكِيّ': 'حِساب بَنکِیّ',
  'صَرّاف آلِيّ': 'صَرّاف آلِیّ',
  'عَلامة تِجارِيّة': 'عَلامِه تِجارِیِّه',
  'غُرْفةُ القِياس': 'غُرفَتُ القِیاس',
  'عَرَبةُ التَّسَوُّق': 'عَرَبَتُ التَّسَوُّق',
  'صُنْدوقُ الدَّفْع': 'صُندوقُ الدَّفع',
  'بَاقي المَبْلَغ': 'باقی المَبلَغ',
  'خِدْمةُ العُمَلاء': 'خِدمَتُ العُمَلاء',
  'تَذْكِرةُ طَيَران': 'تَذکِرَتُ طَیَران',
  'رِحْلة جَوِّيّة': 'رِحلِه جَوِّیِّه',
  'مُرْشِد سِياحِيّ': 'مُرشِد سِیاحِیّ',
  'عَرَبة قِطار': 'عَرَبِه قِطار',
  'سِكّة حَديد': 'سِکِّه حَدید',
  'دَرّاجة نارِيّة': 'دَرّاجِه نارِیِّه',
  'مَحَطّةُ وَقود': 'مَحَطَّتُ وَقود',
  'رُخْصةُ قِيادة': 'رُخصَتُ قِیادِه',
  'حِزامُ الأَمان': 'حِزامُ الاَمان',
  'مَمَرُّ المُشاة': 'مَمَرُّ المُشاه',
  'طَريق سَريع': 'طَریق سَریع',
  'مَعْلَم سِياحِيّ': 'مَعلَم سِیاحِیّ',
  'عُطْلة نِهايةِ الأُسْبوع': 'عُطلِه نِهایَتِ الاُسبوع',
  'حَقيبةُ ظَهْر': 'حَقیبَتُ ظَهر',
  'ذَهاب وَإِياب': 'ذَهاب وَ اِیاب',
  'نَقْل عامّ': 'نَقل عامّ',
  'سَيّارةُ إِسْعاف': 'سَیّارَتُ اِسعاف',
  'فَحْص طِبِّيّ': 'فَحص طِبِّیّ',
  'تَحْليل دَم': 'تَحلیل دَم',
  'ضَغْطُ الدَّم': 'ضَغطُ الدَّم',
  'دَرَجةُ الحَرارة': 'دَرَجَتُ الحَرارِه',
  'وَصْفة طِبِّيّة': 'وَصفِه طِبِّیِّه',
  'قُرْص دَواء': 'قُرص دَواء',
  'شَراب دَوائِيّ': 'شَراب دَوائِیّ',
  'طَبيبُ أَسْنان': 'طَبیبُ اَسنان',
  'عَمَلِيّة جِراحِيّة': 'عَمَلِیِّه جِراحِیِّه',
  'نَظافة شَخْصِيّة': 'نَظافِه شَخصِیِّه',
  'لِياقة بَدَنِيّة': 'لِیاقِه بَدَنِیِّه',
  'نادٍ رِياضِيّ': 'نادِن رِیاضِیّ',
  'نَظّارة طِبِّيّة': 'نَظّارِه طِبِّیِّه',
  'سَمّاعةُ الطَّبيب': 'سَمّاعَتُ الطَّبیب',
  'فَصْل دِراسِيّ': 'فَصل دِراسِیّ',
  'مادّة دِراسِيّة': 'مادِّه دِراسِیِّه',
  'واجِب مَنْزِلِيّ': 'واجِب مَنزِلِیّ',
  'بَحْث عِلْمِيّ': 'بَحث عِلمِیّ',
  'عَرْض تَقْديمِيّ': 'عَرض تَقدیمِیّ',
  'مِنْحة دِراسِيّة': 'مِنحِه دِراسِیِّه',
  'قاعةُ القِراءة': 'قاعَتُ القِراءِه',
  'دَوْرة تَدْريبِيّة': 'دَورِه تَدریبِیِّه',
  'حَرم جامِعِيّ': 'حَرَم جامِعِیّ',
  'سيرة ذاتِيّة': 'سیرِه ذاتِیِّه',
  'مُقابَلةُ عَمَل': 'مُقابَلَتُ عَمَل',
  'عَقْدُ عَمَل': 'عَقدُ عَمَل',
  'دَوام كامِل': 'دَوام کامِل',
  'دَوام جُزْئِيّ': 'دَوام جُزئِیّ',
  'عَمَل عَنْ بُعْد': 'عَمَل عَن بُعد',
  'فَريقُ عَمَل': 'فَریقُ عَمَل',
  'مُدّةُ العَمَل': 'مُدَّتُ العَمَل',
  'مَوْقِع إِليكْترونِيّ': 'مَوقِع اِلِکترونِیّ',
  'هاتِف ذَكِيّ': 'هاتِف ذَکِیّ',
  'حاسوب مَحْمول': 'حاسوب مَحمول',
  'جِهاز لَوْحِيّ': 'جِهاز لَوحِیّ',
  'لَوْحةُ المَفاتيح': 'لَوحَتُ المَفاتیح',
  'كَلِمةُ المُرور': 'کَلِمَتُ المُرور',
  'رِسالة نَصِّيّة': 'رِسالِه نَصِّیِّه',
  'وَسائِلُ التَّواصُل': 'وَسائِلُ التَّواصُل',
  'نَشْرةُ الأَخْبار': 'نَشرَتُ الاَخبار',
  'بَثّ مُباشِر': 'بَثّ مُباشِر',
  'بَرْنامَج وَثائِقِيّ': 'بَرنامَج وَثائِقِیّ',
  'مَقْطَعُ فيدْيو': 'مَقطَعُ فیدیو',
  'تَسْجيل صَوْتِيّ': 'تَسجیل صَوتِیّ',
  'مَلَفّ رَقَمِيّ': 'مَلَفّ رَقَمِیّ',
  'طابَع بَريدِيّ': 'طابَع بَریدِیّ',
  'ذَكاء اصْطِناعِيّ': 'ذَکاء اِصطِناعِیّ',
  'أَمْن رَقَمِيّ': 'اَمن رَقَمِیّ',
  'نُسْخة احْتِياطِيّة': 'نُسخِه اِحتِیاطِیِّه',
  'إِعادةُ التَّدْوير': 'اِعادَتُ التَّدویر',
  'طاقة نَظيفة': 'طاقِه نَظیفِه',
  'مَنْظَر طَبيعِيّ': 'مَنظَر طَبیعِیّ',
  'لَوْحة فَنِّيّة': 'لَوحِه فَنِّیِّه',
  'خَطّ عَرَبِيّ': 'خَطّ عَرَبِیّ',
  'حَفْل موسِيقِيّ': 'حَفل موسیقِیّ',
  'آلة موسِيقِيّة': 'آلِه موسیقِیِّه',
  'كُرةُ السَّلّة': 'کُرَتُ السَّلِّه',
  'كُرةُ الطّائِرة': 'کُرَتُ الطّائِرِه',
  'رُكوبُ الدَّرّاجات': 'رُکوبُ الدَّرّاجات',
  'تَسَلُّقُ الجِبال': 'تَسَلُّقُ الجِبال',
};

export function arabicA2ToPersianPron(word) {
  const clean = String(word || '').trim();
  if (!clean) return '';
  if (AR_A2_PRON_OVERRIDES[clean]) return AR_A2_PRON_OVERRIDES[clean];
  return arabicA1ToPersianPron(clean);
}

const TOPIC_MODULES = [
  AR_A2_T01,
  AR_A2_T02,
  AR_A2_T03,
  AR_A2_T04,
  AR_A2_T05,
  AR_A2_T06,
  AR_A2_T07,
  AR_A2_T08,
  AR_A2_T09,
  AR_A2_T10,
  AR_A2_T11,
  AR_A2_T12,
  AR_A2_T13,
  AR_A2_T14,
];

function build() {
  const a1Data = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const seenExact = new Set(a1Data.entries.map((e) => e.w));
  const seenBase = new Set(a1Data.entries.map((e) => stripArabicHarakat(e.w)));

  const topicOrder = TOPIC_MODULES.map((m) => m.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validArabicRe = /^[\u0621-\u0655\u0670\s،؟.\-]+$/;
  const persianOnlyInArabicRe = /[پچژگک\u06CC]/;
  const arabicOnlyInPersianRe = /[كي]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const mod of TOPIC_MODULES) {
    const t = mod.topic;
    const bucket = byTopic.get(t);
    for (const row of mod.entries) {
      const [rawW, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const baseKey = stripArabicHarakat(w);

      if (!validArabicRe.test(w) || persianOnlyInArabicRe.test(w) || persianOnlyInArabicRe.test(ex) || latinOrDigitRe.test(w) || latinOrDigitRe.test(ex)) {
        issues.push(`Invalid Arabic script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }
      if (seenExact.has(w) || seenBase.has(baseKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= 50) continue;

      seenExact.add(w);
      seenBase.add(baseKey);

      const pr = arabicA2ToPersianPron(w);
      if (!pr || latinOrDigitRe.test(pr) || arabicOnlyInPersianRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
        issues.push(`Invalid Persian pron for "${w}" (${t}): "${pr}"`);
      }
      if (!p || !m || !ex || !exFa) {
        issues.push(`Missing field for "${w}" (${t})`);
      }
      if (latinOrDigitRe.test(m) || latinOrDigitRe.test(exFa) || latinOrDigitRe.test(p) || latinOrDigitRe.test(t) || arabicOnlyInPersianRe.test(m) || arabicOnlyInPersianRe.test(exFa)) {
        issues.push(`Leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
      }

      bucket.push({ w, p, t, m, pr, ex, exFa });
    }
  }

  if (issues.length > 0) {
    console.error(`FOUND ${issues.length} VALIDATION ISSUES:`);
    for (const err of issues.slice(0, 60)) console.error('  -', err);
  }

  const deficits = [];
  let totalAccepted = 0;
  for (let i = 0; i < topicOrder.length; i++) {
    const t = topicOrder[i];
    const count = byTopic.get(t).length;
    totalAccepted += count;
    if (count < 50) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/50 (need ${50 - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== 14 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/700 | TOPIC COUNT=${topicOrder.length} (expected 14)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ar_a2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ar',
    level: 'a2',
    standard: 'ALPT · CEFR A2',
    totalWords: entries.length,
    cumulativeWords: a1Data.entries.length + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique AR A2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 14).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
