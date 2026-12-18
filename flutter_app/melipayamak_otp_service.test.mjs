import test from 'node:test';
import assert from 'node:assert/strict';
import {
  MelipayamakOtpService,
  normalizeIranPhone,
  normalizeOtpCode,
  maskIranPhone,
  MELIPAYAMAK_CONSOLE_SHARED_BASE,
  MELIPAYAMAK_CLASSIC_BASE_NUMBER_URL,
} from './melipayamak_otp_service.mjs';
import { loadServerEnv, parseCombinedSecrets } from './env_loader.mjs';

test('normalizeIranPhone handles Persian/Arabic digits, +98, 0098, 98, and rejects invalid numbers', () => {
  assert.equal(normalizeIranPhone('09123456789'), '09123456789');
  assert.equal(normalizeIranPhone('۰۹۱۲ ۳۴۵ ۶۷۸۹'), '09123456789');
  assert.equal(normalizeIranPhone('+98 912-345-6789'), '09123456789');
  assert.equal(normalizeIranPhone('00989123456789'), '09123456789');
  assert.equal(normalizeIranPhone('989123456789'), '09123456789');
  assert.equal(normalizeIranPhone('9123456789'), '09123456789');
  assert.equal(normalizeIranPhone('08123456789'), '');
  assert.equal(normalizeIranPhone('12345'), '');
  assert.equal(maskIranPhone('09123456789'), '0912***6789');
  assert.equal(normalizeOtpCode('۱۲۳۴۵۶'), '123456');
});

test('MelipayamakOtpService returns 503 when credentials are missing', async () => {
  const svc = new MelipayamakOtpService({ apiKey: '', username: '', password: '', bodyId: '' });
  assert.equal(svc.isConfigured, false);
  const res = await svc.sendOtp({ phone: '09123456789', clientIp: '1.2.3.4' });
  assert.equal(res.ok, false);
  assert.equal(res.status, 503);
  assert.equal(res.code, 'SMS_NOT_CONFIGURED');
});

test('MelipayamakOtpService Console REST mode sends OTP via shared pattern, enforces cooldown, verifies once, and signs JWT', async () => {
  let now = 1_700_000_000_000;
  const calls = [];
  const svc = new MelipayamakOtpService({
    apiKey: 'secret_test_key_123',
    bodyId: '254012',
    jwtSecret: 'test_jwt_secret_key_for_unit_tests',
    nowFn: () => now,
    codeGenerator: () => '482915',
    fetchImpl: async (url, init) => {
      calls.push({ url, body: JSON.parse(init.body) });
      return {
        ok: true,
        status: 200,
        text: async () => JSON.stringify({ recId: 1234567890123456, status: 'ارسال با موفقیت انجام شد' }),
      };
    },
  });

  assert.equal(svc.transportMode, 'console');

  const send1 = await svc.sendOtp({ phone: '۰۹۱۲۳۴۵۶۷۸۹', clientIp: '10.0.0.1' });
  assert.equal(send1.ok, true);
  assert.equal(send1.data.phone, '09123456789');
  assert.equal(send1.data.maskedPhone, '0912***6789');
  assert.equal('code' in send1.data, false); // OTP must NEVER leak in HTTP response

  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, `${MELIPAYAMAK_CONSOLE_SHARED_BASE}/secret_test_key_123`);
  assert.deepEqual(calls[0].body, {
    bodyId: 254012,
    to: '09123456789',
    args: ['482915'],
  });

  // Immediate resend blocked by 60s cooldown
  const sendCooldown = await svc.sendOtp({ phone: '09123456789', clientIp: '10.0.0.1' });
  assert.equal(sendCooldown.ok, false);
  assert.equal(sendCooldown.status, 429);
  assert.equal(sendCooldown.code, 'OTP_COOLDOWN');
  assert.equal(calls.length, 1);

  // Wrong code rejected with remaining attempts
  const badVerify = svc.verifyOtp({ phone: '09123456789', code: '000000' });
  assert.equal(badVerify.ok, false);
  assert.equal(badVerify.status, 401);
  assert.equal(badVerify.code, 'OTP_MISMATCH');

  // Correct code (with Persian digits!) succeeds, creates user, issues JWT
  const okVerify = svc.verifyOtp({
    phone: '+989123456789',
    code: '۴۸۲۹۱۵',
    displayName: 'امین',
    activeCourseId: 'en',
  });
  assert.equal(okVerify.ok, true);
  assert.equal(okVerify.status, 201);
  assert.equal(okVerify.data.isNewUser, true);
  assert.equal(okVerify.data.profile.phone, '09123456789');
  assert.equal(okVerify.data.profile.authProvider, 'phone');
  assert.equal(okVerify.data.profile.displayName, 'امین');
  assert.ok(okVerify.data.token.split('.').length === 3);

  // Bearer token authenticates profile retrieval
  const prof = svc.getProfileByToken(`Bearer ${okVerify.data.token}`);
  assert.equal(prof?.phone, '09123456789');

  // Replaying same OTP code fails (strictly single-use)
  const replay = svc.verifyOtp({ phone: '09123456789', code: '482915' });
  assert.equal(replay.ok, false);
  assert.equal(replay.code, 'OTP_EXPIRED');

  // After 61s, resend works and returning user gets isNewUser = false
  now += 61_000;
  const send2 = await svc.sendOtp({ phone: '09123456789', clientIp: '10.0.0.1' });
  assert.equal(send2.ok, true);
  const okReturning = svc.verifyOtp({ phone: '09123456789', code: '482915' });
  assert.equal(okReturning.ok, true);
  assert.equal(okReturning.data.isNewUser, false);
  assert.equal(okReturning.data.profile.id, okVerify.data.profile.id);
});

test('MelipayamakOtpService Classic REST fallback calls SendByBaseNumber and maps Melipayamak errors', async () => {
  const calls = [];
  const svc = new MelipayamakOtpService({
    username: 'demo_user',
    password: 'demo_password',
    bodyId: '98765',
    codeGenerator: () => '771122',
    fetchImpl: async (url, init) => {
      calls.push({ url, body: JSON.parse(init.body) });
      return {
        ok: true,
        status: 200,
        text: async () => JSON.stringify({ Value: '-4', RetStatus: 0, StrRetStatus: 'InvalidBodyId' }),
      };
    },
  });

  assert.equal(svc.transportMode, 'classic');
  const res = await svc.sendOtp({ phone: '09351112233', clientIp: '10.0.0.2' });
  assert.equal(res.ok, false);
  assert.equal(res.status, 502);
  assert.match(res.error, /ارسال کد تأیید با مشکل مواجه شد/);
  assert.doesNotMatch(res.error, /MELIPAYAMAK|Secrets|API_KEY|BODY_ID/i);
  assert.equal(calls[0].url, MELIPAYAMAK_CLASSIC_BASE_NUMBER_URL);
  assert.deepEqual(calls[0].body, {
    username: 'demo_user',
    password: 'demo_password',
    text: '771122',
    to: '09351112233',
    bodyId: 98765,
  });
});

test('MelipayamakOtpService locks challenge after 5 wrong guesses and rejects expired OTPs', async () => {
  let now = 1_700_000_000_000;
  const svc = new MelipayamakOtpService({
    apiKey: 'k_1',
    bodyId: '100',
    nowFn: () => now,
    codeGenerator: () => '654321',
    fetchImpl: async () => ({
      ok: true,
      status: 200,
      text: async () => JSON.stringify({ recId: 9999999999999999 }),
    }),
  });

  await svc.sendOtp({ phone: '09190001122', clientIp: '10.0.0.3' });
  for (let i = 0; i < 4; i++) {
    const r = svc.verifyOtp({ phone: '09190001122', code: '111111' });
    assert.equal(r.status, 401);
  }
  const fifth = svc.verifyOtp({ phone: '09190001122', code: '111111' });
  assert.equal(fifth.status, 429);
  assert.equal(fifth.code, 'OTP_TOO_MANY_ATTEMPTS');

  // Even the right code no longer works after lockout
  const afterLock = svc.verifyOtp({ phone: '09190001122', code: '654321' });
  assert.equal(afterLock.ok, false);
  assert.equal(afterLock.code, 'OTP_EXPIRED');

  // Expiry check after 121s
  now += 65_000;
  await svc.sendOtp({ phone: '09190001122', clientIp: '10.0.0.3' });
  now += 121_000;
  const expired = svc.verifyOtp({ phone: '09190001122', code: '654321' });
  assert.equal(expired.ok, false);
  assert.equal(expired.code, 'OTP_EXPIRED');
});

test('loadServerEnv unpacks single-slot MESTRA_SECRETS JSON and KEY=VALUE without overwriting explicit vars', () => {
  const jsonEnv = {
    MESTRA_SECRETS: JSON.stringify({
      MELIPAYAMAK_USERNAME: 'demo_user',
      MELIPAYAMAK_PASSWORD: 'demo_password',
      MELIPAYAMAK_BODY_ID: 412225,
      KAYA_API_KEY: 'demo_kaya_key',
    }),
    MELIPAYAMAK_BODY_ID: '999999',
  };
  loadServerEnv({ targetEnv: jsonEnv });
  assert.equal(jsonEnv.MELIPAYAMAK_USERNAME, 'demo_user');
  assert.equal(jsonEnv.MELIPAYAMAK_PASSWORD, 'demo_password');
  assert.equal(jsonEnv.KAYA_API_KEY, 'demo_kaya_key');
  assert.equal(jsonEnv.MELIPAYAMAK_BODY_ID, '999999');

  const kvParsed = parseCombinedSecrets('MELIPAYAMAK_USERNAME=u1;MELIPAYAMAK_PASSWORD=p1\nKAYA_API_KEY="k1"');
  assert.deepEqual(kvParsed, {
    MELIPAYAMAK_USERNAME: 'u1',
    MELIPAYAMAK_PASSWORD: 'p1',
    KAYA_API_KEY: 'k1',
  });

  // Also works cleanly if user pasted the JSON bundle into MELIPAYAMAK_API_KEY slot
  const aliasEnv = {
    MELIPAYAMAK_API_KEY: JSON.stringify({
      MELIPAYAMAK_USERNAME: 'u2',
      MELIPAYAMAK_PASSWORD: 'p2',
      MELIPAYAMAK_BODY_ID: '412225',
    }),
  };
  loadServerEnv({ targetEnv: aliasEnv });
  assert.equal(aliasEnv.MELIPAYAMAK_API_KEY, undefined);
  assert.equal(aliasEnv.MELIPAYAMAK_USERNAME, 'u2');
  assert.equal(aliasEnv.MELIPAYAMAK_PASSWORD, 'p2');
  assert.equal(aliasEnv.MELIPAYAMAK_BODY_ID, '412225');
});

