#!/usr/bin/env node
/**
 * Poland Permanent In-Project Sharded Vocabulary Audio Pack Generator (`.polpack`)
 *
 * Stores 100% of CEFR vocabulary words permanently inside sharded `.polpack` files
 * (`public/audio/<lang>/packs/vocab_<level>_p01.polpack`, `p02`, ..., 500 words ≈ 3 MB each)
 * while preserving `<level>.polpack` curriculum packs untouched and migrating any already-generated
 * vocabulary clips from `<level>.polpack` without re-synthesizing.
 *
 * Keeping every `.polpack` file under ~4 MB guarantees 100% sandbox persistence and ultra-fast
 * resumable mobile downloads in Iran.
 *
 * Usage:
 *   node scripts/generate_vocab_audio_packs.mjs --lang=en --level=a1 --shard=1 --concurrency=12 --batch-size=25
 *   node scripts/generate_vocab_audio_packs.mjs --lang=en --levels=a1,a2,b1,b2,c1,c2
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { compactClipMapInMemory } from './compact_polpacks.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const VOCAB_ROOT = path.join(ROOT, 'flutter_app', 'assets', 'vocab');
const AUDIO_ROOT = path.join(ROOT, 'public', 'audio');

const SHARD_WORDS = 500; // ~2.8-3.5 MB per .polpack file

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

const ALL_LEVELS = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];

function buildClipId(langCode, voiceName, text) {
  return crypto
    .createHash('sha256')
    .update(`${langCode.trim().toLowerCase()}|${voiceName}|${String(text || '').trim()}`)
    .digest('hex')
    .slice(0, 24);
}

function isValidMp3Buffer(buf) {
  if (!buf || buf.length < 400) return false;
  const isId3 = buf[0] === 0x49 && buf[1] === 0x44 && buf[2] === 0x33;
  const isMpeg = buf[0] === 0xff && (buf[1] & 0xe0) === 0xe0;
  return isId3 || isMpeg;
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
  const srTable = {
    3: [44100, 48000, 32000],
    2: [22050, 24000, 16000],
    0: [11025, 12000, 8000],
  };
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

function normWord(s) {
  return String(s || '')
    .trim()
    .toLowerCase()
    .replace(/ё/g, 'е')
    .replace(/[^a-z0-9\u00c0-\u024f\u0400-\u04ff\u0530-\u058f\u0600-\u06ff\u4e00-\u9fff]/g, '');
}

function tokenizePhraseWords(s) {
  return String(s || '')
    .trim()
    .split(/[\s\-–—]+/)
    .map((tok) => normWord(tok))
    .filter(Boolean);
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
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
    'msedge-tts is not installed. Run `npm install --prefix /tmp/edge_tts_tool msedge-tts` first.'
  );
}

function readExistingPolpack(packPath) {
  const clips = new Map();
  if (!fs.existsSync(packPath)) return clips;
  const raw = fs.readFileSync(packPath);
  if (raw.length < 12 || raw.subarray(0, 8).toString('ascii') !== 'POLPACK1') {
    return clips;
  }
  const headerLen = raw.readUInt32BE(8);
  const header = JSON.parse(raw.subarray(12, 12 + headerLen).toString('utf8'));
  const payloadBase = 12 + headerLen;
  for (const entry of header.entries || []) {
    if (!entry || typeof entry.key !== 'string') continue;
    const slice = raw.subarray(payloadBase + entry.offset, payloadBase + entry.offset + entry.length);
    if (isValidMp3Buffer(slice)) {
      clips.set(entry.key, Buffer.from(slice));
    }
  }
  return clips;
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
  const tmpPath = `${packPath}.tmp`;
  fs.writeFileSync(tmpPath, packBuf);
  fs.renameSync(tmpPath, packPath);
  return {
    clipCount: entries.length,
    totalBytes: packBuf.length,
    sha256: crypto.createHash('sha256').update(packBuf).digest('hex').slice(0, 16),
  };
}

function extractVocabWords(langCode, levelCode) {
  const vocabPath = path.join(VOCAB_ROOT, langCode, `${levelCode}.json`);
  if (!fs.existsSync(vocabPath)) return [];
  const parsed = JSON.parse(fs.readFileSync(vocabPath, 'utf8'));
  const seen = new Set();
  const out = [];
  for (const entry of parsed.entries || []) {
    const w = String(entry?.w ?? entry?.word ?? '').trim();
    if (w && !seen.has(w)) {
      seen.add(w);
      out.push(w);
    }
  }
  return out;
}

async function synthesizeEdgeStreamOnce(
  edgeMod,
  text,
  edgeVoice,
  { wordBoundary = false, sentenceBoundary = false, timeoutMs = 45000, idleTimeoutMs = 12000 } = {},
) {
  const { MsEdgeTTS, OUTPUT_FORMAT } = edgeMod;
  const tts = new MsEdgeTTS();

  let hardTimer;
  let idleTimer;
  const work = (async () => {
    const metaOpts = sentenceBoundary
      ? { sentenceBoundaryEnabled: true }
      : wordBoundary
        ? { wordBoundaryEnabled: true }
        : undefined;
    await Promise.race([
      tts.setMetadata(edgeVoice, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3, metaOpts),
      new Promise((_, reject) => {
        setTimeout(() => reject(new Error('setMetadata timeout 8000ms')), 8000);
      }),
    ]);
    const spokenText = String(text || '').trim() === 'և' ? 'եվ' : text;
    const { audioStream, metadataStream } = tts.toStream(spokenText);
    const chunks = [];
    const boundaries = [];
    const sentenceBoundaries = [];
    if (metadataStream) {
      metadataStream.on('error', () => {});
      metadataStream.on('data', (d) => {
        try {
          const parsed = JSON.parse(d.toString());
          for (const item of parsed.Metadata || []) {
            if (item.Type === 'WordBoundary') {
              boundaries.push({
                text: item.Data?.text?.Text || '',
                startMs: (item.Data?.Offset || 0) / 10000,
                durMs: (item.Data?.Duration || 0) / 10000,
              });
            } else if (item.Type === 'SentenceBoundary') {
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
      audioStream.on('data', (chunk) => {
        bumpIdle();
        chunks.push(chunk);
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
    if (!isValidMp3Buffer(buf)) {
      throw new Error(`Invalid MP3 (${buf.length} bytes)`);
    }
    return { buf, boundaries, sentenceBoundaries };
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

async function synthesizeSingleWithRetry(edgeMod, text, edgeVoice) {
  for (let attempt = 0; attempt < 14; attempt++) {
    try {
      const { buf } = await synthesizeEdgeStreamOnce(edgeMod, text, edgeVoice, {
        wordBoundary: false,
        timeoutMs: 10000,
      });
      return buf;
    } catch (err) {
      const waitMs = Math.min(350 * Math.pow(1.5, attempt), 6000) + Math.floor(Math.random() * 250);
      if (attempt === 13) {
        throw new Error(`Edge TTS single failed for "${text}": ${err?.message || err}`);
      }
      await sleep(waitMs);
    }
  }
  throw new Error(`Edge TTS exhausted retries for "${text}"`);
}

async function synthesizeBatchWords(edgeMod, jobs, edgeVoice) {
  const expectedNorm = jobs.map((j) => normWord(j.text));
  if (expectedNorm.some((n) => !n)) return null;
  const isArmenian = jobs.some((j) => /[\u0530-\u058f]/.test(j.text));
  const text = jobs.map((j) => `${j.text}.`).join(isArmenian ? '\n' : ' ');
  const timeoutMs = Math.max(45000, jobs.length * 3000);
  for (let attempt = 0; attempt < 6; attempt++) {
    try {
      const { buf, sentenceBoundaries } = await synthesizeEdgeStreamOnce(edgeMod, text, edgeVoice, {
        sentenceBoundary: true,
        timeoutMs,
        idleTimeoutMs: 8000,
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
        if (!isValidMp3Buffer(slice) || slice.length < 800) return null;
        results.push({ key: jobs[i].key, buf: slice });
      }
      return results;
    } catch (_) {
      const waitMs = Math.min(350 * Math.pow(1.35, Math.min(attempt, 6)), 3000) + Math.floor(Math.random() * 300);
      await sleep(waitMs);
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
    ? levelsArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : ALL_LEVELS;
  const shardsArg = args.find((a) => a.startsWith('--shards=')) || args.find((a) => a.startsWith('--shard='));
  const targetShards = shardsArg
    ? new Set(shardsArg.split('=')[1].split(',').map((s) => Number(s.trim())).filter((n) => n >= 1))
    : null;
  const concArg = args.find((a) => a.startsWith('--concurrency='));
  const concurrency = Math.max(1, Math.min(20, Number(concArg ? concArg.split('=')[1] : 12)));
  const batchArg = args.find((a) => a.startsWith('--batch-size='));
  const batchSize = Math.max(1, Math.min(50, Number(batchArg ? batchArg.split('=')[1] : 20)));
  const shardWordsArg = args.find((a) => a.startsWith('--shard-words='));
  const shardWordsLimit = Math.max(100, Math.min(1500, Number(shardWordsArg ? shardWordsArg.split('=')[1] : SHARD_WORDS)));
  const migrateOnly = args.includes('--migrate-only');
  const noBatch = args.includes('--no-batch');

  const narrator = NARRATORS[langCode];
  if (!narrator) {
    console.error(`Unsupported language: ${langCode}`);
    process.exit(1);
  }

  const edgeMod = migrateOnly ? null : loadMsEdgeTts();
  const langAudioDir = path.join(AUDIO_ROOT, langCode);
  const packsDir = path.join(langAudioDir, 'packs');
  fs.mkdirSync(packsDir, { recursive: true });

  for (const levelCode of targetLevels) {
    const vocabWords = extractVocabWords(langCode, levelCode);
    if (vocabWords.length === 0) continue;

    // Harvest any previously generated vocab clips sitting inside `<level>.polpack` or existing shards
    const legacyPackPath = path.join(packsDir, `${levelCode}.polpack`);
    const legacyClips = readExistingPolpack(legacyPackPath);
    for (const pf of fs.readdirSync(packsDir).filter((f) => f.startsWith(`vocab_${levelCode}_p`) && f.endsWith('.polpack'))) {
      for (const [k, v] of readExistingPolpack(path.join(packsDir, pf))) {
        if (!legacyClips.has(k)) legacyClips.set(k, v);
      }
    }

    const shardCount = Math.ceil(vocabWords.length / shardWordsLimit);
    for (let s = 1; s <= shardCount; s++) {
      if (targetShards && !targetShards.has(s)) continue;
      const shardName = `vocab_${levelCode}_p${String(s).padStart(2, '0')}.polpack`;
      const shardPath = path.join(packsDir, shardName);
      const shardWords = vocabWords.slice((s - 1) * shardWordsLimit, s * shardWordsLimit);
      const clipMap = new Map();
      const existingOnDisk = readExistingPolpack(shardPath);

      let migrated = 0;
      const batchableJobs = [];
      const singleJobs = [];

      for (const word of shardWords) {
        const key = buildClipId(langCode, narrator.voiceName, word);
        if (existingOnDisk.has(key)) {
          clipMap.set(key, existingOnDisk.get(key));
          continue;
        }
        if (legacyClips.has(key)) {
          clipMap.set(key, legacyClips.get(key));
          migrated++;
          continue;
        }
        const loosePath = path.join(langAudioDir, `${key}.mp3`);
        if (fs.existsSync(loosePath)) {
          const buf = fs.readFileSync(loosePath);
          if (isValidMp3Buffer(buf)) {
            clipMap.set(key, buf);
            migrated++;
            continue;
          }
        }
        if (!noBatch && !/[.!?<>&"';:]/.test(word) && normWord(word).length > 0) {
          batchableJobs.push({ key, text: word });
        } else {
          singleJobs.push({ key, text: word });
        }
      }

      const pending = batchableJobs.length + singleJobs.length;
      const needsRewrite = migrated > 0 || existingOnDisk.size !== clipMap.size;
      if (needsRewrite && (migrateOnly || pending === 0)) {
        const meta = writePolpackAtomic({
          packPath: shardPath,
          courseId: langCode,
          levelCode: `${levelCode}_p${String(s).padStart(2, '0')}`,
          voiceName: narrator.voiceName,
          clipMap,
        });
        console.log(
          `[MIGRATED ${shardName}] clips=${meta.clipCount}/${shardWords.length} | size=${(meta.totalBytes / (1024 * 1024)).toFixed(2)} MB`
        );
        continue;
      }
      if (pending === 0) {
        console.log(`[SKIP ${shardName}] already 100% (${clipMap.size}/${shardWords.length})`);
        continue;
      }
      if (migrateOnly) continue;

      const t0 = Date.now();
      const batches = [];
      for (let i = 0; i < batchableJobs.length; i += batchSize) {
        batches.push(batchableJobs.slice(i, i + batchSize));
      }

      if (batches.length > 0) {
        const batchQueue = [...batches];
        let inFlightBatches = 0;
        const saveBatchCheckpoint = () => {
          writePolpackAtomic({
            packPath: shardPath,
            courseId: langCode,
            levelCode: `${levelCode}_p${String(s).padStart(2, '0')}`,
            voiceName: narrator.voiceName,
            clipMap,
          });
          console.log(
            `[BATCH ${shardName}] ${clipMap.size}/${shardWords.length} (${((Date.now() - t0) / 1000).toFixed(1)}s)`
          );
        };
        async function batchWorker() {
          while (true) {
            const batch = batchQueue.shift();
            if (!batch) {
              if (inFlightBatches === 0) break;
              await sleep(200);
              continue;
            }
            inFlightBatches++;
            try {
              const sliced = await synthesizeBatchWords(edgeMod, batch, narrator.edgeVoice);
              if (sliced) {
                for (const { key, buf } of sliced) clipMap.set(key, buf);
                saveBatchCheckpoint();
              } else if (batch.length > 6) {
                const mid = Math.ceil(batch.length / 2);
                batchQueue.push(batch.slice(0, mid), batch.slice(mid));
              } else {
                for (const j of batch) singleJobs.push(j);
              }
            } finally {
              inFlightBatches--;
            }
          }
        }
        await Promise.all(Array.from({ length: Math.min(concurrency, Math.max(batchQueue.length, 4)) }, () => batchWorker()));
      }

      if (singleJobs.length > 0) {
        const queue = singleJobs.map((j) => ({ ...j, fails: 0 }));
        let inFlight = 0;
        let completedSingle = 0;
        let fatalErr = null;
        const { MsEdgeTTS, OUTPUT_FORMAT } = edgeMod;

        const saveCheckpoint = (logProg = false) => {
          writePolpackAtomic({
            packPath: shardPath,
            courseId: langCode,
            levelCode: `${levelCode}_p${String(s).padStart(2, '0')}`,
            voiceName: narrator.voiceName,
            clipMap,
          });
          if (logProg) {
            console.log(
              `[PROG ${shardName}] ${clipMap.size}/${shardWords.length} (${((Date.now() - t0) / 1000).toFixed(1)}s)`
            );
          }
        };

        async function singleWorker() {
          let tts = null;
          let consecutiveFails = 0;
          const connect = async () => {
            if (tts) {
              try { tts.close(); } catch (_) {}
              tts = null;
            }
            const inst = new MsEdgeTTS();
            let cTimer;
            try {
              await Promise.race([
                inst.setMetadata(narrator.edgeVoice, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3),
                new Promise((_, reject) => {
                  cTimer = setTimeout(() => {
                    try { inst.close(); } catch (_) {}
                    reject(new Error('setMetadata timeout 8000ms'));
                  }, 8000);
                }),
              ]);
              tts = inst;
            } finally {
              clearTimeout(cTimer);
            }
          };
          try {
            while (!fatalErr) {
              const job = queue.shift();
              if (!job) {
                if (inFlight === 0) break;
                await sleep(150);
                continue;
              }
              inFlight++;
              try {
                if (!tts) await connect();
                const { audioStream } = tts.toStream(job.text);
                const chunks = [];
                const buf = await new Promise((resolve, reject) => {
                  const timer = setTimeout(() => reject(new Error('Timeout after 10000ms')), 10000);
                  audioStream.on('data', (c) => chunks.push(c));
                  audioStream.once('error', (err) => { clearTimeout(timer); reject(err); });
                  audioStream.once('end', () => { clearTimeout(timer); resolve(Buffer.concat(chunks)); });
                  audioStream.once('close', () => {
                    clearTimeout(timer);
                    const b = Buffer.concat(chunks);
                    if (isValidMp3Buffer(b)) resolve(b);
                    else reject(new Error(`Closed early (${b.length} bytes)`));
                  });
                });
                if (!isValidMp3Buffer(buf)) {
                  throw new Error(`Invalid MP3 (${buf.length} bytes)`);
                }
                consecutiveFails = 0;
                clipMap.set(job.key, buf);
                completedSingle++;
                if (completedSingle % 25 === 0) {
                  saveCheckpoint(true);
                }
              } catch (err) {
                if (tts) {
                  try { tts.close(); } catch (_) {}
                  tts = null;
                }
                job.fails++;
                consecutiveFails++;
                if (job.fails >= 40) {
                  saveCheckpoint(false);
                  fatalErr = new Error(`Edge TTS single failed for "${job.text}": ${err?.message || err}`);
                  break;
                }
                queue.push(job);
                const waitMs = Math.min(400 * Math.pow(1.35, Math.min(consecutiveFails, 8)), 4000) + Math.floor(Math.random() * 400);
                await sleep(waitMs);
              } finally {
                inFlight--;
              }
            }
          } finally {
            if (tts) {
              try { tts.close(); } catch (_) {}
            }
          }
        }
        await Promise.all(Array.from({ length: Math.min(concurrency, singleJobs.length) }, () => singleWorker()));
        if (fatalErr) throw fatalErr;
      }

      const compacted = await compactClipMapInMemory(clipMap);
      const meta = writePolpackAtomic({
        packPath: shardPath,
        courseId: langCode,
        levelCode: `${levelCode}_p${String(s).padStart(2, '0')}`,
        voiceName: narrator.voiceName,
        clipMap: compacted.clipMap,
      });

      const missing = shardWords.filter((w) => !clipMap.has(buildClipId(langCode, narrator.voiceName, w))).length;
      const elapsed = ((Date.now() - t0) / 1000).toFixed(1);
      console.log(
        `[DONE ${shardName}] clips=${meta.clipCount}/${shardWords.length} | missing=${missing} | size=${(meta.totalBytes / (1024 * 1024)).toFixed(2)} MB | ${elapsed}s`
      );
      if (missing > 0) {
        throw new Error(`Shard ${shardName} incomplete: missing=${missing}`);
      }
    }
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
