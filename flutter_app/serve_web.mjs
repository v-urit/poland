import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const distDir = path.join(__dirname, 'web_dist');
const buildDir = path.join(__dirname, 'build', 'web');
const nginxPort = Number(process.env.NGINX_PORT || 8080);
const requestedPort = Number(
  process.env.APP_PORT ||
    process.env.DEFAULT_APP_PORT ||
    (process.env.PORT && Number(process.env.PORT) !== nginxPort ? process.env.PORT : 3000)
);
const port = Number.isFinite(requestedPort) && requestedPort > 0 ? requestedPort : 3000;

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
// Zero runtime TTS generation: all audio clips are permanently pre-built inside the project.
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

function sendJson(res, status, obj) {
  const payload = JSON.stringify(obj);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  res.end(payload);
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
        'ETag': etag,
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
    'ETag': etag,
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

function resolveWebDir() {
  if (fs.existsSync(path.join(buildDir, 'index.html'))) return buildDir;
  if (fs.existsSync(path.join(distDir, 'index.html'))) return distDir;
  return null;
}

const server = http.createServer((req, res) => {
  try {
    const urlPath = (req.url || '/').split('?')[0];

    if ((req.method === 'GET' || req.method === 'HEAD') && urlPath === '/health') {
      if (req.method === 'HEAD') {
        res.writeHead(200, {
          'Content-Type': 'application/json; charset=utf-8',
          'Cache-Control': 'no-store',
        });
        res.end();
        return;
      }
      return sendJson(res, 200, { status: 'ok', staticAudioOnly: true });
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
            : (ext === '.polpack' ? 'public, max-age=86400' : 'no-cache');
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

    const webDir = resolveWebDir();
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
  <title>پولند — در حال آماده‌سازی پیش‌نمایش فلاتر</title>
  <style>
    body { margin: 0; font-family: system-ui, sans-serif; background: #58CC02; color: #fff; display: grid; place-items: center; min-height: 100vh; text-align: center; }
    .card { padding: 32px 28px; border-radius: 24px; background: rgba(255,255,255,0.14); backdrop-filter: blur(8px); max-width: 380px; }
    h1 { margin: 0 0 12px; font-size: 28px; }
    p { margin: 0; font-size: 15px; line-height: 1.7; opacity: 0.95; }
  </style>
</head>
<body>
  <div class="card">
    <h1>🐼 پولند</h1>
    <p>نسخه جدید فلاتر با انیمیشن‌های کامل در حال بیلد است... صفحه به‌صورت خودکار تازه‌سازی می‌شود.</p>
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

    let safePath = path.normalize(decodedPath).replace(/^(\.\.[/\\])+/, '');
    if (safePath === '/' || safePath === '') safePath = '/index.html';

    let filePath = path.join(webDir, safePath);
    if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
      filePath = path.join(webDir, 'index.html');
    }

    const stat = fs.statSync(filePath);
    const ext = path.extname(filePath).toLowerCase();
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Content-Length': stat.size,
      'Cache-Control': ext === '.html' || ext === '.js' ? 'no-cache' : 'public, max-age=3600',
    });
    if (req.method === 'HEAD') {
      res.end();
      return;
    }
    pipeStreamSafely(fs.createReadStream(filePath), res);
  } catch (err) {
    console.error('Request handling error:', err);
    if (!res.headersSent) {
      res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
    }
    res.end();
  }
});

server.on('error', (err) => {
  if (err && err.code === 'EADDRINUSE') {
    console.log(`Preview server already listening on port ${port}`);
    process.exit(0);
  }
  console.error('Poland Flutter Web preview server error:', err);
  process.exit(1);
});

server.listen(port, '0.0.0.0', () => {
  console.log(`Poland Flutter Web preview serving on http://0.0.0.0:${port}`);
});

function shutdown(signal) {
  console.log(`Received ${signal}, shutting down preview server...`);
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 2000).unref();
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
