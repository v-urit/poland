#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { germanToPersianPron } from './build_de_a1_vocab.mjs';
import { DE_B2_T01 } from './vocab_data/de_b2_t01.mjs';
import { DE_B2_T02 } from './vocab_data/de_b2_t02.mjs';
import { DE_B2_T03 } from './vocab_data/de_b2_t03.mjs';
import { DE_B2_T04 } from './vocab_data/de_b2_t04.mjs';
import { DE_B2_T05 } from './vocab_data/de_b2_t05.mjs';
import { DE_B2_T06 } from './vocab_data/de_b2_t06.mjs';
import { DE_B2_T07 } from './vocab_data/de_b2_t07.mjs';
import { DE_B2_T08 } from './vocab_data/de_b2_t08.mjs';
import { DE_B2_T09 } from './vocab_data/de_b2_t09.mjs';
import { DE_B2_T10 } from './vocab_data/de_b2_t10.mjs';
import { DE_B2_T11 } from './vocab_data/de_b2_t11.mjs';
import { DE_B2_T12 } from './vocab_data/de_b2_t12.mjs';
import { DE_B2_T13 } from './vocab_data/de_b2_t13.mjs';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/de');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json'].map((f) => path.join(VOCAB_DIR, f));
const OUT_FILE = path.join(VOCAB_DIR, 'b2.json');

const DE_B2_PRON_OVERRIDES = {
  // Loanwords & special German B2 pronunciations
  'essay': 'اِسِی',
  'mainstream': 'مِین‌استریم',
  'shitstorm': 'شیت‌اِستُرم',
  'talkshow': 'تاک‌شو',
  'streamingdienst': 'اِستریمینگ‌دینست',
  'onlineportal': 'آنلاین‌پُرتال',
  'faktencheck': 'فاکتِن‌چِک',
  'audioguide': 'آودیوگاید',
  'reisebudget': 'رایزِه‌بوجِه',
  'patchworkfamilie': 'پَچ‌وُرک‌فامیلیِه',
  'imagepflege': 'ایمیج‌پفلِگِه',
  'repertoire': 'رِپِرتوار',
  'vernissage': 'وِرنیساژِه',
  'recherche': 'رِشِرشِه',
  'boulevardpresse': 'بولِوارپرِسِه',
  'klischee': 'کلیشِه',
  'laudatio': 'لاوداتسیو',
  'komitee': 'کُمیتِه',
  'teamgeist': 'تیم‌گایست',
  'start-up': 'اِستارت‌آپ',
  'burnout': 'بُرن‌آوت',
  'cyberangriff': 'سایبِرآن‌گریف',
  'cybersicherheit': 'سایبِرزیشِرهایْت',
  'cloudspeicher': 'کلاودشپایْشِر',
  'streaming': 'اِستریمینگ',
  'recycling': 'ریسایکلینگ',
  'benchmark': 'بِنچ‌مارک',
  'outsourcing': 'آوت‌سُرسینگ',
  'compliance': 'کُمپلایِنس',
  'controlling': 'کُنترُلینگ',
  'management': 'مَنِجمِنت',
  'coaching': 'کُوچینگ',
  'mentoring': 'مِنتُرینگ',
  'feedback': 'فیدبَک',
  'brainstorming': 'برِین‌اِستُرمینگ',
  'freelancer': 'فری‌لَنسِر',
  'coworking': 'کو‌وُرکینگ',
  'networking': 'نِت‌وُرکینگ',
  'storytelling': 'اِستُری‌تِلینگ',
  'crowdfunding': 'کراودفاندینگ',
  'shareholder': 'شِر‌هُلدِر',
  'stakeholder': 'اِستِیک‌هُلدِر',
  'joint venture': 'جُینت وِنچِر',
  'journalismus': 'ژورنالیسموس',
  'regie': 'رِژی',
  'genre': 'ژانرِه',
  'nuance': 'نوآنسِه',
  'chance': 'شانسِه',
  'chancengleichheit': 'شانسِن‌گلایْش‌هایْت',
  'aufstiegschance': 'آوف‌شتیگز‌شانسِه',
  'branche': 'برانشِه',
  'werbebranche': 'وِربِه‌برانشِه',
  'modebranche': 'مُدِه‌برانشِه',
  'tourismusbranche': 'توریسموس‌برانشِه',
  'etage': 'اِتاژِه',
  'blamage': 'بلاماژِه',
  'sabotage': 'زابُتاژِه',
  'passage': 'پاساژِه',
  'massage': 'ماساژِه',
  'spionage': 'شپیُناژِه',
  'sozialprestige': 'زُتسیال‌پرِستیژِه',
  'prestige': 'پرِستیژِه',
  'psychotherapie': 'پسوشوتِراپی',
  'psychiatrie': 'پسوشیاتری',
  'psychosomatik': 'پسوشوزُماتیک',
  'symptomatik': 'زیمپتُماتیک',
  'synergie': 'زونِرگی',
  'synthese': 'زونتِزِه',
  'systematisch': 'زوستِماتیش',
  'hypothese': 'هوپُتِزِه',
  'analyse': 'آنالوزِه',
  'lyrik': 'لوریک',
  'mythos': 'موتُس',
  'rhythmus': 'روت‌موس',
  'dynamik': 'دونامیک',
  'gruppendynamik': 'گروپِن‌دونامیک',
  'asyl': 'آزول',
  'empathie': 'اِمپاتی',
  'sympathie': 'زومپاتی',
  'chronisch': 'کرُنیش',
  'archäologie': 'آرشِئُلُگی',
  'orchester': 'اُرکِستِر',
  'charakteristik': 'کاراکتِریستیک',
  'chemikalie': 'شِمیکالیِه',
  'biochemie': 'بیوشِمی',
  'hierarchie': 'هیرارشی',
  'monarchie': 'مُنارشی',
  'anarchie': 'آنارشی',
  'bürokratisch': 'بوروکراتیش',
  'unbürokratisch': 'اون‌بوروکراتیش',
  'rückgängig machen': 'روک‌گِنگیش ماخِن',
  'vor allem': 'فُر آلِم',
  'darüber hinaus': 'داروبِر هیناوس',
  'je nachdem': 'یِه ناخ‌دِم',
  'co2-fußabdruck': 'تسِه-او-تسوای-فوس‌آپ‌دروک',
  'co2-ausstoß': 'تسِه-او-تسوای-آوس‌شتُس',
  'co2-steuer': 'تسِه-او-تسوای-شتُیِر',
  'co2-neutralität': 'تسِه-او-تسوای-نُیترالیتِت',
  'co2-bilanz': 'تسِه-او-تسوای-بیلانتس',
  'display': 'دیسپلِی',
  'transparent': 'ترانسپارِنت',
  'transparenz': 'ترانسپارِنتس',
  'abstrakt': 'آبستراکت',
  'abstraktionsvermögen': 'آبستراکتسیُنز‌فِرمُگِن',
  'bestnote': 'بِست‌نُتِه',
  'erstsemester': 'اِرست‌زِمِستِر',
  'erdrutsch': 'اِردروچ',
  'fusion': 'فوزیُن',
  'inklusion': 'اینکلوزیُن',
  'präzision': 'پرِتسیزیُن',
  'bodenerosion': 'بُدِن‌اِرُزیُن',
  'erosion': 'اِرُزیُن',
  'umweltbewusstheit': 'اوم‌وِلت‌بِووست‌هایت',
  'bruttogehalt': 'بروتُ‌گِهالت',
  'nettogehalt': 'نِتُ‌گِهالت',
  'dementsprechend': 'دِم‌اِنت‌شپرِشِند',
};

function pronDeB2(word) {
  const raw = String(word || '').trim();
  const norm = raw.toLowerCase();
  if (DE_B2_PRON_OVERRIDES[norm]) return DE_B2_PRON_OVERRIDES[norm];

  // Split multi-word phrases and hyphenated compounds cleanly
  if (/[\s\-]/.test(raw)) {
    const parts = raw.split(/([\s\-]+)/);
    return parts
      .map((part) => {
        if (!part || /^[\s\-]+$/.test(part)) return part === '-' ? '‌' : part;
        return pronDeB2(part);
      })
      .join('');
  }

  // Insert morpheme split markers so German prefix/compound boundaries pronounce accurately:
  // 1) t+sch across morpheme boundaries (wirtschaft, bereitschaft, entscheid, fortschritt, gutschrift, botschaft, etc.)
  // 2) morpheme-initial st/sp after prefixes/stems -> شت / شپ
  // 3) ge+h (gehalt, geheim, gehirn, gehör) -> keep pronounced h
  // 4) -heit/-keit/-haft/-hilfe/-halt/-haus/-hof -> keep pronounced h
  let s = norm;
  // Don't apply German prefix st/sp split to Latinate stems (transp-, abstr-, instr-, instit-, konst-, dem-, disk-, syst-, industr-)
  const isLatinStSp = /^(trans|abstr|instr|instit|konst|dem|disk|syst|industr|invest|rest|destr|statist|exist|logist|persp|respekt|aspekt|prosp|insp|disp|hosp)/.test(s);

  // Split before common German second-component stems that start with st/sp/sch/h
  s = s.replace(/(?<=[a-zäöüß]{2})(schaft|schritt|schrift|schutz|schule|schau|scheibe|schein|schicht|schiff|schlag|schluss|schnitt|schranke|schuld|schwach|schwer)/g, '|$1');
  s = s.replace(/^(ent|fort|mit|gut|recht|wirt|bereit|gesell|wissen|eigen|bürg|nachbar|land|forst|kreativ|leser|mitgl|gastfreund|kamerad|partner|partei|mann|staat|stadt|wort|welt|zeit)(sch)/g, '$1|$2');
  s = s.replace(/(?<=[a-zäöüß]{2})(gehalt|geheim|gehirn|gehör|gesellschaft|gemeinschaft|gespräch|gestaltung|gesetz|gewalt|gesundheit)/g, '|$1');
  s = s.replace(/^(gehalt|geheim|gehirn|gehör)/g, (m) => m.slice(0, 2) + '|' + m.slice(2));
  s = s.replace(/(?<=[a-zäöüß]{3})(heit|keit|haltung|halt|hilfe|haus|hof|herr|hoch|hand|handel|hebel|hemm|herstell)/g, '|$1');

  if (!isLatinStSp) {
    s = s.replace(
      /(ab|an|auf|aus|be|ein|ent|er|ge|her|hin|mit|nach|um|unter|ver|vor|wieder|wider|zu|über|zusammen|wasser|fein|schad|körper|stand|ort|stadt|staat|rechts|kosten|qualität|qualitäts|energie|daten|sprach|lebens|arbeits|berufs|verkehrs|bau|miet|wohn|schul|lern|fach|einzel|gesamt|haupt|neben|grund|teil|voll|frei|selbst|eigen|gegen|rück|umwelt|klima|stimm|wahl|steuer|haushalts|handlungs|vertrauens|sicherheits|leistungs|ausbildungs|weiterbildungs|gesellschafts|wirtschafts|kultur|kunst|medien|reise|flug|bahn|rad|straßen|fuß)(st|sp)/g,
      '$1|$2'
    );
  }

  if (s.includes('|')) {
    const segs = s.split('|').filter(Boolean);
    const out = segs
      .map((seg) => {
        if (seg === 'ge') return 'گِ';
        if (seg === 'be') return 'بِ';
        if (seg === 'ver') return 'فِر';
        if (seg === 'ent') return 'اِنت';
        if (seg === 'er') return 'اِر';
        if (seg === 'ab') return 'آپ';
        if (seg === 'an') return 'آن';
        if (seg === 'auf') return 'آوف';
        if (seg === 'aus') return 'آوس';
        if (seg === 'ein') return 'آین';
        if (seg === 'um') return 'اوم';
        if (seg === 'vor') return 'فُر';
        if (seg === 'zu') return 'تسو';
        if (seg === 'mit') return 'میت';
        if (seg === 'nach') return 'ناخ';
        if (seg === 'über') return 'اوبِر';
        if (seg === 'unter') return 'اونتِر';
        if (seg === 'her') return 'هِر';
        if (seg === 'hin') return 'هین';
        if (seg === 'wieder' || seg === 'wider') return 'ویدِر';
        if (seg === 'heit') return 'هایْت';
        if (seg === 'keit') return 'کایْت';
        if (seg === 'schaft') return 'شافت';
        return DE_B2_PRON_OVERRIDES[seg] || germanToPersianPron(seg);
      })
      .join('‌');
    // Fix any rare doubled diacritics or awkward leading diacritics
    return out.replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0]);
  }

  return germanToPersianPron(raw);
}

function build() {
  const priorMap = new Map();
  for (const file of PRIOR_FILES) {
    const data = JSON.parse(fs.readFileSync(file, 'utf8'));
    const lvl = data.level || path.basename(file, '.json');
    for (const e of data.entries || []) {
      priorMap.set(String(e.w || '').trim().toLowerCase(), lvl);
    }
  }

  const topics = [
    { key: 'T01', data: DE_B2_T01 },
    { key: 'T02', data: DE_B2_T02 },
    { key: 'T03', data: DE_B2_T03 },
    { key: 'T04', data: DE_B2_T04 },
    { key: 'T05', data: DE_B2_T05 },
    { key: 'T06', data: DE_B2_T06 },
    { key: 'T07', data: DE_B2_T07 },
    { key: 'T08', data: DE_B2_T08 },
    { key: 'T09', data: DE_B2_T09 },
    { key: 'T10', data: DE_B2_T10 },
    { key: 'T11', data: DE_B2_T11 },
    { key: 'T12', data: DE_B2_T12 },
    { key: 'T13', data: DE_B2_T13 },
  ];

  const seen = new Map();
  const overlaps = [];
  const duplicates = [];
  const badChars = [];
  const badProns = [];
  const entries = [];
  const topicCounts = {};
  const rawTopicCounts = {};

  const validGermanRe = /^[A-Za-z0-9ÄÖÜäöüßéÉ\-\s]+$/;
  const latinRe = /[A-Za-z0-9]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const { key, data } of topics) {
    const t = data.topic;
    rawTopicCounts[key] = data.entries.length;
    topicCounts[t] = 0;

    for (const row of data.entries) {
      const [rawW, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const norm = w.toLowerCase();
      if (!validGermanRe.test(w)) {
        badChars.push(`${key}: ${w}`);
        continue;
      }
      if (priorMap.has(norm)) {
        overlaps.push(`${key}: ${w} (in ${priorMap.get(norm)})`);
        continue;
      }
      if (seen.has(norm)) {
        duplicates.push(`${key}: ${w} (first in ${seen.get(norm)})`);
        continue;
      }
      seen.set(norm, key);

      const pr = pronDeB2(w);
      if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
        badProns.push(`${key}: ${w} -> ${pr}`);
      }
      if (!m || !ex || !exFa) {
        throw new Error(`[${key}] Missing meaning/example for "${w}"`);
      }

      topicCounts[t] += 1;
      entries.push({
        id: `de_b2_${String(entries.length + 1).padStart(4, '0')}`,
        w,
        p,
        t,
        m,
        pr,
        ex,
        exFa,
      });
    }
  }

  let hasErr = false;
  if (badChars.length > 0) {
    console.error(`BAD CHARS (${badChars.length}):`, badChars);
    hasErr = true;
  }
  if (badProns.length > 0) {
    console.error(`BAD PRONS (${badProns.length}):`, badProns);
    hasErr = true;
  }
  if (overlaps.length > 0) {
    console.error(`OVERLAPS WITH A1/A2/B1 (${overlaps.length}):`);
    for (const o of overlaps) console.error('  -', o);
    hasErr = true;
  }
  if (duplicates.length > 0) {
    console.error(`INTERNAL DUPLICATES (${duplicates.length}):`);
    for (const d of duplicates) console.error('  -', d);
    hasErr = true;
  }
  const countMismatches = Object.entries(rawTopicCounts).filter(([, c]) => c !== 200);
  if (countMismatches.length > 0) {
    console.error('RAW TOPIC COUNTS != 200:', rawTopicCounts);
    hasErr = true;
  }
  if (hasErr || entries.length !== 2600) {
    console.error(`BUILD FAILED: unique=${entries.length} (expected 2600), prior=${priorMap.size}`);
    console.error('Clean counts per topic:', topicCounts);
    process.exit(1);
  }

  const topicNames = topics.map((x) => x.data.topic);
  if (topicNames.length !== 13 || !topicNames.every((k) => topicCounts[k] === 200)) {
    console.error('TOPIC BREAKDOWN NOT 13x200:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'de',
    level: 'b2',
    standard: 'Goethe-Institut · B2',
    totalWords: entries.length,
    cumulativeWords: priorMap.size + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique DE B2 words across ${topicNames.length} topics (cumulative ${priorMap.size + entries.length})`);
  console.log('Topic breakdown:', topicCounts);
}

build();
