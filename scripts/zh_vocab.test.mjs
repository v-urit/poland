import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { normalizeChineseKey, stripPinyinTones, pinyinToPersianPron } from './zh_pron.mjs';

const ROOT = process.cwd();
const ZH_DIR = path.join(ROOT, 'flutter_app/assets/vocab/zh');
const ZH_WEB_DIR = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/zh');
const MANIFEST_BIN_JSON_PATH = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

const LEVELS = [
  { code: 'a1', expected: 500, cumulative: 500, topics: 10, perTopic: 50, standard: 'HSK 3.0 · سطوح ۱–۲ (A1)' },
  { code: 'a2', expected: 500, cumulative: 1000, topics: 10, perTopic: 50, standard: 'HSK 3.0 · سطح ۳ (A2)' },
  { code: 'b1', expected: 1000, cumulative: 2000, topics: 20, perTopic: 50, standard: 'HSK 3.0 · سطح ۴ (B1)' },
  { code: 'b2', expected: 1600, cumulative: 3600, topics: 20, perTopic: 80, standard: 'HSK 3.0 · سطح ۵ (B2)' },
  { code: 'c1', expected: 1800, cumulative: 5400, topics: 20, perTopic: 90, standard: 'HSK 3.0 · سطح ۶ (C1)' },
  { code: 'c2', expected: 5600, cumulative: 11000, topics: 28, perTopic: 200, standard: 'HSK 3.0 · سطوح ۷–۹ (C2)' },
];

test('zh_pron transliterates key Mandarin words to clean Persian phonetics', () => {
  assert.equal(normalizeChineseKey('你好！'), '你好');
  assert.equal(stripPinyinTones('nǐ hǎo'), 'ni hao');
  assert.equal(pinyinToPersianPron('nǐ hǎo', '你好'), 'نی هائو');
  assert.equal(pinyinToPersianPron('xiè xie', '谢谢'), 'شیِه‌شیِه');
  assert.equal(pinyinToPersianPron('zài jiàn', '再见'), 'زای‌جیِن');
  assert.equal(pinyinToPersianPron('duì bu qǐ', '对不起'), 'دوئی‌بوچی');
  assert.equal(pinyinToPersianPron('qǐng wèn', '请问'), 'چینگ‌وِن');
  assert.equal(pinyinToPersianPron('zhōng guó', '中国'), 'جُنگ‌گوُو');
  assert.equal(pinyinToPersianPron('xué sheng', '学生'), 'شوئِه‌شِنگ');
  assert.equal(pinyinToPersianPron('péng you', '朋友'), 'پِنگ‌یُو');
  assert.equal(pinyinToPersianPron('duō shao qián', '多少钱'), 'دوُشائو چیِن');
  assert.equal(pinyinToPersianPron('zǎo shang hǎo', '早上好'), 'زائوشانگ هائو');
  assert.equal(pinyinToPersianPron('lǎo shī', '老师'), 'لائوشی');

  const computed = [
    pinyinToPersianPron('xī guā', '西瓜'),
    pinyinToPersianPron('diàn nǎo', '电脑'),
    pinyinToPersianPron('nǚ ér', '女儿'),
    pinyinToPersianPron('huǒ chē zhàn', '火车站'),
    pinyinToPersianPron('kě chí xù fā zhǎn', '可持续发展'),
  ];
  for (const pr of computed) {
    assert.ok(pr.length > 0);
    assert.ok(!/[A-Za-z0-9\u4E00-\u9FFF\u0400-\u04FF\u0643\u064A]/.test(pr), `Unexpected char in "${pr}"`);
    assert.ok(!/(^|\s)[\u064E\u064F\u0650]/.test(pr), `Leading diacritic in "${pr}"`);
    assert.ok(!/[\u064E\u064F\u0650]{2}/.test(pr), `Stacked diacritic in "${pr}"`);
  }
});

test('ZH A1..C2 vocab shards satisfy HSK 3.0 targets (500 + 500 + 1000 + 1600 + 1800 + 5600 = 11000), cross-level uniqueness, zero-leak, and web_dist parity', () => {
  const seenExact = new Set();
  const seenNorm = new Set();

  const validChineseRe = /^[\u4E00-\u9FFF\s，。？！、；：「」『』（）《》—…·]+$/;
  const hanziRe = /[\u4E00-\u9FFF]/;
  const latinOrDigitRe = /[A-Za-z0-9À-ɏ]/;
  const persianDigitRe = /[\u0660-\u0669\u06F0-\u06F9]/;
  const cyrillicRe = /[\u0400-\u04FF]/;
  const nonPersianCharRe = /[\u0643\u064A\u06C1\u06C0\u06D2\u06BE]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const lvl of LEVELS) {
    const srcPath = path.join(ZH_DIR, `${lvl.code}.json`);
    const webPath = path.join(ZH_WEB_DIR, `${lvl.code}.json`);
    const raw = fs.readFileSync(srcPath, 'utf8');
    const webRaw = fs.readFileSync(webPath, 'utf8');
    assert.equal(raw, webRaw, `web_dist mirror of zh/${lvl.code}.json must match source byte-for-byte`);

    const data = JSON.parse(raw);
    assert.equal(data.courseId, 'zh');
    assert.equal(data.level, lvl.code);
    assert.equal(data.standard, lvl.standard);
    assert.equal(data.totalWords, lvl.expected);
    assert.equal(data.cumulativeWords, lvl.cumulative);
    assert.equal(data.topics.length, lvl.topics);
    assert.equal(data.entries.length, lvl.expected);

    const topicCounts = new Map();

    for (let i = 0; i < data.entries.length; i++) {
      const e = data.entries[i];
      assert.equal(e.id, `zh_${lvl.code}_${String(i + 1).padStart(4, '0')}`);

      const norm = normalizeChineseKey(e.w);
      assert.ok(!seenExact.has(e.w), `Duplicate Hanzi across levels: ${e.w} (${lvl.code})`);
      assert.ok(!seenNorm.has(norm), `Duplicate normalized Hanzi across levels: ${e.w} (${lvl.code})`);
      seenExact.add(e.w);
      seenNorm.add(norm);

      assert.ok(validChineseRe.test(e.w) && hanziRe.test(e.w), `Invalid Hanzi word: ${e.w}`);
      assert.ok(validChineseRe.test(e.ex) && hanziRe.test(e.ex), `Invalid Hanzi example: ${e.ex}`);

      for (const field of [e.p, e.t, e.m, e.pr, e.exFa]) {
        assert.ok(typeof field === 'string' && field.trim().length > 0, `Empty Persian field on ${e.w}`);
        assert.ok(!latinOrDigitRe.test(field), `Latin/digit leak in "${field}" (${e.w})`);
        assert.ok(!persianDigitRe.test(field), `Persian/Arabic digit leak in "${field}" (${e.w})`);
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

  assert.equal(seenExact.size, 11000);
});

test('AssetManifest.bin.json registers ZH A1, A2, B1, B2, C1, and C2 vocab shards', () => {
  const manifestB64 = JSON.parse(fs.readFileSync(MANIFEST_BIN_JSON_PATH, 'utf8'));
  const manifestBuf = Buffer.from(manifestB64, 'base64');
  for (const lvl of LEVELS) {
    const key = `assets/vocab/zh/${lvl.code}.json`;
    assert.ok(manifestBuf.includes(Buffer.from(key, 'utf8')), `AssetManifest.bin.json must register ${key}`);
  }
});
