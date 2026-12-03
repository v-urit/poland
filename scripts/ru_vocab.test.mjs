import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { normalizeRussianKey, russianToPersianPron } from './ru_pron.mjs';

const ROOT = process.cwd();
const A1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ru/a1.json');
const A1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru/a1.json');
const A2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ru/a2.json');
const A2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru/a2.json');
const B1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ru/b1.json');
const B1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru/b1.json');
const B2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ru/b2.json');
const B2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru/b2.json');
const C1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ru/c1.json');
const C1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru/c1.json');
const C2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/ru/c2.json');
const C2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/ru/c2.json');
const MANIFEST_BIN_JSON = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
const cyrillicRe = /[\u0400-\u04FF]/;
const arabicOnlyInPersianRe = /[\u0643\u064A\u06C1\u06C0\u06D2\u06BE]/;
const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

function assertRussianShard(shard, distRaw, raw, expected) {
  assert.equal(raw, distRaw, `RU ${expected.level} web_dist mismatch`);
  assert.equal(shard.courseId, 'ru');
  assert.equal(shard.level, expected.level);
  assert.equal(shard.standard, expected.standard);
  assert.equal(shard.totalWords, expected.totalWords);
  assert.equal(shard.cumulativeWords, expected.cumulativeWords);
  assert.equal(shard.topics.length, expected.topicCount);
  assert.equal(shard.entries.length, expected.totalWords);

  const topicCounts = new Map();
  for (let i = 0; i < shard.entries.length; i++) {
    const e = shard.entries[i];
    assert.equal(e.id, `ru_${expected.level}_${String(i + 1).padStart(4, '0')}`);
    assert.ok(cyrillicRe.test(e.w), `Missing Cyrillic in RU word: ${e.w}`);
    assert.ok(!latinOrDigitRe.test(e.w), `Latin/digit leak in RU word: ${e.w}`);
    assert.ok(!latinOrDigitRe.test(e.ex), `Latin/digit leak in RU example: ${e.ex}`);
    assert.ok(!latinOrDigitRe.test(e.m), `Latin/digit leak in Persian meaning: ${e.m}`);
    assert.ok(!latinOrDigitRe.test(e.exFa), `Latin/digit leak in Persian example: ${e.exFa}`);
    assert.ok(!latinOrDigitRe.test(e.t), `Latin/digit leak in Persian topic: ${e.t}`);
    assert.ok(!latinOrDigitRe.test(e.pr), `Latin/digit leak in Persian pron: ${e.pr}`);
    assert.ok(!cyrillicRe.test(e.m), `Cyrillic leak in Persian meaning: ${e.m}`);
    assert.ok(!cyrillicRe.test(e.exFa), `Cyrillic leak in Persian example: ${e.exFa}`);
    assert.ok(!cyrillicRe.test(e.pr), `Cyrillic leak in Persian pron: ${e.pr}`);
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

test('RU A1..C2 vocab shards satisfy ТРКИ targets (800 + 500 + 1000 + 3700 + 6000 + 8000 = 20000), cross-level uniqueness, zero-leak, and web_dist parity', () => {
  const a1Raw = fs.readFileSync(A1_PATH, 'utf8');
  const a1 = JSON.parse(a1Raw);
  assertRussianShard(a1, fs.readFileSync(A1_DIST, 'utf8'), a1Raw, {
    level: 'a1',
    standard: 'ТРКИ ТЭУ · CEFR A1',
    totalWords: 800,
    cumulativeWords: 800,
    topicCount: 16,
    perTopic: 50,
  });

  const a2Raw = fs.readFileSync(A2_PATH, 'utf8');
  const a2 = JSON.parse(a2Raw);
  assertRussianShard(a2, fs.readFileSync(A2_DIST, 'utf8'), a2Raw, {
    level: 'a2',
    standard: 'ТРКИ ТБУ · CEFR A2',
    totalWords: 500,
    cumulativeWords: 1300,
    topicCount: 10,
    perTopic: 50,
  });

  const b1Raw = fs.readFileSync(B1_PATH, 'utf8');
  const b1 = JSON.parse(b1Raw);
  assertRussianShard(b1, fs.readFileSync(B1_DIST, 'utf8'), b1Raw, {
    level: 'b1',
    standard: 'ТРКИ-I · CEFR B1',
    totalWords: 1000,
    cumulativeWords: 2300,
    topicCount: 10,
    perTopic: 100,
  });

  const b2Raw = fs.readFileSync(B2_PATH, 'utf8');
  const b2 = JSON.parse(b2Raw);
  assertRussianShard(b2, fs.readFileSync(B2_DIST, 'utf8'), b2Raw, {
    level: 'b2',
    standard: 'ТРКИ-II · CEFR B2',
    totalWords: 3700,
    cumulativeWords: 6000,
    topicCount: 20,
    perTopic: 185,
  });

  const c1Raw = fs.readFileSync(C1_PATH, 'utf8');
  const c1 = JSON.parse(c1Raw);
  assertRussianShard(c1, fs.readFileSync(C1_DIST, 'utf8'), c1Raw, {
    level: 'c1',
    standard: 'ТРКИ-III · CEFR C1',
    totalWords: 6000,
    cumulativeWords: 12000,
    topicCount: 30,
    perTopic: 200,
  });

  const c2Raw = fs.readFileSync(C2_PATH, 'utf8');
  const c2 = JSON.parse(c2Raw);
  assertRussianShard(c2, fs.readFileSync(C2_DIST, 'utf8'), c2Raw, {
    level: 'c2',
    standard: 'ТРКИ-IV · CEFR C2',
    totalWords: 8000,
    cumulativeWords: 20000,
    topicCount: 40,
    perTopic: 200,
  });

  const seenExact = new Set();
  const seenNorm = new Set();
  for (const e of [...a1.entries, ...a2.entries, ...b1.entries, ...b2.entries, ...c1.entries, ...c2.entries]) {
    const exact = e.w.trim();
    const norm = normalizeRussianKey(exact);
    assert.ok(!seenExact.has(exact), `Duplicate RU exact word across A1..C2: ${e.w}`);
    assert.ok(!seenNorm.has(norm), `Duplicate RU normalized word across A1..C2: ${e.w}`);
    seenExact.add(exact);
    seenNorm.add(norm);
  }
  assert.equal(seenExact.size, 20000);
});

test('AssetManifest.bin.json registers RU A1, A2, B1, B2, C1, and C2 vocab shards', () => {
  const b64 = JSON.parse(fs.readFileSync(MANIFEST_BIN_JSON, 'utf8'));
  const decoded = Buffer.from(b64, 'base64').toString('utf8');
  assert.ok(decoded.includes('assets/vocab/ru/a1.json'));
  assert.ok(decoded.includes('assets/vocab/ru/a2.json'));
  assert.ok(decoded.includes('assets/vocab/ru/b1.json'));
  assert.ok(decoded.includes('assets/vocab/ru/b2.json'));
  assert.ok(decoded.includes('assets/vocab/ru/c1.json'));
  assert.ok(decoded.includes('assets/vocab/ru/c2.json'));
});

test('Russian phonetic converter handles iotated vowels, silent consonants, and common expressions cleanly', () => {
  assert.equal(russianToPersianPron('Привет'), 'پریوِت');
  assert.equal(russianToPersianPron('Здравствуйте'), 'زدراستوویتِه');
  assert.equal(russianToPersianPron('Спасибо'), 'سپاسیبو');
  assert.equal(russianToPersianPron('Пожалуйста'), 'پَژالوستا');
  assert.equal(russianToPersianPron('Сегодня'), 'سِوودنیا');
  assert.equal(russianToPersianPron('Конечно'), 'کانِشنو');
  assert.equal(russianToPersianPron('Экзамен'), 'اِکزامِن');
  assert.equal(russianToPersianPron('Счастье'), 'شچاستیِه');
  assert.equal(russianToPersianPron('Солнце'), 'سونتسِه');
  assert.equal(russianToPersianPron('Учиться'), 'اوچیتسا');
});
