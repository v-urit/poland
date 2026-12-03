#!/usr/bin/env node
/**
 * Builds per-language, per-CEFR-level single-file binary audio bundles (`.polpack`)
 * for instant single-stream downloading, HTTP Range (206) resume, and fast on-device unpacking.
 *
 * Format (`POLPACK1`):
 *   - Bytes 0..7   : ASCII "POLPACK1"
 *   - Bytes 8..11  : UInt32 Big-Endian JSON header byte length
 *   - Bytes 12..N  : UTF-8 JSON header:
 *       {
 *         "version": 1,
 *         "courseId": "es",
 *         "level": "a1",
 *         "voiceName": "Aoede",
 *         "clipCount": 104,
 *         "totalPayloadBytes": 1234567,
 *         "entries": [ { "key": "<clipId>", "offset": 0, "length": 11232 }, ... ]
 *       }
 *   - Bytes N..EOF : Concatenated raw MP3 payloads at exact `offset` and `length`
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const coursesPath = path.join(rootDir, 'flutter_app', 'assets', 'curriculum', 'courses.json');
const audioRoot = path.join(rootDir, 'public', 'audio');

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

function buildClipId(text, ttsLanguageTag, voiceName) {
  const langCode = String(ttsLanguageTag || 'en-US').trim().toLowerCase().split('-')[0];
  const normalized = String(text || '').trim();
  return crypto
    .createHash('sha256')
    .update(`${langCode}|${voiceName}|${normalized}`)
    .digest('hex')
    .slice(0, 24);
}

function extractSectionPhrases(section) {
  const seen = new Set();
  const out = [];
  const add = (raw) => {
    const clean = String(raw || '').trim();
    if (clean && !seen.has(clean)) {
      seen.add(clean);
      out.push(clean);
    }
  };
  for (const unit of section.units || []) {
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

function buildPackBuffer({ courseId, levelCode, voiceName, clips }) {
  const entries = [];
  const buffers = [];
  let offset = 0;

  for (const { key, buf } of clips) {
    entries.push({ key, offset, length: buf.length });
    buffers.push(buf);
    offset += buf.length;
  }

  const headerObj = {
    version: 1,
    courseId,
    level: levelCode,
    voiceName,
    clipCount: entries.length,
    totalPayloadBytes: offset,
    entries,
  };
  const headerBuf = Buffer.from(JSON.stringify(headerObj), 'utf8');
  const magicBuf = Buffer.from('POLPACK1', 'ascii');
  const lenBuf = Buffer.alloc(4);
  lenBuf.writeUInt32BE(headerBuf.length, 0);

  return Buffer.concat([magicBuf, lenBuf, headerBuf, ...buffers]);
}

function main() {
  const onlyLang = process.argv.find((a) => a.startsWith('--lang='))?.split('=')[1];
  const data = JSON.parse(fs.readFileSync(coursesPath, 'utf8'));

  let totalPacks = 0;
  let totalClipsPacked = 0;
  let totalBytesPacked = 0;

  for (const course of data.courses || []) {
    if (onlyLang && course.id !== onlyLang) continue;
    const lang = course.id;
    const voiceName = VOICE_BY_LANG[lang] || 'Sulafat';
    const langAudioDir = path.join(audioRoot, lang);
    const packsDir = path.join(langAudioDir, 'packs');
    if (!fs.existsSync(langAudioDir)) {
      console.warn(`[skip] No audio dir for ${lang}`);
      continue;
    }
    fs.mkdirSync(packsDir, { recursive: true });

    const levelIndex = {};
    for (const sec of course.sections || []) {
      const levelCode = LEVEL_TO_CODE[String(sec.level || '').toUpperCase()] || 'a1';
      const phrases = extractSectionPhrases(sec);
      const clips = [];
      let missingCount = 0;

      for (const phrase of phrases) {
        const clipId = buildClipId(phrase, course.ttsLanguageTag, voiceName);
        for (const key of [clipId, `${clipId}_slow`]) {
          const mp3Path = path.join(langAudioDir, `${key}.mp3`);
          if (fs.existsSync(mp3Path)) {
            clips.push({ key, buf: fs.readFileSync(mp3Path) });
          } else {
            missingCount++;
          }
        }
      }

      const packBuf = buildPackBuffer({
        courseId: lang,
        levelCode,
        voiceName,
        clips,
      });
      const packPath = path.join(packsDir, `${levelCode}.polpack`);
      fs.writeFileSync(packPath, packBuf);

      const sha256 = crypto.createHash('sha256').update(packBuf).digest('hex').slice(0, 16);
      levelIndex[levelCode] = {
        file: `${levelCode}.polpack`,
        phraseCount: phrases.length,
        clipCount: clips.length,
        missingCount,
        totalBytes: packBuf.length,
        sha256,
      };
      totalPacks++;
      totalClipsPacked += clips.length;
      totalBytesPacked += packBuf.length;
    }

    fs.writeFileSync(
      path.join(packsDir, 'index.json'),
      JSON.stringify(
        {
          version: 1,
          courseId: lang,
          voiceName,
          levels: levelIndex,
        },
        null,
        2,
      ),
    );
    const summary = Object.entries(levelIndex)
      .map(([lvl, info]) => `${lvl}:${info.clipCount}c/${(info.totalBytes / 1024).toFixed(0)}KB`)
      .join(' ');
    console.log(`[packed] ${lang.toUpperCase()} -> ${summary}`);
  }

  console.log(
    `\nDONE: Built ${totalPacks} level packs (${totalClipsPacked} MP3 clips, ${(totalBytesPacked / (1024 * 1024)).toFixed(1)} MB total).`,
  );
}

main();
