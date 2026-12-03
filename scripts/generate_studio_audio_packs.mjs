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
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const COURSES_PATH = path.join(ROOT, 'flutter_app', 'assets', 'curriculum', 'courses.json');
const OUT_ROOT = path.join(ROOT, 'public', 'audio');

const NARRATORS = {
  en: {
    voiceName: 'Sulafat',
    edgeVoice: 'en-US-AndrewNeural',
    displayNameFa: 'سولافات',
    spec: 'standard American English with crisp, natural studio articulation',
  },
  es: {
    voiceName: 'Aoede',
    edgeVoice: 'es-ES-ElviraNeural',
    displayNameFa: 'آئوده',
    spec: 'standard clear Spanish with pure vowels and distinct, natural consonant pronunciation',
  },
  de: {
    voiceName: 'Orus',
    edgeVoice: 'de-DE-ConradNeural',
    displayNameFa: 'اوروس',
    spec: 'standard Hochdeutsch German with crisp consonant endings and exact umlaut pronunciation',
  },
  zh: {
    voiceName: 'Zephyr',
    edgeVoice: 'zh-CN-XiaoxiaoNeural',
    displayNameFa: 'زفیر',
    spec: 'standard Putonghua Mandarin Chinese with accurate, crystal-clear tones and natural pacing',
  },
  ar: {
    voiceName: 'Charon',
    edgeVoice: 'ar-SA-HamedNeural',
    displayNameFa: 'کارون',
    spec: 'clear Modern Standard Arabic (Al-Fusha) with accurate vowel articulation and distinct consonants',
  },
  ru: {
    voiceName: 'Kore',
    edgeVoice: 'ru-RU-SvetlanaNeural',
    displayNameFa: 'کوره',
    spec: 'standard Moscow Russian with accurate word stress and crisp consonant pronunciation',
  },
  fr: {
    voiceName: 'Leda',
    edgeVoice: 'fr-FR-DeniseNeural',
    displayNameFa: 'لِدا',
    spec: 'standard Metropolitan French with natural liaisons, clear nasal vowels, and crisp enunciation',
  },
  tr: {
    voiceName: 'Puck',
    edgeVoice: 'tr-TR-EmelNeural',
    displayNameFa: 'پاک',
    spec: 'standard Istanbul Turkish with pure vowel harmony, crisp consonants, and natural soft-g lengthening',
  },
  hy: {
    voiceName: 'Vindemiatrix',
    edgeVoice: 'en-US-EmmaMultilingualNeural',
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
    clips.push({
      id,
      text: clean,
      unitId,
      file: `${id}.mp3`,
      slowFile: `${id}_slow.mp3`,
    });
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

function isValidMp3Buffer(buf) {
  if (!buf || buf.length < 400) return false;
  const isId3 = buf[0] === 0x49 && buf[1] === 0x44 && buf[2] === 0x33;
  const isMpeg = buf[0] === 0xff && (buf[1] & 0xe0) === 0xe0;
  return isId3 || isMpeg;
}

function loadMsEdgeTts() {
  const candidates = [
    path.join(ROOT, 'package.json'),
    '/tmp/edge_tts_tool/package.json',
  ];
  for (const pkgPath of candidates) {
    if (fs.existsSync(pkgPath)) {
      try {
        const req = createRequire(pkgPath);
        return req('msedge-tts');
      } catch (_) {}
    }
  }
  throw new Error(
    'msedge-tts is not installed. Run `npm install --prefix /tmp/edge_tts_tool msedge-tts` or install it in node_modules.'
  );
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

async function synthesizeEdgeClip(edgeMod, text, narrator, { slow = false } = {}) {
  const { MsEdgeTTS, OUTPUT_FORMAT } = edgeMod;
  const prosody = slow ? { rate: '-30%' } : undefined;
  for (let attempt = 0; attempt < 8; attempt++) {
    try {
      const tts = new MsEdgeTTS();
      await tts.setMetadata(narrator.edgeVoice, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3);
      const { audioStream } = prosody ? tts.toStream(text, prosody) : tts.toStream(text);
      const chunks = [];
      for await (const chunk of audioStream) {
        chunks.push(chunk);
      }
      const buf = Buffer.concat(chunks);
      if (isValidMp3Buffer(buf)) return buf;
      throw new Error(`Invalid or empty MP3 payload (${buf.length} bytes)`);
    } catch (err) {
      const waitMs = Math.min(1200 * Math.pow(2, attempt), 20000);
      if (attempt === 7) {
        throw new Error(`Edge TTS failed after retries for "${text}" (slow=${slow}): ${err?.message || err}`);
      }
      await sleep(waitMs);
    }
  }
  throw new Error(`Edge TTS exhausted retries for "${text}"`);
}

async function synthesizeGeminiClip(apiKey, text, narrator, primaryModel, { slow = false } = {}) {
  const models = primaryModel === 'gemini-2.5-flash-preview-tts'
    ? [primaryModel]
    : [primaryModel, 'gemini-2.5-flash-preview-tts'];

  const ttsPrompt = slow
    ? `Read the following text slowly, clearly, and distinctly word by word in ${narrator.spec}. Output only the spoken phrase: ${text}`
    : `Read the following text warmly, clearly, and naturally in ${narrator.spec}. Output only the spoken phrase: ${text}`;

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
  const overwrite = args.includes('--overwrite');
  const includeSlow = !args.includes('--normal-only');
  const langArg = args.find((a) => a.startsWith('--lang='));
  const targetLangs = langArg
    ? langArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : null;
  const providerArg = args.find((a) => a.startsWith('--provider='));
  const provider = (providerArg ? providerArg.split('=')[1] : 'gemini').trim().toLowerCase();
  const delayArg = args.find((a) => a.startsWith('--delay='));
  const delayMs = delayArg ? Number(delayArg.split('=')[1]) : provider === 'edge' ? 25 : 350;
  const concurrencyArg = args.find((a) => a.startsWith('--concurrency='));
  const concurrency = Math.max(1, Number(concurrencyArg ? concurrencyArg.split('=')[1] : provider === 'edge' ? 6 : 1));
  const primaryModel = (process.env.GEMINI_TTS_MODEL || 'gemini-3.8-flash-lite-tts').trim();
  const apiKey = (process.env.GEMINI_API_KEY || '').trim();

  if (!manifestsOnly && provider === 'gemini' && !apiKey) {
    console.error('ERROR: GEMINI_API_KEY is required for --provider=gemini (or use --provider=edge / --manifests-only).');
    process.exit(1);
  }

  const edgeMod = !manifestsOnly && provider === 'edge' ? loadMsEdgeTts() : null;

  const courses = JSON.parse(fs.readFileSync(COURSES_PATH, 'utf8')).courses;
  const selected = targetLangs
    ? courses.filter((c) => targetLangs.includes(c.id))
    : courses;
  if (selected.length === 0) {
    console.error(`No course found for --lang=${targetLangs?.join(',')}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_ROOT, { recursive: true });
  let grandTotal = 0;

  for (const course of selected) {
    const { langCode, narrator, clips } = extractCourseClips(course);
    const langDir = path.join(OUT_ROOT, langCode);
    fs.mkdirSync(langDir, { recursive: true });

    const jobs = [];
    for (const clip of clips) {
      const normalPath = path.join(langDir, clip.file);
      if (overwrite || !fs.existsSync(normalPath) || fs.statSync(normalPath).size < 400) {
        jobs.push({ clip, slow: false, outPath: normalPath });
      }
      if (includeSlow) {
        const slowPath = path.join(langDir, clip.slowFile);
        if (overwrite || !fs.existsSync(slowPath) || fs.statSync(slowPath).size < 400) {
          jobs.push({ clip, slow: true, outPath: slowPath });
        }
      }
    }

    const totalTargetFiles = includeSlow ? clips.length * 2 : clips.length;
    const alreadyOnDisk = totalTargetFiles - jobs.length;
    grandTotal += clips.length;

    const activeVoice = provider === 'edge' ? narrator.edgeVoice : narrator.voiceName;
    console.log(
      `[${langCode}] provider=${provider} | voice=${activeVoice} | phrases=${clips.length} | files=${totalTargetFiles} (slow=${includeSlow}) | onDisk=${alreadyOnDisk} | pending=${jobs.length}`
    );

    if (!manifestsOnly && jobs.length > 0) {
      let cursor = 0;
      let doneNow = 0;

      async function worker() {
        while (cursor < jobs.length) {
          const idx = cursor++;
          const job = jobs[idx];
          if (provider === 'edge') {
            const mp3Buf = await synthesizeEdgeClip(edgeMod, job.clip.text, narrator, { slow: job.slow });
            fs.writeFileSync(job.outPath, mp3Buf);
          } else {
            const rawBuf = await synthesizeGeminiClip(apiKey, job.clip.text, narrator, primaryModel, { slow: job.slow });
            encodeToMp3(rawBuf, job.outPath);
          }
          doneNow++;
          if (doneNow % 30 === 0 || doneNow === jobs.length) {
            console.log(`  [${langCode}] ${alreadyOnDisk + doneNow}/${totalTargetFiles} files done...`);
          }
          if (delayMs > 0) await sleep(delayMs);
        }
      }

      await Promise.all(Array.from({ length: Math.min(concurrency, jobs.length) }, () => worker()));
    }

    let totalBytes = 0;
    let normalCount = 0;
    let slowCount = 0;
    for (const clip of clips) {
      const pNormal = path.join(langDir, clip.file);
      if (fs.existsSync(pNormal) && fs.statSync(pNormal).size >= 400) {
        normalCount++;
        totalBytes += fs.statSync(pNormal).size;
      }
      const pSlow = path.join(langDir, clip.slowFile);
      if (fs.existsSync(pSlow) && fs.statSync(pSlow).size >= 400) {
        slowCount++;
        totalBytes += fs.statSync(pSlow).size;
      }
    }

    const manifest = {
      courseId: langCode,
      voiceName: narrator.voiceName,
      edgeVoice: narrator.edgeVoice,
      displayNameFa: narrator.displayNameFa,
      provider: manifestsOnly ? 'manifest' : provider,
      totalClips: clips.length,
      generatedClips: normalCount,
      generatedSlowClips: slowCount,
      totalBytes,
      clips,
    };
    fs.writeFileSync(path.join(langDir, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n', 'utf8');
    console.log(
      `  [${langCode}] COMPLETED: normal=${normalCount}/${clips.length}, slow=${slowCount}/${clips.length} (${(totalBytes / (1024 * 1024)).toFixed(2)} MB)`
    );
  }

  console.log(`\nDone! Total curriculum phrases indexed: ${grandTotal} in ${OUT_ROOT}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
