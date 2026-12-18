import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { KayaCoachGateway, clampText } from './kaya_coach_gateway.mjs';
import { MelipayamakOtpService } from './melipayamak_otp_service.mjs';
import { resolveWebDir } from './web_bundle.mjs';
import { loadServerEnv } from './env_loader.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

loadServerEnv({
  candidates: [
    path.join(__dirname, '..', '.env'),
    path.join(__dirname, '..', 'backend', '.env'),
    '/tmp/mestra_preview.env',
  ],
});

const kayaCoach = new KayaCoachGateway();
const melipayamakOtp = new MelipayamakOtpService();
let webDir = resolveWebDir();
const nginxPort = Number(process.env.NGINX_PORT || 8080);
const requestedPort = Number(
  process.env.APP_PORT ||
    process.env.DEFAULT_APP_PORT ||
    (process.env.PORT && Number(process.env.PORT) !== nginxPort ? process.env.PORT : 3000)
);
const port = Number.isFinite(requestedPort) && requestedPort >= 0 ? requestedPort : 3000;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.wasm': 'application/wasm',
  '.wav': 'audio/wav',
  '.mp3': 'audio/mpeg',
  '.polpack': 'application/octet-stream',
};

const AUDIO_ROOTS = [
  path.join(__dirname, '..', 'public', 'audio'),
  path.join(__dirname, '..', 'backend', 'assets', 'audio'),
  path.join(__dirname, 'assets', 'audio'),
];

// Lightweight in-memory offset index of pre-generated static `.polpack` archives per language.
const packIndexCache = new Map();

function loadLangPackIndex(lang) {
  let packsDir = null;
  for (const root of AUDIO_ROOTS) {
    const candidate = path.join(root, lang, 'packs');
    if (fs.existsSync(candidate) && fs.statSync(candidate).isDirectory()) {
      packsDir = candidate;
      break;
    }
  }
  if (!packsDir) return null;

  const packFiles = fs.readdirSync(packsDir).filter((f) => f.endsWith('.polpack')).sort();
  const sig = packFiles
    .map((f) => {
      const st = fs.statSync(path.join(packsDir, f));
      return `${f}:${st.size}:${Math.floor(st.mtimeMs)}`;
    })
    .join('|');

  const cached = packIndexCache.get(lang);
  if (cached && cached.sig === sig) return cached.clips;

  const clips = new Map();
  for (const f of packFiles) {
    const fullPath = path.join(packsDir, f);
    let fd;
    try {
      fd = fs.openSync(fullPath, 'r');
      const prefix = Buffer.alloc(12);
      if (fs.readSync(fd, prefix, 0, 12, 0) < 12) continue;
      if (prefix.toString('ascii', 0, 8) !== 'POLPACK1') continue;
      const headerLen = prefix.readUInt32BE(8);
      if (headerLen <= 0 || headerLen > 64 * 1024 * 1024) continue;
      const headerBuf = Buffer.alloc(headerLen);
      if (fs.readSync(fd, headerBuf, 0, headerLen, 12) < headerLen) continue;
      const header = JSON.parse(headerBuf.toString('utf8'));
      const payloadBase = 12 + headerLen;
      const st = fs.statSync(fullPath);
      for (const entry of header.entries || []) {
        if (!entry || typeof entry.key !== 'string') continue;
        clips.set(entry.key, {
          packPath: fullPath,
          start: payloadBase + entry.offset,
          length: entry.length,
          mtimeMs: st.mtimeMs,
        });
      }
    } catch {
      // Ignore malformed pack file
    } finally {
      if (fd !== undefined) {
        try { fs.closeSync(fd); } catch {}
      }
    }
  }

  packIndexCache.set(lang, { sig, clips });
  return clips;
}

function sendJson(res, status, obj, extraHeaders = {}) {
  const payload = JSON.stringify(obj);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    ...extraHeaders,
  });
  res.end(payload);
}

function readJsonBody(req, maxBytes = 32 * 1024) {
  return new Promise((resolve, reject) => {
    let total = 0;
    const chunks = [];
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > maxBytes) {
        reject(Object.assign(new Error('Payload too large'), { statusCode: 413 }));
        chunks.length = 0;
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      try {
        const raw = Buffer.concat(chunks).toString('utf8').trim();
        const payload = raw ? JSON.parse(raw) : {};
        if (!payload || Array.isArray(payload) || typeof payload !== 'object') {
          throw new TypeError('Expected JSON object');
        }
        resolve(payload);
      } catch {
        reject(Object.assign(new Error('Invalid JSON'), { statusCode: 400 }));
      }
    });
    req.on('error', reject);
  });
}

function resolveRequestId(req, bodyRequestId = '') {
  const candidate = clampText(
    bodyRequestId || req.headers['x-idempotency-key'] || req.headers['x-request-id'] || '',
    96
  );
  return candidate || crypto.randomUUID();
}

function isSensitiveDotfileRequest(urlPath) {
  const lowered = urlPath.toLowerCase();
  return (
    lowered === '/.env' ||
    lowered.startsWith('/.env.') ||
    lowered.includes('/.env') ||
    lowered.includes('/.git')
  );
}

function resolveStaticAudioFile(urlPath) {
  const rel = urlPath.replace(/^\/audio\/?/, '');
  if (!rel || rel.includes('..') || !/^[a-z]{2}\/(?:packs\/)?[a-zA-Z0-9_.\-]+$/.test(rel)) {
    return null;
  }
  for (const root of AUDIO_ROOTS) {
    const candidate = path.join(root, rel);
    if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) {
      return candidate;
    }
  }
  return null;
}

function resolveStaticPackClip(urlPath) {
  const match = /^\/audio\/([a-z]{2})\/([a-zA-Z0-9_\-]+)\.mp3$/.exec(urlPath);
  if (!match) return null;
  const [, lang, key] = match;
  const index = loadLangPackIndex(lang);
  if (!index) return null;
  return index.get(key) || null;
}

function pipeStreamSafely(stream, res) {
  stream.on('error', () => {
    if (!res.headersSent) {
      res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
    }
    res.end();
  });
  res.on('close', () => {
    if (!stream.destroyed) stream.destroy();
  });
  stream.pipe(res);
}

function serveByteRange(req, res, { filePath, baseOffset = 0, totalSize, contentType, etag, cacheControl }) {
  const rangeHeader = req.headers.range;
  if (rangeHeader && typeof rangeHeader === 'string' && rangeHeader.startsWith('bytes=')) {
    const match = /^bytes=(\d*)-(\d*)$/.exec(rangeHeader.trim());
    if (match) {
      let start = match[1] ? Number.parseInt(match[1], 10) : 0;
      let end = match[2] ? Number.parseInt(match[2], 10) : totalSize - 1;
      if (!match[1] && match[2]) {
        const suffixLen = Number.parseInt(match[2], 10);
        start = Math.max(0, totalSize - suffixLen);
        end = totalSize - 1;
      }
      if (Number.isNaN(start) || Number.isNaN(end) || start >= totalSize || start > end) {
        res.writeHead(416, {
          'Content-Range': `bytes */${totalSize}`,
          'Accept-Ranges': 'bytes',
        });
        res.end();
        return;
      }
      end = Math.min(end, totalSize - 1);
      const chunkLength = end - start + 1;
      res.writeHead(206, {
        'Content-Type': contentType,
        'Content-Length': chunkLength,
        'Content-Range': `bytes ${start}-${end}/${totalSize}`,
        'Accept-Ranges': 'bytes',
        ETag: etag,
        'Cache-Control': cacheControl,
      });
      if (req.method === 'HEAD') {
        res.end();
        return;
      }
      pipeStreamSafely(
        fs.createReadStream(filePath, {
          start: baseOffset + start,
          end: baseOffset + end,
        }),
        res
      );
      return;
    }
  }

  res.writeHead(200, {
    'Content-Type': contentType,
    'Content-Length': totalSize,
    'Accept-Ranges': 'bytes',
    ETag: etag,
    'Cache-Control': cacheControl,
  });
  if (req.method === 'HEAD') {
    res.end();
    return;
  }
  pipeStreamSafely(
    fs.createReadStream(filePath, {
      start: baseOffset,
      end: baseOffset + totalSize - 1,
    }),
    res
  );
}

const server = http.createServer(async (req, res) => {
  try {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'same-origin');
    res.setHeader('Permissions-Policy', 'camera=(), geolocation=(), microphone=(self)');
    if (req.url?.startsWith('/api/')) res.setHeader('Cache-Control', 'no-store');
    const parsedUrl = new URL(req.url || '/', 'http://127.0.0.1');
    const urlPath = parsedUrl.pathname;

    // Never serve .env or VCS dotfiles over HTTP
    if (isSensitiveDotfileRequest(urlPath)) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not Found');
      return;
    }

    if ((req.method === 'GET' || req.method === 'HEAD') && urlPath === '/health') {
      if (req.method === 'HEAD') {
        res.writeHead(200, {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'no-store',
        });
        res.end();
        return;
      }
      return sendJson(res, 200, {
        status: 'ok',
        staticAudioOnly: true,
        kayaCoachReady: kayaCoach.isConfigured,
        kayaModel: kayaCoach.model,
        kayaThinkingModel: kayaCoach.thinkingModel,
        smsOtpReady: melipayamakOtp.isConfigured,
        smsOtpProvider: 'melipayamak',
        smsOtpMode: melipayamakOtp.transportMode,
      });
    }

    // Melipayamak (ملی پیامک) Phone OTP Authentication Routes
    if (req.method === 'GET' && urlPath === '/api/v1/auth/otp/status') {
      return sendJson(res, 200, melipayamakOtp.getPublicStatus());
    }

    if (req.method === 'POST' && urlPath === '/api/v1/auth/otp/send') {
      let body;
      try {
        body = await readJsonBody(req, 8 * 1024);
      } catch (e) {
        return sendJson(res, e.statusCode || 400, { error: 'ساختار درخواست نامعتبر است.' });
      }
      const forwarded = String(req.headers['x-forwarded-for'] || '').split(',')[0].trim();
      const clientIp = forwarded || req.socket?.remoteAddress || 'unknown';
      const result = await melipayamakOtp.sendOtp({
        phone: body.phone,
        clientIp,
      });
      if (!result.ok) {
        return sendJson(res, result.status, {
          error: result.error,
          code: result.code,
          retryAfterSeconds: result.retryAfterSeconds ?? 0,
        });
      }
      return sendJson(res, 200, result.data);
    }

    if (req.method === 'POST' && urlPath === '/api/v1/auth/otp/verify') {
      let body;
      try {
        body = await readJsonBody(req, 8 * 1024);
      } catch (e) {
        return sendJson(res, e.statusCode || 400, { error: 'ساختار درخواست نامعتبر است.' });
      }
      const result = melipayamakOtp.verifyOtp({
        phone: body.phone,
        code: body.code,
        displayName: body.displayName,
        activeCourseId: body.activeCourseId,
      });
      if (!result.ok) {
        return sendJson(res, result.status, {
          error: result.error,
          code: result.code,
        });
      }
      return sendJson(res, result.status, result.data);
    }

    if ((req.method === 'GET' || req.method === 'PUT') && urlPath === '/api/v1/profile') {
      if (req.method === 'GET') {
        const profile = melipayamakOtp.getProfileByToken(req.headers.authorization);
        if (!profile) {
          return sendJson(res, 401, { error: 'نشست کاربری معتبر نیست؛ دوباره وارد شوید.' });
        }
        return sendJson(res, 200, { profile });
      }
      let body;
      try {
        body = await readJsonBody(req, 64 * 1024);
      } catch (e) {
        return sendJson(res, e.statusCode || 400, { error: 'ساختار درخواست نامعتبر است.' });
      }
      const profile = melipayamakOtp.syncProfileByToken(req.headers.authorization, body);
      if (!profile) {
        return sendJson(res, 401, { error: 'نشست کاربری معتبر نیست؛ دوباره وارد شوید.' });
      }
      return sendJson(res, 200, { profile });
    }

    // Match Go's authenticated coach routes and count quota by verified user.
    let userKey;
    if (urlPath.startsWith('/api/v1/coach/')) {
      const profile = melipayamakOtp.getProfileByToken(req.headers.authorization);
      if (!profile) {
        return sendJson(res, 401, { error: 'برای استفاده از مربی دوباره وارد شوید.' });
      }
      userKey = profile.id;
    }

    if (req.method === 'GET' && urlPath === '/api/v1/coach/quota') {
      return sendJson(res, 200, kayaCoach.getQuotaSnapshot(userKey, 'free'));
    }

    if (req.method === 'POST' && urlPath === '/api/v1/coach/managed-chat') {
      if (userKey) return sendJson(res, 403, { code: 'SUBSCRIPTION_REQUIRED', error: 'گفتگو در پیش‌نمایش رایگان فعال نیست.' });
      let body;
      try {
        body = await readJsonBody(req, 32 * 1024);
      } catch (e) {
        return sendJson(res, e.statusCode || 400, {
          error: e.statusCode === 413 ? 'حجم پیام بیش از حد مجاز است.' : 'ساختار درخواست نامعتبر است.',
        });
      }
      const requestId = resolveRequestId(req, typeof body.requestId === 'string' ? body.requestId : '');
      // Tier is always server-authoritative (free in preview mode; PostgreSQL users.subscription_tier in Go backend)
      const result = await kayaCoach.sendChat({
        userKey,
        tier: 'free',
        requestId,
        targetLanguage: body.targetLanguage,
        message: body.message ?? body.content,
        history: body.history,
        learnerSummary: body.learnerSummary,
        contextPrompt: body.contextPrompt,
        thinkingEnabled: body.thinkingEnabled === true,
      });
      const headers = { 'X-Request-Id': result.requestId || requestId };
      if (!result.ok) {
        return sendJson(
          res,
          result.status,
          {
            error: result.error,
            code: result.code,
            requestId: result.requestId || requestId,
            retryAfterSeconds: result.retryAfterSeconds ?? 0,
            quota: result.quota,
          },
          headers
        );
      }
      return sendJson(
        res,
        200,
        {
          requestId: result.requestId || requestId,
          reply: result.reply,
          detectedMistakes: Array.isArray(result.detectedMistakes) ? result.detectedMistakes : [],
          thinkingContent: result.thinkingContent,
          thinkingUsed: result.thinkingUsed === true,
          modelUsed: result.modelUsed,
          providerUsed: result.providerUsed,
          usage: result.usage,
          quota: result.quota,
        },
        headers
      );
    }

    if (req.method === 'POST' && urlPath === '/api/v1/coach/explain') {
      let body;
      try {
        body = await readJsonBody(req, 16 * 1024);
      } catch (e) {
        return sendJson(res, e.statusCode || 400, { error: 'ساختار درخواست نامعتبر است.' });
      }
      const requestId = resolveRequestId(req, typeof body.requestId === 'string' ? body.requestId : '');
      const prompt = [
        `زبان هدف: ${clampText(body.targetLanguage, 50)}`,
        `سوال: ${clampText(body.question, 250)}`,
        `پاسخ کاربر: ${clampText(body.userAnswer, 180)}`,
        `پاسخ صحیح: ${clampText(body.correctAnswer, 180)}`,
        'خیلی کوتاه، گرم و شفاف به فارسی توضیح بده چرا اشتباه شد و یک مثال کاربردی بزن.',
      ].join('\n');
      const result = await kayaCoach.sendChat({
        userKey,
        tier: 'free',
        requestId,
        targetLanguage: body.targetLanguage,
        message: prompt,
        thinkingEnabled: false,
      });
      const headers = { 'X-Request-Id': result.requestId || requestId };
      if (!result.ok) {
        return sendJson(
          res,
          result.status,
          {
            error: result.error,
            code: result.code,
            requestId: result.requestId || requestId,
            quota: result.quota,
          },
          headers
        );
      }
      return sendJson(
        res,
        200,
        {
          requestId: result.requestId || requestId,
          reply: result.reply,
          modelUsed: result.modelUsed,
          usage: result.usage,
          quota: result.quota,
        },
        headers
      );
    }

    if ((req.method === 'GET' || req.method === 'HEAD') && urlPath === '/flutter_service_worker.js') {
      const swReset =
        "self.addEventListener('install',()=>self.skipWaiting());" +
        "self.addEventListener('activate',e=>e.waitUntil(" +
        "caches.keys().then(k=>Promise.all(k.map(n=>caches.delete(n).catch(()=>false))))" +
        ".then(()=>self.registration.unregister().catch(()=>false))" +
        ".catch(()=>{})));";
      res.writeHead(200, {
        'Content-Type': 'application/javascript; charset=utf-8',
        'Cache-Control': 'no-store, no-cache, must-revalidate',
      });
      res.end(req.method === 'HEAD' ? undefined : swReset);
      return;
    }

    if ((req.method === 'GET' || req.method === 'HEAD') && urlPath.startsWith('/audio/')) {
      const audioFile = resolveStaticAudioFile(urlPath);
      if (audioFile) {
        const ext = path.extname(audioFile).toLowerCase();
        const stat = fs.statSync(audioFile);
        const etag = `"${stat.size.toString(16)}-${Math.floor(stat.mtimeMs).toString(16)}"`;
        const cacheControl =
          ext === '.mp3'
            ? 'public, max-age=31536000, immutable'
            : ext === '.polpack'
              ? 'public, max-age=86400'
              : 'no-cache';
        return serveByteRange(req, res, {
          filePath: audioFile,
          baseOffset: 0,
          totalSize: stat.size,
          contentType: MIME[ext] || 'application/octet-stream',
          etag,
          cacheControl,
        });
      }

      const packClip = resolveStaticPackClip(urlPath);
      if (packClip) {
        const etag = `"p-${packClip.start.toString(16)}-${packClip.length.toString(16)}-${Math.floor(packClip.mtimeMs).toString(16)}"`;
        return serveByteRange(req, res, {
          filePath: packClip.packPath,
          baseOffset: packClip.start,
          totalSize: packClip.length,
          contentType: 'audio/mpeg',
          etag,
          cacheControl: 'public, max-age=31536000, immutable',
        });
      }

      res.writeHead(404, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(req.method === 'HEAD' ? undefined : JSON.stringify({ error: 'Audio clip not found' }));
      return;
    }

    if (urlPath.startsWith('/api/')) {
      return sendJson(res, 404, { error: 'مسیر درخواستی در پیش‌نمایش موجود نیست.' });
    }
    if (!['GET', 'HEAD'].includes(req.method)) {
      return sendJson(res, 405, { error: 'روش نامعتبر است.' }, { Allow: 'GET, HEAD' });
    }
    webDir ??= resolveWebDir();
    if (!webDir) {
      res.writeHead(200, {
        'Content-Type': 'text/html; charset=utf-8',
        'Cache-Control': 'no-cache',
      });
      if (req.method === 'HEAD') {
        res.end();
        return;
      }
      res.end(`<!doctype html>
<html lang="fa" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta http-equiv="refresh" content="4" />
  <title>مِسترا — در حال آماده‌سازی پیش‌نمایش فلاتر</title>
  <style>
    body { margin: 0; font-family: system-ui, sans-serif; background: #58CC02; color: #fff; display: grid; place-items: center; min-height: 100vh; text-align: center; }
    .card { padding: 32px 28px; border-radius: 24px; background: rgba(255,255,255,0.14); backdrop-filter: blur(8px); max-width: 380px; }
    h1 { margin: 0 0 12px; font-size: 28px; }
    p { margin: 0; font-size: 15px; line-height: 1.7; opacity: 0.95; }
  </style>
</head>
<body>
  <div class="card">
    <h1>مِسترا</h1>
    <p>نسخه جدید فلاتر در حال بیلد است... صفحه به‌صورت خودکار تازه‌سازی می‌شود.</p>
  </div>
</body>
</html>`);
      return;
    }

    let decodedPath = urlPath;
    try {
      decodedPath = decodeURIComponent(urlPath);
    } catch {
      res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Bad Request');
      return;
    }

    if (decodedPath.includes('\0') || decodedPath.split('/').some((part) => part.startsWith('.'))) {
      return sendJson(res, 404, { error: 'پیدا نشد.' });
    }
    let safePath = path.normalize(decodedPath).replace(/^(\.\.[/\\])+/, '');
    if (safePath === '/' || safePath === '') safePath = '/index.html';

    let filePath = path.join(webDir, safePath);
    if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
      if (path.extname(safePath) || safePath.startsWith('/assets/')) {
        return sendJson(res, 404, { error: 'فایل پیدا نشد.' });
      }
      filePath = path.join(webDir, 'index.html');
    }

    const stat = fs.statSync(filePath);
    const ext = path.extname(filePath).toLowerCase();
    const etag = `"${stat.size.toString(16)}-${Math.floor(stat.mtimeMs).toString(16)}"`;
    const noCacheExts = new Set(['.html', '.js', '.json', '.otf', '.ttf', '.woff', '.woff2', '.wasm']);
    const cacheControl = noCacheExts.has(ext) ? 'no-cache' : 'public, max-age=3600';
    if (req.headers['if-none-match'] === etag) {
      res.writeHead(304, {
        ETag: etag,
        'Cache-Control': cacheControl,
      });
      res.end();
      return;
    }
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Content-Length': stat.size,
      ETag: etag,
      'Cache-Control': cacheControl,
    });
    if (req.method === 'HEAD') {
      res.end();
      return;
    }
    pipeStreamSafely(fs.createReadStream(filePath), res);
  } catch (err) {
    console.error('Request handling error', err.name);
    if (!res.headersSent) {
      res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
    }
    res.end();
  }
});

server.on('error', (err) => {
  if (err && err.code === 'EADDRINUSE') {
    console.log(`Preview server already listening on port ${port}`);
    process.exit(1);
  }
  console.error('Poland Flutter Web preview server error:', err);
  process.exit(1);
});

const host = process.env.APP_HOST || '0.0.0.0';
server.listen(port, host, () => {
  console.log(`Poland Flutter Web preview serving on http://${host}:${server.address().port}`);
});

function shutdown(signal) {
  console.log(`Received ${signal}, shutting down preview server...`);
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 2000).unref();
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
