#!/usr/bin/env node
/**
 * Poland Permanent Lesson Extra Audio Pack Generator (`lesson_extra_<level>.polpack`)
 *
 * Uses ultra-fast Edge Neural TTS WordBoundary batch slicing for single-word tokens
 * (e.g. "Ali", "Good", "How", "are") + concurrent synthesis for multi-word sentences
 * (e.g. "Hello Ali", "What are you doing now?"), guaranteeing 100% permanent MP3
 * coverage across every interactive lesson chip, option, and sentence with zero silent items.
 *
 * Usage:
 *   node scripts/generate_lesson_extra_audio.mjs --lang=en --concurrency=10
 *   node scripts/generate_lesson_extra_audio.mjs --lang=es --levels=a1,a2 --concurrency=10
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { compactClipMapInMemory } from './compact_polpacks.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const COURSES_PATH = path.join(ROOT, 'flutter_app', 'assets', 'curriculum', 'courses.json');
const AUDIO_ROOT = path.join(ROOT, 'public', 'audio');

const NARRATORS = {
  en: { voiceName: 'Sulafat', edgeVoice: 'en-US-AndrewNeural' },
  es: { voiceName: 'Aoede', edgeVoice: 'es-ES-ElviraNeural' },
  de: { voiceName: 'Orus', edgeVoice: 'de-DE-ConradNeural' },
  zh: { voiceName: 'Zephyr', edgeVoice: 'zh-CN-XiaoxiaoNeural' },
  ar: { voiceName: 'Charon', edgeVoice: 'ar-SA-HamedNeural' },
  ru: { voiceName: 'Kore', edgeVoice: 'ru-RU-SvetlanaNeural' },
  fr: { voiceName: 'Leda', edgeVoice: 'fr-FR-DeniseNeural' },
  tr: { voiceName: 'Puck', edgeVoice: 'tr-TR-EmelNeural' },
  hy: { voiceName: 'Vindemiatrix', edgeVoice: 'en-US-EmmaMultilingualNeural' },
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

function isValidMp3Buffer(buf) {
  if (!buf || buf.length < 400) return false;
  return (
    (buf[0] === 0x49 && buf[1] === 0x44 && buf[2] === 0x33) ||
    (buf[0] === 0xff && (buf[1] & 0xe0) === 0xe0)
  );
}

function normWord(s) {
  return String(s || '')
    .trim()
    .toLowerCase()
    .replace(/ё/g, 'е')
    .replace(/[^a-z0-9\u00c0-\u024f\u0400-\u04ff\u0530-\u058f\u0600-\u06ff\u4e00-\u9fff]/g, '');
}

function parseMp3Frames(buf) {
  const frames = [];
  let pos = 0;
  if (buf.length >= 10 && buf[0] === 0x49 && buf[1] === 0x44 && buf[2] === 0x33) {
    const id3Size =
      ((buf[6] & 0x7f) << 21) |
      ((buf[7] & 0x7f) << 14) |
      ((buf[8] & 0x7f) << 7) |
      (buf[9] & 0x7f);
    pos = 10 + id3Size;
  }
  const bitratesV2L3 = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0];
  const bitratesV1L3 = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 192, 224, 256, 320, 0];
  const srTable = { 3: [44100, 48000, 32000], 2: [22050, 24000, 16000], 0: [11025, 12000, 8000] };
  let timeMs = 0;
  while (pos + 4 <= buf.length) {
    if (buf[pos] !== 0xff || (buf[pos + 1] & 0xe0) !== 0xe0) {
      pos++;
      continue;
    }
    const ver = (buf[pos + 1] >> 3) & 0x03;
    const layer = (buf[pos + 1] >> 1) & 0x03;
    const brIdx = (buf[pos + 2] >> 4) & 0x0f;
    const srIdx = (buf[pos + 2] >> 2) & 0x03;
    const pad = (buf[pos + 2] >> 1) & 0x01;
    const sr = (srTable[ver] || [])[srIdx] || 0;
    const kbps = ver === 3 ? bitratesV1L3[brIdx] : bitratesV2L3[brIdx];
    if (!sr || !kbps || layer !== 1) {
      pos++;
      continue;
    }
    const samplesPerFrame = ver === 3 ? 1152 : 576;
    const frameBytes = Math.floor(((samplesPerFrame / 8) * kbps * 1000) / sr) + pad;
    const durMs = (samplesPerFrame / sr) * 1000;
    if (frameBytes < 16 || pos + frameBytes > buf.length) break;
    frames.push({ start: pos, end: pos + frameBytes, startMs: timeMs, endMs: timeMs + durMs });
    pos += frameBytes;
    timeMs += durMs;
  }
  return frames;
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function loadMsEdgeTts() {
  for (const pkgPath of [path.join(ROOT, 'package.json'), '/tmp/edge_tts_tool/package.json']) {
    if (fs.existsSync(pkgPath)) {
      try {
        return createRequire(pkgPath)('msedge-tts');
      } catch (_) {}
    }
  }
  throw new Error('msedge-tts not found; run npm install --prefix /tmp/edge_tts_tool msedge-tts');
}

function readPolpack(packPath) {
  const clips = new Map();
  if (!fs.existsSync(packPath)) return clips;
  const raw = fs.readFileSync(packPath);
  if (raw.length < 12 || raw.subarray(0, 8).toString('ascii') !== 'POLPACK1') return clips;
  const headerLen = raw.readUInt32BE(8);
  const header = JSON.parse(raw.subarray(12, 12 + headerLen).toString('utf8'));
  const base = 12 + headerLen;
  for (const e of header.entries || []) {
    const slice = raw.subarray(base + e.offset, base + e.offset + e.length);
    if (isValidMp3Buffer(slice)) clips.set(e.key, Buffer.from(slice));
  }
  return clips;
}

function readPolpackKeys(packPath) {
  const keys = new Set();
  if (!fs.existsSync(packPath)) return keys;
  const fd = fs.openSync(packPath, 'r');
  try {
    const prefix = Buffer.alloc(12);
    if (fs.readSync(fd, prefix, 0, 12, 0) < 12 || prefix.toString('ascii', 0, 8) !== 'POLPACK1') return keys;
    const headerLen = prefix.readUInt32BE(8);
    const headerBuf = Buffer.alloc(headerLen);
    fs.readSync(fd, headerBuf, 0, headerLen, 12);
    const header = JSON.parse(headerBuf.toString('utf8'));
    for (const e of header.entries || []) {
      if (e?.key && e.length >= 400) keys.add(e.key);
    }
  } finally {
    fs.closeSync(fd);
  }
  return keys;
}

function writePolpackAtomic({ packPath, courseId, levelCode, voiceName, clipMap }) {
  const sortedKeys = [...clipMap.keys()].sort();
  const entries = [];
  const buffers = [];
  let offset = 0;
  for (const key of sortedKeys) {
    const buf = clipMap.get(key);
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
  const packBuf = Buffer.concat([magicBuf, lenBuf, headerBuf, ...buffers]);
  const tmp = `${packPath}.tmp`;
  fs.writeFileSync(tmp, packBuf);
  fs.renameSync(tmp, packPath);
  return { clipCount: entries.length, totalBytes: packBuf.length };
}

function extractAllLessonSpeakables(section, langCode) {
  const seen = new Set();
  const out = [];
  const isPersian = (s) => /[\u0600-\u06FF]/.test(s);
  const add = (raw) => {
    const clean = String(raw || '').trim();
    if (!clean) return;
    if (!/[\p{L}\p{N}]/u.test(clean)) return;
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

async function synthesizeStreamOnce(
  edgeMod,
  text,
  edgeVoice,
  { sentenceBoundary = false, slow = false, timeoutMs = 45000, idleTimeoutMs = 9000 } = {},
) {
  const { MsEdgeTTS, OUTPUT_FORMAT } = edgeMod;
  const tts = new MsEdgeTTS();
  let hardTimer;
  let idleTimer;
  const work = (async () => {
    await Promise.race([
      tts.setMetadata(
        edgeVoice,
        OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3,
        sentenceBoundary ? { sentenceBoundaryEnabled: true } : undefined,
      ),
      new Promise((_, reject) => {
        setTimeout(() => reject(new Error('setMetadata timeout 8000ms')), 8000);
      }),
    ]);
    const spokenText = String(text || '').trim() === 'և' ? 'եվ' : text;
    const { audioStream, metadataStream } = tts.toStream(spokenText, slow ? { rate: '-25%' } : undefined);
    const chunks = [];
    const sentenceBoundaries = [];
    if (metadataStream) {
      metadataStream.on('error', () => {});
      metadataStream.on('data', (d) => {
        try {
          const parsed = JSON.parse(d.toString());
          for (const item of parsed.Metadata || []) {
            if (item.Type === 'SentenceBoundary') {
              sentenceBoundaries.push({
                text: item.Data?.text?.Text || '',
                startMs: (item.Data?.Offset || 0) / 10000,
                durMs: (item.Data?.Duration || 0) / 10000,
              });
            }
          }
        } catch (_) {}
      });
    }
    const buf = await new Promise((resolve, reject) => {
      const bumpIdle = () => {
        clearTimeout(idleTimer);
        idleTimer = setTimeout(() => {
          try { tts.close(); } catch (_) {}
          reject(new Error(`Idle timeout after ${idleTimeoutMs}ms`));
        }, idleTimeoutMs);
      };
      bumpIdle();
      audioStream.on('data', (c) => {
        bumpIdle();
        chunks.push(c);
      });
      audioStream.once('error', (err) => {
        clearTimeout(idleTimer);
        reject(err);
      });
      audioStream.once('end', () => {
        clearTimeout(idleTimer);
        resolve(Buffer.concat(chunks));
      });
      audioStream.once('close', () => {
        clearTimeout(idleTimer);
        if (chunks.length === 0) reject(new Error('Stream closed with 0 bytes'));
      });
    });
    if (!isValidMp3Buffer(buf)) throw new Error(`Invalid MP3 (${buf.length}B)`);
    return { buf, sentenceBoundaries };
  })();
  const timeout = new Promise((_, reject) => {
    hardTimer = setTimeout(() => {
      try { tts.close(); } catch (_) {}
      reject(new Error(`Timeout after ${timeoutMs}ms`));
    }, timeoutMs);
  });
  try {
    return await Promise.race([work, timeout]);
  } finally {
    clearTimeout(hardTimer);
    clearTimeout(idleTimer);
    try { tts.close(); } catch (_) {}
  }
}

async function synthesizeBatchWords(edgeMod, jobs, edgeVoice, { slow = false } = {}) {
  const expectedNorm = jobs.map((j) => normWord(j.text));
  if (expectedNorm.some((n) => !n)) return null;
  const isArmenian = jobs.some((j) => /[\u0530-\u058f]/.test(j.text));
  const text = jobs.map((j) => `${j.text}.`).join(isArmenian ? '\n' : ' ');
  const timeoutMs = Math.max(45000, jobs.length * (slow ? 4000 : 3000));
  for (let attempt = 0; attempt < 6; attempt++) {
    try {
      const { buf, sentenceBoundaries } = await synthesizeStreamOnce(edgeMod, text, edgeVoice, {
        sentenceBoundary: true,
        slow,
        timeoutMs,
        idleTimeoutMs: 9000,
      });
      if (sentenceBoundaries.length !== jobs.length) return null;
      const frames = parseMp3Frames(buf);
      if (frames.length < jobs.length * 4) return null;
      const totalMs = frames[frames.length - 1].endMs;
      for (let i = 0; i < jobs.length; i++) {
        if (normWord(sentenceBoundaries[i].text) !== expectedNorm[i]) return null;
      }
      const results = [];
      for (let i = 0; i < jobs.length; i++) {
        const sb = sentenceBoundaries[i];
        const spanEnd = sb.startMs + sb.durMs;
        const nextStart = i + 1 < sentenceBoundaries.length ? sentenceBoundaries[i + 1].startMs : totalMs;
        const sMs = i === 0 ? Math.max(0, sb.startMs - 50) : Math.max(0, sb.startMs - 20);
        const eMs = i + 1 < sentenceBoundaries.length
          ? Math.min(spanEnd, nextStart)
          : Math.min(totalMs, spanEnd + 100);
        const sliceFrames = frames.filter((f) => f.endMs > sMs && f.startMs < eMs);
        if (sliceFrames.length < 4) return null;
        const slice = Buffer.from(buf.subarray(sliceFrames[0].start, sliceFrames[sliceFrames.length - 1].end));
        if (!isValidMp3Buffer(slice) || slice.length < 700) return null;
        results.push({ key: jobs[i].key, buf: slice });
      }
      return results;
    } catch (_) {
      await sleep(Math.min(350 * Math.pow(1.35, attempt), 2500) + Math.floor(Math.random() * 300));
    }
  }
  return null;
}

async function main() {
  const args = process.argv.slice(2);
  const langArg = args.find((a) => a.startsWith('--lang='));
  const langCode = (langArg ? langArg.split('=')[1] : 'en').trim().toLowerCase();
  const levelsArg = args.find((a) => a.startsWith('--levels=')) || args.find((a) => a.startsWith('--level='));
  const targetLevels = levelsArg
    ? new Set(levelsArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean))
    : null;
  const concArg = args.find((a) => a.startsWith('--concurrency='));
  const concurrency = Math.max(1, Math.min(16, Number(concArg ? concArg.split('=')[1] : 10)));

  const narrator = NARRATORS[langCode];
  if (!narrator) throw new Error(`Unsupported lang: ${langCode}`);

  const courses = JSON.parse(fs.readFileSync(COURSES_PATH, 'utf8')).courses;
  const course = courses.find((c) => c.id === langCode);
  if (!course) throw new Error(`Course not found: ${langCode}`);

  const packsDir = path.join(AUDIO_ROOT, langCode, 'packs');
  fs.mkdirSync(packsDir, { recursive: true });

  const edgeMod = loadMsEdgeTts();

  for (const section of course.sections || []) {
    const levelCode = LEVEL_TO_CODE[String(section.level || '').toUpperCase()];
    if (!levelCode) continue;
    if (targetLevels && !targetLevels.has(levelCode)) continue;

    // Level-scoped existing keys (matching audit_audio_coverage.mjs)
    const existingLevelKeys = new Set();
    for (const pf of fs.readdirSync(packsDir).filter((f) =>
      f === `${levelCode}.polpack` ||
      (f.startsWith(`vocab_${levelCode}_p`) && f.endsWith('.polpack')) ||
      f === `lesson_extra_${levelCode}.polpack` ||
      (f.startsWith(`lesson_extra_${levelCode}_p`) && f.endsWith('.polpack'))
    )) {
      for (const k of readPolpackKeys(path.join(packsDir, pf))) existingLevelKeys.add(k);
    }

    const packPath = path.join(packsDir, `lesson_extra_${levelCode}.polpack`);
    const clipMap = readPolpack(packPath);
    const speakables = extractAllLessonSpeakables(section, langCode);
    const corePhrases = extractCorePhrases(section);

    const batchable = [];
    const batchableSlow = [];
    const singles = [];
    const canBatch = (s) => !/[.!?<>&"';:+]/.test(s) && normWord(s).length > 0;
    for (const phrase of speakables) {
      const key = buildClipId(langCode, narrator.voiceName, phrase);
      if (existingLevelKeys.has(key) || clipMap.has(key)) continue;
      existingLevelKeys.add(key);
      if (canBatch(phrase)) {
        batchable.push({ key, text: phrase, slow: false });
      } else {
        singles.push({ key, text: phrase, slow: false });
      }
    }
    for (const phrase of corePhrases) {
      const key = buildClipId(langCode, narrator.voiceName, phrase);
      const slowKey = `${key}_slow`;
      if (!existingLevelKeys.has(key) && !clipMap.has(key)) {
        existingLevelKeys.add(key);
        if (canBatch(phrase)) batchable.push({ key, text: phrase, slow: false });
        else singles.push({ key, text: phrase, slow: false });
      }
      if (!existingLevelKeys.has(slowKey) && !clipMap.has(slowKey)) {
        existingLevelKeys.add(slowKey);
        if (canBatch(phrase)) batchableSlow.push({ key: slowKey, text: phrase, slow: true });
        else singles.push({ key: slowKey, text: phrase, slow: true });
      }
    }

    const totalPending = batchable.length + batchableSlow.length + singles.length;
    if (totalPending === 0) {
      console.log(`[SKIP lesson_extra_${levelCode}.polpack] 100% covered (${speakables.length} lesson items + ${corePhrases.length} core slow)`);
      continue;
    }

    const t0 = Date.now();
    const saveCheckpoint = (tag) => {
      writePolpackAtomic({
        packPath,
        courseId: langCode,
        levelCode: `lesson_extra_${levelCode}`,
        voiceName: narrator.voiceName,
        clipMap,
      });
      if (tag) {
        console.log(`[${tag} lesson_extra_${levelCode}] clips=${clipMap.size} (${((Date.now() - t0) / 1000).toFixed(1)}s)`);
      }
    };

    // 1. Fast SentenceBoundary batch synthesis (normal + slow) with parallel work-stealing splits
    const batchQueue = [];
    for (let i = 0; i < batchable.length; i += 12) batchQueue.push({ items: batchable.slice(i, i + 12), slow: false });
    for (let i = 0; i < batchableSlow.length; i += 10) batchQueue.push({ items: batchableSlow.slice(i, i + 10), slow: true });
    if (batchQueue.length > 0) {
      let inFlight = 0;
      async function bWorker() {
        while (true) {
          const batch = batchQueue.shift();
          if (!batch) {
            if (inFlight === 0) break;
            await sleep(200);
            continue;
          }
          inFlight++;
          try {
            const sliced = await synthesizeBatchWords(edgeMod, batch.items, narrator.edgeVoice, { slow: batch.slow });
            if (sliced) {
              for (const { key, buf } of sliced) clipMap.set(key, buf);
              saveCheckpoint('BATCH');
            } else if (batch.items.length > 4) {
              const mid = Math.ceil(batch.items.length / 2);
              batchQueue.push(
                { items: batch.items.slice(0, mid), slow: batch.slow },
                { items: batch.items.slice(mid), slow: batch.slow },
              );
            } else {
              for (const j of batch.items) singles.push(j);
            }
          } finally {
            inFlight--;
          }
        }
      }
      await Promise.all(Array.from({ length: Math.min(concurrency, Math.max(batchQueue.length, 4)) }, () => bWorker()));
    }

    // 2. Work-stealing rescue queue for punctuated sentences & fallback single clips
    if (singles.length > 0) {
      const queue = singles.map((j) => ({ ...j, fails: 0 }));
      let inFlight = 0;
      let done = 0;
      let fatalErr = null;
      async function sWorker() {
        while (!fatalErr) {
          const job = queue.shift();
          if (!job) {
            if (inFlight === 0) break;
            await sleep(150);
            continue;
          }
          inFlight++;
          try {
            const { buf } = await synthesizeStreamOnce(edgeMod, job.text, narrator.edgeVoice, {
              sentenceBoundary: false,
              slow: Boolean(job.slow),
              timeoutMs: 25000,
              idleTimeoutMs: 9000,
            });
            clipMap.set(job.key, buf);
            done++;
            if (done % 15 === 0) saveCheckpoint('PROG');
          } catch (err) {
            job.fails++;
            if (job.fails >= 30) {
              saveCheckpoint('ERR');
              fatalErr = new Error(`Failed "${job.text}": ${err?.message || err}`);
              break;
            }
            queue.push(job);
            await sleep(Math.min(400 * Math.pow(1.3, Math.min(job.fails, 6)), 3000) + Math.floor(Math.random() * 300));
          } finally {
            inFlight--;
          }
        }
      }
      await Promise.all(Array.from({ length: Math.min(concurrency, singles.length) }, () => sWorker()));
      if (fatalErr) throw fatalErr;
    }

    const compacted = await compactClipMapInMemory(clipMap);
    const meta = writePolpackAtomic({
      packPath,
      courseId: langCode,
      levelCode: `lesson_extra_${levelCode}`,
      voiceName: narrator.voiceName,
      clipMap: compacted.clipMap,
    });
    const elapsed = ((Date.now() - t0) / 1000).toFixed(1);
    console.log(
      `[DONE lesson_extra_${levelCode}.polpack] new=${totalPending} | totalClips=${meta.clipCount} | size=${(meta.totalBytes / (1024 * 1024)).toFixed(2)} MB | ${elapsed}s`
    );
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
