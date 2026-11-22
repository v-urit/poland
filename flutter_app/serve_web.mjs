import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const distDir = path.join(__dirname, 'web_dist');
const buildDir = path.join(__dirname, 'build', 'web');
const port = Number(process.env.APP_PORT || 3000);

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
};

const DEFAULT_VOICE_BY_LANG = {
  en: 'Sulafat',
  es: 'Aoede',
  de: 'Orus',
  zh: 'Zephyr',
  ar: 'Charon',
  ru: 'Kore',
  fr: 'Leda',
  tr: 'Puck',
  hy: 'Vindemiatrix',
};

const LANG_PROMPT_SPEC = {
  en: 'standard American English with crisp, natural studio articulation',
  es: 'standard clear Spanish with pure vowels and distinct, natural consonant pronunciation',
  de: 'standard Hochdeutsch German with crisp consonant endings and exact umlaut pronunciation',
  zh: 'standard Putonghua Mandarin Chinese with accurate, crystal-clear tones and natural pacing',
  ar: 'clear Modern Standard Arabic (Al-Fusha) with accurate vowel articulation and distinct consonants',
  ru: 'standard Moscow Russian with accurate word stress and crisp consonant pronunciation',
  fr: 'standard Metropolitan French with natural liaisons, clear nasal vowels, and crisp enunciation',
  tr: 'standard Istanbul Turkish with pure vowel harmony, crisp consonants, and natural soft-g lengthening',
  hy: 'standard Eastern Armenian (Yerevan) with clear consonant distinctions and natural intonation',
};

const ALLOWED_VOICES = new Set(Object.values(DEFAULT_VOICE_BY_LANG));

// Bounded server-side LRU cache for studio TTS clips (100 MB cap, lazy on-demand)
const TTS_LRU_MAX_BYTES = 100 * 1024 * 1024;
const ttsCache = new Map();
let ttsCacheTotalBytes = 0;

function getCachedTTS(key) {
  const entry = ttsCache.get(key);
  if (!entry) return null;
  ttsCache.delete(key);
  ttsCache.set(key, entry);
  return entry;
}

function setCachedTTS(key, entry) {
  const byteSize = Buffer.byteLength(entry.audioBase64, 'utf8');
  if (byteSize > TTS_LRU_MAX_BYTES) return;
  const prev = ttsCache.get(key);
  if (prev) {
    ttsCacheTotalBytes -= prev.byteSize;
    ttsCache.delete(key);
  }
  while (ttsCache.size > 0 && ttsCacheTotalBytes + byteSize > TTS_LRU_MAX_BYTES) {
    const oldestKey = ttsCache.keys().next().value;
    const removed = ttsCache.get(oldestKey);
    ttsCache.delete(oldestKey);
    if (removed) ttsCacheTotalBytes -= removed.byteSize;
  }
  ttsCache.set(key, { ...entry, byteSize });
  ttsCacheTotalBytes += byteSize;
}

function sendJson(res, status, obj) {
  const payload = JSON.stringify(obj);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  res.end(payload);
}

function readBody(req, limitBytes = 32 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (chunk) => {
      total += chunk.length;
      if (total > limitBytes) {
        reject(new Error('Body too large'));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

async function handleStudioTTS(req, res) {
  const apiKey = (process.env.GEMINI_API_KEY || '').trim();
  if (!apiKey) {
    return sendJson(res, 503, {
      error: 'کلید GEMINI_API_KEY روی سرور تنظیم نشده است',
    });
  }

  let body;
  try {
    const raw = await readBody(req);
    body = JSON.parse(raw || '{}');
  } catch {
    return sendJson(res, 400, { error: 'درخواست نامعتبر' });
  }

  const cleanText = String(body.text || '').trim();
  if (!cleanText || cleanText.length > 400) {
    return sendJson(res, 400, { error: 'متن صوتی نامعتبر است' });
  }

  const languageTag = String(body.languageTag || 'en-US').trim();
  const langCode = languageTag.toLowerCase().split('-')[0];
  const slow = Boolean(body.slow);
  const requestedVoice = String(body.voiceName || '').trim();
  const voice = ALLOWED_VOICES.has(requestedVoice)
    ? requestedVoice
    : (DEFAULT_VOICE_BY_LANG[langCode] || 'Sulafat');
  const spec = LANG_PROMPT_SPEC[langCode] || LANG_PROMPT_SPEC.en;

  const cacheKey = crypto
    .createHash('sha256')
    .update(`studio_v5|${languageTag}|${voice}|${slow}|${cleanText}`)
    .digest('hex');

  const hit = getCachedTTS(cacheKey);
  if (hit) {
    return sendJson(res, 200, {
      audioBase64: hit.audioBase64,
      sampleRate: 24000,
      mimeType: hit.mimeType,
      cached: true,
    });
  }

  const ttsPrompt = slow
    ? `Read the following text slowly, clearly, and distinctly word by word in ${spec}. Output only the spoken phrase: ${cleanText}`
    : `Read the following text warmly, clearly, and naturally in ${spec}. Output only the spoken phrase: ${cleanText}`;

  const primaryModel = (process.env.GEMINI_TTS_MODEL || 'gemini-3.8-flash-lite-tts').trim();
  const modelsToTry = primaryModel === 'gemini-2.5-flash-preview-tts'
    ? [primaryModel]
    : [primaryModel, 'gemini-2.5-flash-preview-tts'];

  let lastStatus = 502;
  for (const model of modelsToTry) {
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(apiKey)}`;
    try {
      const upstream = await fetch(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': 'aistudio-build',
        },
        body: JSON.stringify({
          contents: [{ role: 'user', parts: [{ text: ttsPrompt }] }],
          generationConfig: {
            responseModalities: ['AUDIO'],
            speechConfig: {
              voiceConfig: {
                prebuiltVoiceConfig: { voiceName: voice },
              },
            },
          },
        }),
      });
      lastStatus = upstream.status;
      if (upstream.status === 404 || upstream.status === 400) continue;
      if (!upstream.ok) {
        return sendJson(res, 503, { error: `خطای سرویس صوتی (${upstream.status})` });
      }
      const parsed = await upstream.json();
      const candidates = Array.isArray(parsed?.candidates) ? parsed.candidates : [];
      for (const c of candidates) {
        const parts = Array.isArray(c?.content?.parts) ? c.content.parts : [];
        for (const p of parts) {
          const data = p?.inlineData?.data;
          if (typeof data === 'string' && data.length > 0) {
            const head = Buffer.from(data.slice(0, 12), 'base64');
            const isWav = head.length >= 4 && head.toString('ascii', 0, 4) === 'RIFF';
            const mimeType = isWav ? 'audio/wav' : 'audio/pcm';
            setCachedTTS(cacheKey, { audioBase64: data, mimeType });
            return sendJson(res, 200, {
              audioBase64: data,
              sampleRate: 24000,
              mimeType,
              cached: false,
            });
          }
        }
      }
    } catch {
      return sendJson(res, 503, { error: 'خطا در ارتباط با سرویس صدای استودیویی' });
    }
  }
  return sendJson(res, 503, { error: `خطای سرویس صوتی (${lastStatus})` });
}

function resolveStaticAudioFile(urlPath) {
  const rel = urlPath.replace(/^\/audio\/?/, '');
  if (!rel || rel.includes('..') || !/^[a-z]{2}\/[a-zA-Z0-9_.\-]+$/.test(rel)) {
    return null;
  }
  const roots = [
    path.join(__dirname, '..', 'public', 'audio'),
    path.join(__dirname, '..', 'backend', 'assets', 'audio'),
    path.join(__dirname, 'assets', 'audio'),
  ];
  for (const root of roots) {
    const candidate = path.join(root, rel);
    if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) {
      return candidate;
    }
  }
  return null;
}

function resolveWebDir() {
  if (fs.existsSync(path.join(buildDir, 'index.html'))) return buildDir;
  if (fs.existsSync(path.join(distDir, 'index.html'))) return distDir;
  return null;
}

const server = http.createServer((req, res) => {
  const urlPath = (req.url || '/').split('?')[0];

  if (req.method === 'GET' && urlPath === '/health') {
    return sendJson(res, 200, { status: 'ok', ttsReady: Boolean(process.env.GEMINI_API_KEY) });
  }
  if (req.method === 'POST' && urlPath === '/api/v1/tts') {
    handleStudioTTS(req, res);
    return;
  }
  if (req.method === 'GET' && urlPath.startsWith('/audio/')) {
    const audioFile = resolveStaticAudioFile(urlPath);
    if (!audioFile) {
      res.writeHead(404, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ error: 'Audio clip not found' }));
      return;
    }
    const ext = path.extname(audioFile).toLowerCase();
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Cache-Control': ext === '.mp3' ? 'public, max-age=31536000, immutable' : 'no-cache',
    });
    fs.createReadStream(audioFile).pipe(res);
    return;
  }

  const webDir = resolveWebDir();
  if (!webDir) {
    res.writeHead(200, {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'no-cache',
    });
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

  let safePath = path.normalize(decodeURIComponent(urlPath)).replace(/^(\.\.[/\\])+/, '');
  if (safePath === '/' || safePath === '') safePath = '/index.html';

  let filePath = path.join(webDir, safePath);
  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    filePath = path.join(webDir, 'index.html');
  }

  const ext = path.extname(filePath).toLowerCase();
  res.writeHead(200, {
    'Content-Type': MIME[ext] || 'application/octet-stream',
    'Cache-Control': ext === '.html' || ext === '.js' ? 'no-cache' : 'public, max-age=3600',
  });
  fs.createReadStream(filePath).pipe(res);
});

server.listen(port, '0.0.0.0', () => {
  console.log(`Poland Flutter Web preview serving on http://0.0.0.0:${port}`);
});
