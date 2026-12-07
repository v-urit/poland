import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { normalizeArmenianKey, armenianToPersianPron } from './hy_pron.mjs';

const ROOT = process.cwd();
const HY_DIR = path.join(ROOT, 'flutter_app/assets/vocab/hy');
const HY_WEB_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/hy');
const MANIFEST_BIN_JSON_PATH = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

const LEVELS = [
  { code: 'a1', expected: 600, cumulative: 600, topics: 10, perTopic: 60, standard: 'YSU CEFR · A1' },
  { code: 'a2', expected: 700, cumulative: 1300, topics: 10, perTopic: 70, standard: 'YSU CEFR · A2' },
  { code: 'b1', expected: 1500, cumulative: 2800, topics: 20, perTopic: 75, standard: 'YSU CEFR · B1' },
  { code: 'b2', expected: 2200, cumulative: 5000, topics: 20, perTopic: 110, standard: 'YSU CEFR · B2' },
  { code: 'c1', expected: 3000, cumulative: 8000, topics: 30, perTopic: 100, standard: 'YSU CEFR · C1' },
  { code: 'c2', expected: 4000, cumulative: 12000, topics: 40, perTopic: 100, standard: 'YSU CEFR · C2' },
];

test('hy_pron transliterates key Eastern Armenian words to clean Persian phonetics', () => {
  assert.equal(normalizeArmenianKey('Բարև ձեզ։'), 'բարև ձեզ');
  assert.equal(armenianToPersianPron('բարև'), 'بارِو');
  assert.equal(armenianToPersianPron('բարև ձեզ'), 'بارِو دزِز');
  assert.equal(armenianToPersianPron('շնորհակալություն'), 'شنُرهَکالوتیون');
  assert.equal(armenianToPersianPron('ցտեսություն'), 'تسِتِسوتیون');
  assert.equal(armenianToPersianPron('այո'), 'آیُو');
  assert.equal(armenianToPersianPron('ոչ'), 'وُچ');
  assert.equal(armenianToPersianPron('Հայաստան'), 'هایاستان');
  assert.equal(armenianToPersianPron('Երևան'), 'یِرِوان');
  assert.equal(armenianToPersianPron('հայերեն'), 'هایِرِن');
  assert.equal(armenianToPersianPron('համալսարան'), 'هامالساران');

  const computed = [
    armenianToPersianPron('ճանապարհորդություն'),
    armenianToPersianPron('երաժշտություն'),
    armenianToPersianPron('հավաքույթ'),
    armenianToPersianPron('տեղեկություն'),
    armenianToPersianPron('առողջություն'),
  ];
  for (const pr of computed) {
    assert.ok(pr.length > 0);
    assert.ok(!/[A-Za-z0-9\u0531-\u0587\u4E00-\u9FFF\u0400-\u04FF\u0643\u064A]/.test(pr), `Unexpected char in "${pr}"`);
    assert.ok(!/(^|\s)[\u064E\u064F\u0650]/.test(pr), `Leading diacritic in "${pr}"`);
    assert.ok(!/[\u064E\u064F\u0650]{2}/.test(pr), `Stacked diacritic in "${pr}"`);
  }
});

test('HY A1..C2 vocab shards satisfy YSU CEFR targets (600 + 700 + 1500 + 2200 + 3000 + 4000 = 12000), cross-level uniqueness, zero-leak, and web_dist parity', () => {
  const seenExact = new Set();
  const seenNorm = new Set();

  const validArmenianRe = /^[\u0531-\u0556\u0561-\u0587\s։՞՜՛՝֊«»—–,.\-]+$/;
  const armenianLetterRe = /[\u0531-\u0556\u0561-\u0587]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const persianDigitRe = /[\u0660-\u0669\u06F0-\u06F9]/;
  const hanziRe = /[\u4E00-\u9FFF]/;
  const cyrillicRe = /[\u0400-\u04FF]/;
  const nonPersianCharRe = /[\u0643\u064A\u06C1\u06C0\u06D2\u06BE]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const lvl of LEVELS) {
    const srcPath = path.join(HY_DIR, `${lvl.code}.json`);
    const webPath = path.join(HY_WEB_DIR, `${lvl.code}.json`);
    const raw = fs.readFileSync(srcPath, 'utf8');
    const webRaw = fs.readFileSync(webPath, 'utf8');
    assert.equal(raw, webRaw, `web_dist mirror of hy/${lvl.code}.json must match source byte-for-byte`);

    const data = JSON.parse(raw);
    assert.equal(data.courseId, 'hy');
    assert.equal(data.level, lvl.code);
    assert.equal(data.standard, lvl.standard);
    assert.equal(data.totalWords, lvl.expected);
    assert.equal(data.cumulativeWords, lvl.cumulative);
    assert.equal(data.topics.length, lvl.topics);
    assert.equal(data.entries.length, lvl.expected);

    const topicCounts = new Map();

    for (let i = 0; i < data.entries.length; i++) {
      const e = data.entries[i];
      assert.equal(e.id, `hy_${lvl.code}_${String(i + 1).padStart(4, '0')}`);

      const norm = normalizeArmenianKey(e.w);
      assert.ok(!seenExact.has(e.w), `Duplicate Armenian word across levels: ${e.w} (${lvl.code})`);
      assert.ok(!seenNorm.has(norm), `Duplicate normalized Armenian word across levels: ${e.w} (${lvl.code})`);
      seenExact.add(e.w);
      seenNorm.add(norm);

      assert.ok(validArmenianRe.test(e.w) && armenianLetterRe.test(e.w), `Invalid Armenian word: ${e.w}`);
      assert.ok(validArmenianRe.test(e.ex) && armenianLetterRe.test(e.ex), `Invalid Armenian example: ${e.ex}`);

      for (const field of [e.p, e.t, e.m, e.pr, e.exFa]) {
        assert.ok(typeof field === 'string' && field.trim().length > 0, `Empty Persian field on ${e.w}`);
        assert.ok(!latinOrDigitRe.test(field), `Latin/digit leak in "${field}" (${e.w})`);
        assert.ok(!persianDigitRe.test(field), `Persian/Arabic digit leak in "${field}" (${e.w})`);
        assert.ok(!armenianLetterRe.test(field), `Armenian leak in "${field}" (${e.w})`);
        assert.ok(!hanziRe.test(field), `Hanzi leak in "${field}" (${e.w})`);
        assert.ok(!cyrillicRe.test(field), `Cyrillic leak in "${field}" (${e.w})`);
        assert.ok(!nonPersianCharRe.test(field), `Non-Persian Arabic/Urdu char in "${field}" (${e.w})`);
      }

      assert.ok(!leadingDiacRe.test(e.pr), `Leading diacritic in pr="${e.pr}" (${e.w})`);
      assert.ok(!stackedDiacRe.test(e.pr), `Stacked diacritic in pr="${e.pr}" (${e.w})`);

      topicCounts.set(e.t, (topicCounts.get(e.t) || 0) + 1);
    }

    for (const topic of data.topics) {
      assert.equal(topicCounts.get(topic), lvl.perTopic, `Topic "${topic}" (${lvl.code}) should have ${lvl.perTopic} entries`);
    }
  }

  assert.equal(seenExact.size, 12000);
});

test('AssetManifest.bin.json registers HY A1, A2, B1, B2, C1, and C2 vocab shards', () => {
  const manifestB64 = JSON.parse(fs.readFileSync(MANIFEST_BIN_JSON_PATH, 'utf8'));
  const manifestBuf = Buffer.from(manifestB64, 'base64');
  for (const lvl of LEVELS) {
    const key = `assets/vocab/hy/${lvl.code}.json`;
    assert.ok(manifestBuf.includes(Buffer.from(key, 'utf8')), `AssetManifest.bin.json must register ${key}`);
  }
});
