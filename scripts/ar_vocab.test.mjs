import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { arabicToPersianPron, stripArabicHarakat } from './ar_pron.mjs';

const ROOT = process.cwd();
const A1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ar/a1.json');
const A1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar/a1.json');
const A2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ar/a2.json');
const A2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar/a2.json');
const B1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ar/b1.json');
const B1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar/b1.json');
const B2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ar/b2.json');
const B2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar/b2.json');
const C1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ar/c1.json');
const C1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar/c1.json');
const C2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ar/c2.json');
const C2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ar/c2.json');
const MANIFEST_BIN_JSON = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
const persianOnlyInArabicRe = /[پچژگک\u06CC]/;
const arabicOnlyInPersianRe = /[كي]/;
const tatweelRe = /\u0640/;
const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

function assertArabicShard(shard, distRaw, raw, expected) {
  assert.equal(raw, distRaw, `AR ${expected.level} web_dist mismatch`);
  assert.equal(shard.courseId, 'ar');
  assert.equal(shard.level, expected.level);
  assert.equal(shard.standard, expected.standard);
  assert.equal(shard.totalWords, expected.totalWords);
  assert.equal(shard.cumulativeWords, expected.cumulativeWords);
  assert.equal(shard.topics.length, expected.topicCount);
  assert.equal(shard.entries.length, expected.totalWords);

  const topicCounts = new Map();
  for (let i = 0; i < shard.entries.length; i++) {
    const e = shard.entries[i];
    assert.equal(e.id, `ar_${expected.level}_${String(i + 1).padStart(4, '0')}`);
    assert.ok(!persianOnlyInArabicRe.test(e.w), `Persian-only char in Arabic word: ${e.w}`);
    assert.ok(!persianOnlyInArabicRe.test(e.ex), `Persian-only char in Arabic example: ${e.ex}`);
    assert.ok(!tatweelRe.test(e.w), `Tatweel char in Arabic word: ${e.w}`);
    assert.ok(!latinOrDigitRe.test(e.w), `Latin/digit leak in Arabic word: ${e.w}`);
    assert.ok(!latinOrDigitRe.test(e.ex), `Latin/digit leak in Arabic example: ${e.ex}`);
    assert.ok(!latinOrDigitRe.test(e.m), `Latin/digit leak in Persian meaning: ${e.m}`);
    assert.ok(!latinOrDigitRe.test(e.exFa), `Latin/digit leak in Persian example: ${e.exFa}`);
    assert.ok(!latinOrDigitRe.test(e.t), `Latin/digit leak in Persian topic: ${e.t}`);
    assert.ok(!latinOrDigitRe.test(e.pr), `Latin/digit leak in Persian pron: ${e.pr}`);
    assert.ok(!arabicOnlyInPersianRe.test(e.pr), `Arabic-only char in Persian pron: ${e.pr}`);
    assert.ok(!arabicOnlyInPersianRe.test(e.m), `Arabic-only char in Persian meaning: ${e.m}`);
    assert.ok(!arabicOnlyInPersianRe.test(e.exFa), `Arabic-only char in Persian example: ${e.exFa}`);
    assert.ok(!leadingDiacRe.test(e.pr), `Leading diacritic in pron: ${e.pr}`);
    assert.ok(!stackedDiacRe.test(e.pr), `Stacked diacritic in pron: ${e.pr}`);
    topicCounts.set(e.t, (topicCounts.get(e.t) || 0) + 1);
  }

  assert.equal(topicCounts.size, expected.topicCount);
  for (const [topic, count] of topicCounts) {
    assert.equal(count, expected.perTopic, `Topic "${topic}" expected ${expected.perTopic} entries, got ${count}`);
  }
}

test('AR A1..C2 vocab shards satisfy ALPT targets (600 + 700 + 1500 + 2200 + 3000 + 4000 = 12000), cross-level uniqueness, zero-leak, and web_dist parity', () => {
  const a1Raw = fs.readFileSync(A1_PATH, 'utf8');
  const a1 = JSON.parse(a1Raw);
  assertArabicShard(a1, fs.readFileSync(A1_DIST, 'utf8'), a1Raw, {
    level: 'a1',
    standard: 'ALPT · CEFR A1',
    totalWords: 600,
    cumulativeWords: 600,
    topicCount: 12,
    perTopic: 50,
  });

  const a2Raw = fs.readFileSync(A2_PATH, 'utf8');
  const a2 = JSON.parse(a2Raw);
  assertArabicShard(a2, fs.readFileSync(A2_DIST, 'utf8'), a2Raw, {
    level: 'a2',
    standard: 'ALPT · CEFR A2',
    totalWords: 700,
    cumulativeWords: 1300,
    topicCount: 14,
    perTopic: 50,
  });

  const b1Raw = fs.readFileSync(B1_PATH, 'utf8');
  const b1 = JSON.parse(b1Raw);
  assertArabicShard(b1, fs.readFileSync(B1_DIST, 'utf8'), b1Raw, {
    level: 'b1',
    standard: 'ALPT · CEFR B1',
    totalWords: 1500,
    cumulativeWords: 2800,
    topicCount: 15,
    perTopic: 100,
  });

  const b2Raw = fs.readFileSync(B2_PATH, 'utf8');
  const b2 = JSON.parse(b2Raw);
  assertArabicShard(b2, fs.readFileSync(B2_DIST, 'utf8'), b2Raw, {
    level: 'b2',
    standard: 'ALPT · CEFR B2',
    totalWords: 2200,
    cumulativeWords: 5000,
    topicCount: 11,
    perTopic: 200,
  });

  const c1Raw = fs.readFileSync(C1_PATH, 'utf8');
  const c1 = JSON.parse(c1Raw);
  assertArabicShard(c1, fs.readFileSync(C1_DIST, 'utf8'), c1Raw, {
    level: 'c1',
    standard: 'ALPT · CEFR C1',
    totalWords: 3000,
    cumulativeWords: 8000,
    topicCount: 15,
    perTopic: 200,
  });

  const c2Raw = fs.readFileSync(C2_PATH, 'utf8');
  const c2 = JSON.parse(c2Raw);
  assertArabicShard(c2, fs.readFileSync(C2_DIST, 'utf8'), c2Raw, {
    level: 'c2',
    standard: 'ALPT · CEFR C2',
    totalWords: 4000,
    cumulativeWords: 12000,
    topicCount: 20,
    perTopic: 200,
  });

  const seenExact = new Set();
  const seenBase = new Set();
  for (const e of [...a1.entries, ...a2.entries, ...b1.entries, ...b2.entries, ...c1.entries, ...c2.entries]) {
    const exact = e.w.trim();
    const base = stripArabicHarakat(exact);
    assert.ok(!seenExact.has(exact), `Duplicate AR exact word across A1..C2: ${e.w}`);
    assert.ok(!seenBase.has(base), `Duplicate AR base word across A1..C2: ${e.w}`);
    seenExact.add(exact);
    seenBase.add(base);
  }
  assert.equal(seenExact.size, 12000);
});

test('AssetManifest.bin.json registers AR A1, A2, B1, B2, C1, and C2 vocab shards', () => {
  const b64 = JSON.parse(fs.readFileSync(MANIFEST_BIN_JSON, 'utf8'));
  const decoded = Buffer.from(b64, 'base64').toString('utf8');
  assert.ok(decoded.includes('assets/vocab/ar/a1.json'));
  assert.ok(decoded.includes('assets/vocab/ar/a2.json'));
  assert.ok(decoded.includes('assets/vocab/ar/b1.json'));
  assert.ok(decoded.includes('assets/vocab/ar/b2.json'));
  assert.ok(decoded.includes('assets/vocab/ar/c1.json'));
  assert.ok(decoded.includes('assets/vocab/ar/c2.json'));
});

test('Arabic phonetic converter handles tanwin, taa marbuta, construct state, alif maqsura, and idioms cleanly', () => {
  assert.equal(arabicToPersianPron('مَرْحَباً'), 'مَرحَبَن');
  assert.equal(arabicToPersianPron('السَّلامُ عَلَيْكُمْ'), 'اَلسَّلامُ عَلَیکُم');
  assert.equal(arabicToPersianPron('مَدْرَسة'), 'مَدرَسِه');
  assert.equal(arabicToPersianPron('مُسْتَشْفى'), 'مُستَشفا');
  assert.equal(arabicToPersianPron('هذا'), 'هاذا');
  assert.equal(arabicToPersianPron('غُرْفةُ النَّوْم'), 'غُرفَتُ النَّوم');
  assert.equal(arabicToPersianPron('في رَأْيي'), 'فی رَأیی');
  assert.equal(arabicToPersianPron('مَعَ الأسَف'), 'مَعَ الاَسَف');
  assert.equal(arabicToPersianPron('تَذْكِرةُ طَيَران'), 'تَذکِرَتُ طَیَران');
  assert.equal(arabicToPersianPron('وِجْهةُ نَظَر'), 'وِجهَتُ نَظَر');
  assert.equal(arabicToPersianPron('خُطْوةً بِخُطْوة'), 'خُطوَتَن بِخُطوِه');
  assert.equal(arabicToPersianPron('عَلى قَدَمٍ وَساق'), 'عَلا قَدَمِن وَ ساق');
  assert.equal(arabicToPersianPron('فَرْضِيّة بَديلة'), 'فَرضِیِّه بَدیلِه');
  assert.equal(arabicToPersianPron('مُقَدِّمة مَنْطِقِيّة'), 'مُقَدِّمِه مَنطِقِیِّه');
  assert.equal(arabicToPersianPron('اِسْتِدْلال'), 'اِستِدلال');
});
