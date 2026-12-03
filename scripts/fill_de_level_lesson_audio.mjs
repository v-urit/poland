#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const { MsEdgeTTS, OUTPUT_FORMAT } = require('/tmp/edge_tts_tool/node_modules/msedge-tts');

const ROOT = process.cwd();
const PACKS_DIR = path.join(ROOT, 'public/audio/de/packs');
const COURSES_FILE = path.join(ROOT, 'flutter_app/assets/curriculum/courses.json');

const LEVEL_TO_SECTION = {
  a1: 'BASIC',
  a2: 'ELEMENTARY',
  b1: 'INTERMEDIATE',
  b2: 'UPPER_INTERMEDIATE',
  c1: 'ADVANCED',
  c2: 'MASTERY',
};

const levelArg = (process.argv.find((a) => a.startsWith('--level=')) || '--level=b2').split('=')[1].toLowerCase();
const sectionLevel = LEVEL_TO_SECTION[levelArg];
if (!sectionLevel) {
  console.error('Unknown --level=', levelArg);
  process.exit(1);
}

const LANG_CODE = 'de';
const VOICE_NAME = 'Orus';
const EDGE_VOICE = 'de-DE-ConradNeural';
const MAX_SHARD_BYTES = 4.6 * 1024 * 1024;

function clipId(text) {
  return crypto
    .createHash('sha256')
    .update(`${LANG_CODE}|${VOICE_NAME}|${String(text || '').trim()}`)
    .digest('hex')
    .slice(0, 24);
}

function readPolpack(filePath) {
  const buf = fs.readFileSync(filePath);
  if (buf.length < 12 || buf.subarray(0, 8).toString('ascii') !== 'POLPACK1') {
    throw new Error(`Invalid POLPACK1: ${filePath}`);
  }
  const headerLen = buf.readUInt32BE(8);
  const header = JSON.parse(buf.subarray(12, 12 + headerLen).toString('utf8'));
  const dataStart = 12 + headerLen;
  const map = new Map();
  for (const e of header.entries || []) {
    if (e.length >= 400) {
      map.set(e.key, Buffer.from(buf.subarray(dataStart + e.offset, dataStart + e.offset + e.length)));
    }
  }
  return map;
}

function writePolpack(filePath, clipsMap) {
  const entries = [];
  const dataParts = [];
  let offset = 0;
  for (const [key, audioBuf] of clipsMap.entries()) {
    entries.push({ key, offset, length: audioBuf.length });
    dataParts.push(audioBuf);
    offset += audioBuf.length;
  }
  const headerBuf = Buffer.from(
    JSON.stringify({ version: 1, lang: LANG_CODE, level: levelArg, count: entries.length, entries }),
    'utf8'
  );
  const magic = Buffer.from('POLPACK1', 'ascii');
  const lenBuf = Buffer.alloc(4);
  lenBuf.writeUInt32BE(headerBuf.length, 0);
  fs.writeFileSync(filePath, Buffer.concat([magic, lenBuf, headerBuf, ...dataParts]));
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

function extractAllLessonSpeakables(section) {
  const seen = new Set();
  const out = [];
  const isPersian = (s) => /[\u0600-\u06FF]/.test(s);
  const add = (raw) => {
    const clean = String(raw || '').trim();
    if (!clean || isPersian(clean)) return;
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

function withTimeout(promise, ms, label) {
  let timer;
  return Promise.race([
    promise,
    new Promise((_, reject) => {
      timer = setTimeout(() => reject(new Error(`Timeout (${ms}ms): ${label}`)), ms);
    }),
  ]).finally(() => clearTimeout(timer));
}

async function synthOne(text, slow) {
  for (let attempt = 1; attempt <= 6; attempt++) {
    const tts = new MsEdgeTTS();
    try {
      await withTimeout(
        tts.setMetadata(EDGE_VOICE, OUTPUT_FORMAT.AUDIO_24KHZ_48KBITRATE_MONO_MP3),
        15000,
        `setMetadata(${text})`
      );
      const { audioStream } = tts.toStream(text, slow ? { rate: '-25%' } : undefined);
      const chunks = [];
      await withTimeout(
        new Promise((resolve, reject) => {
          audioStream.on('data', (c) => chunks.push(c));
          audioStream.on('end', resolve);
          audioStream.on('error', reject);
        }),
        18000,
        `stream(${text})`
      );
      const buf = Buffer.concat(chunks);
      if (buf.length < 400) throw new Error(`Audio too short (${buf.length} bytes)`);
      return buf;
    } catch (err) {
      if (attempt === 6) throw err;
      await new Promise((r) => setTimeout(r, 800 * attempt));
    } finally {
      try {
        tts.close();
      } catch {}
    }
  }
}

function flushShards(existingExtra, generated) {
  const merged = new Map([...existingExtra.entries(), ...generated.entries()]);
  const shards = [];
  let curMap = new Map();
  let curBytes = 0;
  for (const [k, b] of merged.entries()) {
    const est = b.length + 64;
    if (curMap.size > 0 && curBytes + est > MAX_SHARD_BYTES) {
      shards.push(curMap);
      curMap = new Map();
      curBytes = 0;
    }
    curMap.set(k, b);
    curBytes += est;
  }
  if (curMap.size > 0) shards.push(curMap);

  for (let i = 0; i < shards.length; i++) {
    const fname = i === 0 ? `lesson_extra_${levelArg}.polpack` : `lesson_extra_${levelArg}_p${i + 1}.polpack`;
    const outPath = path.join(PACKS_DIR, fname);
    writePolpack(outPath, shards[i]);
    const sizeMB = (fs.statSync(outPath).size / (1024 * 1024)).toFixed(2);
    console.log(`[WRITTEN] ${fname}: clips=${shards[i].size} | size=${sizeMB} MB`);
  }
}

async function main() {
  const existingKeys = new Set();
  for (const name of fs.readdirSync(PACKS_DIR)) {
    if (!name.endsWith('.polpack')) continue;
    const m = readPolpack(path.join(PACKS_DIR, name));
    for (const k of m.keys()) existingKeys.add(k);
  }

  const rawCourses = JSON.parse(fs.readFileSync(COURSES_FILE, 'utf8'));
  const courses = Array.isArray(rawCourses) ? rawCourses : rawCourses.courses;
  const de = courses.find((c) => c.id === 'de');
  const sections = (de?.sections || []).filter((s) => s.level === sectionLevel);

  const jobs = [];
  const queuedKeys = new Set();
  for (const sec of sections) {
    for (const phrase of extractAllLessonSpeakables(sec)) {
      const k = clipId(phrase);
      if (!existingKeys.has(k) && !queuedKeys.has(k)) {
        queuedKeys.add(k);
        jobs.push({ key: k, text: phrase, slow: false });
      }
    }
    for (const phrase of extractCorePhrases(sec)) {
      const k = `${clipId(phrase)}_slow`;
      if (!existingKeys.has(k) && !queuedKeys.has(k)) {
        queuedKeys.add(k);
        jobs.push({ key: k, text: phrase, slow: true });
      }
    }
  }

  console.log(`DE ${levelArg.toUpperCase()} missing lesson/slow clips to synthesize: ${jobs.length}`);
  if (jobs.length === 0) return;

  const primaryPath = path.join(PACKS_DIR, `lesson_extra_${levelArg}.polpack`);
  const existingExtra = fs.existsSync(primaryPath) ? readPolpack(primaryPath) : new Map();

  const generated = new Map();
  let cursor = 0;
  let done = 0;
  const CONCURRENCY = 6;

  async function worker() {
    while (true) {
      const idx = cursor++;
      if (idx >= jobs.length) break;
      const job = jobs[idx];
      const buf = await synthOne(job.text, job.slow);
      generated.set(job.key, buf);
      done++;
      if (done % 60 === 0) {
        console.log(`  progress: ${done}/${jobs.length} (checkpoint saving)`);
        flushShards(existingExtra, generated);
      } else if (done === jobs.length) {
        console.log(`  progress: ${done}/${jobs.length}`);
      }
    }
  }

  await Promise.all(Array.from({ length: CONCURRENCY }, () => worker()));
  flushShards(existingExtra, generated);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
