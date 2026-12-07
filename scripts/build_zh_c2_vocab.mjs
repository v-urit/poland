#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { normalizeChineseKey, pinyinToPersianPron } from './zh_pron.mjs';

import { ZH_C2_T01A } from './vocab_data/zh_c2_t01a.mjs';
import { ZH_C2_T01B } from './vocab_data/zh_c2_t01b.mjs';
import { ZH_C2_T02A } from './vocab_data/zh_c2_t02a.mjs';
import { ZH_C2_T02B } from './vocab_data/zh_c2_t02b.mjs';
import { ZH_C2_T03A } from './vocab_data/zh_c2_t03a.mjs';
import { ZH_C2_T03B } from './vocab_data/zh_c2_t03b.mjs';
import { ZH_C2_T04A } from './vocab_data/zh_c2_t04a.mjs';
import { ZH_C2_T04B } from './vocab_data/zh_c2_t04b.mjs';
import { ZH_C2_T05A } from './vocab_data/zh_c2_t05a.mjs';
import { ZH_C2_T05B } from './vocab_data/zh_c2_t05b.mjs';
import { ZH_C2_T06A } from './vocab_data/zh_c2_t06a.mjs';
import { ZH_C2_T06B } from './vocab_data/zh_c2_t06b.mjs';
import { ZH_C2_T07A } from './vocab_data/zh_c2_t07a.mjs';
import { ZH_C2_T07B } from './vocab_data/zh_c2_t07b.mjs';
import { ZH_C2_T08A } from './vocab_data/zh_c2_t08a.mjs';
import { ZH_C2_T08B } from './vocab_data/zh_c2_t08b.mjs';
import { ZH_C2_T09A } from './vocab_data/zh_c2_t09a.mjs';
import { ZH_C2_T09B } from './vocab_data/zh_c2_t09b.mjs';
import { ZH_C2_T10A } from './vocab_data/zh_c2_t10a.mjs';
import { ZH_C2_T10B } from './vocab_data/zh_c2_t10b.mjs';
import { ZH_C2_T11A } from './vocab_data/zh_c2_t11a.mjs';
import { ZH_C2_T11B } from './vocab_data/zh_c2_t11b.mjs';
import { ZH_C2_T12A } from './vocab_data/zh_c2_t12a.mjs';
import { ZH_C2_T12B } from './vocab_data/zh_c2_t12b.mjs';
import { ZH_C2_T13A } from './vocab_data/zh_c2_t13a.mjs';
import { ZH_C2_T13B } from './vocab_data/zh_c2_t13b.mjs';
import { ZH_C2_T14A } from './vocab_data/zh_c2_t14a.mjs';
import { ZH_C2_T14B } from './vocab_data/zh_c2_t14b.mjs';
import { ZH_C2_T15A } from './vocab_data/zh_c2_t15a.mjs';
import { ZH_C2_T15B } from './vocab_data/zh_c2_t15b.mjs';
import { ZH_C2_T16A } from './vocab_data/zh_c2_t16a.mjs';
import { ZH_C2_T16B } from './vocab_data/zh_c2_t16b.mjs';
import { ZH_C2_T17A } from './vocab_data/zh_c2_t17a.mjs';
import { ZH_C2_T17B } from './vocab_data/zh_c2_t17b.mjs';
import { ZH_C2_T18A } from './vocab_data/zh_c2_t18a.mjs';
import { ZH_C2_T18B } from './vocab_data/zh_c2_t18b.mjs';
import { ZH_C2_T19A } from './vocab_data/zh_c2_t19a.mjs';
import { ZH_C2_T19B } from './vocab_data/zh_c2_t19b.mjs';
import { ZH_C2_T20A } from './vocab_data/zh_c2_t20a.mjs';
import { ZH_C2_T20B } from './vocab_data/zh_c2_t20b.mjs';
import { ZH_C2_T21A } from './vocab_data/zh_c2_t21a.mjs';
import { ZH_C2_T21B } from './vocab_data/zh_c2_t21b.mjs';
import { ZH_C2_T22A } from './vocab_data/zh_c2_t22a.mjs';
import { ZH_C2_T22B } from './vocab_data/zh_c2_t22b.mjs';
import { ZH_C2_T23A } from './vocab_data/zh_c2_t23a.mjs';
import { ZH_C2_T23B } from './vocab_data/zh_c2_t23b.mjs';
import { ZH_C2_T24A } from './vocab_data/zh_c2_t24a.mjs';
import { ZH_C2_T24B } from './vocab_data/zh_c2_t24b.mjs';
import { ZH_C2_T25A } from './vocab_data/zh_c2_t25a.mjs';
import { ZH_C2_T25B } from './vocab_data/zh_c2_t25b.mjs';
import { ZH_C2_T26A } from './vocab_data/zh_c2_t26a.mjs';
import { ZH_C2_T26B } from './vocab_data/zh_c2_t26b.mjs';
import { ZH_C2_T27A } from './vocab_data/zh_c2_t27a.mjs';
import { ZH_C2_T27B } from './vocab_data/zh_c2_t27b.mjs';
import { ZH_C2_T28A } from './vocab_data/zh_c2_t28a.mjs';
import { ZH_C2_T28B } from './vocab_data/zh_c2_t28b.mjs';

const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/zh');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json', 'b2.json', 'c1.json'].map((f) => path.join(OUT_DIR, f));
const OUT_FILE = path.join(OUT_DIR, 'c2.json');
const WEB_DIST_OUT_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/zh');
const WEB_DIST_OUT_FILE = path.join(WEB_DIST_OUT_DIR, 'c2.json');
const MANIFEST_BIN = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin');
const MANIFEST_BIN_JSON = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

function mergeTopicPair(a, b) {
  if (a.topic !== b.topic) {
    throw new Error(`Topic title mismatch between paired modules: "${a.topic}" vs "${b.topic}"`);
  }
  return {
    topic: a.topic,
    entries: [...a.entries, ...b.entries],
  };
}

const TOPIC_BLOCKS = [
  mergeTopicPair(ZH_C2_T01A, ZH_C2_T01B),
  mergeTopicPair(ZH_C2_T02A, ZH_C2_T02B),
  mergeTopicPair(ZH_C2_T03A, ZH_C2_T03B),
  mergeTopicPair(ZH_C2_T04A, ZH_C2_T04B),
  mergeTopicPair(ZH_C2_T05A, ZH_C2_T05B),
  mergeTopicPair(ZH_C2_T06A, ZH_C2_T06B),
  mergeTopicPair(ZH_C2_T07A, ZH_C2_T07B),
  mergeTopicPair(ZH_C2_T08A, ZH_C2_T08B),
  mergeTopicPair(ZH_C2_T09A, ZH_C2_T09B),
  mergeTopicPair(ZH_C2_T10A, ZH_C2_T10B),
  mergeTopicPair(ZH_C2_T11A, ZH_C2_T11B),
  mergeTopicPair(ZH_C2_T12A, ZH_C2_T12B),
  mergeTopicPair(ZH_C2_T13A, ZH_C2_T13B),
  mergeTopicPair(ZH_C2_T14A, ZH_C2_T14B),
  mergeTopicPair(ZH_C2_T15A, ZH_C2_T15B),
  mergeTopicPair(ZH_C2_T16A, ZH_C2_T16B),
  mergeTopicPair(ZH_C2_T17A, ZH_C2_T17B),
  mergeTopicPair(ZH_C2_T18A, ZH_C2_T18B),
  mergeTopicPair(ZH_C2_T19A, ZH_C2_T19B),
  mergeTopicPair(ZH_C2_T20A, ZH_C2_T20B),
  mergeTopicPair(ZH_C2_T21A, ZH_C2_T21B),
  mergeTopicPair(ZH_C2_T22A, ZH_C2_T22B),
  mergeTopicPair(ZH_C2_T23A, ZH_C2_T23B),
  mergeTopicPair(ZH_C2_T24A, ZH_C2_T24B),
  mergeTopicPair(ZH_C2_T25A, ZH_C2_T25B),
  mergeTopicPair(ZH_C2_T26A, ZH_C2_T26B),
  mergeTopicPair(ZH_C2_T27A, ZH_C2_T27B),
  mergeTopicPair(ZH_C2_T28A, ZH_C2_T28B),
];

const PER_TOPIC = 200;
const EXPECTED_TOPICS = 28;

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
  const priorEntries = PRIOR_FILES.flatMap((f) => JSON.parse(fs.readFileSync(f, 'utf8')).entries);
  const seenExact = new Set(priorEntries.map((e) => e.w));
  const seenNorm = new Set(priorEntries.map((e) => normalizeChineseKey(e.w)));

  const topicOrder = TOPIC_BLOCKS.map((b) => b.topic);
  const byTopic = new Map(topicOrder.map((t) => [t, []]));

  const validChineseRe = /^[\u4E00-\u9FFF\s，。？！、；：「」『』（）《》—…·]+$/;
  const hanziRe = /[\u4E00-\u9FFF]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const persianDigitRe = /[\u0660-\u0669\u06F0-\u06F9]/;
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
      const [rawW, rawPinyin, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const pinyin = String(rawPinyin || '').trim();
      const normKey = normalizeChineseKey(w);

      if (
        !validChineseRe.test(w) ||
        !hanziRe.test(w) ||
        !validChineseRe.test(ex) ||
        !hanziRe.test(ex) ||
        latinOrDigitRe.test(w) ||
        latinOrDigitRe.test(ex) ||
        cyrillicRe.test(w) ||
        cyrillicRe.test(ex)
      ) {
        issues.push(`Invalid Chinese script: w="${w}" ex="${ex}" (${t})`);
        continue;
      }

      if (seenExact.has(w) || seenNorm.has(normKey)) {
        skippedDup[t] = (skippedDup[t] || 0) + 1;
        continue;
      }
      if (bucket.length >= PER_TOPIC) continue;

      seenExact.add(w);
      seenNorm.add(normKey);

      let pr = '';
      try {
        pr = pinyinToPersianPron(pinyin, w);
      } catch (err) {
        issues.push(`Pinyin conversion error for "${w}" (${pinyin}): ${err.message}`);
        continue;
      }

      if (
        !pr ||
        latinOrDigitRe.test(pr) ||
        persianDigitRe.test(pr) ||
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

      if (
        latinOrDigitRe.test(m) ||
        latinOrDigitRe.test(exFa) ||
        latinOrDigitRe.test(p) ||
        latinOrDigitRe.test(t) ||
        persianDigitRe.test(m) ||
        persianDigitRe.test(exFa) ||
        persianDigitRe.test(p) ||
        persianDigitRe.test(t) ||
        hanziRe.test(m) ||
        hanziRe.test(exFa) ||
        hanziRe.test(p) ||
        hanziRe.test(t) ||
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
        id: `zh_c2_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'zh',
    level: 'c2',
    standard: 'HSK 3.0 · سطوح ۷–۹ (C2)',
    totalWords: entries.length,
    cumulativeWords: priorEntries.length + entries.length,
    topics: topicOrder,
    entries,
  };
  const serialized = JSON.stringify(payload);
  fs.writeFileSync(OUT_FILE, serialized, 'utf8');

  fs.mkdirSync(WEB_DIST_OUT_DIR, { recursive: true });
  fs.writeFileSync(WEB_DIST_OUT_FILE, serialized, 'utf8');

  syncAssetManifest('assets/vocab/zh/c2.json', 'assets/vocab/zh/c1.json');

  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique ZH C2 words across ${topicOrder.length} topics (cumulative ${payload.cumulativeWords})`,
  );
  console.log(`Synced ${WEB_DIST_OUT_FILE}`);
  console.log('Sample pronunciations:', entries.slice(0, 10).map((e) => `${e.w} => ${e.pr}`).join(' | '));
}

if (import.meta.url === `file://${process.argv[1]}`) {
  build();
}
