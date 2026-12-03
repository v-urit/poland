#!/usr/bin/env node
/**
 * Poland Pedagogical Vocabulary Progression Optimizer (`optimize_pedagogical_order.mjs`)
 *
 * Applies Poland's official CEFR Pedagogical Ordering Standard across all existing
 * vocabulary shards (`flutter_app/assets/vocab/<lang>/<level>.json`) and syncs them
 * to `flutter_app/web_dist/assets/assets/vocab/<lang>/<level>.json`:
 *
 *   1. A1 Survival & Sentence-Building Topic Sequence:
 *      Orders A1 topics so beginners immediately acquire greetings, pronouns/question words,
 *      numbers/time, core action verbs, and basic adjectives BEFORE concrete domain nouns
 *      (family, food, home, city, clothing, travel, work/school, body, nature, leisure/tech).
 *   2. Zero Alphabetical Topics (`alphaRatio < 0.80`):
 *      Detects every alphabetically sorted topic (e.g., EN A2-C2, ES B2/C2, DE B1-C2) and
 *      reorders entries from simpler/higher-utility base words to morphologically complex
 *      derivations and multi-word collocations/idioms, using:
 *        - Curriculum priority boost (words taught in `courses.json` lessons appear earliest)
 *        - Single root word < hyphenated compound < 2-word collocation < 3+ word idiom
 *        - Morphological complexity (heavy derivational prefixes & academic suffixes)
 *        - Orthographic & syllable weight (core word length excluding articles)
 *        - Part-of-speech utility weight
 *        - Deterministic non-alphabetical tie-breaker (zero A->Z runs)
 *   3. Preserves hand-curated semantic clusters (e.g. `one, two, three`, weekdays,
 *      `hello, hi, goodbye`) in non-alphabetical topics untouched.
 *   4. Zero Audio / Review-Key Regression:
 *      Preserves the exact set of entries, word strings (`w`), IDs, meanings, and examples
 *      so 100% of SHA-256 static `.polpack` audio keys and SRS `wordKey`s stay intact.
 *
 * Usage:
 *   node scripts/optimize_pedagogical_order.mjs
 *   node scripts/optimize_pedagogical_order.mjs --lang=en,es,de,fr
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const VOCAB_ROOT = path.join(ROOT, 'flutter_app', 'assets', 'vocab');
const WEB_VOCAB_ROOT = path.join(ROOT, 'flutter_app', 'web_dist', 'assets', 'assets', 'vocab');
const COURSES_PATH = path.join(ROOT, 'flutter_app', 'assets', 'curriculum', 'courses.json');

// Canonical A1 pedagogical priority buckets (lower = earlier for absolute beginners)
function a1TopicRank(topicFa) {
  const t = String(topicFa || '').trim();
  if (/احوال|ادب|تعامل|سلام(?!ت)/.test(t)) return 10;
  if (/ضمایر|دستوری|پرسش/.test(t) && !/صفات/.test(t)) return 20;
  if (/اعداد|مقدار|زمان|تقویم/.test(t)) return 30;
  if (/افعال/.test(t) && !/صفات/.test(t)) return 40;
  if (/افعال.*صفات|صفات.*ضمایر/.test(t)) return 45;
  if (/صفات|احساسات|توصیف/.test(t)) return 50;
  if (/خانواده|افراد/.test(t)) return 60;
  if (/خوراک|غذا|نوشیدنی/.test(t)) return 70;
  if (/خانه|وسایل|اتاق/.test(t)) return 80;
  if (/شهر|مکان/.test(t) && !/سفر/.test(t)) return 90;
  if (/لباس|پوشاک|رنگ/.test(t)) return 100;
  if (/سفر|حمل|جهت/.test(t)) return 110;
  if (/کار|مدرسه|تحصیل/.test(t)) return 120;
  if (/بدن|سلامت|پزشک/.test(t)) return 130;
  if (/طبیعت|آب‌وهوا|حیوانات/.test(t)) return 140;
  if (/ورزش|سرگرمی/.test(t)) return 150;
  if (/فناوری|ارتباطات/.test(t)) return 160;
  return 170;
}

function loadCurriculumWordSets() {
  const map = new Map();
  if (!fs.existsSync(COURSES_PATH)) return map;
  const data = JSON.parse(fs.readFileSync(COURSES_PATH, 'utf8'));
  for (const course of data.courses || []) {
    const words = new Set();
    const addText = (raw) => {
      const clean = String(raw || '').trim().toLowerCase();
      if (!clean) return;
      words.add(clean);
      for (const tok of clean.split(/[\s,.;:!?¿¡"'()«»—–\-\/]+/)) {
        if (tok.length >= 2) words.add(tok);
      }
    };
    for (const sec of course.sections || []) {
      for (const unit of sec.units || []) {
        for (const lesson of unit.lessons || []) {
          for (const ex of lesson.exercises || []) {
            addText(ex.targetText);
            if (Array.isArray(ex.pairs)) {
              for (const p of ex.pairs) if (Array.isArray(p) && p[0]) addText(p[0]);
            }
            if (Array.isArray(ex.orderedTokens)) {
              for (const tok of ex.orderedTokens) addText(tok);
            }
          }
        }
      }
    }
    map.set(course.id, words);
  }
  return map;
}

function alphaRatio(arr) {
  if (arr.length < 2) return 0;
  let inc = 0;
  for (let i = 1; i < arr.length; i++) {
    const prev = stripLeadingArticle(arr[i - 1].w).toLowerCase();
    const curr = stripLeadingArticle(arr[i].w).toLowerCase();
    if (curr >= prev) inc++;
  }
  return inc / (arr.length - 1);
}

function stripLeadingArticle(word) {
  return String(word || '')
    .trim()
    .replace(/^(der|die|das|ein|eine|el|la|los|las|un|una|le|les|l'|une|des|s'|se|sich|to)\s+/i, '');
}

const HEAVY_PREFIXES = {
  en: /^(counter|inter|intra|multi|super|hyper|pseudo|quasi|under|over|trans|extra|ultra|micro|macro|proto|anti|auto|self|semi|post|meta|dis|mis|non|pre|sub|out|un|in|im|ir|il|re)/i,
  es: /^(contra|sobre|inter|intra|multi|super|hiper|ultra|micro|macro|infra|trans|extra|auto|anti|semi|post|meta|des|dis|pre|sub|in|im|ir|re)/i,
  de: /^(auseinander|zusammen|zwischen|gegenüber|zurück|wieder|hinter|unter|durch|gegen|über|miss|nach|vor|aus|ein|auf|ab|an|be|ge|er|ver|zer|ent|emp|un)/i,
  fr: /^(contre|inter|intra|multi|super|hyper|ultra|micro|macro|infra|trans|extra|auto|anti|semi|post|méta|dés|dé|pré|sur|sous|mal|mé|in|im|ir|il|re)/i,
};

const HEAVY_SUFFIXES = {
  en: /(ization|isation|ability|ibility|fulness|lessness|ological|ography|ational|itional|mental|tious|cious|ative|itive|istic|ology|ism|ist|ment|ness|tion|sion|ity|ence|ance|ship|hood|ward|wise|like|able|ible|less|ious|eous|ally|ely|ly)$/i,
  es: /(ización|amiento|imiento|bilidad|ológico|ografía|acional|ístico|ología|mente|ismo|ista|ción|sión|idad|edad|tad|anza|encia|ancia|able|ible|oso|osa|ivo|iva|dor|dora)$/i,
  de: /(wissenschaft|gesellschaft|möglichkeit|fähigkeit|lichkeit|samkeit|igkeit|haftigkeit|isierung|ieren|schaft|lichkeit|keit|heit|ung|ismus|istisch|mäßig|weise|lich|isch|haft|bar|sam|los|voll)$/i,
  fr: /(isation|ification|issement|abilité|ibilité|ologique|ographie|ationnel|istique|ologie|ement|amment|emment|isme|iste|tion|sion|ité|ance|ence|able|ible|eux|euse|ique|aire|ment)$/i,
};

function estimateSyllables(core) {
  const matches = core.toLowerCase().match(/[aeiouyäöüáéíóúàèìòùâêîôûëïüœæ]+/g);
  return matches ? Math.max(1, matches.length) : 1;
}

function posWeight(posFa) {
  const p = String(posFa || '').trim();
  if (/ضرب‌المثل|اصطلاح|تعبیر|عبارت/.test(p)) return 10;
  if (/قید|ربط|حرف/.test(p)) return 3.5;
  if (/صفت/.test(p)) return 1.5;
  if (/فعل/.test(p)) return 1.0;
  return 0; // concrete nouns & core lemmas
}

export function computeDifficultyScore(entry, lang, curriculumWords) {
  const raw = String(entry.w || '').trim();
  const core = stripLeadingArticle(raw);
  const lowerRaw = raw.toLowerCase();
  const lowerCore = core.toLowerCase();

  let score = 0;

  // 1. Multi-word / idiom / compound penalty (single core words always first)
  const wordTokens = core.split(/\s+/).filter(Boolean);
  if (wordTokens.length === 2) score += 16;
  else if (wordTokens.length >= 3) score += 26 + (wordTokens.length - 2) * 6;
  if (core.includes('-')) score += 7;
  if (/[,;()\/]/.test(core)) score += 6;

  // 2. Orthographic & phonological length
  const letterCount = core.replace(/[^a-zA-ZÀ-ÿÄÖÜäöüß]/g, '').length || core.length;
  score += letterCount * 1.45;
  score += estimateSyllables(core) * 1.8;

  // 3. Morphological complexity (derivational prefixes & heavy suffixes on longer words)
  const prefRe = HEAVY_PREFIXES[lang] || HEAVY_PREFIXES.en;
  const sufRe = HEAVY_SUFFIXES[lang] || HEAVY_SUFFIXES.en;
  if (letterCount >= 7 && prefRe.test(lowerCore)) score += 5.5;
  if (letterCount >= 7 && sufRe.test(lowerCore)) {
    const m = lowerCore.match(sufRe);
    score += m && m[0].length >= 6 ? 8.5 : 5.0;
  }
  // Stacked morphology (both heavy prefix and suffix on long word)
  if (letterCount >= 11 && prefRe.test(lowerCore) && sufRe.test(lowerCore)) score += 4.5;

  // 4. POS utility weight
  score += posWeight(entry.p);

  // 5. Strong curriculum alignment boost (words taught in the app's own lessons come earliest)
  if (curriculumWords && (curriculumWords.has(lowerRaw) || curriculumWords.has(lowerCore))) {
    score -= 14;
  }

  return score;
}

function stableTieBreaker(entry) {
  // Deterministic non-alphabetical tie-breaker so equal-difficulty words never form A->Z runs
  return crypto
    .createHash('sha1')
    .update(`${entry.t || ''}|${entry.m || ''}|${entry.w || ''}`)
    .digest()
    .readUInt32BE(0);
}

function optimizeShard(lang, lvl, curriculumWords) {
  const srcPath = path.join(VOCAB_ROOT, lang, `${lvl}.json`);
  if (!fs.existsSync(srcPath)) return null;

  const data = JSON.parse(fs.readFileSync(srcPath, 'utf8'));
  const entries = data.entries || [];
  if (entries.length === 0) return null;

  const origWords = new Set(entries.map((e) => e.w));
  const origCount = entries.length;

  // Group preserving original topic order
  const topicOrder = [];
  const byTopic = new Map();
  for (const e of entries) {
    if (!byTopic.has(e.t)) {
      byTopic.set(e.t, []);
      topicOrder.push(e.t);
    }
    byTopic.get(e.t).push(e);
  }

  // Step 1: Canonical survival/building-block topic ordering for A1
  let topicReordered = false;
  if (lvl === 'a1') {
    const ranked = topicOrder.map((t, idx) => ({ t, rank: a1TopicRank(t), idx }));
    ranked.sort((a, b) => (a.rank !== b.rank ? a.rank - b.rank : a.idx - b.idx));
    const newOrder = ranked.map((r) => r.t);
    if (newOrder.some((t, i) => t !== topicOrder[i])) {
      topicReordered = true;
      topicOrder.length = 0;
      topicOrder.push(...newOrder);
    }
  }

  // Step 2: Reorder every alphabetical topic (alphaRatio >= 0.78 on topics >= 10 words)
  // using the Pedagogical Difficulty Progression Engine.
  let topicsDeAlphaed = 0;
  const finalEntries = [];

  for (const t of topicOrder) {
    const arr = byTopic.get(t);
    const ratio = alphaRatio(arr);
    if (arr.length >= 10 && ratio >= 0.78) {
      topicsDeAlphaed++;
      const decorated = arr.map((e) => ({
        e,
        // Quantize score to 0.5 buckets so closely matched words mix naturally without alpha bias
        bucket: Math.round(computeDifficultyScore(e, lang, curriculumWords) * 2),
        tie: stableTieBreaker(e),
      }));
      decorated.sort((a, b) => (a.bucket !== b.bucket ? a.bucket - b.bucket : a.tie - b.tie));
      for (const item of decorated) finalEntries.push(item.e);
    } else {
      for (const e of arr) finalEntries.push(e);
    }
  }

  // Safety invariant verification: exact same length and exact same word set
  if (finalEntries.length !== origCount) {
    throw new Error(`Count mismatch on ${lang}/${lvl}: ${finalEntries.length} !== ${origCount}`);
  }
  const newWords = new Set(finalEntries.map((e) => e.w));
  if (newWords.size !== origWords.size) {
    throw new Error(`Word set mismatch on ${lang}/${lvl}`);
  }
  for (const w of origWords) {
    if (!newWords.has(w)) throw new Error(`Lost word "${w}" in ${lang}/${lvl}`);
  }

  if (topicReordered || topicsDeAlphaed > 0) {
    data.entries = finalEntries;
    const serialized = JSON.stringify(data, null, 2) + '\n';
    fs.writeFileSync(srcPath, serialized, 'utf8');

    // Sync directly to web_dist bundle if present
    const webDestDir = path.join(WEB_VOCAB_ROOT, lang);
    if (fs.existsSync(WEB_VOCAB_ROOT)) {
      fs.mkdirSync(webDestDir, { recursive: true });
      fs.writeFileSync(path.join(webDestDir, `${lvl}.json`), serialized, 'utf8');
    }
  }

  return {
    lang,
    lvl,
    count: finalEntries.length,
    topicReordered,
    topicsDeAlphaed,
    firstTopic: topicOrder[0],
    first5: finalEntries.slice(0, 5).map((e) => e.w),
    last5: finalEntries.slice(-5).map((e) => e.w),
  };
}

function main() {
  const args = process.argv.slice(2);
  const langArg = args.find((a) => a.startsWith('--lang='));
  const langs = langArg
    ? langArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : fs.readdirSync(VOCAB_ROOT).filter((d) => fs.statSync(path.join(VOCAB_ROOT, d)).isDirectory()).sort();

  const curriculumMap = loadCurriculumWordSets();
  let totalShardsUpdated = 0;
  let totalTopicsDeAlphaed = 0;

  for (const lang of langs) {
    const langDir = path.join(VOCAB_ROOT, lang);
    if (!fs.existsSync(langDir)) continue;
    const curriculumWords = curriculumMap.get(lang) || new Set();
    for (const lvl of ['a1', 'a2', 'b1', 'b2', 'c1', 'c2']) {
      const res = optimizeShard(lang, lvl, curriculumWords);
      if (!res) continue;
      if (res.topicReordered || res.topicsDeAlphaed > 0) {
        totalShardsUpdated++;
        totalTopicsDeAlphaed += res.topicsDeAlphaed;
      }
      console.log(
        `[${res.topicReordered || res.topicsDeAlphaed > 0 ? 'UPDATED' : 'OK'}] ${lang.toUpperCase()} ${lvl.toUpperCase()} (${res.count}) | a1TopicsReordered=${res.topicReordered} | deAlphaTopics=${res.topicsDeAlphaed} | start=[${res.first5.join(', ')}]`
      );
    }
  }

  console.log(`\nDONE: shardsUpdated=${totalShardsUpdated}, topicsDeAlphabetized=${totalTopicsDeAlphaed}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
