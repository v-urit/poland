#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/en');
const DATA_DIR = path.join(ROOT, 'scripts/vocab_data');

const used = new Set();
for (const lvl of ['a1', 'a2', 'b1', 'b2', 'c1']) {
  const shard = JSON.parse(fs.readFileSync(path.join(VOCAB_DIR, `${lvl}.json`), 'utf8'));
  for (const e of shard.entries) used.add(e.w.trim().toLowerCase());
}

for (const fname of fs.readdirSync(DATA_DIR).filter((f) => /^en_c2_.*\.mjs$/.test(f)).sort()) {
  const mod = await import(`./vocab_data/${fname}`);
  const exported = mod.default || Object.values(mod)[0];
  const rows = Array.isArray(exported) ? exported : exported?.entries || [];
  for (const r of rows) {
    if (Array.isArray(r) && r[0]) used.add(String(r[0]).trim().toLowerCase());
  }
}

const input = fs.readFileSync(0, 'utf8');
const rawWords = input.split(/[\s,;|]+/).map((s) => s.trim()).filter(Boolean);
const batchSeen = new Set();
const fresh = [];
for (const w of rawWords) {
  if (!/^[a-zA-Z]+$/.test(w)) continue;
  const k = w.toLowerCase();
  if (used.has(k) || batchSeen.has(k)) continue;
  batchSeen.add(k);
  fresh.push(k);
}
console.log(`COUNT=${fresh.length}`);
console.log(fresh.join(' '));
