import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import {
  ALL_LANGUAGES,
  STUDIO_BITRATE_KBPS,
  STUDIO_SAMPLE_RATE,
  STUDIO_VOICE_CAST,
  StagingLedger,
  buildClipId,
  extractLevelBundleTargets,
  inspectMp3BufferFast,
  masterAndValidateClipFastAsync,
  masterClipToStudioMp3,
  readPolpackEntries,
  rebuildLanguageManifestV2,
  runAudioQualityGate,
  validateUniqueVoiceCast,
  writePolpackAtomic,
} from './studio_tts_core.mjs';

function makeTestWav({ durationSec = 0.8, freqHz = 320, amplitude = 0.35, leadSilenceSec = 0.25, tailSilenceSec = 0.9 }) {
  const sr = 24000;
  const leadN = Math.round(leadSilenceSec * sr);
  const bodyN = Math.round(durationSec * sr);
  const tailN = Math.round(tailSilenceSec * sr);
  const totalSamples = leadN + bodyN + tailN;
  const pcmBytes = totalSamples * 2;
  const buf = Buffer.alloc(44 + pcmBytes);
  buf.write('RIFF', 0, 'ascii');
  buf.writeUInt32LE(36 + pcmBytes, 4);
  buf.write('WAVE', 8, 'ascii');
  buf.write('fmt ', 12, 'ascii');
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20); // PCM
  buf.writeUInt16LE(1, 22); // mono
  buf.writeUInt32LE(sr, 24);
  buf.writeUInt32LE(sr * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write('data', 36, 'ascii');
  buf.writeUInt32LE(pcmBytes, 40);

  for (let i = 0; i < bodyN; i++) {
    const t = i / sr;
    // Modulated speech-like harmonic envelope so it isn't a flat DC wave
    const env = Math.sin(Math.PI * (i / bodyN));
    const sample =
      amplitude *
      env *
      (0.65 * Math.sin(2 * Math.PI * freqHz * t) + 0.35 * Math.sin(2 * Math.PI * (freqHz * 2.02) * t));
    buf.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(sample * 32767))), 44 + (leadN + i) * 2);
  }
  return buf;
}

test('all 9 languages have 100% distinct voice actors (Gemini & Neural) and balanced male/female cast', () => {
  const check = validateUniqueVoiceCast(STUDIO_VOICE_CAST);
  assert.equal(check.valid, true, check.errors.join('; '));
  assert.equal(check.languageCount, 9);
  assert.equal(check.uniqueVoices, 9);
  assert.equal(check.uniqueEdgeVoices, 9);
  assert.ok(check.males >= 3 && check.females >= 3);

  const voiceNames = ALL_LANGUAGES.map((l) => STUDIO_VOICE_CAST[l].voiceName);
  const edgeVoices = ALL_LANGUAGES.map((l) => STUDIO_VOICE_CAST[l].edgeVoice);
  assert.equal(new Set(voiceNames).size, 9);
  assert.equal(new Set(edgeVoices).size, 9);
});

test('validateUniqueVoiceCast catches duplicate voice actors', () => {
  const brokenCast = {
    ...STUDIO_VOICE_CAST,
    hy: { ...STUDIO_VOICE_CAST.hy, voiceName: STUDIO_VOICE_CAST.en.voiceName },
  };
  const check = validateUniqueVoiceCast(brokenCast);
  assert.equal(check.valid, false);
  assert.ok(check.errors.some((e) => e.includes('Duplicate voiceName')));

  const brokenEdge = {
    ...STUDIO_VOICE_CAST,
    hy: { ...STUDIO_VOICE_CAST.hy, edgeVoice: STUDIO_VOICE_CAST.en.edgeVoice },
  };
  const edgeCheck = validateUniqueVoiceCast(brokenEdge);
  assert.equal(edgeCheck.valid, false);
  assert.ok(edgeCheck.errors.some((e) => e.includes('Duplicate edgeVoice')));
});

test('buildClipId produces canonical 24-hex SHA-256 matching Flutter contract', () => {
  const id = buildClipId('en', 'Sulafat', 'Hello');
  assert.equal(id.length, 24);
  assert.match(id, /^[0-9a-f]{24}$/);
  assert.equal(id, buildClipId('EN', 'Sulafat', '  Hello  '));
  assert.notEqual(id, buildClipId('es', 'Aoede', 'Hello'));
});

test('masterClipToStudioMp3 trims dead silence, preserves padding, encodes 64kbps @ 24kHz, and passes Quality Gate', () => {
  const wav = makeTestWav({ durationSec: 0.75, leadSilenceSec: 0.4, tailSilenceSec: 1.25, amplitude: 0.25 });
  const mp3 = masterClipToStudioMp3(wav);
  const gate = runAudioQualityGate(mp3, 'Good morning');
  assert.equal(gate.passed, true, gate.failures.join('; '));
  assert.equal(gate.metrics.codec, 'mp3');
  assert.equal(gate.metrics.sampleRate, STUDIO_SAMPLE_RATE);
  assert.equal(gate.metrics.channels, 1);
  assert.ok(gate.metrics.bitRate >= STUDIO_BITRATE_KBPS * 1000 - 2000);
  // 0.75s speech + ~0.18s padding should be ~0.95s, definitely NOT 2.4s with 1.25s dead tail!
  assert.ok(gate.metrics.durationSec < 1.35, `Expected trimmed duration < 1.35s, got ${gate.metrics.durationSec}`);
  assert.ok(gate.metrics.durationSec > 0.6, `Expected duration > 0.6s, got ${gate.metrics.durationSec}`);
});

test('masterClipToStudioMp3 handles ultra-short single-word clips cleanly without distortion', () => {
  const wav = makeTestWav({ durationSec: 0.28, leadSilenceSec: 0.1, tailSilenceSec: 0.5, amplitude: 0.18 });
  const mp3 = masterClipToStudioMp3(wav);
  const gate = runAudioQualityGate(mp3, 'Hi');
  assert.equal(gate.passed, true, gate.failures.join('; '));
  assert.ok(gate.metrics.maxVolumeDb > -6, `Expected normalized peak > -6 dB, got ${gate.metrics.maxVolumeDb}`);
});

test('runAudioQualityGate rejects silent audio and legacy 16kbps degraded MP3s', () => {
  // 1. Silent WAV -> rejected
  const silentWav = makeTestWav({ durationSec: 0.6, amplitude: 0.0 });
  const silentMp3 = masterClipToStudioMp3(silentWav);
  const silentGate = runAudioQualityGate(silentMp3, 'Hello');
  assert.equal(silentGate.passed, false);
  assert.ok(silentGate.failures.some((f) => f.toLowerCase().includes('silent') || f.toLowerCase().includes('quiet')));

  // 2. Legacy 16kbps @ 16kHz MP3 -> rejected
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'mestra-16k-'));
  try {
    const wavPath = path.join(tmpDir, 'in.wav');
    const badPath = path.join(tmpDir, 'bad16k.mp3');
    fs.writeFileSync(wavPath, makeTestWav({ durationSec: 0.7, amplitude: 0.4 }));
    spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', wavPath, '-ar', '16000', '-ac', '1', '-b:a', '16k', badPath]);
    const badBuf = fs.readFileSync(badPath);
    const badGate = runAudioQualityGate(badBuf, 'Hello');
    assert.equal(badGate.passed, false);
    assert.ok(badGate.failures.some((f) => f.includes('Sample rate too low') || f.includes('Bitrate too low')));
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('StagingLedger checkpoints, resumes cleanly, and atomic swap updates manifest v2 SHA-256', () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'mestra-stage-'));
  try {
    const stagingRoot = path.join(tmpDir, 'staging');
    const packsDir = path.join(tmpDir, 'packs');
    fs.mkdirSync(packsDir, { recursive: true });

    const mp3A = masterClipToStudioMp3(makeTestWav({ durationSec: 0.55, freqHz: 290 }));
    const mp3B = masterClipToStudioMp3(makeTestWav({ durationSec: 0.65, freqHz: 360 }));
    const keyA = buildClipId('en', 'Sulafat', 'Hello');
    const keyB = buildClipId('en', 'Sulafat', 'Good morning');

    // Simulate run 1 saving clip A and flushing
    const ledger1 = new StagingLedger(stagingRoot, 'en');
    ledger1.saveVerifiedClip(keyA, mp3A, { text: 'Hello', model: 'gemini-3.8-flash-lite-tts', voiceName: 'Sulafat', metrics: { durationSec: 0.7, bitRate: 64000, sampleRate: 24000 } });
    ledger1.flush();

    // Simulate interrupted run 2 resuming — clip A is already verified, only clip B needed
    const ledger2 = new StagingLedger(stagingRoot, 'en');
    assert.equal(ledger2.hasVerifiedClip(keyA), true);
    assert.equal(ledger2.hasVerifiedClip(keyB), false);
    ledger2.saveVerifiedClip(keyB, mp3B, { text: 'Good morning', model: 'gemini-3.8-flash-lite-tts', voiceName: 'Sulafat', metrics: { durationSec: 0.8, bitRate: 64000, sampleRate: 24000 } });
    ledger2.flush();

    // Atomic POLPACK1 swap + Manifest v2 build
    const clipMap = new Map([
      [keyA, ledger2.readStagedClip(keyA)],
      [keyB, ledger2.readStagedClip(keyB)],
    ]);
    const packPath = path.join(packsDir, 'a1.polpack');
    const meta1 = writePolpackAtomic({ packPath, courseId: 'en', levelCode: 'a1', voiceName: 'Sulafat', clipMap });
    const manifest1 = rebuildLanguageManifestV2(packsDir, 'en', 'Sulafat');
    assert.equal(manifest1.manifestVersion, 2);
    assert.equal(manifest1.levels.a1.totalLevelClips, 2);
    assert.equal(manifest1.levels.a1.files[0].sha256, meta1.sha256);

    // Re-read archive to verify byte-exact integrity
    const unpacked = readPolpackEntries(packPath);
    assert.equal(unpacked.clips.size, 2);
    assert.deepEqual(unpacked.clips.get(keyA), mp3A);
    assert.deepEqual(unpacked.clips.get(keyB), mp3B);

    // Re-swap with updated audio changes manifest SHA-256 (triggering automatic client refresh!)
    const mp3B2 = masterClipToStudioMp3(makeTestWav({ durationSec: 0.8, freqHz: 420 }));
    clipMap.set(keyB, mp3B2);
    const meta2 = writePolpackAtomic({ packPath, courseId: 'en', levelCode: 'a1', voiceName: 'Sulafat', clipMap });
    const manifest2 = rebuildLanguageManifestV2(packsDir, 'en', 'Sulafat');
    assert.notEqual(manifest2.levels.a1.files[0].sha256, manifest1.levels.a1.files[0].sha256);
    assert.equal(manifest2.levels.a1.files[0].sha256, meta2.sha256);
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('extractLevelBundleTargets extracts single-speed unique clips with zero _slow duplication across all 9 languages', () => {
  const rootDir = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
  for (const lang of ALL_LANGUAGES) {
    const res = extractLevelBundleTargets(rootDir, lang, 'a1');
    assert.ok(res.core.length > 50, `${lang} A1 core should have > 50 phrases, got ${res.core.length}`);
    assert.ok(res.vocabShards.length >= 1, `${lang} A1 should have vocab shards`);
    assert.equal(res.core.some((c) => c.key.endsWith('_slow')), false);
    assert.equal(res.lessonExtra.some((c) => c.key.endsWith('_slow')), false);
    // Ensure core and lessonExtra are strictly disjoint
    const coreSet = new Set(res.core.map((c) => c.key));
    for (const extra of res.lessonExtra) {
      assert.equal(coreSet.has(extra.key), false, `${lang} duplicate key between core and extra`);
    }
  }
});

test('masterAndValidateClipFastAsync masters to 64kbps @ 24kHz in one piped pass and rejects silence', async () => {
  const wav = makeTestWav({ durationSec: 0.72, leadSilenceSec: 0.35, tailSilenceSec: 1.1, amplitude: 0.25 });
  const res = await masterAndValidateClipFastAsync(wav, 'Good morning');
  assert.equal(res.passed, true, (res.failures || []).join('; '));
  assert.ok(Buffer.isBuffer(res.mp3Buffer));
  assert.equal(res.metrics.sampleRate, STUDIO_SAMPLE_RATE);
  assert.equal(res.metrics.channels, 1);
  assert.ok(res.metrics.bitRate >= STUDIO_BITRATE_KBPS * 1000 - 2000);
  assert.ok(res.metrics.durationSec < 1.35 && res.metrics.durationSec > 0.55);

  const parsed = inspectMp3BufferFast(res.mp3Buffer);
  assert.ok(parsed);
  assert.equal(parsed.sampleRate, STUDIO_SAMPLE_RATE);
  assert.equal(parsed.bitRate, res.metrics.bitRate);

  // Silent audio must be rejected
  const silentRes = await masterAndValidateClipFastAsync(makeTestWav({ durationSec: 0.5, amplitude: 0.0 }), 'Hi');
  assert.equal(silentRes.passed, false);
});

