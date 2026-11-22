#!/usr/bin/env node
/**
 * Poland One-Time Pre-Generated Studio Audio Pack Builder
 *
 * Pre-generates ALL ~2,006 unique curriculum spoken phrases across all 9 languages
 * using each language's dedicated Gemini studio narrator voice, compresses each clip
 * with ffmpeg to crystal-clear 48kbps mono MP3 (~10 KB/clip, ~20–25 MB total for all 9 languages!),
 * and writes them into `public/audio/<lang>/<clipId>.mp3` + `public/audio/<lang>/manifest.json`.
 *
 * Zero TTS API calls are needed at runtime once generated!
 *
 * Usage:
 *   # Generate manifests only (no API key needed):
 *   node scripts/generate_studio_audio_packs.mjs --manifests-only
 *
 *   # Generate a single language pack (e.g. Armenian ~1.5 MB):
 *   GEMINI_API_KEY="AIza..." node scripts/generate_studio_audio_packs.mjs --lang=hy
 *
 *   # Generate all 9 language packs (supports automatic resume if interrupted!):
 *   GEMINI_API_KEY="AIza..." node scripts/generate_studio_audio_packs.mjs
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const COURSES_PATH = path.join(ROOT, 'flutter_app', 'assets', 'curriculum', 'courses.json');
const OUT_ROOT = path.join(ROOT, 'public', 'audio');

const NARRATORS = {
  en: {
    voiceName: 'Sulafat',
    displayNameFa: 'سولافات',
    spec: 'standard American English with crisp, natural studio articulation',
  },
  es: {
    voiceName: 'Aoede',
    displayNameFa: 'آئوده',
    spec: 'standard clear Spanish with pure vowels and distinct, natural consonant pronunciation',
  },
  de: {
    voiceName: 'Orus',
    displayNameFa: 'اوروس',
    spec: 'standard Hochdeutsch German with crisp consonant endings and exact umlaut pronunciation',
  },
  zh: {
    voiceName: 'Zephyr',
    displayNameFa: 'زفیر',
    spec: 'standard Putonghua Mandarin Chinese with accurate, crystal-clear tones and natural pacing',
  },
  ar: {
    voiceName: 'Charon',
    displayNameFa: 'کارون',
    spec: 'clear Modern Standard Arabic (Al-Fusha) with accurate vowel articulation and distinct consonants',
  },
  ru: {
    voiceName: 'Kore',
    displayNameFa: 'کوره',
    spec: 'standard Moscow Russian with accurate word stress and crisp consonant pronunciation',
  },
  fr: {
    voiceName: 'Leda',
    displayNameFa: 'لِدا',
    spec: 'standard Metropolitan French with natural liaisons, clear nasal vowels, and crisp enunciation',
  },
  tr: {
    voiceName: 'Puck',
    displayNameFa: 'پاک',
    spec: 'standard Istanbul Turkish with pure vowel harmony, crisp consonants, and natural soft-g lengthening',
  },
  hy: {
    voiceName: 'Vindemiatrix',
    displayNameFa: 'ویندِمیاتریکس',
    spec: 'standard Eastern Armenian (Yerevan) with clear consonant distinctions and natural intonation',
  },
};

function buildClipId(langCode, voiceName, text) {
  return crypto
    .createHash('sha256')
    .update(`${langCode}|${voiceName}|${text.trim()}`)
    .digest('hex')
    .slice(0, 24);
}

function extractCourseClips(course) {
  const langCode = course.id.trim().toLowerCase();
  const narrator = NARRATORS[langCode] || NARRATORS.en;
  const seen = new Set();
  const clips = [];

  function add(rawText, unitId) {
    const clean = String(rawText || '').trim();
    if (!clean || seen.has(clean)) return;
    seen.add(clean);
    const id = buildClipId(langCode, narrator.voiceName, clean);
    clips.push({ id, text: clean, unitId, file: `${id}.mp3` });
  }

  for (const sec of course.sections || []) {
    for (const unit of sec.units || []) {
      for (const lesson of unit.lessons || []) {
        for (const ex of lesson.exercises || []) {
          if (['vocab_intro', 'listening', 'speaking'].includes(ex.type)) {
            add(ex.targetText, unit.id);
          } else if (ex.type === 'multiple_choice' && !ex.isReverseFaToEn) {
            add(ex.targetText, unit.id);
          } else if (ex.type === 'matching_pairs' && Array.isArray(ex.pairs)) {
            for (const pair of ex.pairs) {
              if (Array.isArray(pair) && pair.length > 0) {
                add(pair[0], unit.id);
              }
            }
          }
        }
      }
    }
  }
  return { langCode, narrator, clips };
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function encodeToMp3(rawBuffer, outMp3Path) {
  const isWav = rawBuffer.length >= 4 && rawBuffer.toString('ascii', 0, 4) === 'RIFF';
  const tmpInput = `${outMp3Path}.${isWav ? 'wav' : 'pcm'}.tmp`;
  fs.writeFileSync(tmpInput, rawBuffer);
  try {
    const args = isWav
      ? ['-y', '-loglevel', 'error', '-i', tmpInput, '-ac', '1', '-ar', '24000', '-b:a', '48k', outMp3Path]
      : [
          '-y', '-loglevel', 'error',
          '-f', 's16le', '-ar', '24000', '-ac', '1', '-i', tmpInput,
          '-ac', '1', '-ar', '24000', '-b:a', '48k', outMp3Path,
        ];
    execFileSync('ffmpeg', args);
  } finally {
    if (fs.existsSync(tmpInput)) fs.unlinkSync(tmpInput);
  }
}

async function synthesizeClip(apiKey, text, narrator, primaryModel) {
  const models = primaryModel === 'gemini-2.5-flash-preview-tts'
    ? [primaryModel]
    : [primaryModel, 'gemini-2.5-flash-preview-tts'];

  const ttsPrompt = `Read the following text warmly, clearly, and naturally in ${narrator.spec}. Output only the spoken phrase: ${text}`;

  for (let attempt = 0; attempt < 5; attempt++) {
    for (const model of models) {
      const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(apiKey)}`;
      const res = await fetch(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': 'aistudio-build',
        },
        body: JSON.stringify({
          contents: [{ role: 'user', parts: [{ text: ttsPrompt }] }],
          generationConfig: {
            responseModalities: ['AUDIO'],
            speechConfig: {
              voiceConfig: {
                prebuiltVoiceConfig: { voiceName: narrator.voiceName },
              },
            },
          },
        }),
      });

      if (res.status === 404 || res.status === 400) continue;
      if (res.status === 429 || res.status >= 500) {
        const waitMs = Math.min(2000 * Math.pow(2, attempt), 30000);
        console.warn(`  [Retry ${attempt + 1}] HTTP ${res.status} — waiting ${waitMs}ms...`);
        await sleep(waitMs);
        break;
      }
      if (!res.ok) {
        throw new Error(`Gemini TTS HTTP ${res.status}: ${await res.text()}`);
      }
      const parsed = await res.json();
      for (const c of parsed?.candidates || []) {
        for (const p of c?.content?.parts || []) {
          if (p?.inlineData?.data) {
            return Buffer.from(p.inlineData.data, 'base64');
          }
        }
      }
    }
  }
  throw new Error(`Failed to synthesize audio after retries for: "${text}"`);
}

async function main() {
  const args = process.argv.slice(2);
  const manifestsOnly = args.includes('--manifests-only');
  const langArg = args.find((a) => a.startsWith('--lang='));
  const targetLang = langArg ? langArg.split('=')[1].trim().toLowerCase() : null;
  const delayArg = args.find((a) => a.startsWith('--delay='));
  const delayMs = delayArg ? Number(delayArg.split('=')[1]) : 350;
  const primaryModel = (process.env.GEMINI_TTS_MODEL || 'gemini-3.8-flash-lite-tts').trim();
  const apiKey = (process.env.GEMINI_API_KEY || '').trim();

  if (!manifestsOnly && !apiKey) {
    console.error('ERROR: GEMINI_API_KEY environment variable is required (or pass --manifests-only).');
    process.exit(1);
  }

  const courses = JSON.parse(fs.readFileSync(COURSES_PATH, 'utf8')).courses;
  const selected = targetLang ? courses.filter((c) => c.id === targetLang) : courses;
  if (selected.length === 0) {
    console.error(`No course found for --lang=${targetLang}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_ROOT, { recursive: true });
  let grandTotal = 0;

  for (const course of selected) {
    const { langCode, narrator, clips } = extractCourseClips(course);
    const langDir = path.join(OUT_ROOT, langCode);
    fs.mkdirSync(langDir, { recursive: true });

    let existingCount = 0;
    for (const clip of clips) {
      if (fs.existsSync(path.join(langDir, clip.file))) existingCount++;
    }

    const manifest = {
      courseId: langCode,
      voiceName: narrator.voiceName,
      displayNameFa: narrator.displayNameFa,
      totalClips: clips.length,
      generatedClips: existingCount,
      clips,
    };
    fs.writeFileSync(path.join(langDir, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n', 'utf8');
    grandTotal += clips.length;

    console.log(`[${langCode}] voice=${narrator.voiceName} | clips=${clips.length} | alreadyOnDisk=${existingCount}`);
    if (manifestsOnly) continue;

    let createdNow = 0;
    for (let i = 0; i < clips.length; i++) {
      const clip = clips[i];
      const outPath = path.join(langDir, clip.file);
      if (fs.existsSync(outPath)) continue;

      const rawBuf = await synthesizeClip(apiKey, clip.text, narrator, primaryModel);
      encodeToMp3(rawBuf, outPath);
      createdNow++;
      existingCount++;
      if (createdNow % 10 === 0 || i === clips.length - 1) {
        console.log(`  [${langCode}] ${existingCount}/${clips.length} done...`);
      }
      if (delayMs > 0) await sleep(delayMs);
    }

    manifest.generatedClips = existingCount;
    fs.writeFileSync(path.join(langDir, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n', 'utf8');
  }

  console.log(`\nDone! Total curriculum phrases indexed: ${grandTotal} in ${OUT_ROOT}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
