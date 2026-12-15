#!/usr/bin/env node
/**
 * Mestra / Poland — Unified Studio & Free Neural HD Audio Pipeline CLI
 *
 * High-throughput single-pass piped mastering + persistent neural worker pool:
 *   - `--provider=neural` (Path 2 — FREE, zero API key: Microsoft Edge Neural HD 96 kbps @ 24 kHz,
 *      9 completely distinct voice actors, individual synthesis with ZERO batch slicing,
 *      calibrated natural speed `-22%` EN / `-18%` others, 64 kbps @ 24 kHz studio mastering, Quality Gate)
 *   - `--provider=gemini` (Path 1 — Gemini 3.8 Flash Lite TTS via GEMINI_API_KEY)
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  ALL_LANGUAGES,
  ALL_LEVELS,
  DEFAULT_GEMINI_TTS_MODEL,
  NeuralWorkerSession,
  STUDIO_VOICE_CAST,
  StagingLedger,
  createGeminiTtsClient,
  extractLevelBundleTargets,
  loadEnvFiles,
  loadMsEdgeTts,
  masterAndValidateClipFastAsync,
  rebuildLanguageManifestV2,
  sleep,
  synthesizeGeminiStudioWav,
  synthesizeNeuralStudioAudio,
  validateUniqueVoiceCast,
  writePolpackAtomic,
} from './studio_tts_core.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const AUDIO_ROOT = path.join(ROOT, 'public', 'audio');

function parseArgs(argv) {
  const get = (prefix, fallback = null) => {
    const found = argv.find((a) => a.startsWith(prefix));
    return found ? found.slice(prefix.length) : fallback;
  };
  const provider = (get('--provider=', 'neural') || 'neural').trim().toLowerCase();
  const mode = (get('--mode=', 'smoke') || 'smoke').trim().toLowerCase();
  const langRaw = (get('--lang=', mode === 'pilot' ? 'en,es' : 'all') || 'all').trim().toLowerCase();
  const langs =
    langRaw === 'all'
      ? [...ALL_LANGUAGES]
      : langRaw.split(',').map((s) => s.trim()).filter((s) => Boolean(STUDIO_VOICE_CAST[s]));
  const levelsRaw = (get('--levels=', mode === 'pilot' ? 'a1' : 'a1,a2,b1,b2,c1,c2') || 'a1').trim().toLowerCase();
  const levels = levelsRaw.split(',').map((s) => s.trim()).filter((l) => ALL_LEVELS.includes(l));
  const defaultConc = provider === 'neural' ? '14' : '3';
  const defaultDelay = provider === 'neural' ? '0' : '150';
  const concurrency = Math.max(1, Math.min(32, Number(get('--concurrency=', defaultConc))));
  const delayMs = Math.max(0, Number(get('--delay=', defaultDelay)));
  const model = (get('--model=', process.env.GEMINI_TTS_MODEL || DEFAULT_GEMINI_TTS_MODEL) || DEFAULT_GEMINI_TTS_MODEL).trim();
  const rate = get('--rate=', null);
  const dryRun = argv.includes('--dry-run');
  const stageOnly = argv.includes('--stage-only');
  const maxClips = Number(get('--limit=', '0')) || 0;
  const maxSeconds = Math.max(0, Number(get('--max-seconds=', '220')));
  return { provider, mode, langs, levels, concurrency, delayMs, model, rate, dryRun, stageOnly, maxClips, maxSeconds };
}

async function synthesizeAndValidateClip(engine, { provider, session = null, text, narrator, model, rate }) {
  let lastFailures = [];
  for (let qAttempt = 0; qAttempt < 3; qAttempt++) {
    let rawBuf;
    let usedModel;
    if (provider === 'neural') {
      const spokenInput =
        qAttempt === 0 ? text : qAttempt === 1 ? `«${text}»` : `"${text}"`;
      const res = session
        ? await session.synthesize(spokenInput)
        : await synthesizeNeuralStudioAudio(engine, { text: spokenInput, narrator, rate });
      rawBuf = res.buffer;
      usedModel = res.model;
    } else {
      const styleOverride =
        qAttempt === 0
          ? narrator.style
          : `${narrator.style} Speak clearly, distinctly, and pronounce ONLY the exact text provided with zero extra commentary.`;
      const res = await synthesizeGeminiStudioWav(engine, { text, narrator, model, styleOverride });
      rawBuf = res.buffer;
      usedModel = res.model;
    }

    const gate = await masterAndValidateClipFastAsync(rawBuf, text);
    if (gate.passed) {
      return { mp3Buffer: gate.mp3Buffer, metrics: gate.metrics, usedModel };
    }
    lastFailures = gate.failures;
    if (session) session.close();
    await sleep(300 * (qAttempt + 1));
  }
  throw new Error(`Quality gate rejected "${text}" (${narrator.langCode}/${narrator.voiceName}): ${lastFailures.join('; ')}`);
}

async function runSmokeTest(engine, stagingRoot, opts) {
  const { provider, langs, model, rate, dryRun } = opts;
  console.log(`\n=== PHASE 0: 9-Language Smoke Test (provider=${provider}) ===`);
  const smokeDir = path.join(stagingRoot, '_smoke');
  if (!dryRun) fs.mkdirSync(smokeDir, { recursive: true });

  const report = [];
  for (const lang of langs) {
    const narrator = STUDIO_VOICE_CAST[lang];
    const actorLabel = provider === 'neural' ? narrator.edgeVoice : narrator.voiceName;
    const effRate = rate || narrator.naturalRate;
    if (dryRun) {
      console.log(`  [DRY] ${lang.toUpperCase()} | actor=${actorLabel} (${narrator.gender}) | rate=${effRate} | sample="${narrator.smokeSample}"`);
      continue;
    }
    const t0 = Date.now();
    try {
      const { mp3Buffer, metrics, usedModel } = await synthesizeAndValidateClip(engine, {
        provider,
        text: narrator.smokeSample,
        narrator,
        model,
        rate: effRate,
      });
      const outPath = path.join(smokeDir, `${lang}_${narrator.voiceName.toLowerCase()}.mp3`);
      fs.writeFileSync(outPath, mp3Buffer);
      const ms = Date.now() - t0;
      const row = {
        lang,
        voiceName: narrator.voiceName,
        actor: actorLabel,
        rate: effRate,
        model: usedModel,
        passed: true,
        durationSec: Number(metrics.durationSec.toFixed(2)),
        bitrateKbps: Math.round(metrics.bitRate / 1000),
        sampleRate: metrics.sampleRate,
        meanDb: Number(metrics.meanVolumeDb.toFixed(1)),
        bytes: mp3Buffer.length,
        elapsedMs: ms,
      };
      report.push(row);
      console.log(
        `  [PASS] ${lang.toUpperCase()} | ${actorLabel.padEnd(30)} | ${effRate} | ${row.durationSec}s | ${row.bitrateKbps}kbps @ ${row.sampleRate}Hz | ${row.meanDb}dB | ${ms}ms`
      );
    } catch (err) {
      report.push({ lang, actor: actorLabel, passed: false, error: err?.message || String(err) });
      console.error(`  [FAIL] ${lang.toUpperCase()} | ${actorLabel}: ${err?.message || err}`);
    }
  }

  if (!dryRun) {
    const reportPath = path.join(smokeDir, 'smoke_report.json');
    fs.writeFileSync(reportPath, JSON.stringify({ provider, ranAt: new Date().toISOString(), results: report }, null, 2) + '\n');
    const failed = report.filter((r) => !r.passed).length;
    console.log(`\nSmoke summary: ${report.length - failed}/${report.length} languages passed.`);
    if (failed > 0) process.exit(1);
  }
}

function isPackAlreadyUpgraded(packPath, { provider, actorLabel, effectiveRate, expectedCount }) {
  try {
    if (!fs.existsSync(packPath)) return false;
    const fd = fs.openSync(packPath, 'r');
    try {
      const prefix = Buffer.alloc(12);
      if (fs.readSync(fd, prefix, 0, 12, 0) < 12) return false;
      if (prefix.subarray(0, 8).toString('ascii') !== 'POLPACK1') return false;
      const hLen = prefix.readUInt32BE(8);
      if (hLen <= 0 || hLen > 50 * 1024 * 1024) return false;
      const hBuf = Buffer.alloc(hLen);
      if (fs.readSync(fd, hBuf, 0, hLen, 12) < hLen) return false;
      const h = JSON.parse(hBuf.toString('utf8'));
      const s = h.studio || {};
      const expectedProvider = provider === 'neural' ? 'edge-neural-hd' : 'gemini-tts';
      return (
        s.provider === expectedProvider &&
        s.actor === actorLabel &&
        s.bitrateKbps === 64 &&
        s.sampleRate === 24000 &&
        (!effectiveRate || s.naturalRate === effectiveRate) &&
        Number(h.clipCount || h.entries?.length || 0) === expectedCount
      );
    } finally {
      fs.closeSync(fd);
    }
  } catch {
    return false;
  }
}

async function synthesizeBundle({
  engine,
  provider,
  ledger,
  narrator,
  model,
  rate,
  items,
  packPath,
  levelTag,
  concurrency,
  delayMs,
  stageOnly,
  dryRun,
  deadlineMs = Infinity,
}) {
  if (items.length === 0) return { skipped: true, synthesized: 0, total: 0, budgetHit: false };

  const effectiveRate = provider === 'neural' ? (rate || narrator.naturalRate || '-18%') : null;
  const bundleName = path.basename(packPath);
  const actorLabel = provider === 'neural' ? narrator.edgeVoice : narrator.voiceName;

  if (
    !stageOnly &&
    isPackAlreadyUpgraded(packPath, {
      provider,
      actorLabel,
      effectiveRate,
      expectedCount: items.length,
    })
  ) {
    console.log(`  [SKIP UPGRADED] ${narrator.langCode.toUpperCase()} ${bundleName} (${items.length} clips @ 64kbps/24kHz)`);
    return { skipped: true, synthesized: 0, total: items.length, budgetHit: false };
  }

  if (Date.now() >= deadlineMs) {
    return { skipped: true, synthesized: 0, total: items.length, budgetHit: true };
  }

  const pending = items.filter((item) => !ledger.hasVerifiedClip(item.key, effectiveRate));

  if (dryRun) {
    console.log(
      `  [DRY] ${narrator.langCode.toUpperCase()} ${bundleName.padEnd(28)} | actor=${actorLabel.padEnd(30)} | rate=${effectiveRate || 'style'} | total=${String(items.length).padStart(4)} | staged=${items.length - pending.length} | pending=${pending.length}`
    );
    return { skipped: true, synthesized: 0, total: items.length, budgetHit: false };
  }

  const t0 = Date.now();
  let cursor = 0;
  let synthesized = 0;
  let failedErr = null;
  let budgetHit = false;

  async function worker() {
    const session =
      provider === 'neural' ? new NeuralWorkerSession(engine, narrator, { rate: effectiveRate }) : null;
    try {
      while (!failedErr && !budgetHit) {
        if (Date.now() >= deadlineMs) {
          budgetHit = true;
          break;
        }
        const idx = cursor++;
        if (idx >= pending.length) break;
        const item = pending[idx];
        try {
          const { mp3Buffer, metrics, usedModel } = await synthesizeAndValidateClip(engine, {
            provider,
            session,
            text: item.text,
            narrator,
            model,
            rate: effectiveRate,
          });
          ledger.saveVerifiedClip(item.key, mp3Buffer, {
            text: item.text,
            model: usedModel,
            voiceName: narrator.voiceName,
            rate: effectiveRate,
            metrics,
          });
          synthesized++;
          if (synthesized % 40 === 0 || synthesized === pending.length) {
            ledger.flush();
            const doneTotal = items.length - pending.length + synthesized;
            const elapsedSec = ((Date.now() - t0) / 1000).toFixed(1);
            const rateCps = (synthesized / Math.max(0.1, (Date.now() - t0) / 1000)).toFixed(1);
            console.log(
              `  [STAGE] ${narrator.langCode.toUpperCase()} ${bundleName} ${doneTotal}/${items.length} (+${synthesized} new, ${elapsedSec}s, ${rateCps}/s)`
            );
          }
          if (delayMs > 0) await sleep(delayMs);
        } catch (err) {
          ledger.flush();
          failedErr = err;
          break;
        }
      }
    } finally {
      if (session) session.close();
    }
  }

  if (pending.length > 0) {
    await Promise.all(Array.from({ length: Math.min(concurrency, pending.length) }, () => worker()));
    ledger.flush();
    if (failedErr) throw failedErr;
    if (budgetHit) {
      const doneNow = items.filter((item) => ledger.hasVerifiedClip(item.key, effectiveRate)).length;
      if (doneNow < items.length) {
        console.log(`  [CHECKPOINT] ${narrator.langCode.toUpperCase()} ${bundleName} ${doneNow}/${items.length} (clean budget pause)`);
        return { skipped: true, synthesized, total: items.length, budgetHit: true };
      }
    }
  }

  if (stageOnly) {
    console.log(`  [STAGED ONLY] ${narrator.langCode.toUpperCase()} ${bundleName} (${items.length} verified clips)`);
    return { skipped: false, synthesized, total: items.length, budgetHit };
  }

  const clipMap = new Map();
  for (const item of items) {
    const buf = ledger.readStagedClip(item.key);
    if (!buf) {
      throw new Error(`Staging integrity failure: missing verified clip ${item.key} ("${item.text}")`);
    }
    clipMap.set(item.key, buf);
  }

  const meta = writePolpackAtomic({
    packPath,
    courseId: narrator.langCode,
    levelCode: levelTag,
    voiceName: narrator.voiceName,
    clipMap,
    studioMeta: {
      provider: provider === 'neural' ? 'edge-neural-hd' : 'gemini-tts',
      actor: actorLabel,
      voiceName: narrator.voiceName,
      naturalRate: effectiveRate,
      bitrateKbps: 64,
      sampleRate: 24000,
      singleSpeedMaster: true,
      builtAt: new Date().toISOString(),
    },
  });

  console.log(
    `  [SWAPPED] ${narrator.langCode.toUpperCase()} ${bundleName} | clips=${meta.clipCount} | ${(meta.totalBytes / 1048576).toFixed(2)} MB | sha256=${meta.sha256.slice(0, 12)}`
  );
  return { skipped: false, synthesized, total: items.length };
}

async function main() {
  const pidFile = '/tmp/studio_tts_pipeline.pid';
  try {
    if (fs.existsSync(pidFile)) {
      const prevPid = Number(fs.readFileSync(pidFile, 'utf8').trim());
      if (Number.isInteger(prevPid) && prevPid > 1 && prevPid !== process.pid) {
        try { process.kill(prevPid, 'SIGKILL'); } catch {}
      }
    }
    fs.writeFileSync(pidFile, String(process.pid), 'utf8');
  } catch {}
  loadEnvFiles(ROOT);
  const voiceCheck = validateUniqueVoiceCast(STUDIO_VOICE_CAST);
  if (!voiceCheck.valid) {
    console.error('VOICE CAST VALIDATION FAILED:', voiceCheck.errors.join('; '));
    process.exit(1);
  }

  const opts = parseArgs(process.argv.slice(2));
  if (!['neural', 'gemini'].includes(opts.provider)) {
    console.error(`Unsupported --provider=${opts.provider}. Use "neural" or "gemini".`);
    process.exit(1);
  }
  if (opts.langs.length === 0) {
    console.error('No valid languages specified.');
    process.exit(1);
  }

  const stagingRoot = path.join('/tmp', opts.provider === 'neural' ? 'mestra_audio_staging_neural' : 'mestra_audio_staging');

  console.log(
    `[Studio TTS] provider=${opts.provider} | conc=${opts.concurrency} | Cast verified: ${voiceCheck.languageCount} languages, ${voiceCheck.uniqueEdgeVoices} unique actors`
  );

  const engine = opts.dryRun
    ? null
    : opts.provider === 'neural'
      ? loadMsEdgeTts(ROOT)
      : await createGeminiTtsClient();

  if (opts.mode === 'smoke') {
    await runSmokeTest(engine, stagingRoot, opts);
    return;
  }

  const includeLessons = opts.mode === 'pilot' || opts.mode === 'lessons' || opts.mode === 'all';
  const includeVocab = opts.mode === 'vocab' || opts.mode === 'all';

  const deadlineMs = opts.maxSeconds > 0 ? Date.now() + opts.maxSeconds * 1000 : Infinity;
  let grandTotalClips = 0;
  let grandSynthesized = 0;
  let stoppedForBudget = false;

  for (const lang of opts.langs) {
    if (stoppedForBudget) break;
    const narrator = STUDIO_VOICE_CAST[lang];
    const packsDir = path.join(AUDIO_ROOT, lang, 'packs');
    const ledger = new StagingLedger(stagingRoot, lang);
    let langSwappedAny = false;

    for (const lvl of opts.levels) {
      if (stoppedForBudget) break;
      const targets = extractLevelBundleTargets(ROOT, lang, lvl);

      if (includeLessons) {
        const coreItems = opts.maxClips > 0 ? targets.core.slice(0, opts.maxClips) : targets.core;
        const extraItems = opts.maxClips > 0 ? targets.lessonExtra.slice(0, opts.maxClips) : targets.lessonExtra;

        const r1 = await synthesizeBundle({
          engine,
          provider: opts.provider,
          ledger,
          narrator,
          model: opts.model,
          rate: opts.rate,
          items: coreItems,
          packPath: path.join(packsDir, `${lvl}.polpack`),
          levelTag: lvl,
          concurrency: opts.concurrency,
          delayMs: opts.delayMs,
          stageOnly: opts.stageOnly,
          dryRun: opts.dryRun,
          deadlineMs,
        });
        grandTotalClips += r1.total;
        grandSynthesized += r1.synthesized;
        if (!r1.skipped && !opts.stageOnly) langSwappedAny = true;
        if (r1.budgetHit) stoppedForBudget = true;

        if (!stoppedForBudget) {
          const r2 = await synthesizeBundle({
            engine,
            provider: opts.provider,
            ledger,
            narrator,
            model: opts.model,
            rate: opts.rate,
            items: extraItems,
            packPath: path.join(packsDir, `lesson_extra_${lvl}.polpack`),
            levelTag: `lesson_extra_${lvl}`,
            concurrency: opts.concurrency,
            delayMs: opts.delayMs,
            stageOnly: opts.stageOnly,
            dryRun: opts.dryRun,
            deadlineMs,
          });
          grandTotalClips += r2.total;
          grandSynthesized += r2.synthesized;
          if (!r2.skipped && !opts.stageOnly) {
            langSwappedAny = true;
            const stalePrefix = `lesson_extra_${lvl}_p`;
            for (const f of fs.readdirSync(packsDir)) {
              if (f.startsWith(stalePrefix) && f.endsWith('.polpack')) {
                fs.unlinkSync(path.join(packsDir, f));
                console.log(`  [CLEANED LEGACY] ${lang.toUpperCase()} ${f}`);
              }
            }
          }
          if (r2.budgetHit) stoppedForBudget = true;
        }
      }

      if (includeVocab && !stoppedForBudget) {
        for (const shard of targets.vocabShards) {
          if (stoppedForBudget) break;
          const items = opts.maxClips > 0 ? shard.items.slice(0, opts.maxClips) : shard.items;
          const rv = await synthesizeBundle({
            engine,
            provider: opts.provider,
            ledger,
            narrator,
            model: opts.model,
            rate: opts.rate,
            items,
            packPath: path.join(packsDir, shard.fileName),
            levelTag: shard.levelTag,
            concurrency: opts.concurrency,
            delayMs: opts.delayMs,
            stageOnly: opts.stageOnly,
            dryRun: opts.dryRun,
            deadlineMs,
          });
          grandTotalClips += rv.total;
          grandSynthesized += rv.synthesized;
          if (!rv.skipped && !opts.stageOnly) langSwappedAny = true;
          if (rv.budgetHit) stoppedForBudget = true;
        }
      }

      if (langSwappedAny && !opts.dryRun && !opts.stageOnly) {
        rebuildLanguageManifestV2(packsDir, lang, narrator.voiceName);
        console.log(`  [MANIFEST v2] Updated ${lang}/packs/index.json (new SHA-256 signatures live)`);
        langSwappedAny = false;
      }
    }
  }

  console.log(
    `\n${stoppedForBudget ? 'BUDGET_PAUSE' : 'Done'} (${opts.provider}/${opts.mode}): totalTargetClips=${grandTotalClips}, newlySynthesized=${grandSynthesized}`
  );
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('\n[Studio TTS Error]', err?.message || err);
    process.exit(1);
  });
