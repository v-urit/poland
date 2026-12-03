#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { TR_B2_PRON_OVERRIDES, turkishB2ToPersianPron } from './build_tr_b2_vocab.mjs';
import { TR_C1_T01 } from './vocab_data/tr_c1_t01.mjs';
import { TR_C1_T02 } from './vocab_data/tr_c1_t02.mjs';
import { TR_C1_T03 } from './vocab_data/tr_c1_t03.mjs';
import { TR_C1_T04 } from './vocab_data/tr_c1_t04.mjs';
import { TR_C1_T05 } from './vocab_data/tr_c1_t05.mjs';
import { TR_C1_T06 } from './vocab_data/tr_c1_t06.mjs';
import { TR_C1_T07 } from './vocab_data/tr_c1_t07.mjs';
import { TR_C1_T08 } from './vocab_data/tr_c1_t08.mjs';
import { TR_C1_T09 } from './vocab_data/tr_c1_t09.mjs';
import { TR_C1_T10 } from './vocab_data/tr_c1_t10.mjs';
import { TR_C1_T11 } from './vocab_data/tr_c1_t11.mjs';
import { TR_C1_T12 } from './vocab_data/tr_c1_t12.mjs';
import { TR_C1_T13 } from './vocab_data/tr_c1_t13.mjs';
import { TR_C1_T14 } from './vocab_data/tr_c1_t14.mjs';
import { TR_C1_TOPUP_1 } from './vocab_data/tr_c1_topup1.mjs';
import { TR_C1_TOPUP_2 } from './vocab_data/tr_c1_topup2.mjs';
import { TR_C1_TOPUP_3 } from './vocab_data/tr_c1_topup3.mjs';
import { TR_C1_TOPUP_4 } from './vocab_data/tr_c1_topup4.mjs';
import { TR_C1_TOPUP_5 } from './vocab_data/tr_c1_topup5.mjs';
import { TR_C1_TOPUP_6 } from './vocab_data/tr_c1_topup6.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/a2.json');
const B1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/b1.json');
const B2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/tr/b2.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/tr');
const OUT_FILE = path.join(OUT_DIR, 'c1.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c1.json');

export const TR_C1_PRON_OVERRIDES = {
  ...TR_B2_PRON_OVERRIDES,
  'dna': 'دِ-اِن-آ',
  'rna': 'رِ-اِن-آ',
  'mrna': 'اِم-رِ-اِن-آ',
  'x': 'ایکس',
  'x-ışını': 'ایکس-اِشِنِ',
  'auteur': 'اُتُر',
  'bayesçi': 'بایِس‌چی',
  'fourier': 'فورییِه',
  'markov': 'مارکُف',
  'lyapunov': 'لیاپونُف',
  'lidar': 'لیدار',
  'radar': 'رادار',
  'ontoloji': 'اُنتُلُژی',
  'morfoloji': 'مُرفُلُژی',
  'fonoloji': 'فُنُلُژی',
  'etimoloji': 'اِتیمُلُژی',
  'fenomenoloji': 'فِنُمِنُلُژی',
  'deontoloji': 'دِئُنتُلُژی',
  'teleoloji': 'تِلِئُلُژی',
  'aksiyoloji': 'آکسییُلُژی',
  'hermeneutik': 'هِرمِنُتیک',
  'diyalektik': 'دیالِکتیک',
  'diyalektiğe': 'دیالِکتییِه',
  'paradigma': 'پارادیگما',
  'paradigmatik': 'پارادیگماتیک',
  'hegemonya': 'هِگِمُنیا',
  'jeoekonomi': 'ژِئُاِکُنُمی',
  'jeokültürel': 'ژِئُکولتورِل',
  'jeofizik': 'ژِئُفیزیک',
  'paleoklimatoloji': 'پالِئُکلیماتُلُژی',
  'paleografi': 'پالِئُگرافی',
  'paleografik': 'پالِئُگرافیک',
  'epigrafi': 'اِپیگرافی',
  'epigrafik': 'اِپیگرافیک',
  'nümizmatik': 'نومیزما‌تیک',
  'sigilografi': 'سیگیلُگرافی',
  'kodikoloji': 'کُدیکُلُژی',
  'stratigrafi': 'ستراتیگرافی',
  'dendrokronoloji': 'دِندرُکرُنُلُژی',
  'arkeoloji': 'آرکِئُلُژی',
  'arkeolojik': 'آرکِئُلُژیک',
  'arkeobotanik': 'آرکِئُبُتانیک',
  'zooarkeoloji': 'زُئُآرکِئُلُژی',
  'bioarkeoloji': 'بییُآرکِئُلُژی',
  'arkeometalurji': 'آرکِئُمِتالورژی',
  'müzikoloji': 'موزیکُلُژی',
  'kozmogoni': 'کُزمُگُنی',
  'kozmoloji': 'کُزمُلُژی',
  'kozmopolit': 'کُزمُپُلیت',
  'ikonografi': 'ایکُنُگرافی',
  'tipoloji': 'تیپُلُژی',
  'toponimi': 'تُپُنیمی',
  'kronoloji': 'کرُنُلُژی',
  'kronolojik': 'کرُنُلُژیک',
  'anakronizm': 'آناکرُنیزم',
  'revizyonizm': 'رِویزیُنیزم',
  'determinizm': 'دِتِرمینیزم',
  'deterministik': 'دِتِرمینیستیک',
  'stokastik': 'ستُکاستیک',
  'senkretizm': 'سِنکرِتیزم',
  'feodalite': 'فِئُدالیتِه',
  'brütalizm': 'بروتالیزم',
  'kübizm': 'کوبیزم',
  'konstrüktivizm': 'کُنستروکتیویزم',
  'mizansen': 'میزانْسِن',
  'diegetik': 'دییِگِتیک',
  'kontrpuan': 'کُنترپوآن',
  'orkestrasyon': 'اُرکِستراسیُن',
  'koreografi': 'کُرِئُگرافی',
  'avangart': 'آوانگارت',
  'kinetik': 'کینِتیک',
  'tektonik': 'تِکتُنیک',
  'parametrik': 'پارامِتریک',
  'biyofilik': 'بییُفیلیک',
  'biyomimetik': 'بییُمیمِتیک',
  'biyomimikri': 'بییُمیمیکری',
  'biyoenformatik': 'بییُاِنفُرماتیک',
  'biyomekatronik': 'بییُمِکاترُنیک',
  'biyoremediasyon': 'بییُرِمِدیاسیُن',
  'fitoremediasyon': 'فیتُرِمِدیاسیُن',
  'biyojeokimyasal': 'بییُژِئُکیمیاسال',
  'biyoekonomi': 'بییُاِکُنُمی',
  'biyosfer': 'بییُسفِر',
  'biyom': 'بییُم',
  'biyokapasite': 'بییُکاپاسیتِه',
  'biyogaz': 'بییُگاز',
  'biyogüvenlik': 'بییُگووِنلیک',
  'biyoyakıt': 'بییُیاکِت',
  'biyobozunur': 'بییُبُزونور',
  'biyobirikim': 'بییُبیریکیم',
  'biyoçeşitlilik': 'بییُچِشیتلیلیک',
  'nöromorfik': 'نُرُمُرفیک',
  'piezoelektrik': 'پییِزُاِلِکتریک',
  'optomekanik': 'اُپتُمِکانیک',
  'fotovoltaik': 'فُتُوُلتائیک',
  'fotokimyasal': 'فُتُکیمیاسال',
  'elektrokimyasal': 'اِلِکترُکیمیاسال',
  'elektrolizör': 'اِلِکترُلیزُر',
  'elektromanyetik': 'اِلِکترُمانیِتیک',
  'termodinamik': 'تِرمُدینامیک',
  'termohalin': 'تِرمُهالین',
  'termolüminesans': 'تِرمُلومینِسانس',
  'aerodinamik': 'آئِرُدینامیک',
  'hidrolojik': 'هیدرُلُژیک',
  'kojenerasyon': 'کُژِنِراسیُن',
  'ötrofikasyon': 'اُترُفیکاسیُن',
  'sertifikasyon': 'سِرتیفیکاسیُن',
  'senkronizasyon': 'سِنکرُنیزاسیُن',
  'modülasyon': 'مُدولاسیُن',
  'regresyon': 'رِگرِسیُن',
  'süksesyon': 'سوکسِسیُن',
  'projeksiyonu': 'پرُژِکسییُنو',
  'konservasyon': 'کُنسِرواسیُن',
  'kriptografi': 'کریپتُگرافی',
  'litografi': 'لیتُگرافی',
  'sibernetik': 'سیبِرنِتیک',
  'mekatronik': 'مِکاترُنیک',
  'fotonik': 'فُتُنیک',
  'asenkron': 'آسِنکرُن',
  'monolitik': 'مُنُلیتیک',
  'polikültür': 'پُلیکولتور',
  'permakültür': 'پِرماکولتور',
  'simbiyoz': 'سیمبییُز',
  'aerosol': 'آئِرُسُل',
  'albedo': 'آلبِدُ',
  'hipoksi': 'هیپُکسی',
  'akifer': 'آکیفِر',
  'mikroklima': 'میکرُکلیما',
  'mikroakışkan': 'میکرُآکِشکان',
  'mikroservis': 'میکرُسِرویس',
  'mikrodenetleyici': 'میکرُدِنِتلِییجی',
  'mikrofabrikasyon': 'میکرُفابریکاسیُن',
  'mikroşebeke': 'میکرُشِبِکِه',
  'hiperparametre': 'هیپِرپارامِترِه',
  'meta-sezgisel': 'مِتا-سِزگیسِل',
  'siber-fiziksel': 'سیبِر-فیزیکسِل',
  'insan-makine': 'اینسان-ماکینِه',
  'beyin-bilgisayar': 'بِیین-بیلگیسایار',
  'neden-sonuç': 'نِدِن-سُنوچ',
  'buharlaşma-terleme': 'بوهارلاشما-تِرلِمِه',
  'mavi-yeşil': 'ماوی-یِشیل',
  'ışık-gölge': 'اِشِک-گُلگِه',
  'görsel-işitsel': 'گُرسِل-ایشیتسِل',
  'eko-tasarım': 'اِکُ-تاسارِم',
  'şer’iye': 'شِرعییِه',
  'sefaretnâme': 'سِفارِتنامِه',
  'tarihî': 'تاریهی',
  'beşerî': 'بِشِری',
  'zekâ': 'زِکیا',
  'zekâsı': 'زِکیاسی',
  'hâl': 'هال',
  'hikâye': 'هیکیایِه',
  'palimpsest': 'پالیمپسِست',
  'papirüs': 'پاپیروس',
  'parşömen': 'پارشُمِن',
  'tümülüs': 'تومولوس',
  'nekropol': 'نِکرُپُل',
  'akropol': 'آکرُپُل',
  'bazilika': 'بازیلیکا',
  'fresk': 'فرِسک',
  'megalit': 'مِگالیت',
  'kalkolitik': 'کالکُلیتیک',
  'neolitik': 'نِئُلیتیک',
  'petrografik': 'پِترُگرافیک',
  'anastiloz': 'آناستیلُز',
  'şecere': 'شِجِرِه',
  'vakayiname': 'واکایینامِه',
  'vakanüvis': 'واکانوویس',
  'külliyeler': 'کولّییِلِر',
  'darüşşifa': 'داروشّیفا',
  'rasathane': 'راساتهانِه',
  'şadırvan': 'شادِروان',
  'kitsch': 'کیچ',
  'leitmotif': 'لایت‌مُتیف',
  'bose-einstein': 'بُز-اینشتاین',
  'le': 'لُ',
  'chatelier': 'شاتُلییِه',
  'higgs': 'هیگز',
  'doppler': 'دُپلِر',
  'stop-motion': 'ستاپ-مُشِن',
  'yapı-fail': 'یاپِ-فائیل',
  'biçim-içerik': 'بیچیم-ایچِریک',
  'kan-beyin': 'کان-بِیین',
  'dalga-parçacık': 'دالگا-پارچاجِک',
  'asit-baz': 'آسیت-باز',
  'yükseltgenme-indirgenme': 'یوکسِلتگِنمِه-ایندیرگِنمِه',
  'uzay-zaman': 'اوزای-زامان',
  'karşı-olgusal': 'کارشِ-اُلگوسال',
  'mikro-hareketlilik': 'میکرُ-هارِکِتلیلیک',
  'ışık-mekân': 'اِشِک-مِکیان',
  'e-yönetişim': 'اِ-یُنِتیشیم',
  'meta-analiz': 'مِتا-آنالیز',
  'metamaterial': 'مِتاماتِریال',
  'patofizyoloji': 'پاتُفیزییُلُژی',
  'farmakokinetik': 'فارماکُکینِتیک',
  'farmakodinamik': 'فارماکُدینامیک',
  'farmakogenetik': 'فارماکُژِنِتیک',
  'farmakovijilans': 'فارماکُویژیلانس',
  'nörodejeneratif': 'نُرُدِژِنِراتیف',
  'nörorehabilitasyon': 'نُرُرِهابیلیتاسیُن',
  'elektroensefalografi': 'اِلِکترُاِنسِفالُگرافی',
  'kardiyopulmoner': 'کاردییُپولمُنِر',
  'kardiyometabolik': 'کاردییُمِتابُلیک',
  'dermatopatoloji': 'دِرماتُپاتُلُژی',
  'oftalmolojik': 'اُفتالمُلُژیک',
  'gastroenteroloji': 'گاسترُاِنتِرُلُژی',
  'endokrinoloji': 'اِندُکرینُلُژی',
  'nefroloji': 'نِفرُلُژی',
  'hematoloji': 'هِماتُلُژی',
  'romatoloji': 'رُماتُلُژی',
  'toksikoloji': 'تُکسیکُلُژی',
  'geriatri': 'ژِریاتری',
  'anesteziyoloji': 'آنِستِزییُلُژی',
  'immünoterapi': 'ایمونُتِراپی',
  'immünosupresif': 'ایمونُسوپرِسیف',
  'kriyoprezervasyon': 'کرییُپرِزِرواسیُن',
  'defibrilasyon': 'دِفیبریلاسیُن',
  'sterilizasyon': 'ستِریلیزاسیُن',
  'polarizasyon': 'پُلاریزاسیُن',
  'demiyelinizasyon': 'دِمییِلینیزاسیُن',
  'süperpozisyon': 'سوپِرپُزیسیُن',
  'spektrometrisi': 'سپِکترُمِتریسی',
  'kromatografi': 'کرُماتُگرافی',
  'kristalografi': 'کریستالُگرافی',
  'astrobiyoloji': 'آسترُبییُلُژی',
  'astrofizik': 'آسترُفیزیک',
  'biyofizik': 'بییُفیزیک',
  'sismoloji': 'سیسمُلُژی',
  'jeokronoloji': 'ژِئُکرُنُلُژی',
  'topoloji': 'تُپُلُژی',
  'morfoloji': 'مُرفُلُژی',
  'metodolojisi': 'مِتُدُلُژیسی',
  'antropomorfik': 'آنترُپُمُرفیک',
  'elektroakustik': 'اِلِکترُآکوستیک',
  'strüktürel': 'ستروکتورِل',
  'küratöryel': 'کوراتُریِل',
};

export function turkishC1ToPersianPron(word) {
  const norm = String(word || '')
    .trim()
    .toLocaleLowerCase('tr-TR')
    .replace(/’/g, "'");
  if (TR_C1_PRON_OVERRIDES[norm]) {
    return TR_C1_PRON_OVERRIDES[norm].replace(/ـ/g, '');
  }
  const parts = String(word || '')
    .replace(/[«»:.]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .split(/\s+/);
  const mapped = parts.map((piece) => {
    const low = piece.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
    if (TR_C1_PRON_OVERRIDES[low]) return TR_C1_PRON_OVERRIDES[low].replace(/ـ/g, '');
    if (low.includes('-')) {
      const sub = piece.split('-').map((s) => {
        const sl = s.toLocaleLowerCase('tr-TR').replace(/’/g, "'");
        return TR_C1_PRON_OVERRIDES[sl]
          ? TR_C1_PRON_OVERRIDES[sl].replace(/ـ/g, '')
          : turkishB2ToPersianPron(s);
      });
      return sub.filter(Boolean).join('-');
    }
    return turkishB2ToPersianPron(piece);
  });
  return mapped
    .filter(Boolean)
    .join(' ')
    .replace(/([\u064E\u064F\u0650]){2,}/g, '$1')
    .replace(/(^|\s)[\u064E\u064F\u0650]+/g, '$1')
    .replace(/\s+/g, ' ')
    .trim();
}

const TOPIC_MODULES = [
  TR_C1_T01,
  TR_C1_T02,
  TR_C1_T03,
  TR_C1_T04,
  TR_C1_T05,
  TR_C1_T06,
  TR_C1_T07,
  TR_C1_T08,
  TR_C1_T09,
  TR_C1_T10,
  TR_C1_T11,
  TR_C1_T12,
  TR_C1_T13,
  TR_C1_T14,
];

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2 = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const b1 = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));
  const b2 = JSON.parse(fs.readFileSync(B2_FILE, 'utf8'));
  const prevWords = new Set([
    ...(a1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(a2.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(b1.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
    ...(b2.entries || []).map((e) => String(e.w || '').trim().toLocaleLowerCase('tr-TR')),
  ]);

  const topicOrder = TOPIC_MODULES.map((m) => m.topic);
  const allRows = [];
  for (const mod of TOPIC_MODULES) {
    for (const row of mod.entries) {
      const [w, p, m, ex, exFa] = row;
      allRows.push([w, p, mod.topic, m, ex, exFa]);
    }
  }
  for (const row of [
    ...TR_C1_TOPUP_1,
    ...TR_C1_TOPUP_2,
    ...TR_C1_TOPUP_3,
    ...TR_C1_TOPUP_4,
    ...TR_C1_TOPUP_5,
    ...TR_C1_TOPUP_6,
  ]) {
    allRows.push(row);
  }

  const seen = new Set();
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validTurkishRe = /^[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû’'\-\s,]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
  const persianRe = /[\u0600-\u06FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedPrev = {};
  const skippedDup = {};

  for (const row of allRows) {
    const [rawW, p, rawT, m, ex, exFa] = row;
    const w = String(rawW || '').trim();
    const t = String(rawT || '').trim();
    const key = w.toLocaleLowerCase('tr-TR');

    if (!byTopic.has(t)) {
      issues.push(`Unknown topic "${t}" for "${w}"`);
      continue;
    }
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
    const bucket = byTopic.get(t);
    if (bucket.length >= 250) continue;

    seen.add(key);

    const pr = turkishC1ToPersianPron(w);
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
    for (const err of issues.slice(0, 80)) console.error('  -', err);
  }

  const deficits = [];
  let totalAccepted = 0;
  for (let i = 0; i < topicOrder.length; i++) {
    const t = topicOrder[i];
    const count = byTopic.get(t).length;
    totalAccepted += count;
    if (count < 250) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/250 (need ${250 - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== 14 || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/3500 | TOPIC COUNT=${topicOrder.length} (expected 14)`);
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped vs A1..B2:', JSON.stringify(skippedPrev));
    console.error('Skipped internal duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `tr_c1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 3500) {
    console.error(`EXPECTED 3500 unique TR C1 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'tr',
    level: 'c1',
    standard: 'TÖMER · C1',
    totalWords: entries.length,
    cumulativeWords: prevWords.size + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique TR C1 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Skipped vs A1..B2:', JSON.stringify(skippedPrev));
  console.log('Skipped internal dups:', JSON.stringify(skippedDup));
  console.log('Sample pronunciations:', entries.slice(0, 12).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
