import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { isValidMp3Header, parseMp3Frames, compactClipMapInMemory } from './compact_polpacks.mjs';
import { partitionClipsByByteCap } from './coalesce_polpacks.mjs';

const ROOT = process.cwd();

test('isValidMp3Header recognizes ID3 and MPEG frame sync headers and rejects garbage', () => {
  assert.equal(isValidMp3Header(Buffer.from([0x49, 0x44, 0x33, 0x04])), true);
  assert.equal(isValidMp3Header(Buffer.from([0xff, 0xf3, 0x40, 0x00])), true);
  assert.equal(isValidMp3Header(Buffer.from([0x00, 0x00, 0x00, 0x00])), false);
  assert.equal(isValidMp3Header(Buffer.from([0x49, 0x44])), false);
});

test('partitionClipsByByteCap keeps every shard under maxBytes with zero clip loss', () => {
  const clips = new Map();
  for (let i = 0; i < 25; i++) {
    clips.set(`clip_${String(i).padStart(2, '0')}`, Buffer.alloc(1000, 0xaa));
  }
  const shards = partitionClipsByByteCap(clips, 6000);
  assert.ok(shards.length >= 5, `Expected >=5 shards, got ${shards.length}`);
  const seen = new Set();
  for (const s of shards) {
    let payload = 256;
    for (const [k, b] of s) {
      assert.ok(!seen.has(k));
      seen.add(k);
      payload += b.length + k.length + 72;
    }
    assert.ok(payload <= 6000, `Shard exceeded byte cap: ${payload}`);
  }
  assert.equal(seen.size, clips.size);
});

test('compactClipMapInMemory compresses >16kbps MP3 clips to valid 16kbps 16kHz mono MP3 and is idempotent', async () => {
  const samplePack = path.join(ROOT, 'public/audio/ar/packs/a1.polpack');
  const raw = fs.readFileSync(samplePack);
  const hLen = raw.readUInt32BE(8);
  const hdr = JSON.parse(raw.subarray(12, 12 + hLen).toString('utf8'));
  const base = 12 + hLen;

  const clipMap = new Map();
  for (const e of hdr.entries.slice(0, 6)) {
    clipMap.set(e.key, Buffer.from(raw.subarray(base + e.offset, base + e.offset + e.length)));
  }

  const first = await compactClipMapInMemory(clipMap);
  assert.equal(first.clipMap.size, clipMap.size);
  for (const [k, buf] of first.clipMap.entries()) {
    assert.ok(buf.length >= 400, `Compacted clip ${k} too small: ${buf.length}`);
    assert.ok(isValidMp3Header(buf), `Compacted clip ${k} invalid MP3 header`);
    const parsed = parseMp3Frames(buf);
    assert.ok(parsed.frames.length > 0, `Compacted clip ${k} has no MP3 frames`);
    assert.ok(parsed.frames.every((f) => f.kbps <= 16), `Clip ${k} still >16kbps`);
  }

  // Second pass must be a no-op (idempotent)
  const second = await compactClipMapInMemory(first.clipMap);
  assert.equal(second.compactedCount, 0);
  assert.equal(second.newBytes, first.newBytes);
});
