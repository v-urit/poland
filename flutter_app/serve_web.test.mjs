import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { resolveWebDir } from './web_bundle.mjs';

function fixture(t) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'mestra-preview-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const app = path.join(root, 'flutter_app');
  fs.mkdirSync(app);
  return app;
}

function bundle(dir, label) {
  fs.mkdirSync(dir, { recursive: true });
  for (const name of ['index.html', 'flutter_bootstrap.js', 'main.dart.js']) {
    fs.writeFileSync(path.join(dir, name), label);
  }
}

test('build and preview use the same complete bundle, preferring fresh builds', (t) => {
  const app = fixture(t);
  const shipped = path.resolve(app, '..', 'web_dist');
  const build = path.join(app, 'build', 'web');
  assert.equal(resolveWebDir(app), undefined);
  bundle(shipped, 'shipped');
  assert.equal(resolveWebDir(app), shipped);
  bundle(build, 'fresh');
  assert.equal(resolveWebDir(app), build);
  fs.unlinkSync(path.join(build, 'main.dart.js'));
  assert.equal(resolveWebDir(app), shipped);
});

test('preview serves SPA links, revalidates assets and returns JSON for API errors',
  { timeout: 10000 }, async (t) => {
    const app = fixture(t);
    bundle(path.resolve(app, '..', 'web_dist'), 'Mestra preview');
    for (const name of ['serve_web', 'web_bundle', 'env_loader', 'kaya_coach_gateway', 'melipayamak_otp_service']) {
      fs.copyFileSync(new URL('./' + name + '.mjs', import.meta.url), path.join(app, name + '.mjs'));
    }
    const server = spawn(process.execPath, ['serve_web.mjs'], {
      cwd: app, env: { APP_HOST: '127.0.0.1', APP_PORT: '0' },
      stdio: ['ignore', 'pipe', 'inherit'],
    });
    t.after(() => server.kill());
    const [line] = await once(server.stdout, 'data');
    const base = line.toString().match(/http:\/\/127\.0\.0\.1:\d+/)[0];
    const page = await fetch(base + '/learn/lesson');
    assert.equal(await page.text(), 'Mestra preview');
    assert.equal(page.headers.get('x-content-type-options'), 'nosniff');
    const asset = await fetch(base + '/main.dart.js', { method: 'HEAD' });
    assert.match(asset.headers.get('content-type'), /javascript/);
    const cached = await fetch(base + '/main.dart.js', {
      headers: { 'If-None-Match': asset.headers.get('etag') },
    });
    assert.equal(cached.status, 304);
    for (const route of ['/assets/missing.json', '/api/v1/unknown']) {
      const missing = await fetch(base + route);
      assert.equal(missing.status, 404);
      assert.ok((await missing.json()).error);
    }
    const quota = await fetch(base + '/api/v1/coach/quota');
    assert.equal(quota.status, 401);
    assert.equal(quota.headers.get('cache-control'), 'no-store');
    const status = await fetch(base + '/api/v1/auth/otp/status');
    assert.equal(status.status, 200);
  });
