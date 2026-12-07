#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { normalizeArmenianKey, armenianToPersianPron } from './hy_pron.mjs';

import { HY_C2_T01 } from './vocab_data/hy_c2_t01.mjs';
import { HY_C2_T02 } from './vocab_data/hy_c2_t02.mjs';
import { HY_C2_T03 } from './vocab_data/hy_c2_t03.mjs';
import { HY_C2_T04 } from './vocab_data/hy_c2_t04.mjs';
import { HY_C2_T05 } from './vocab_data/hy_c2_t05.mjs';
import { HY_C2_T06 } from './vocab_data/hy_c2_t06.mjs';
import { HY_C2_T07 } from './vocab_data/hy_c2_t07.mjs';
import { HY_C2_T08 } from './vocab_data/hy_c2_t08.mjs';
import { HY_C2_T09 } from './vocab_data/hy_c2_t09.mjs';
import { HY_C2_T10 } from './vocab_data/hy_c2_t10.mjs';
import { HY_C2_T11 } from './vocab_data/hy_c2_t11.mjs';
import { HY_C2_T12 } from './vocab_data/hy_c2_t12.mjs';
import { HY_C2_T13 } from './vocab_data/hy_c2_t13.mjs';
import { HY_C2_T14 } from './vocab_data/hy_c2_t14.mjs';
import { HY_C2_T15 } from './vocab_data/hy_c2_t15.mjs';
import { HY_C2_T16 } from './vocab_data/hy_c2_t16.mjs';
import { HY_C2_T17 } from './vocab_data/hy_c2_t17.mjs';
import { HY_C2_T18 } from './vocab_data/hy_c2_t18.mjs';
import { HY_C2_T19 } from './vocab_data/hy_c2_t19.mjs';
import { HY_C2_T20 } from './vocab_data/hy_c2_t20.mjs';
import { HY_C2_T21 } from './vocab_data/hy_c2_t21.mjs';
import { HY_C2_T22 } from './vocab_data/hy_c2_t22.mjs';
import { HY_C2_T23 } from './vocab_data/hy_c2_t23.mjs';
import { HY_C2_T24 } from './vocab_data/hy_c2_t24.mjs';
import { HY_C2_T25 } from './vocab_data/hy_c2_t25.mjs';
import { HY_C2_T26 } from './vocab_data/hy_c2_t26.mjs';
import { HY_C2_T27 } from './vocab_data/hy_c2_t27.mjs';
import { HY_C2_T28 } from './vocab_data/hy_c2_t28.mjs';
import { HY_C2_T29 } from './vocab_data/hy_c2_t29.mjs';
import { HY_C2_T30 } from './vocab_data/hy_c2_t30.mjs';
import { HY_C2_T31 } from './vocab_data/hy_c2_t31.mjs';
import { HY_C2_T32 } from './vocab_data/hy_c2_t32.mjs';
import { HY_C2_T33 } from './vocab_data/hy_c2_t33.mjs';
import { HY_C2_T34 } from './vocab_data/hy_c2_t34.mjs';
import { HY_C2_T35 } from './vocab_data/hy_c2_t35.mjs';
import { HY_C2_T36 } from './vocab_data/hy_c2_t36.mjs';
import { HY_C2_T37 } from './vocab_data/hy_c2_t37.mjs';
import { HY_C2_T38 } from './vocab_data/hy_c2_t38.mjs';
import { HY_C2_T39 } from './vocab_data/hy_c2_t39.mjs';
import { HY_C2_T40 } from './vocab_data/hy_c2_t40.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/hy');
const PRIOR_FILES = [
  path.join(OUT_DIR, 'a1.json'),
  path.join(OUT_DIR, 'a2.json'),
  path.join(OUT_DIR, 'b1.json'),
  path.join(OUT_DIR, 'b2.json'),
  path.join(OUT_DIR, 'c1.json'),
];
const OUT_FILE = path.join(OUT_DIR, 'c2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/hy');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c2.json');
const MANIFEST_BIN = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin');
const MANIFEST_BIN_JSON = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

const TOPIC_BLOCKS = [
  HY_C2_T01,
  HY_C2_T02,
  HY_C2_T03,
  HY_C2_T04,
  HY_C2_T05,
  HY_C2_T06,
  HY_C2_T07,
  HY_C2_T08,
  HY_C2_T09,
  HY_C2_T10,
  HY_C2_T11,
  HY_C2_T12,
  HY_C2_T13,
  HY_C2_T14,
  HY_C2_T15,
  HY_C2_T16,
  HY_C2_T17,
  HY_C2_T18,
  HY_C2_T19,
  HY_C2_T20,
  HY_C2_T21,
  HY_C2_T22,
  HY_C2_T23,
  HY_C2_T24,
  HY_C2_T25,
  HY_C2_T26,
  HY_C2_T27,
  HY_C2_T28,
  HY_C2_T29,
  HY_C2_T30,
  HY_C2_T31,
  HY_C2_T32,
  HY_C2_T33,
  HY_C2_T34,
  HY_C2_T35,
  HY_C2_T36,
  HY_C2_T37,
  HY_C2_T38,
  HY_C2_T39,
  HY_C2_T40,
];

const PER_TOPIC = 100;
const EXPECTED_TOPICS = 40;

function decodeStandardMessageCodec(buf) {
  let off = 0;
  function readSize() {
    const v = buf[off++];
    if (v < 254) return v;
    if (v === 254) {
      const r = buf.readUInt16LE(off);
      off += 2;
      return r;
    }
    const r = buf.readUInt32LE(off);
    off += 4;
    return r;
  }
  function readValue() {
    const tag = buf[off++];
    if (tag === 0) return null;
    if (tag === 1) return true;
    if (tag === 2) return false;
    if (tag === 3) {
      const v = buf.readInt32LE(off);
      off += 4;
      return v;
    }
    if (tag === 6) {
      off = (off + 7) & ~7;
      const v = buf.readDoubleLE(off);
      off += 8;
      return v;
    }
    if (tag === 7) {
      const n = readSize();
      const s = buf.subarray(off, off + n).toString('utf8');
      off += n;
      return s;
    }
    if (tag === 12) {
      const n = readSize();
      const arr = [];
      for (let i = 0; i < n; i++) arr.push(readValue());
      return arr;
    }
    if (tag === 13) {
      const n = readSize();
      const obj = {};
      for (let i = 0; i < n; i++) {
        const k = readValue();
        obj[k] = readValue();
      }
      return obj;
    }
    throw new Error(`Unsupported StandardMessageCodec tag ${tag} at offset ${off - 1}`);
  }
  const value = readValue();
  if (off !== buf.length) {
    throw new Error(`Trailing bytes in AssetManifest.bin: read ${off} of ${buf.length}`);
  }
  return value;
}

function encodeStandardMessageCodec(value) {
  const chunks = [];
  let totalLen = 0;
  function push(buf) {
    chunks.push(buf);
    totalLen += buf.length;
  }
  function writeByte(b) {
    push(Buffer.from([b]));
  }
  function writeSize(n) {
    if (n < 254) {
      writeByte(n);
    } else if (n <= 0xffff) {
      const b = Buffer.allocUnsafe(3);
      b[0] = 254;
      b.writeUInt16LE(n, 1);
      push(b);
    } else {
      const b = Buffer.allocUnsafe(5);
      b[0] = 255;
      b.writeUInt32LE(n, 1);
      push(b);
    }
  }
  function writeValue(v) {
    if (v === null || v === undefined) {
      writeByte(0);
    } else if (v === true) {
      writeByte(1);
    } else if (v === false) {
      writeByte(2);
    } else if (typeof v === 'number') {
      if (Number.isInteger(v) && v >= -2147483648 && v <= 2147483647) {
        const b = Buffer.allocUnsafe(5);
        b[0] = 3;
        b.writeInt32LE(v, 1);
        push(b);
      } else {
        writeByte(6);
        const pad = (8 - (totalLen % 8)) % 8;
        if (pad > 0) push(Buffer.alloc(pad));
        const b = Buffer.allocUnsafe(8);
        b.writeDoubleLE(v, 0);
        push(b);
      }
    } else if (typeof v === 'string') {
      const strBuf = Buffer.from(v, 'utf8');
      writeByte(7);
      writeSize(strBuf.length);
      push(strBuf);
    } else if (Array.isArray(v)) {
      writeByte(12);
      writeSize(v.length);
      for (const item of v) writeValue(item);
    } else if (typeof v === 'object') {
      const entries = Object.entries(v);
      writeByte(13);
      writeSize(entries.length);
      for (const [k, val] of entries) {
        writeValue(k);
        writeValue(val);
      }
    } else {
      throw new Error(`Unsupported value type: ${typeof v}`);
    }
  }
  writeValue(value);
  return Buffer.concat(chunks, totalLen);
}

function syncAssetManifest(assetKey, afterKey) {
  if (!fs.existsSync(MANIFEST_BIN)) return;
  const origBuf = fs.readFileSync(MANIFEST_BIN);
  const manifest = decodeStandardMessageCodec(origBuf);
  if (!manifest[assetKey]) {
    const ordered = {};
    let inserted = false;
    for (const [k, v] of Object.entries(manifest)) {
      ordered[k] = v;
      if (k === afterKey) {
        ordered[assetKey] = [{ asset: assetKey }];
        inserted = true;
      }
    }
    if (!inserted) {
      ordered[assetKey] = [{ asset: assetKey }];
    }
    const nextBuf = encodeStandardMessageCodec(ordered);
    const verify = decodeStandardMessageCodec(nextBuf);
    if (!verify[assetKey] || verify[assetKey][0]?.asset !== assetKey) {
      throw new Error('AssetManifest round-trip verification failed');
    }
    fs.writeFileSync(MANIFEST_BIN, nextBuf);
    fs.writeFileSync(MANIFEST_BIN_JSON, JSON.stringify(nextBuf.toString('base64')), 'utf8');
    console.log(`Registered ${assetKey} in AssetManifest.bin and AssetManifest.bin.json`);
  }
}

function build() {
  const seenExact = new Set();
  const seenNorm = new Set();
  let priorCount = 0;
  for (const pf of PRIOR_FILES) {
    if (!fs.existsSync(pf)) {
      throw new Error(`Missing prior shard: ${pf}`);
    }
    const shard = JSON.parse(fs.readFileSync(pf, 'utf8'));
    priorCount += shard.entries.length;
    for (const e of shard.entries) {
      seenExact.add(e.w);
      seenNorm.add(normalizeArmenianKey(e.w));
    }
  }

  const topicOrder = TOPIC_BLOCKS.map((b) => b.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validArmenianRe = /^[\u0531-\u0556\u0561-\u0587\s։՞՜՛՝֊«»—–,.\-]+$/;
  const armenianLetterRe = /[\u0531-\u0556\u0561-\u0587]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const persianDigitRe = /[\u0660-\u0669\u06F0-\u06F9]/;
  const hanziRe = /[\u4E00-\u9FFF]/;
  const cyrillicRe = /[\u0400-\u04FF]/;
  const nonPersianCharRe = /[\u0643\u064A\u06C1\u06C0\u06D2\u06BE]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const block of TOPIC_BLOCKS) {
    const t = block.topic;
    const bucket = byTopic.get(t);

    for (const row of block.entries) {
      const [rawW, p, m, ex, exFa, customPron] = row;
      const w = String(rawW || '').trim();
      const normKey = normalizeArmenianKey(w);

      if (
        !validArmenianRe.test(w) ||
        !armenianLetterRe.test(w) ||
        !validArmenianRe.test(ex) ||
        !armenianLetterRe.test(ex) ||
        latinOrDigitRe.test(w) ||
        latinOrDigitRe.test(ex) ||
        cyrillicRe.test(w) ||
        cyrillicRe.test(ex)
      ) {
        issues.push(`Invalid Armenian script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }

      if (seenExact.has(w) || seenNorm.has(normKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= PER_TOPIC) continue;

      seenExact.add(w);
      seenNorm.add(normKey);

      const pr = customPron ? String(customPron).trim() : armenianToPersianPron(w);

      if (
        !pr ||
        latinOrDigitRe.test(pr) ||
        persianDigitRe.test(pr) ||
        armenianLetterRe.test(pr) ||
        hanziRe.test(pr) ||
        cyrillicRe.test(pr) ||
        nonPersianCharRe.test(pr) ||
        leadingDiacRe.test(pr) ||
        stackedDiacRe.test(pr)
      ) {
        issues.push(`Invalid Persian pron for "${w}" (${t}): "${pr}"`);
      }

      if (!p || !m || !ex || !exFa) {
        issues.push(`Missing field for "${w}" (${t})`);
      }

      for (const field of [p, m, exFa, t]) {
        if (
          latinOrDigitRe.test(field) ||
          persianDigitRe.test(field) ||
          armenianLetterRe.test(field) ||
          hanziRe.test(field) ||
          cyrillicRe.test(field) ||
          nonPersianCharRe.test(field)
        ) {
          issues.push(`Leak in Persian text for "${w}" (${t}): field="${field}"`);
        }
      }

      bucket.push({ w, p, t, m, pr, ex, exFa });
    }
  }

  if (issues.length > 0) {
    console.error(`FOUND ${issues.length} VALIDATION ISSUES:`);
    for (const err of issues.slice(0, 80)) console.error('  -', err);
  }

  const deficits = [];
  let totalAccepted = 0;
  for (let i = 0; i < topicOrder.length; i++) {
    const t = topicOrder[i];
    const count = byTopic.get(t).length;
    totalAccepted += count;
    if (count < PER_TOPIC) {
      deficits.push(`T${String(i + 1).padStart(2, '0')} ${t}: ${count}/${PER_TOPIC} (need ${PER_TOPIC - count})`);
    }
  }

  if (issues.length > 0 || topicOrder.length !== EXPECTED_TOPICS || deficits.length > 0) {
    console.error(`TOTAL ACCEPTED=${totalAccepted}/${PER_TOPIC * EXPECTED_TOPICS} | TOPIC COUNT=${topicOrder.length} (expected ${EXPECTED_TOPICS})`);
    if (deficits.length > 0) {
      console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    }
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `hy_c2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'hy',
    level: 'c2',
    standard: 'YSU CEFR · C2',
    totalWords: entries.length,
    cumulativeWords: priorCount + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  syncAssetManifest('assets/vocab/hy/c2.json', 'assets/vocab/hy/c1.json');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique HY C2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Sample pronunciations:', entries.slice(0, 10).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
