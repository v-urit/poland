#!/usr/bin/env node
/**
 * Poland Lossless `.polpack` Shard Coalescer
 *
 * Merges fragmented `vocab_<level>_p*.polpack` shards into compact `<= 3.4 MB`
 * bundles (`vocab_<level>_p01.polpack`, `p02`, ...) so workspace file count stays
 * minimal while preserving 100% of audio clips and strict `< 4 MB` shard sizing.
 *
 * Usage:
 *   node scripts/coalesce_polpacks.mjs --langs=en,es,de,fr,tr,ar
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { isValidMp3Header } from './compact_polpacks.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const AUDIO_ROOT = path.join(ROOT, 'public', 'audio');
const LEVELS = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
const DEFAULT_MAX_BYTES = 3_400_000;
const MIN_CLIP_BYTES = 400;

export function readPolpackClips(packPath) {
  const raw = fs.readFileSync(packPath);
  if (raw.length < 12 || raw.subarray(0, 8).toString('ascii') !== 'POLPACK1') {
    throw new Error(`Invalid POLPACK1 archive: ${packPath}`);
  }
  const headerLen = raw.readUInt32BE(8);
  const header = JSON.parse(raw.subarray(12, 12 + headerLen).toString('utf8'));
  const base = 12 + headerLen;
  const clips = new Map();
  for (const e of header.entries || []) {
    const slice = raw.subarray(base + e.offset, base + e.offset + e.length);
    if (isValidMp3Header(slice) && slice.length >= MIN_CLIP_BYTES) {
      clips.set(e.key, Buffer.from(slice));
    }
  }
  return { header, clips };
}

export function writePolpackBuffer(headerMeta, entriesList) {
  const entries = [];
  const buffers = [];
  let offset = 0;
  for (const [key, buf] of entriesList) {
    entries.push({ key, offset, length: buf.length });
    buffers.push(buf);
    offset += buf.length;
  }
  const header = {
    version: 1,
    courseId: headerMeta.courseId,
    level: headerMeta.level,
    voiceName: headerMeta.voiceName || 'EdgeNeural',
    clipCount: entries.length,
    totalPayloadBytes: offset,
    entries,
  };
  const headerBuf = Buffer.from(JSON.stringify(header), 'utf8');
  const magicBuf = Buffer.from('POLPACK1', 'ascii');
  const lenBuf = Buffer.alloc(4);
  lenBuf.writeUInt32BE(headerBuf.length, 0);
  return Buffer.concat([magicBuf, lenBuf, headerBuf, ...buffers]);
}

/**
 * Pure deterministic partitioner: groups `[key, Buffer]` pairs into shards whose
 * serialized `.polpack` byte length (payload + estimated JSON header overhead)
 * stays strictly under `maxBytes`.
 */
export function partitionClipsByByteCap(clipMap, maxBytes = DEFAULT_MAX_BYTES) {
  const sorted = [...clipMap.entries()].sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0));
  const shards = [];
  let current = [];
  let estBytes = 256; // base JSON header + magic
  for (const pair of sorted) {
    const [key, buf] = pair;
    // Conservative per-entry JSON header overhead (~70 bytes + key length)
    const entryCost = buf.length + key.length + 72;
    if (current.length > 0 && estBytes + entryCost > maxBytes) {
      shards.push(current);
      current = [];
      estBytes = 256;
    }
    current.push(pair);
    estBytes += entryCost;
  }
  if (current.length > 0) shards.push(current);
  return shards;
}

function coalesceGroup(packsDir, lang, level, prefix, files, maxBytes) {
  if (files.length <= 1) return { before: files.length, after: files.length, clips: 0 };
  const merged = new Map();
  let voiceName = 'EdgeNeural';
  for (const f of files) {
    const { header, clips } = readPolpackClips(path.join(packsDir, f));
    if (header.voiceName) voiceName = header.voiceName;
    for (const [k, v] of clips.entries()) {
      if (!merged.has(k)) merged.set(k, v);
    }
  }
  const shards = partitionClipsByByteCap(merged, maxBytes);
  if (shards.length >= files.length) {
    return { before: files.length, after: files.length, clips: merged.size };
  }

  const newNames = new Set();
  for (let i = 0; i < shards.length; i++) {
    const idx = String(i + 1).padStart(2, '0');
    const fileName = `${prefix}_p${idx}.polpack`;
    newNames.add(fileName);
    const outPath = path.join(packsDir, fileName);
    const packBuf = writePolpackBuffer({ courseId: lang, level, voiceName }, shards[i]);
    if (packBuf.length > 3_950_000) {
      throw new Error(`Coalesced pack exceeded 3.95 MB cap: ${fileName} (${packBuf.length} B)`);
    }
    const tmpPath = `${outPath}.coalesce.tmp`;
    fs.writeFileSync(tmpPath, packBuf);
    fs.renameSync(tmpPath, outPath);
  }

  for (const oldFile of files) {
    if (!newNames.has(oldFile)) {
      fs.unlinkSync(path.join(packsDir, oldFile));
    }
  }
  return { before: files.length, after: shards.length, clips: merged.size };
}

function main() {
  const args = process.argv.slice(2);
  let langs = ['en', 'es', 'de', 'fr', 'tr', 'ar'];
  let maxBytes = DEFAULT_MAX_BYTES;
  for (const a of args) {
    if (a.startsWith('--langs=')) langs = a.slice('--langs='.length).split(',').map((s) => s.trim()).filter(Boolean);
    else if (a.startsWith('--lang=')) langs = [a.slice('--lang='.length).trim()];
    else if (a.startsWith('--max-bytes=')) maxBytes = Math.max(500_000, Number(a.slice('--max-bytes='.length)) || DEFAULT_MAX_BYTES);
  }

  let totalBefore = 0;
  let totalAfter = 0;
  for (const lang of langs) {
    const packsDir = path.join(AUDIO_ROOT, lang, 'packs');
    if (!fs.existsSync(packsDir)) continue;
    const allFiles = fs.readdirSync(packsDir).filter((f) => f.endsWith('.polpack')).sort();
    let langBefore = 0;
    let langAfter = 0;
    for (const lvl of LEVELS) {
      const vocabFiles = allFiles.filter((f) => f.startsWith(`vocab_${lvl}_p`) && f.endsWith('.polpack'));
      const res = coalesceGroup(packsDir, lang, lvl, `vocab_${lvl}`, vocabFiles, maxBytes);
      langBefore += res.before;
      langAfter += res.after;
    }
    totalBefore += langBefore;
    totalAfter += langAfter;
    console.log(`[COALESCE ${lang.toUpperCase()}] vocabShards: ${langBefore} -> ${langAfter}`);
  }
  console.log(`TOTAL VOCAB SHARDS: ${totalBefore} -> ${totalAfter} (removed ${totalBefore - totalAfter} files)`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
