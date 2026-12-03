#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { normalizeRussianKey, russianToPersianPron } from './ru_pron.mjs';

import { RU_C2_T01A } from './vocab_data/ru_c2_t01a.mjs';
import { RU_C2_T01B } from './vocab_data/ru_c2_t01b.mjs';
import { RU_C2_T02A } from './vocab_data/ru_c2_t02a.mjs';
import { RU_C2_T02B } from './vocab_data/ru_c2_t02b.mjs';
import { RU_C2_T03A } from './vocab_data/ru_c2_t03a.mjs';
import { RU_C2_T03B } from './vocab_data/ru_c2_t03b.mjs';
import { RU_C2_T04A } from './vocab_data/ru_c2_t04a.mjs';
import { RU_C2_T04B } from './vocab_data/ru_c2_t04b.mjs';
import { RU_C2_T05A } from './vocab_data/ru_c2_t05a.mjs';
import { RU_C2_T05B } from './vocab_data/ru_c2_t05b.mjs';
import { RU_C2_T06A } from './vocab_data/ru_c2_t06a.mjs';
import { RU_C2_T06B } from './vocab_data/ru_c2_t06b.mjs';
import { RU_C2_T07A } from './vocab_data/ru_c2_t07a.mjs';
import { RU_C2_T07B } from './vocab_data/ru_c2_t07b.mjs';
import { RU_C2_T08A } from './vocab_data/ru_c2_t08a.mjs';
import { RU_C2_T08B } from './vocab_data/ru_c2_t08b.mjs';
import { RU_C2_T09A } from './vocab_data/ru_c2_t09a.mjs';
import { RU_C2_T09B } from './vocab_data/ru_c2_t09b.mjs';
import { RU_C2_T10A } from './vocab_data/ru_c2_t10a.mjs';
import { RU_C2_T10B } from './vocab_data/ru_c2_t10b.mjs';
import { RU_C2_T11A } from './vocab_data/ru_c2_t11a.mjs';
import { RU_C2_T11B } from './vocab_data/ru_c2_t11b.mjs';
import { RU_C2_T12A } from './vocab_data/ru_c2_t12a.mjs';
import { RU_C2_T12B } from './vocab_data/ru_c2_t12b.mjs';
import { RU_C2_T13A } from './vocab_data/ru_c2_t13a.mjs';
import { RU_C2_T13B } from './vocab_data/ru_c2_t13b.mjs';
import { RU_C2_T14A } from './vocab_data/ru_c2_t14a.mjs';
import { RU_C2_T14B } from './vocab_data/ru_c2_t14b.mjs';
import { RU_C2_T15A } from './vocab_data/ru_c2_t15a.mjs';
import { RU_C2_T15B } from './vocab_data/ru_c2_t15b.mjs';
import { RU_C2_T16A } from './vocab_data/ru_c2_t16a.mjs';
import { RU_C2_T16B } from './vocab_data/ru_c2_t16b.mjs';
import { RU_C2_T17A } from './vocab_data/ru_c2_t17a.mjs';
import { RU_C2_T17B } from './vocab_data/ru_c2_t17b.mjs';
import { RU_C2_T18A } from './vocab_data/ru_c2_t18a.mjs';
import { RU_C2_T18B } from './vocab_data/ru_c2_t18b.mjs';
import { RU_C2_T19A } from './vocab_data/ru_c2_t19a.mjs';
import { RU_C2_T19B } from './vocab_data/ru_c2_t19b.mjs';
import { RU_C2_T20A } from './vocab_data/ru_c2_t20a.mjs';
import { RU_C2_T20B } from './vocab_data/ru_c2_t20b.mjs';
import { RU_C2_T21A } from './vocab_data/ru_c2_t21a.mjs';
import { RU_C2_T21B } from './vocab_data/ru_c2_t21b.mjs';
import { RU_C2_T22A } from './vocab_data/ru_c2_t22a.mjs';
import { RU_C2_T22B } from './vocab_data/ru_c2_t22b.mjs';
import { RU_C2_T23A } from './vocab_data/ru_c2_t23a.mjs';
import { RU_C2_T23B } from './vocab_data/ru_c2_t23b.mjs';
import { RU_C2_T24A } from './vocab_data/ru_c2_t24a.mjs';
import { RU_C2_T24B } from './vocab_data/ru_c2_t24b.mjs';
import { RU_C2_T25A } from './vocab_data/ru_c2_t25a.mjs';
import { RU_C2_T25B } from './vocab_data/ru_c2_t25b.mjs';
import { RU_C2_T26A } from './vocab_data/ru_c2_t26a.mjs';
import { RU_C2_T26B } from './vocab_data/ru_c2_t26b.mjs';
import { RU_C2_T27A } from './vocab_data/ru_c2_t27a.mjs';
import { RU_C2_T27B } from './vocab_data/ru_c2_t27b.mjs';
import { RU_C2_T28A } from './vocab_data/ru_c2_t28a.mjs';
import { RU_C2_T28B } from './vocab_data/ru_c2_t28b.mjs';
import { RU_C2_T29A } from './vocab_data/ru_c2_t29a.mjs';
import { RU_C2_T29B } from './vocab_data/ru_c2_t29b.mjs';
import { RU_C2_T30A } from './vocab_data/ru_c2_t30a.mjs';
import { RU_C2_T30B } from './vocab_data/ru_c2_t30b.mjs';
import { RU_C2_T31A } from './vocab_data/ru_c2_t31a.mjs';
import { RU_C2_T31B } from './vocab_data/ru_c2_t31b.mjs';
import { RU_C2_T32A } from './vocab_data/ru_c2_t32a.mjs';
import { RU_C2_T32B } from './vocab_data/ru_c2_t32b.mjs';
import { RU_C2_T33A } from './vocab_data/ru_c2_t33a.mjs';
import { RU_C2_T33B } from './vocab_data/ru_c2_t33b.mjs';
import { RU_C2_T34A } from './vocab_data/ru_c2_t34a.mjs';
import { RU_C2_T34B } from './vocab_data/ru_c2_t34b.mjs';
import { RU_C2_T35A } from './vocab_data/ru_c2_t35a.mjs';
import { RU_C2_T35B } from './vocab_data/ru_c2_t35b.mjs';
import { RU_C2_T36A } from './vocab_data/ru_c2_t36a.mjs';
import { RU_C2_T36B } from './vocab_data/ru_c2_t36b.mjs';
import { RU_C2_T37A } from './vocab_data/ru_c2_t37a.mjs';
import { RU_C2_T37B } from './vocab_data/ru_c2_t37b.mjs';
import { RU_C2_T38A } from './vocab_data/ru_c2_t38a.mjs';
import { RU_C2_T38B } from './vocab_data/ru_c2_t38b.mjs';
import { RU_C2_T39A } from './vocab_data/ru_c2_t39a.mjs';
import { RU_C2_T39B } from './vocab_data/ru_c2_t39b.mjs';
import { RU_C2_T40A } from './vocab_data/ru_c2_t40a.mjs';
import { RU_C2_T40B } from './vocab_data/ru_c2_t40b.mjs';

import { RU_C2_TOPUP_01 } from './vocab_data/ru_c2_topup_01.mjs';
import { RU_C2_TOPUP_02 } from './vocab_data/ru_c2_topup_02.mjs';
import { RU_C2_TOPUP_03 } from './vocab_data/ru_c2_topup_03.mjs';
import { RU_C2_TOPUP_04 } from './vocab_data/ru_c2_topup_04.mjs';
import { RU_C2_TOPUP_05 } from './vocab_data/ru_c2_topup_05.mjs';
import { RU_C2_TOPUP_06 } from './vocab_data/ru_c2_topup_06.mjs';
import { RU_C2_TOPUP_07 } from './vocab_data/ru_c2_topup_07.mjs';
import { RU_C2_TOPUP_08 } from './vocab_data/ru_c2_topup_08.mjs';
import { RU_C2_TOPUP_09 } from './vocab_data/ru_c2_topup_09.mjs';
import { RU_C2_TOPUP_10 } from './vocab_data/ru_c2_topup_10.mjs';

const TOPUPS_BY_TOPIC = new Map();
for (const group of [
  RU_C2_TOPUP_01,
  RU_C2_TOPUP_02,
  RU_C2_TOPUP_03,
  RU_C2_TOPUP_04,
  RU_C2_TOPUP_05,
  RU_C2_TOPUP_06,
  RU_C2_TOPUP_07,
  RU_C2_TOPUP_08,
  RU_C2_TOPUP_09,
  RU_C2_TOPUP_10,
]) {
  for (const blk of group) {
    const prev = TOPUPS_BY_TOPIC.get(blk.topic) || [];
    TOPUPS_BY_TOPIC.set(blk.topic, [...prev, ...blk.entries]);
  }
}

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/ru');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json', 'b2.json', 'c1.json'].map((f) => path.join(OUT_DIR, f));
const OUT_FILE = path.join(OUT_DIR, 'c2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c2.json');
const MANIFEST_BIN = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin');
const MANIFEST_BIN_JSON = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

function mergeTopic(a, b) {
  if (a.topic !== b.topic) {
    throw new Error(`Topic mismatch: "${a.topic}" !== "${b.topic}"`);
  }
  const extra = TOPUPS_BY_TOPIC.get(a.topic) || [];
  return {
    topic: a.topic,
    entries: [...a.entries, ...b.entries, ...extra],
  };
}

const TOPIC_BLOCKS = [
  mergeTopic(RU_C2_T01A, RU_C2_T01B),
  mergeTopic(RU_C2_T02A, RU_C2_T02B),
  mergeTopic(RU_C2_T03A, RU_C2_T03B),
  mergeTopic(RU_C2_T04A, RU_C2_T04B),
  mergeTopic(RU_C2_T05A, RU_C2_T05B),
  mergeTopic(RU_C2_T06A, RU_C2_T06B),
  mergeTopic(RU_C2_T07A, RU_C2_T07B),
  mergeTopic(RU_C2_T08A, RU_C2_T08B),
  mergeTopic(RU_C2_T09A, RU_C2_T09B),
  mergeTopic(RU_C2_T10A, RU_C2_T10B),
  mergeTopic(RU_C2_T11A, RU_C2_T11B),
  mergeTopic(RU_C2_T12A, RU_C2_T12B),
  mergeTopic(RU_C2_T13A, RU_C2_T13B),
  mergeTopic(RU_C2_T14A, RU_C2_T14B),
  mergeTopic(RU_C2_T15A, RU_C2_T15B),
  mergeTopic(RU_C2_T16A, RU_C2_T16B),
  mergeTopic(RU_C2_T17A, RU_C2_T17B),
  mergeTopic(RU_C2_T18A, RU_C2_T18B),
  mergeTopic(RU_C2_T19A, RU_C2_T19B),
  mergeTopic(RU_C2_T20A, RU_C2_T20B),
  mergeTopic(RU_C2_T21A, RU_C2_T21B),
  mergeTopic(RU_C2_T22A, RU_C2_T22B),
  mergeTopic(RU_C2_T23A, RU_C2_T23B),
  mergeTopic(RU_C2_T24A, RU_C2_T24B),
  mergeTopic(RU_C2_T25A, RU_C2_T25B),
  mergeTopic(RU_C2_T26A, RU_C2_T26B),
  mergeTopic(RU_C2_T27A, RU_C2_T27B),
  mergeTopic(RU_C2_T28A, RU_C2_T28B),
  mergeTopic(RU_C2_T29A, RU_C2_T29B),
  mergeTopic(RU_C2_T30A, RU_C2_T30B),
  mergeTopic(RU_C2_T31A, RU_C2_T31B),
  mergeTopic(RU_C2_T32A, RU_C2_T32B),
  mergeTopic(RU_C2_T33A, RU_C2_T33B),
  mergeTopic(RU_C2_T34A, RU_C2_T34B),
  mergeTopic(RU_C2_T35A, RU_C2_T35B),
  mergeTopic(RU_C2_T36A, RU_C2_T36B),
  mergeTopic(RU_C2_T37A, RU_C2_T37B),
  mergeTopic(RU_C2_T38A, RU_C2_T38B),
  mergeTopic(RU_C2_T39A, RU_C2_T39B),
  mergeTopic(RU_C2_T40A, RU_C2_T40B),
];

const PER_TOPIC = 200;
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

function syncAssetManifest(assetKey) {
  if (!fs.existsSync(MANIFEST_BIN)) return;
  const origBuf = fs.readFileSync(MANIFEST_BIN);
  const manifest = decodeStandardMessageCodec(origBuf);
  if (!manifest[assetKey]) {
    const ordered = {};
    let inserted = false;
    for (const [k, v] of Object.entries(manifest)) {
      ordered[k] = v;
      if (k === 'assets/vocab/ru/c1.json') {
        ordered[assetKey] = [{ asset: assetKey }];
        inserted = true;
      }
    }
    if (!inserted) {
      ordered[assetKey] = [{ asset: assetKey }];
    }
    const nextBuf = encodeStandardMessageCodec(ordered);
    // Round-trip sanity check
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
  const priorEntries = PRIOR_FILES.flatMap((f) => JSON.parse(fs.readFileSync(f, 'utf8')).entries);
  const seenExact = new Set(priorEntries.map((e) => e.w));
  const seenNorm = new Set(priorEntries.map((e) => normalizeRussianKey(e.w)));

  const topicOrder = TOPIC_BLOCKS.map((b) => b.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validRussianRe = /^[\u0400-\u04FF\s\-.,!?;:«»"()—–]+$/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const persianDigitRe = /[\u0660-\u0669\u06F0-\u06F9]/;
  const cyrillicRe = /[\u0400-\u04FF]/;
  const nonPersianCharRe = /[\u0643\u064A\u06C1\u06C0\u06D2\u06BE]/;
  const combiningStressRe = /\u0301/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedDup = {};

  for (const block of TOPIC_BLOCKS) {
    const t = block.topic;
    const bucket = byTopic.get(t);

    for (const row of block.entries) {
      const [rawW, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const normKey = normalizeRussianKey(w);

      if (
        !validRussianRe.test(w) ||
        !cyrillicRe.test(w) ||
        !validRussianRe.test(ex) ||
        latinOrDigitRe.test(w) ||
        latinOrDigitRe.test(ex) ||
        combiningStressRe.test(w) ||
        combiningStressRe.test(ex)
      ) {
        issues.push(`Invalid Russian script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }
      if (seenExact.has(w) || seenNorm.has(normKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= PER_TOPIC) continue;

      seenExact.add(w);
      seenNorm.add(normKey);

      const pr = russianToPersianPron(w);
      if (
        !pr ||
        latinOrDigitRe.test(pr) ||
        persianDigitRe.test(pr) ||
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
      if (
        latinOrDigitRe.test(m) ||
        latinOrDigitRe.test(exFa) ||
        latinOrDigitRe.test(p) ||
        latinOrDigitRe.test(t) ||
        persianDigitRe.test(m) ||
        persianDigitRe.test(exFa) ||
        persianDigitRe.test(p) ||
        persianDigitRe.test(t) ||
        cyrillicRe.test(m) ||
        cyrillicRe.test(exFa) ||
        nonPersianCharRe.test(p) ||
        nonPersianCharRe.test(m) ||
        nonPersianCharRe.test(exFa) ||
        nonPersianCharRe.test(t)
      ) {
        issues.push(`Leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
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
    console.error('TOPIC DEFICITS:\n' + deficits.map((d) => '  ' + d).join('\n'));
    console.error('Skipped duplicates:', JSON.stringify(skippedDup));
    process.exit(1);
  }

  const entries = [];
  for (const t of topicOrder) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `ru_c2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'ru',
    level: 'c2',
    standard: 'ТРКИ-IV · CEFR C2',
    totalWords: entries.length,
    cumulativeWords: priorEntries.length + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  syncAssetManifest('assets/vocab/ru/c2.json');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique RU C2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Sample pronunciations:', entries.slice(0, 10).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
