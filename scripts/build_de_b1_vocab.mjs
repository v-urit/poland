#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { germanToPersianPron } from './build_de_a1_vocab.mjs';
import { DE_B1_PART_1 } from './vocab_data/de_b1_part1.mjs';
import { DE_B1_PART_2 } from './vocab_data/de_b1_part2.mjs';
import { DE_B1_PART_3 } from './vocab_data/de_b1_part3.mjs';
import { DE_B1_PART_4 } from './vocab_data/de_b1_part4.mjs';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/de');
const A1_FILE = path.join(VOCAB_DIR, 'a1.json');
const A2_FILE = path.join(VOCAB_DIR, 'a2.json');
const OUT_FILE = path.join(VOCAB_DIR, 'b1.json');

const DE_B1_PRON_OVERRIDES = {
  'homeoffice': 'هُم‌اُفیس',
  'marketing': 'مارکِتینگ',
  'workshop': 'وُرکشاپ',
  'podcast': 'پادکَست',
  'blog': 'بلاگ',
  'software': 'سافت‌وِر',
  'hardware': 'هاردوِر',
  'link': 'لینک',
  'webcam': 'وِب‌کَم',
  'budget': 'بوجِه',
  'fonds': 'فُنگ',
  'carsharing': 'کارشِرینگ',
  'tempolimit': 'تِمپو‌لیمیت',
  'bestseller': 'بِست‌سِلِر',
  'festival': 'فِستیوال',
  'design': 'دیزاین',
  'souvenir': 'سووِنیر',
  'campingplatz': 'کَمپینگ‌پلاتس',
  'engagement': 'آنگاژِمان',
  'journalist': 'ژورنالیست',
  'reportage': 'رِپُرتاژِه',
  'broschüre': 'برُشورِه',
  'abonnement': 'آبُنِمان',
  'routine': 'روتینِه',
  'premiere': 'پرِمیِرِه',
  'regisseur': 'رِژیسور',
  'branche': 'برانشِه',
  'chance': 'شانسِه',
  'etappe': 'اِتاپِه',
  'biographie': 'بیوگرافی',
  'psychologie': 'پسوشُلُگی',
  'therapie': 'تِراپی',
  'diagnose': 'دیاگنُزِه',
  'symptom': 'زیمپتُم',
  'hygiene': 'هوگیِنِه',
  'hypothek': 'هوپُتِک',
  'system': 'زوستِم',
  'ökosystem': 'اُکوزوستِم',
  'immunsystem': 'ایمون‌زوستِم',
  'bildungssystem': 'بیلدونگز‌زوستِم',
  'gymnasium': 'گومنازیوم',
  'rhythmus': 'روت‌موس',
  'chemie': 'شِمی',
  'chor': 'کُر',
  'charakter': 'کاراکتِر',
  'chronik': 'کرُنیک',
  'orchester': 'اُرکِستِر',
  'architektur': 'آرشیتِکتور',
  'bürokratie': 'بوروکراتی',
  'demokratie': 'دِمُکراتی',
  'inflation': 'اینفلاتسیُن',
  'integration': 'اینتِگراتسیُن',
  'migration': 'میگراتسیُن',
  'qualifikation': 'کوالیفیکاتسیُن',
  'präsentation': 'پرِزِنتاتسیُن',
  'organisation': 'اُرگانیزاتسیُن',
  'motivation': 'مُتیواتسیُن',
  'definition': 'دِفینیتسیُن',
  'diskussion': 'دیسکُسیُن',
  'tradition': 'ترادیتسیُن',
  'demonstration': 'دِمُنستراتسیُن',
  'petition': 'پِتیتسیُن',
  'dokumentation': 'دُکومِنتاتسیُن',
  'information': 'اینفُرماتسیُن',
  'funktion': 'فونکتسیُن',
  'kommunikation': 'کُمونیکاتسیُن',
  'innovation': 'اینوواتسیُن',
  'infektion': 'اینفِکتسیُن',
  'emotion': 'اِمُتسیُن',
  'meditation': 'مِدیتاتسیُن',
  'investition': 'اینوِستیتسیُن',
  'reklamation': 'رِکلاماتسیُن',
  'kaution': 'کاوتسیُن',
  'produktion': 'پرُدوکتسیُن',
  'werbeaktion': 'وِربِه‌آکتسیُن',
  'ladestation': 'لادِه‌شتاتسیُن',
  'konzentration': 'کُنتسِنتراتسیُن',
  'kompromiss': 'کُمپرُمیس',
  'konzept': 'کُنتسِپت',
  'prinzip': 'پرینتسیپ',
  'akzent': 'آکتسِنت',
  'zitat': 'تسیتات',
  'prozent': 'پرُتسِنت',
  'effizienz': 'اِفیتسیِنتس',
  'intelligenz': 'اینتِلیگِنتس',
  'kompetenz': 'کُمپِتِنتس',
  'konkurrenz': 'کُنکورِنتس',
  'toleranz': 'تُلِرانتس',
  'bilanz': 'بیلانتس',
  'existenz': 'اِگزیستِنتس',
  'disziplin': 'دیستسیپلین',
  'medizin': 'مِدیتسین',
  'sozialstaat': 'زُتسیال‌شتات',
  'finanziell': 'فینانتسیِل',
  'effizient': 'اِفیتسیِنت',
  'faszinierend': 'فاستسینیرِند',
  'eventuell': 'اِوِنتوئِل',
  'aktuell': 'آکتوئِل',
  'spezialität': 'شپِتسیالیتِت',
  'mobilität': 'مُبیلیتِت',
  'flexibilität': 'فلِکسیبیلیتِت',
  'kreativität': 'کرِآتیویتِت',
  'produktivität': 'پرُدوکتیویتِت',
  'solidarität': 'زُلیداریتِت',
  'kriminalität': 'کریمیتالیتِت',
  'lebensqualität': 'لِبِنز‌کوالیتِت',
  'luftqualität': 'لوفت‌کوالیتِت',
  'fakultät': 'فاکولتِت',
  'universität': 'اونیوِرزیتِت',
  'quelle': 'کوِلِه',
  'quellenangabe': 'کوِلِن‌آنگابِه',
  'qualitätskontrolle': 'کوالیتِتس‌کُنترُلِه',
  'video': 'ویدِئو',
  'videokonferenz': 'ویدِئوکُنفِرِنتس',
  'erlebnis': 'اِرلِپنیس',
  'niveau': 'نیوو',
  'dosis': 'دُزیس',
  'virus': 'ویروس',
  'krisen': 'کریزِن',
  'krise': 'کریزِه',
  'analyse': 'آنالوزِه',
  'these': 'تِزِه',
  'theorie': 'تِئُری',
  'atmosphäre': 'آتمُسفِرِه',
  'privatsphäre': 'پریوات‌اسفِرِه',
  'energieverbrauch': 'اِنِرگی‌فِربراوخ',
  'solarenergie': 'زُلاراِنِرگی',
  'allergie': 'آلِرگی',
  'strategie': 'شتراتِگی',
  'biologie': 'بیُلُگی',
  'geografie': 'گِئوگرافی',
  'philosophie': 'فیلُزُفی',
  'pädagogik': 'پِداگُگیک',
  'fotografie': 'فُتُگرافی',
  'komödie': 'کُمُدیِه',
  'melodie': 'مِلُدی',
  'fantasie': 'فانتازی',
  'kalorie': 'کالُری',
  'studie': 'شتودیِه',
  'aktie': 'آکتسیِه',
  'immobilie': 'ایمُبیلیِه',
  'prämie': 'پرِمیِه',
  'medaille': 'مِدالیِه',
  'filiale': 'فیلیالِه',
  'material': 'ماتِریال',
  'rohmaterial': 'رُه‌ماتِریال',
  'verpackungsmaterial': 'فِرپاکونگز‌ماتِریال',
  'e-mail': 'ای‌مِیل',
  'vegetarier': 'وِگِتاریِر',
  'bakterium': 'باکتِریوم',
  'stipendium': 'شتیپِندیوم',
  'medium': 'مِدیوم',
  'algorithmus': 'آلگُریتموس',
  'krimi': 'کریمی',
  'delfin': 'دِلفین',
  'ozean': 'اُتسِآن',
  'erfahrung': 'اِرفارونگ',
  'kriminalität': 'کریمِنالیتِت',
  'preis-leistungs-verhältnis': 'پرایس‌لایستونگز‌فِرهِلتنیس',
  'erste hilfe': 'اِرستِه هیلفِه',
  'aufstieg': 'آوف‌شتیگ',
  'gehaltserhöhung': 'گِهالتس‌اِرهُاونگ',
  'grundschule': 'گروندشولِه',
  'muttersprache': 'موتِر‌شپراخِه',
  'fremdsprache': 'فرِمد‌شپراخِه',
  'leseverstehen': 'لِزِه‌فِرشتِئِن',
  'hörverstehen': 'هُر‌فِرشتِئِن',
  'staatsangehörigkeit': 'شتاتس‌آن‌گِهُریگ‌کایت',
  'einstellung': 'آین‌شتِلونگ',
  'missverständnis': 'میس‌فِرشتِندنیس',
  'bildschirmzeit': 'بیلدشیرم‌تسایت',
  'werbespot': 'وِربِه‌اسپات',
  'gehirn': 'گِهیرن',
  'sauerstoff': 'زاوِرشتُف',
  'krafttraining': 'کرافت‌ترِینینگ',
  'onlinehandel': 'آنلاین‌هاندِل',
  'hersteller': 'هِرشتِلِر',
  'ausstellungsstück': 'آوس‌شتِلونگزشتوک',
  'trainer': 'ترِینِر',
  'mitgliedschaft': 'میتگلیدشافت',
  'gastfreundschaft': 'گاست‌فرُیندشافت',
  'ausstattung': 'آوس‌شتاتونگ',
  'besprechen': 'بِشپرِشِن',
  'bestätigen': 'بِشتِتیگِن',
  'bestehen': 'بِشتِئِن',
  'bestimmen': 'بِشتیمِن',
  'entstehen': 'اِنت‌شتِئِن',
  'anstatt': 'آن‌شتات',
  'anstrengend': 'آن‌شترِنگِند',
  'bestimmt': 'بِشتیمت',
  'einverstanden': 'آین‌فِرشتاندِن',
  'entspannt': 'اِنت‌شپانت',
  'erstaunlich': 'اِرشتاونلیش',
  'hauptstadt': 'هاوپت‌شتات',
  'altstadt': 'آلت‌شتات',
  'innenstadt': 'اینِن‌شتات',
  'stadtfest': 'شتات‌فِست',
  'stadtteil': 'شتات‌تایل',
  'standpunkt': 'شتاندپونکت',
  'standesamt': 'شتاندِس‌آمت',
  'wissenschaft': 'ویسِنشافت',
  'wissenschaftler': 'ویسِنشافت‌لِر',
  'wirtschaft': 'ویرتشافت',
  'wirtschaftswachstum': 'ویرتشافتس‌واکستوم',
  'landwirtschaft': 'لاند‌ویرتشافت',
  'gewerkschaft': 'گِوِرکشافت',
  'botschaft': 'بُتشافت',
  'erbschaft': 'اِربشافت',
  'nachbarschaft': 'ناخبارشافت',
  'meisterschaft': 'مایستِرشافت',
  'fahrgemeinschaft': 'فار‌گِماینشافت',
  'wohngemeinschaft': 'وُن‌گِماینشافت',
  'fluggesellschaft': 'فلوگ‌گِزِلشافت',
  'entscheidend': 'اِنت‌شایدِند',
  'durchschnittlich': 'دورش‌شنیتلیش',
  'zusammenhang': 'تسوزامِن‌هانگ',
  'zusammenhalt': 'تسوزامِن‌هالت',
  'verhandlung': 'فِرهاندلونگ',
  'verhalten': 'فِرهالتِن',
  'behalten': 'بِهالتِن',
  'einhalten': 'آین‌هالتِن',
  'aushalten': 'آوس‌هالتِن',
  'enthalten': 'اِنت‌هالتِن',
  'erhalten': 'اِرهالتِن',
  'behandeln': 'بِهاندِلن',
  'behaupten': 'بِهاوپتِن',
  'beherrschen': 'بِهِرشِن',
  'behinderung': 'بِهیندِرونگ',
  'unterhaltung': 'اونتِرهالتونگ',
  'sicherheitskontrolle': 'زیشِرهایتس‌کُنترُلِه',
  'sicherheitsgurt': 'زیشِرهایتس‌گورت',
  'sicherheitscode': 'زیشِرهایتس‌کُد',
  'lebenshaltungskosten': 'لِبِنز‌هالتونگزکُستِن',
};

function pronDeB1(word) {
  const norm = String(word || '').trim().toLowerCase();
  if (DE_B1_PRON_OVERRIDES[norm]) return DE_B1_PRON_OVERRIDES[norm];
  return germanToPersianPron(word);
}

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2 = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const priorSet = new Set([
    ...(a1.entries || []).map((e) => String(e.w || '').trim().toLowerCase()),
    ...(a2.entries || []).map((e) => String(e.w || '').trim().toLowerCase()),
  ]);

  const all = [...DE_B1_PART_1, ...DE_B1_PART_2, ...DE_B1_PART_3, ...DE_B1_PART_4];
  const seen = new Set();
  const overlaps = [];
  const duplicates = [];
  const entries = [];
  const topicCounts = {};

  const validGermanRe = /^[A-Za-zÄÖÜäöüßéÉ\-\s]+$/;
  const latinRe = /[A-Za-z]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const row of all) {
    const [rawW, p, t, m, ex, exFa] = row;
    const w = rawW.trim();
    const norm = w.toLowerCase();
    if (!validGermanRe.test(w)) {
      throw new Error(`Invalid German characters in word: "${w}"`);
    }
    if (priorSet.has(norm)) {
      overlaps.push(w);
      continue;
    }
    if (seen.has(norm)) {
      duplicates.push(w);
      continue;
    }
    seen.add(norm);

    const pr = pronDeB1(w);
    if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      throw new Error(`Invalid Persian pronunciation for "${w}": "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      throw new Error(`Missing meaning/example for "${w}"`);
    }

    topicCounts[t] = (topicCounts[t] || 0) + 1;
    entries.push({
      id: `de_b1_${String(entries.length + 1).padStart(4, '0')}`,
      w,
      p,
      t,
      m,
      pr,
      ex,
      exFa,
    });
  }

  if (overlaps.length > 0) {
    console.error('OVERLAPS WITH A1/A2 FOUND:', overlaps);
    process.exit(1);
  }
  if (duplicates.length > 0) {
    console.error('DUPLICATES FOUND:', duplicates);
    process.exit(1);
  }
  if (entries.length !== 1100) {
    console.error(`EXPECTED 1100 unique DE B1 words, got ${entries.length}`);
    console.error('Topic breakdown:', topicCounts);
    process.exit(1);
  }
  const topicNames = Object.keys(topicCounts);
  if (topicNames.length !== 11 || !topicNames.every((k) => topicCounts[k] === 100)) {
    console.error('TOPIC BREAKDOWN NOT 11x100:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'de',
    level: 'b1',
    standard: 'Goethe-Institut · B1',
    totalWords: entries.length,
    cumulativeWords: priorSet.size + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique DE B1 words across ${topicNames.length} topics (cumulative ${priorSet.size + entries.length})`);
  console.log('Topic breakdown:', topicCounts);
}

build();
