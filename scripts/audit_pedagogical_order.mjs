#!/usr/bin/env node
/**
 * Poland Mandatory Post-Phase Pedagogical Progression Gate (`audit_pedagogical_order.mjs`)
 *
 * Enforces Poland's Pedagogical Vocabulary Ordering Standard across all CEFR shards:
 *   1. Zero Alphabetical Topics: No topic with >= 10 entries may have alphaRatio >= 0.80.
 *   2. A1 Survival & Sentence-Building First:
 *      - Topic 1 MUST be greetings / everyday interaction.
 *      - Core pronouns/question words, numbers/time, and core verbs MUST appear in the
 *        first half of A1 (never buried in the final topics of A1).
 *   3. Exact count integrity (`entries.length === totalWords`) and zero duplicate words
 *      within or across levels of the same language.
 *   4. Sync parity between `flutter_app/assets/vocab/` and `flutter_app/web_dist/assets/assets/vocab/`.
 *
 * Usage:
 *   node scripts/audit_pedagogical_order.mjs
 *   node scripts/audit_pedagogical_order.mjs --lang=fr --levels=a1,a2,b1
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const VOCAB_ROOT = path.join(ROOT, 'flutter_app', 'assets', 'vocab');
const WEB_VOCAB_ROOT = path.join(ROOT, 'flutter_app', 'web_dist', 'assets', 'assets', 'vocab');

function stripLeadingArticle(word) {
  return String(word || '')
    .trim()
    .replace(/^(der|die|das|ein|eine|el|la|los|las|un|una|le|les|l'|une|des|s'|se|sich|to)\s+/i, '');
}

function alphaRatio(arr) {
  if (arr.length < 2) return 0;
  let inc = 0;
  for (let i = 1; i < arr.length; i++) {
    const prev = stripLeadingArticle(arr[i - 1].w).toLowerCase();
    const curr = stripLeadingArticle(arr[i].w).toLowerCase();
    if (curr >= prev) inc++;
  }
  return inc / (arr.length - 1);
}

function main() {
  const args = process.argv.slice(2);
  const langArg = args.find((a) => a.startsWith('--lang='));
  const langs = langArg
    ? langArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : fs.readdirSync(VOCAB_ROOT).filter((d) => fs.statSync(path.join(VOCAB_ROOT, d)).isDirectory()).sort();
  const levelsArg = args.find((a) => a.startsWith('--levels='));
  const filterLevels = levelsArg
    ? levelsArg.split('=')[1].split(',').map((s) => s.trim().toLowerCase()).filter(Boolean)
    : null;

  let failures = 0;
  let totalShards = 0;
  let totalTopics = 0;
  let totalEntries = 0;

  for (const lang of langs) {
    const langDir = path.join(VOCAB_ROOT, lang);
    if (!fs.existsSync(langDir)) continue;
    const seenAcrossLang = new Set();

    for (const lvl of ['a1', 'a2', 'b1', 'b2', 'c1', 'c2']) {
      if (filterLevels && !filterLevels.includes(lvl)) continue;
      const srcPath = path.join(langDir, `${lvl}.json`);
      if (!fs.existsSync(srcPath)) continue;

      totalShards++;
      const raw = fs.readFileSync(srcPath, 'utf8');
      const data = JSON.parse(raw);
      const entries = data.entries || [];
      totalEntries += entries.length;

      const shardErrors = [];

      if (data.totalWords && entries.length !== data.totalWords) {
        shardErrors.push(`count mismatch (${entries.length} != ${data.totalWords})`);
      }

      // Check web_dist parity
      const webPath = path.join(WEB_VOCAB_ROOT, lang, `${lvl}.json`);
      if (fs.existsSync(WEB_VOCAB_ROOT)) {
        if (!fs.existsSync(webPath) || fs.readFileSync(webPath, 'utf8') !== raw) {
          shardErrors.push('web_dist vocab shard out of sync');
        }
      }

      const topicOrder = [];
      const byTopic = new Map();
      const seenInShard = new Set();

      for (const e of entries) {
        const key = String(e.w || '').trim().toLowerCase();
        if (!key) shardErrors.push('empty word entry');
        if (seenInShard.has(key)) shardErrors.push(`duplicate in shard: "${e.w}"`);
        seenInShard.add(key);
        if (!filterLevels && seenAcrossLang.has(key)) {
          shardErrors.push(`cross-level duplicate: "${e.w}"`);
        }
        seenAcrossLang.add(key);

        if (!byTopic.has(e.t)) {
          byTopic.set(e.t, []);
          topicOrder.push(e.t);
        }
        byTopic.get(e.t).push(e);
      }

      totalTopics += topicOrder.length;

      // Check zero alphabetical topics
      let alphaCount = 0;
      let maxAlpha = 0;
      for (const [t, arr] of byTopic.entries()) {
        if (arr.length < 10) continue;
        const r = alphaRatio(arr);
        if (r > maxAlpha) maxAlpha = r;
        if (r >= 0.80) {
          alphaCount++;
          shardErrors.push(`alphabetical topic "${t}" (alphaRatio=${r.toFixed(2)})`);
        }
      }

      // Check A1 topic progression (greetings first, foundational numbers/verbs/grammar in first half)
      if (lvl === 'a1' && topicOrder.length >= 6) {
        if (!/احوال|ادب|تعامل|سلام(?!ت)/.test(topicOrder[0])) {
          shardErrors.push(`A1 topic 1 must be greetings, got "${topicOrder[0]}"`);
        }
        const halfIdx = Math.ceil(topicOrder.length / 2);
        for (let i = halfIdx; i < topicOrder.length; i++) {
          if (/اعداد|ضمایر|دستوری|افعال پایه|افعال پرکاربرد/.test(topicOrder[i])) {
            shardErrors.push(`A1 foundational topic "${topicOrder[i]}" is placed too late (position ${i + 1}/${topicOrder.length})`);
          }
        }
      }

      if (shardErrors.length > 0) {
        failures += shardErrors.length;
        console.error(`[FAIL] ${lang.toUpperCase()} ${lvl.toUpperCase()} (${entries.length}): ${shardErrors.slice(0, 5).join(' ; ')}`);
      } else {
        console.log(
          `[PASS] ${lang.toUpperCase()} ${lvl.toUpperCase()} | words=${entries.length} | topics=${topicOrder.length} | alphaTopics=0 | maxAlpha=${maxAlpha.toFixed(2)} | topic1="${topicOrder[0]}"`
        );
      }
    }
  }

  console.log(
    `\nPEDAGOGICAL GATE SUMMARY: shards=${totalShards} | topics=${totalTopics} | entries=${totalEntries} | failures=${failures}`
  );
  if (failures > 0) process.exit(1);
}

main();
