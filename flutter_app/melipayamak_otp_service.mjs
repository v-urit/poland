/**
 * Server-side Melipayamak (ملی پیامک) Phone OTP Authentication Engine.
 *
 * Supports BOTH official Melipayamak Pattern/Shared OTP REST APIs:
 *  1. Recommended Console REST API (console.melipayamak.com/api/send/shared/{apiKey}):
 *     Requires ONLY `MELIPAYAMAK_API_KEY` + `MELIPAYAMAK_BODY_ID`.
 *  2. Classic Panel REST API (rest.payamak-panel.com/api/SendSMS/SendByBaseNumber):
 *     Auto-fallback when `MELIPAYAMAK_USERNAME` + `MELIPAYAMAK_PASSWORD` + `MELIPAYAMAK_BODY_ID` are set.
 *
 * Security guarantees:
 *  - Cryptographically random 6-digit OTP (`crypto.randomInt`), stored ONLY as HMAC-SHA256 digest.
 *  - Constant-time verification (`crypto.timingSafeEqual`), 2-minute TTL, strictly single-use.
 *  - Anti-SMS-bombing limits: 60s resend cooldown per phone, 8/day per phone, 15/hour per IP,
 *    and max 5 wrong guesses per challenge.
 *  - Hardcoded HTTPS Melipayamak endpoints only (zero SSRF surface); never logs API keys or OTP codes.
 */

import crypto from 'node:crypto';

export const MELIPAYAMAK_CONSOLE_SHARED_BASE = 'https://console.melipayamak.com/api/send/shared';
export const MELIPAYAMAK_CLASSIC_BASE_NUMBER_URL =
  'https://rest.payamak-panel.com/api/SendSMS/SendByBaseNumber';

export const OTP_DEFAULTS = Object.freeze({
  codeLength: 6,
  ttlMs: 120 * 1000, // 2 minutes
  resendCooldownMs: 60 * 1000, // 60 seconds
  maxVerifyAttempts: 5,
  maxDailySendsPerPhone: 8,
  maxHourlySendsPerIp: 15,
  jwtTtlSeconds: 30 * 24 * 3600, // 30 days
});

const PERSIAN_ARABIC_DIGITS = {
  '۰': '0',
  '۱': '1',
  '۲': '2',
  '۳': '3',
  '۴': '4',
  '۵': '5',
  '۶': '6',
  '۷': '7',
  '۸': '8',
  '۹': '9',
  '٠': '0',
  '١': '1',
  '٢': '2',
  '٣': '3',
  '٤': '4',
  '٥': '5',
  '٦': '6',
  '٧': '7',
  '٨': '8',
  '٩': '9',
};

export function toAsciiDigits(raw) {
  return String(raw ?? '').replace(/[۰-۹٠-٩]/g, (ch) => PERSIAN_ARABIC_DIGITS[ch] ?? ch);
}

/**
 * Normalizes any Iranian mobile format (+989..., 00989..., 989..., 9..., 09...) to `09XXXXXXXXX`.
 * Returns empty string if not a valid 11-digit Iranian mobile number.
 */
export function normalizeIranPhone(raw) {
  let digits = toAsciiDigits(raw).replace(/[\s\-().+]/g, '');
  if (digits.startsWith('0098')) {
    digits = '0' + digits.slice(4);
  } else if (digits.startsWith('98') && digits.length === 12) {
    digits = '0' + digits.slice(2);
  } else if (digits.length === 10 && digits.startsWith('9')) {
    digits = '0' + digits;
  }
  if (!/^09\d{9}$/.test(digits)) {
    return '';
  }
  return digits;
}

export function normalizeOtpCode(raw) {
  return toAsciiDigits(raw).replace(/\D/g, '');
}

export function maskIranPhone(phone) {
  if (!/^09\d{9}$/.test(phone)) return phone;
  return `${phone.slice(0, 4)}***${phone.slice(7)}`;
}

export function mapMelipayamakErrorFa(code) {
  switch (String(code ?? '').trim()) {
    case '-1':
      return 'دسترسی وب‌سرویس الگوی خدماتی در پنل ملی‌پیامک فعال نیست.';
    case '-2':
      return 'محدودیت تعداد شماره گیرنده در درخواست ملی‌پیامک.';
    case '-4':
      return 'کد الگو (MELIPAYAMAK_BODY_ID) نامعتبر است یا هنوز توسط ملی‌پیامک تأیید نشده است.';
    case '-5':
      return 'تعداد متغیرهای متن الگو با کد ارسالی مطابقت ندارد (الگو باید دقیقاً یک متغیر {0} داشته باشد).';
    case '-10':
      return 'در متن الگو نباید لینک وجود داشته باشد.';
    case '-110':
      return 'پنل ملی‌پیامک استفاده از ApiKey به‌جای رمز عبور را الزامی کرده است.';
    case '0':
      return 'نام کاربری یا رمز عبور / کلید API ملی‌پیامک نادرست است.';
    case '2':
      return 'اعتبار پیامکی پنل ملی‌پیامک کافی نیست.';
    case '35':
      return 'شماره در لیست سیاه مخابرات است؛ لطفاً از پترن خط خدماتی اشتراکی ملی‌پیامک استفاده کنید.';
    default:
      return 'ارسال پیامک از طریق ملی‌پیامک با خطا مواجه شد. لطفاً لحظاتی بعد دوباره تلاش کنید.';
  }
}

function base64UrlEncode(input) {
  const buf = Buffer.isBuffer(input) ? input : Buffer.from(String(input), 'utf8');
  return buf.toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

function base64UrlDecode(str) {
  const padded = String(str).replace(/-/g, '+').replace(/_/g, '/');
  const padLen = (4 - (padded.length % 4)) % 4;
  return Buffer.from(padded + '='.repeat(padLen), 'base64').toString('utf8');
}

export class MelipayamakOtpService {
  constructor(options = {}) {
    this.apiKey = String(options.apiKey ?? process.env.MELIPAYAMAK_API_KEY ?? '').trim();
    this.username = String(options.username ?? process.env.MELIPAYAMAK_USERNAME ?? '').trim();
    this.password = String(options.password ?? process.env.MELIPAYAMAK_PASSWORD ?? '').trim();
    const rawBodyId = String(options.bodyId ?? process.env.MELIPAYAMAK_BODY_ID ?? '').trim();
    this.bodyId = /^\d+$/.test(rawBodyId) ? Number.parseInt(rawBodyId, 10) : 0;

    // Server-only signing secrets (in-memory random fallback in dev/preview if JWT_SECRET unset)
    const envJwt = String(options.jwtSecret ?? process.env.JWT_SECRET ?? '').trim();
    this.jwtSecret = envJwt || crypto.randomBytes(32).toString('hex');
    this.otpHmacSecret = crypto
      .createHash('sha256')
      .update(`mestra_otp_v1::${this.jwtSecret}`)
      .digest();

    this.ttlMs = Number(options.ttlMs || OTP_DEFAULTS.ttlMs);
    this.resendCooldownMs = Number(options.resendCooldownMs || OTP_DEFAULTS.resendCooldownMs);
    this.maxVerifyAttempts = Number(options.maxVerifyAttempts || OTP_DEFAULTS.maxVerifyAttempts);
    this.maxDailySendsPerPhone = Number(
      options.maxDailySendsPerPhone || OTP_DEFAULTS.maxDailySendsPerPhone
    );
    this.maxHourlySendsPerIp = Number(
      options.maxHourlySendsPerIp || OTP_DEFAULTS.maxHourlySendsPerIp
    );

    this.fetchImpl = options.fetchImpl || globalThis.fetch;
    this.nowFn = options.nowFn || (() => Date.now());
    this.codeGenerator =
      options.codeGenerator || (() => String(crypto.randomInt(100000, 1000000)));

    this.challenges = new Map(); // phone -> { hash, expiresAtMs, resendAvailableAtMs, attempts }
    this.phoneDailySends = new Map(); // phone -> number[] (timestamps)
    this.ipHourlySends = new Map(); // ip -> number[] (timestamps)
    this.usersByPhone = new Map(); // phone -> user record (preview mode store)
    this.usersById = new Map(); // userId -> user record
  }

  /**
   * Returns active Melipayamak transport mode without exposing credentials.
   *  - 'console': Console REST API (`MELIPAYAMAK_API_KEY` + `MELIPAYAMAK_BODY_ID`)
   *  - 'classic': Classic REST API (`MELIPAYAMAK_USERNAME` + `MELIPAYAMAK_PASSWORD` + `MELIPAYAMAK_BODY_ID`)
   *  - 'unconfigured': Missing required env variables
   */
  get transportMode() {
    if (this.apiKey && this.bodyId > 0) return 'console';
    if (this.username && this.password && this.bodyId > 0) return 'classic';
    return 'unconfigured';
  }

  get isConfigured() {
    return this.transportMode !== 'unconfigured';
  }

  getPublicStatus() {
    return {
      configured: this.isConfigured,
      provider: 'melipayamak',
      mode: this.transportMode,
      codeLength: OTP_DEFAULTS.codeLength,
      ttlSeconds: Math.round(this.ttlMs / 1000),
      resendCooldownSeconds: Math.round(this.resendCooldownMs / 1000),
    };
  }

  _hashOtp(phone, code) {
    return crypto.createHmac('sha256', this.otpHmacSecret).update(`${phone}:${code}`).digest();
  }

  _pruneTimestamps(map, key, windowMs, now) {
    const existing = map.get(key) || [];
    const fresh = existing.filter((ts) => now - ts < windowMs);
    if (fresh.length === 0) {
      map.delete(key);
    } else {
      map.set(key, fresh);
    }
    return fresh;
  }

  _recordTimestamp(map, key, windowMs, now) {
    const list = this._pruneTimestamps(map, key, windowMs, now);
    list.push(now);
    map.set(key, list);
  }

  issueToken(userId) {
    const nowSec = Math.floor(this.nowFn() / 1000);
    const header = base64UrlEncode(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
    const payload = base64UrlEncode(
      JSON.stringify({
        sub: userId,
        iat: nowSec,
        exp: nowSec + OTP_DEFAULTS.jwtTtlSeconds,
      })
    );
    const sig = base64UrlEncode(
      crypto.createHmac('sha256', this.jwtSecret).update(`${header}.${payload}`).digest()
    );
    return `${header}.${payload}.${sig}`;
  }

  verifyToken(rawToken) {
    const token = String(rawToken ?? '').trim();
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const [header, payload, sig] = parts;
    const expected = base64UrlEncode(
      crypto.createHmac('sha256', this.jwtSecret).update(`${header}.${payload}`).digest()
    );
    const a = Buffer.from(sig);
    const b = Buffer.from(expected);
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      return null;
    }
    try {
      const claims = JSON.parse(base64UrlDecode(payload));
      const nowSec = Math.floor(this.nowFn() / 1000);
      if (!claims || typeof claims.sub !== 'string' || !claims.sub) return null;
      if (typeof claims.exp !== 'number' || claims.exp <= nowSec) return null;
      return claims.sub;
    } catch {
      return null;
    }
  }

  async _dispatchSmsViaMelipayamak(phone, code) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 15000);

    try {
      if (this.transportMode === 'console') {
        const endpoint = `${MELIPAYAMAK_CONSOLE_SHARED_BASE}/${encodeURIComponent(this.apiKey)}`;
        const res = await this.fetchImpl(endpoint, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            Accept: 'application/json',
          },
          body: JSON.stringify({
            bodyId: this.bodyId,
            to: phone,
            args: [code],
          }),
          signal: controller.signal,
        });

        const rawText = await res.text();
        let data = {};
        try {
          data = rawText ? JSON.parse(rawText) : {};
        } catch {
          data = {};
        }

        if (!res.ok) {
          return {
            ok: false,
            status: 502,
            error: mapMelipayamakErrorFa(data?.status ?? res.status),
          };
        }

        const recIdStr = String(data?.recId ?? '').trim();
        const statusText = String(data?.status ?? '').trim().toLowerCase();
        const hasValidRecId = /^\d{5,}$/.test(recIdStr) && recIdStr !== '0';
        const isExplicitError =
          !hasValidRecId &&
          (statusText.includes('error') ||
            statusText.includes('خطا') ||
            statusText.includes('نامعتبر') ||
            /^-\d+$/.test(recIdStr));

        if (!hasValidRecId && isExplicitError) {
          return {
            ok: false,
            status: 502,
            error: mapMelipayamakErrorFa(recIdStr || data?.status),
          };
        }
        return { ok: true, recId: recIdStr || 'sent' };
      }

      if (this.transportMode === 'classic') {
        const res = await this.fetchImpl(MELIPAYAMAK_CLASSIC_BASE_NUMBER_URL, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            Accept: 'application/json',
          },
          body: JSON.stringify({
            username: this.username,
            password: this.password,
            text: code,
            to: phone,
            bodyId: this.bodyId,
          }),
          signal: controller.signal,
        });

        const rawText = await res.text();
        let data = {};
        try {
          data = rawText ? JSON.parse(rawText) : {};
        } catch {
          data = {};
        }

        const valueStr = String(data?.Value ?? data?.value ?? '').trim();
        const retStatus = Number(data?.RetStatus ?? data?.retStatus ?? 0);
        const isSuccess =
          res.ok && ((retStatus === 1 && /^\d{10,}$/.test(valueStr)) || /^\d{15,}$/.test(valueStr));

        if (!isSuccess) {
          return {
            ok: false,
            status: 502,
            error: mapMelipayamakErrorFa(valueStr || retStatus),
          };
        }
        return { ok: true, recId: valueStr };
      }

      return {
        ok: false,
        status: 503,
        code: 'SMS_NOT_CONFIGURED',
        error:
          'سرویس پیامک ملی‌پیامک هنوز روی سرور پیکربندی نشده است. متغیرهای MELIPAYAMAK_API_KEY و MELIPAYAMAK_BODY_ID را در Secrets سرور قرار دهید.',
      };
    } catch {
      return {
        ok: false,
        status: 502,
        error: 'ارتباط با سامانه ملی‌پیامک برقرار نشد. لطفاً لحظاتی بعد دوباره تلاش کنید.',
      };
    } finally {
      clearTimeout(timer);
    }
  }

  async sendOtp({ phone: rawPhone, clientIp = 'unknown' }) {
    const phone = normalizeIranPhone(rawPhone);
    if (!phone) {
      return {
        ok: false,
        status: 400,
        code: 'INVALID_PHONE',
        error: 'شماره موبایل معتبر وارد کنید (مثلاً 09123456789).',
      };
    }

    if (!this.isConfigured) {
      return {
        ok: false,
        status: 503,
        code: 'SMS_NOT_CONFIGURED',
        error:
          'سرویس پیامک ملی‌پیامک هنوز روی سرور پیکربندی نشده است. متغیرهای MELIPAYAMAK_API_KEY و MELIPAYAMAK_BODY_ID را در Secrets سرور قرار دهید.',
      };
    }

    const now = this.nowFn();
    const existing = this.challenges.get(phone);
    if (existing && now < existing.resendAvailableAtMs) {
      const waitSec = Math.max(1, Math.ceil((existing.resendAvailableAtMs - now) / 1000));
      return {
        ok: false,
        status: 429,
        code: 'OTP_COOLDOWN',
        retryAfterSeconds: waitSec,
        error: `لطفاً ${waitSec} ثانیه دیگر برای ارسال مجدد کد صبر کنید.`,
      };
    }

    const phoneSends = this._pruneTimestamps(this.phoneDailySends, phone, 24 * 3600 * 1000, now);
    if (phoneSends.length >= this.maxDailySendsPerPhone) {
      return {
        ok: false,
        status: 429,
        code: 'OTP_DAILY_LIMIT',
        retryAfterSeconds: 3600,
        error: 'سقف روزانه دریافت کد تأیید برای این شماره پر شده است. لطفاً فردا دوباره تلاش کنید.',
      };
    }

    const ipKey = String(clientIp || 'unknown').slice(0, 80);
    const ipSends = this._pruneTimestamps(this.ipHourlySends, ipKey, 3600 * 1000, now);
    if (ipSends.length >= this.maxHourlySendsPerIp) {
      return {
        ok: false,
        status: 429,
        code: 'OTP_IP_LIMIT',
        retryAfterSeconds: 600,
        error: 'تعداد درخواست‌های کد تأیید از این دستگاه بیش از حد مجاز است. کمی بعد تلاش کنید.',
      };
    }

    const code = normalizeOtpCode(this.codeGenerator()).padStart(OTP_DEFAULTS.codeLength, '0');
    const smsRes = await this._dispatchSmsViaMelipayamak(phone, code);
    if (!smsRes.ok) {
      return smsRes;
    }

    this._recordTimestamp(this.phoneDailySends, phone, 24 * 3600 * 1000, now);
    this._recordTimestamp(this.ipHourlySends, ipKey, 3600 * 1000, now);
    this.challenges.set(phone, {
      hash: this._hashOtp(phone, code),
      expiresAtMs: now + this.ttlMs,
      resendAvailableAtMs: now + this.resendCooldownMs,
      attempts: 0,
    });

    return {
      ok: true,
      status: 200,
      data: {
        sent: true,
        phone,
        maskedPhone: maskIranPhone(phone),
        expiresInSeconds: Math.round(this.ttlMs / 1000),
        resendAfterSeconds: Math.round(this.resendCooldownMs / 1000),
        codeLength: OTP_DEFAULTS.codeLength,
        provider: 'melipayamak',
      },
    };
  }

  verifyOtp({ phone: rawPhone, code: rawCode, displayName = '', activeCourseId = 'en' }) {
    const phone = normalizeIranPhone(rawPhone);
    if (!phone) {
      return {
        ok: false,
        status: 400,
        code: 'INVALID_PHONE',
        error: 'شماره موبایل معتبر وارد کنید.',
      };
    }

    const code = normalizeOtpCode(rawCode);
    if (code.length !== OTP_DEFAULTS.codeLength) {
      return {
        ok: false,
        status: 400,
        code: 'INVALID_CODE_FORMAT',
        error: `کد تأیید باید دقیقاً ${OTP_DEFAULTS.codeLength} رقم باشد.`,
      };
    }

    const now = this.nowFn();
    const challenge = this.challenges.get(phone);
    if (!challenge || now > challenge.expiresAtMs) {
      this.challenges.delete(phone);
      return {
        ok: false,
        status: 400,
        code: 'OTP_EXPIRED',
        error: 'کد تأیید منقضی شده یا نامعتبر است؛ لطفاً کد جدید دریافت کنید.',
      };
    }

    if (challenge.attempts >= this.maxVerifyAttempts) {
      this.challenges.delete(phone);
      return {
        ok: false,
        status: 429,
        code: 'OTP_TOO_MANY_ATTEMPTS',
        error: 'تعداد تلاش‌های اشتباه بیش از حد مجاز است؛ لطفاً کد جدید دریافت کنید.',
      };
    }

    const candidateHash = this._hashOtp(phone, code);
    const matched =
      candidateHash.length === challenge.hash.length &&
      crypto.timingSafeEqual(candidateHash, challenge.hash);

    if (!matched) {
      challenge.attempts += 1;
      const left = Math.max(0, this.maxVerifyAttempts - challenge.attempts);
      if (left === 0) {
        this.challenges.delete(phone);
        return {
          ok: false,
          status: 429,
          code: 'OTP_TOO_MANY_ATTEMPTS',
          error: 'کد تأیید اشتباه بود و منقضی شد؛ لطفاً کد جدید دریافت کنید.',
        };
      }
      return {
        ok: false,
        status: 401,
        code: 'OTP_MISMATCH',
        error: `کد تأیید اشتباه است (${left} تلاش باقی‌مانده).`,
      };
    }

    // Strictly single-use: invalidate immediately upon match
    this.challenges.delete(phone);

    let user = this.usersByPhone.get(phone);
    let isNewUser = false;
    if (!user) {
      isNewUser = true;
      const cleanName = String(displayName ?? '').trim().slice(0, 50) || 'فراگیر مِسترا';
      const cleanCourse = /^[a-z]{2}$/.test(String(activeCourseId || '').trim())
        ? String(activeCourseId).trim()
        : 'en';
      const userId = `usr_${crypto.randomBytes(8).toString('hex')}`;
      const friendCode = `MST-${crypto.randomBytes(2).toString('hex').toUpperCase()}`;
      user = {
        id: userId,
        username: `u_${phone.slice(-6)}_${crypto.randomBytes(2).toString('hex')}`,
        email: '',
        phone,
        avatarUrl: '',
        authProvider: 'phone',
        displayName: cleanName,
        friendCode,
        activeCourseId: cleanCourse,
        totalXp: 0,
        weeklyXp: 0,
        leagueTier: 'BRONZE',
        streakDays: 1,
        lastActiveDay: Math.floor(now / 86400000),
        hearts: 5,
        gems: 150,
        streakFreezes: 1,
        doubleXpUntilMs: 0,
        lastFreeHeartRecoveryDay: 0,
        lessonProgress: {},
        timedBestScores: {},
        mistakes: [],
        dailyQuests: [],
      };
      this.usersByPhone.set(phone, user);
      this.usersById.set(userId, user);
    }

    const token = this.issueToken(user.id);
    return {
      ok: true,
      status: isNewUser ? 201 : 200,
      data: {
        token,
        profile: { ...user },
        isNewUser,
      },
    };
  }

  getProfileByToken(authHeader) {
    const raw = String(authHeader ?? '').trim();
    if (!raw.toLowerCase().startsWith('bearer ')) return null;
    const uid = this.verifyToken(raw.slice(7).trim());
    if (!uid) return null;
    const user = this.usersById.get(uid);
    return user ? { ...user } : null;
  }

  syncProfileByToken(authHeader, payload = {}) {
    const raw = String(authHeader ?? '').trim();
    if (!raw.toLowerCase().startsWith('bearer ')) return null;
    const uid = this.verifyToken(raw.slice(7).trim());
    if (!uid) return null;
    const user = this.usersById.get(uid);
    if (!user) return null;

    if (typeof payload.displayName === 'string' && payload.displayName.trim()) {
      user.displayName = payload.displayName.trim().slice(0, 50);
    }
    if (typeof payload.activeCourseId === 'string' && /^[a-z]{2}$/.test(payload.activeCourseId)) {
      user.activeCourseId = payload.activeCourseId;
    }
    if (typeof payload.totalXp === 'number' && payload.totalXp >= user.totalXp) {
      user.totalXp = Math.floor(payload.totalXp);
    }
    if (typeof payload.weeklyXp === 'number' && payload.weeklyXp >= user.weeklyXp) {
      user.weeklyXp = Math.floor(payload.weeklyXp);
    }
    if (typeof payload.streakDays === 'number' && payload.streakDays >= 1) {
      user.streakDays = Math.floor(payload.streakDays);
    }
    if (typeof payload.hearts === 'number') {
      user.hearts = Math.max(0, Math.min(5, Math.floor(payload.hearts)));
    }
    if (typeof payload.gems === 'number' && payload.gems >= 0) {
      user.gems = Math.floor(payload.gems);
    }
    if (payload.lessonProgress && typeof payload.lessonProgress === 'object') {
      user.lessonProgress = { ...user.lessonProgress, ...payload.lessonProgress };
    }
    return { ...user };
  }
}
