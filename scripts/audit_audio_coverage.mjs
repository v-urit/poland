#!/usr/bin/env node
/**
 * Poland Mandatory Post-Phase Audio Coverage Gate (`audit_audio_coverage.mjs`)
 *
 * Enforces two non-negotiable rules after every CEFR phase:
 *   1. 100% of CEFR vocabulary words (and curriculum phrases) for every completed
 *      language/level MUST have a valid, permanent MP3 clip inside
 *      `public/audio/<lang>/packs/<level>.polpack` (`missingVocab === 0`, `invalidClips === 0`).
 *   2. Zero server-side runtime TTS generation route (`/api/v1/tts`) exists in
 *      `flutter_app/serve_web.mjs` or `backend/internal/transport/http/router.go`.
 *
 * Usage:
 *   node scripts/audit_audio_coverage.mjs --lang=en
 *   node scripts/audit_audio_coverage.mjs --lang=en --levels=a1,a2
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const VOCAB_ROOT = path.join(ROOT, 'flutter_app', 'assets', 'vocab');
const COURSES_PATH = path.join(ROOT, 'flutter_app', 'assets', 'curriculum', 'courses.json');
const AUDIO_ROOT = path.join(ROOT, 'public', 'audio');

const VOICE_BY_LANG = {
  en: 'Sulafat',
  es: 'Aoede',
  de: 'Orus',
  zh: 'Zephyr',
  ar: 'Charon',
  ru: 'Kore',
  fr: 'Leda',
  tr: 'Puck',
  hy: 'Vindemiatrix',
};

const LEVEL_TO_CODE = {
  BASIC: 'a1',
  ELEMENTARY: 'a2',
  INTERMEDIATE: 'b1',
  UPPER_INTERMEDIATE: 'b2',
  ADVANCED: 'c1',
  MASTERY: 'c2',
};

function buildClipId(langCode, voiceName, text) {
  return crypto
    .createHash('sha256')
    .update(`${langCode.trim().toLowerCase()}|${voiceName}|${String(text || '').trim()}`)
    .digest('hex')
    .slice(0, 24);
}

function isValidMp3Header(buf) {
  if (!buf || buf.length < 3) return false;
  return (
    (buf[0] === 0x49 && buf[1] === 0x44 && buf[2] === 0x33) ||
    (buf[0] === 0xff && (buf[1] & 0xe0) === 0xe0)
  );
}

function auditPolpack(packPath) {
  if (!fs.existsSync(packPath)) {
    return { exists: false, keys: new Set(), invalidClips: 0, totalClips: 0, bytes: 0 };
  }
  const stat = fs.statSync(packPath);
  const fd = fs.openSync(packPath, 'r');
  try {
    const prefix = Buffer.alloc(12);
    if (fs.readSync(fd, prefix, 0, 12, 0) < 12 || prefix.toString('ascii', 0, 8) !== 'POLPACK1') {
      return { exists: true, keys: new Set(), invalidClips: 1, totalClips: 0, bytes: stat.size };
    }
    const headerLen = prefix.readUInt32BE(8);
    const headerBuf = Buffer.alloc(headerLen);
    fs.readSync(fd, headerBuf, 0, headerLen, 12);
    const header = JSON.parse(headerBuf.toString('utf8'));
    const payloadBase = 12 + headerLen;

    const keys = new Set();
    let invalidClips = 0;
    const probe = Buffer.alloc(4);

    for (const entry of header.entries || []) {
      if (!entry || typeof entry.key !== 'string' || entry.length < 400) {
        invalidClips++;
        continue;
      }
      const absStart = payloadBase + entry.offset;
      if (absStart + entry.length > stat.size) {
        invalidClips++;
        continue;
      }
      fs.readSync(fd, probe, 0, 4, absStart);
      if (!isValidMp3Header(probe)) {
        invalidClips++;
        continue;
      }
      keys.add(entry.key);
    }

    return {
      exists: true,
      keys,
      invalidClips,
      totalClips: (header.entries || []).length,
      bytes: stat.size,
    };
  } finally {
    fs.closeSync(fd);
  }
}

function extractCorePhrases(section) {
  const seen = new Set();
  const out = [];
  const add = (raw) => {
    const clean = String(raw || '').trim();
    if (clean && !seen.has(clean)) {
      seen.add(clean);
      out.push(clean);
    }
  };
  for (const unit of section?.units || []) {
    for (const lesson of unit.lessons || []) {
      for (const ex of lesson.exercises || []) {
        const t = ex.type;
        if (t === 'vocab_intro' || t === 'listening' || t === 'speaking') {
          add(ex.targetText);
        } else if (t === 'multiple_choice' && !ex.isReverseFaToEn) {
          add(ex.targetText);
        } else if (t === 'matching_pairs' && Array.isArray(ex.pairs)) {
          for (const pair of ex.pairs) {
            if (Array.isArray(pair) && pair[0]) add(pair[0]);
          }
        }
      }
    }
  }
  return out;
}

function extractAllLessonSpeakables(section, langCode) {
  const seen = new Set();
  const out = [];
  const isPersian = (s) => /[\u0600-\u06FF]/.test(s);
  const add = (raw) => {
    const clean = String(raw || '').trim();
    if (!clean || !/[\p{L}\p{N}]/u.test(clean)) return;
    if (langCode !== 'ar' && isPersian(clean)) return;
    if (!seen.has(clean)) {
      seen.add(clean);
      out.push(clean);
    }
  };
  for (const unit of section?.units || []) {
    for (const lesson of unit.lessons || []) {
      for (const ex of lesson.exercises || []) {
        const t = ex.type;
        if (t === 'vocab_intro' || t === 'listening' || t === 'speaking') {
          add(ex.targetText);
        } else if (t === 'multiple_choice') {
          if (ex.isReverseFaToEn) {
            for (const o of ex.options || []) add(o);
          } else {
            add(ex.targetText);
          }
        } else if (t === 'matching_pairs' && Array.isArray(ex.pairs)) {
          for (const pair of ex.pairs) {
            if (Array.isArray(pair) && pair[0]) add(pair[0]);
          }
        } else if (t === 'word_bank') {
          const ordered = ex.orderedTokens || [];
          const isSpelling = ordered.length > 0 && ordered.every((tok) => [...String(tok)].length <= 2);
          const ans = isSpelling ? ordered.join('') : ordered.join(' ');
          add(ex.targetText);
          add(ans);
          if (!isSpelling) {
            for (const tok of ordered) add(tok);
            for (const d of ex.distractors || []) add(d);
          }
        } else if (t === 'fill_blank') {
          if (ex.sentenceWithBlank && ex.correctAnswer) {
            add(String(ex.sentenceWithBlank).replace('___', String(ex.correctAnswer)));
          }
          for (const o of ex.options || []) add(o);
        } else if (t === 'type_translation') {
          add(ex.targetText);
          for (const a of ex.acceptedAnswers || []) add(a);
        }
      }
    }
  }
  return out;
}

function auditZeroServerTts() {
  const violations = [];
  const checks = [
    { file: 'flutter_app/serve_web.mjs', patterns: ['/api/v1/tts', 'handleStudioTTS', 'ttsCache'] },
    { file: 'backend/internal/transport/http/router.go', patterns: ['"/tts"', 'SynthesizeSpeech'] },
    { file: 'flutter_app/lib/system/audio_feedback_manager.dart', patterns: ['synthesizeSpeech(', 'playedFromServer'] },
  ];
  for (const check of checks) {
    const full = path.join(ROOT, check.file);
    if (!fs.existsSync(full)) continue;
    const text = fs.readFileSync(full, 'utf8');
    for (const p of check.patterns) {
      if (text.includes(p)) {
        violations.push(`${check.file} contains forbidden server-TTS symbol "${p}"`);
      }
    }
  }
  return violations;
}

function main() {
  const args = process.argv.slice(2);
  const langArg = args.find((a) => a.startsWith('--lang='));
  const targetLangs = langArg
    ? langArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : fs.readdirSync(VOCAB_ROOT).filter((d) => fs.statSync(path.join(VOCAB_ROOT, d)).isDirectory()).sort();
  const levelsArg = args.find((a) => a.startsWith('--levels='));
  const targetLevels = levelsArg
    ? levelsArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : null;

  const serverViolations = auditZeroServerTts();
  if (serverViolations.length > 0) {
    console.error('FAILED: Server-side TTS violations found:');
    for (const v of serverViolations) console.error('  -', v);
    process.exit(1);
  }
  console.log('[OK] Zero server-side runtime TTS routes/caches verified.');

  const coursesData = JSON.parse(fs.readFileSync(COURSES_PATH, 'utf8'));
  const coursesById = new Map((coursesData.courses || []).map((c) => [c.id, c]));

  let totalVocabChecked = 0;
  let totalMissingVocab = 0;
  let totalMissingPhrases = 0;
  let totalLessonSpeakables = 0;
  let totalMissingLesson = 0;
  let totalInvalidClips = 0;
  let totalPackBytes = 0;

  for (const lang of targetLangs) {
    const langDir = path.join(VOCAB_ROOT, lang);
    if (!fs.existsSync(langDir)) continue;
    const voiceName = VOICE_BY_LANG[lang] || 'Sulafat';
    const course = coursesById.get(lang);
    const sectionByLevel = new Map();
    for (const sec of course?.sections || []) {
      const code = LEVEL_TO_CODE[String(sec.level || '').toUpperCase()];
      if (code) sectionByLevel.set(code, sec);
    }

    const packsDir = path.join(AUDIO_ROOT, lang, 'packs');
    // Load global language keys across all packs (since serve_web.mjs serves from all packs of lang)
    const allLangKeys = new Set();
    if (fs.existsSync(packsDir)) {
      for (const pf of fs.readdirSync(packsDir).filter((f) => f.endsWith('.polpack')).sort()) {
        const a = auditPolpack(path.join(packsDir, pf));
        for (const k of a.keys) allLangKeys.add(k);
      }
    }

    const shardFiles = fs
      .readdirSync(langDir)
      .filter((f) => f.endsWith('.json'))
      .map((f) => f.replace(/\.json$/, ''))
      .filter((lvl) => !targetLevels || targetLevels.includes(lvl))
      .sort();

    for (const lvl of shardFiles) {
      const vocabJson = JSON.parse(fs.readFileSync(path.join(langDir, `${lvl}.json`), 'utf8'));
      const words = (vocabJson.entries || [])
        .map((e) => String(e?.w ?? e?.word ?? '').trim())
        .filter(Boolean);
      if (words.length === 0 || (vocabJson.totalWords && words.length !== vocabJson.totalWords)) {
        console.error(
          `[FAIL] ${lang.toUpperCase()} ${lvl.toUpperCase()} invalid vocab shard count: extracted=${words.length}, declared=${vocabJson.totalWords}`
        );
        process.exit(1);
      }
      const corePhrases = extractCorePhrases(sectionByLevel.get(lvl));
      const allSpeakables = extractAllLessonSpeakables(sectionByLevel.get(lvl), lang);
      const levelPackFiles = fs.existsSync(packsDir)
        ? fs
            .readdirSync(packsDir)
            .filter(
              (f) =>
                f === `${lvl}.polpack` ||
                f === `lesson_extra_${lvl}.polpack` ||
                (f.startsWith(`lesson_extra_${lvl}_p`) && f.endsWith('.polpack')) ||
                (f.startsWith(`vocab_${lvl}_p`) && f.endsWith('.polpack'))
            )
            .sort()
        : [];

      const keys = new Set();
      let invalidClips = 0;
      let totalClips = 0;
      let levelBytes = 0;
      for (const pf of levelPackFiles) {
        const a = auditPolpack(path.join(packsDir, pf));
        for (const k of a.keys) keys.add(k);
        invalidClips += a.invalidClips;
        totalClips += a.totalClips;
        levelBytes += a.bytes;
      }

      const missingWords = [];
      for (const w of words) {
        const id = buildClipId(lang, voiceName, w);
        if (!keys.has(id)) missingWords.push(w);
      }

      const missingPhrases = [];
      for (const p of corePhrases) {
        const id = buildClipId(lang, voiceName, p);
        if (!keys.has(id) || !keys.has(`${id}_slow`)) missingPhrases.push(p);
      }

      const missingLesson = [];
      for (const s of allSpeakables) {
        const id = buildClipId(lang, voiceName, s);
        if (!allLangKeys.has(id)) missingLesson.push(s);
      }

      totalVocabChecked += words.length;
      totalMissingVocab += missingWords.length;
      totalMissingPhrases += missingPhrases.length;
      totalLessonSpeakables += allSpeakables.length;
      totalMissingLesson += missingLesson.length;
      totalInvalidClips += invalidClips;
      totalPackBytes += levelBytes;

      const status =
        missingWords.length === 0 &&
        missingPhrases.length === 0 &&
        missingLesson.length === 0 &&
        invalidClips === 0
          ? 'PASS'
          : 'FAIL';
      console.log(
        `[${status}] ${lang.toUpperCase()} ${lvl.toUpperCase()} | packs=${levelPackFiles.length} | vocab=${words.length} (missing=${missingWords.length}) | lessonSpeakables=${allSpeakables.length} (missing=${missingLesson.length}) | coreSlow=${corePhrases.length} (missing=${missingPhrases.length}) | packClips=${totalClips} | invalid=${invalidClips} | size=${(levelBytes / (1024 * 1024)).toFixed(2)} MB`
      );
      if (missingLesson.length > 0) {
        console.error(`  Sample missing lesson items: ${missingLesson.slice(0, 10).join(' | ')}`);
      }
      if (missingWords.length > 0) {
        console.error(`  Sample missing words: ${missingWords.slice(0, 10).join(', ')}`);
      }
      if (missingPhrases.length > 0) {
        console.error(`  Sample missing phrases: ${missingPhrases.slice(0, 5).join(' | ')}`);
      }
    }
  }

  console.log(
    `\nSUMMARY: vocabChecked=${totalVocabChecked} | missingVocab=${totalMissingVocab} | lessonSpeakables=${totalLessonSpeakables} | missingLesson=${totalMissingLesson} | missingPhrases=${totalMissingPhrases} | invalidClips=${totalInvalidClips} | totalPackSize=${(totalPackBytes / (1024 * 1024)).toFixed(2)} MB`
  );

  if (totalMissingVocab > 0 || totalMissingLesson > 0 || totalMissingPhrases > 0 || totalInvalidClips > 0) {
    process.exit(1);
  }
}

main();
