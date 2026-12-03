import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const A1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/tr/a1.json');
const A2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/tr/a2.json');
const B1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/tr/b1.json');
const B2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/tr/b2.json');
const C1_PATH = path.join(ROOT, 'flutter_app/assets/vocab/tr/c1.json');
const C2_PATH = path.join(ROOT, 'flutter_app/assets/vocab/tr/c2.json');
const A1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr/a1.json');
const A2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr/a2.json');
const B1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr/b1.json');
const B2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr/b2.json');
const C1_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr/c1.json');
const C2_DIST = path.join(ROOT, 'flutter_app/web_dist/assets/assets/vocab/tr/c2.json');
const MANIFEST_BIN_JSON = path.join(ROOT, 'flutter_app/web_dist/assets/AssetManifest.bin.json');

const latinOrDigitRe = /[A-Za-z0-9À-ɏ\u0400-\u04FF]/;
const persianRe = /[\u0600-\u06FF]/;
const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

test('TR A1, A2, B1, B2, C1, and C2 vocab shards satisfy TÖMER targets, uniqueness, zero-leak, and web_dist parity', () => {
  const a1Raw = fs.readFileSync(A1_PATH, 'utf8');
  const a2Raw = fs.readFileSync(A2_PATH, 'utf8');
  const b1Raw = fs.readFileSync(B1_PATH, 'utf8');
  const b2Raw = fs.readFileSync(B2_PATH, 'utf8');
  const c1Raw = fs.readFileSync(C1_PATH, 'utf8');
  const c2Raw = fs.readFileSync(C2_PATH, 'utf8');
  assert.equal(a1Raw, fs.readFileSync(A1_DIST, 'utf8'), 'A1 web_dist mismatch');
  assert.equal(a2Raw, fs.readFileSync(A2_DIST, 'utf8'), 'A2 web_dist mismatch');
  assert.equal(b1Raw, fs.readFileSync(B1_DIST, 'utf8'), 'B1 web_dist mismatch');
  assert.equal(b2Raw, fs.readFileSync(B2_DIST, 'utf8'), 'B2 web_dist mismatch');
  assert.equal(c1Raw, fs.readFileSync(C1_DIST, 'utf8'), 'C1 web_dist mismatch');
  assert.equal(c2Raw, fs.readFileSync(C2_DIST, 'utf8'), 'C2 web_dist mismatch');

  const a1 = JSON.parse(a1Raw);
  const a2 = JSON.parse(a2Raw);
  const b1 = JSON.parse(b1Raw);
  const b2 = JSON.parse(b2Raw);
  const c1 = JSON.parse(c1Raw);
  const c2 = JSON.parse(c2Raw);

  assert.equal(a1.totalWords, 700);
  assert.equal(a1.topics.length, 14);
  assert.equal(a1.entries.length, 700);

  assert.equal(a2.standard, 'TÖMER · A2');
  assert.equal(a2.totalWords, 800);
  assert.equal(a2.cumulativeWords, 1500);
  assert.equal(a2.topics.length, 16);
  assert.equal(a2.entries.length, 800);

  assert.equal(b1.courseId, 'tr');
  assert.equal(b1.level, 'b1');
  assert.equal(b1.standard, 'TÖMER · B1');
  assert.equal(b1.totalWords, 1500);
  assert.equal(b1.cumulativeWords, 3000);
  assert.equal(b1.topics.length, 15);
  assert.equal(b1.entries.length, 1500);

  assert.equal(b2.courseId, 'tr');
  assert.equal(b2.level, 'b2');
  assert.equal(b2.standard, 'TÖMER · B2');
  assert.equal(b2.totalWords, 2000);
  assert.equal(b2.cumulativeWords, 5000);
  assert.equal(b2.topics.length, 16);
  assert.equal(b2.entries.length, 2000);

  assert.equal(c1.courseId, 'tr');
  assert.equal(c1.level, 'c1');
  assert.equal(c1.standard, 'TÖMER · C1');
  assert.equal(c1.totalWords, 3500);
  assert.equal(c1.cumulativeWords, 8500);
  assert.equal(c1.topics.length, 14);
  assert.equal(c1.entries.length, 3500);

  assert.equal(c2.courseId, 'tr');
  assert.equal(c2.level, 'c2');
  assert.equal(c2.standard, 'TÖMER · C2');
  assert.equal(c2.totalWords, 3500);
  assert.equal(c2.cumulativeWords, 12000);
  assert.equal(c2.topics.length, 14);
  assert.equal(c2.entries.length, 3500);

  const seenAll = new Set();
  for (const e of [...a1.entries, ...a2.entries, ...b1.entries, ...b2.entries, ...c1.entries]) {
    const k = e.w.trim().toLocaleLowerCase('tr-TR');
    assert.ok(!seenAll.has(k), `Duplicate A1..C1 word: ${e.w}`);
    seenAll.add(k);
  }
  assert.equal(seenAll.size, 8500);

  const c2TopicCounts = new Map();
  for (let i = 0; i < c2.entries.length; i++) {
    const e = c2.entries[i];
    assert.equal(e.id, `tr_c2_${String(i + 1).padStart(4, '0')}`);
    const k = e.w.trim().toLocaleLowerCase('tr-TR');
    assert.ok(!seenAll.has(k), `Cross-level or internal duplicate in C2: ${e.w}`);
    seenAll.add(k);

    assert.ok(!persianRe.test(e.w), `Persian char in Turkish word: ${e.w}`);
    assert.ok(!persianRe.test(e.ex), `Persian char in Turkish example: ${e.ex}`);
    assert.ok(!latinOrDigitRe.test(e.m), `Latin/digit leak in meaning: ${e.m}`);
    assert.ok(!latinOrDigitRe.test(e.exFa), `Latin/digit leak in exFa: ${e.exFa}`);
    assert.ok(!latinOrDigitRe.test(e.pr), `Latin/digit leak in pron: ${e.pr}`);
    assert.ok(!leadingDiacRe.test(e.pr), `Leading diacritic in pron: ${e.pr}`);
    assert.ok(!stackedDiacRe.test(e.pr), `Stacked diacritic in pron: ${e.pr}`);

    c2TopicCounts.set(e.t, (c2TopicCounts.get(e.t) || 0) + 1);
  }

  assert.equal(seenAll.size, 12000);
  assert.equal(c2TopicCounts.size, 14);
  for (const [topic, count] of c2TopicCounts) {
    assert.equal(count, 250, `Topic "${topic}" expected 250 entries, got ${count}`);
  }
});

test('AssetManifest.bin.json registers TR A1, A2, B1, B2, C1, and C2 vocab shards', () => {
  const b64 = JSON.parse(fs.readFileSync(MANIFEST_BIN_JSON, 'utf8'));
  const decoded = Buffer.from(b64, 'base64').toString('utf8');
  assert.ok(decoded.includes('assets/vocab/tr/a1.json'));
  assert.ok(decoded.includes('assets/vocab/tr/a2.json'));
  assert.ok(decoded.includes('assets/vocab/tr/b1.json'));
  assert.ok(decoded.includes('assets/vocab/tr/b2.json'));
  assert.ok(decoded.includes('assets/vocab/tr/c1.json'));
  assert.ok(decoded.includes('assets/vocab/tr/c2.json'));
});

test('Turkish A2/B1/B2/C1/C2 compiled shards preserve soft-g, circumflex, and academic loanword Persian pronunciations', () => {
  const byWord = new Map();
  for (const p of [A2_PATH, B1_PATH, B2_PATH, C1_PATH, C2_PATH]) {
    const data = JSON.parse(fs.readFileSync(p, 'utf8'));
    for (const e of data.entries) byWord.set(e.w.trim().toLocaleLowerCase('tr-TR'), e.pr);
  }
  assert.equal(byWord.get('sağlıklı'), 'سالِکلی');
  assert.equal(byWord.get('rağmen'), 'رامِن');
  assert.equal(byWord.get('yapay zekâ'), 'یاپای زِکیا');
  assert.equal(byWord.get('jeopolitik'), 'ژِئُپُلیتیک');
  assert.equal(byWord.get('fenomenoloji'), 'فِنُمِنُلُژی');
  assert.equal(byWord.get('aşkın felsefe'), 'آشکِن فِلسِفِه');
});
