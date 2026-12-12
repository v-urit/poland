import test from 'node:test';
import assert from 'node:assert/strict';
import {
  COACH_MVP_LIMITS,
  DEFAULT_MODEL,
  KayaCoachGateway,
  STATIC_ORA_SYSTEM_PREFIX,
  SUBSCRIPTION_TIERS,
  buildKayaChatPayload,
  buildOraSystemPrompt,
  estimateTokens,
  extractCoachMistakes,
  normalizeLearnerSummary,
  parseKayaChatResponse,
  trimConversationHistory,
} from './kaya_coach_gateway.mjs';

test('trimConversationHistory caps both message count (10) AND token budget', () => {
  const fifty = Array.from({ length: 50 }, (_, i) => ({
    role: i % 2 === 0 ? 'user' : 'assistant',
    content: `msg-${i + 1}`,
  }));
  const trimmed = trimConversationHistory(fifty, 10, 1200);
  assert.equal(trimmed.length, 10);
  assert.equal(trimmed[0].content, 'msg-41');
  assert.equal(trimmed[9].content, 'msg-50');

  // Very long Persian messages must be trimmed by token budget even when count <= 10
  const longPersian = Array.from({ length: 10 }, (_, i) => ({
    role: i % 2 === 0 ? 'user' : 'assistant',
    content: `پیام طولانی شماره ${i + 1}: ` + 'توضیح گرامر و مثال‌های کاربردی برای تمرین روزانه زبان '.repeat(10),
  }));
  const budgetTrimmed = trimConversationHistory(longPersian, 10, 450);
  assert.ok(budgetTrimmed.length < 10);
  assert.ok(budgetTrimmed.length >= 1);
  assert.ok(budgetTrimmed[budgetTrimmed.length - 1].content.includes('شماره 10'));
  const totalEst = budgetTrimmed.reduce((acc, m) => acc + estimateTokens(m.content), 0);
  assert.ok(totalEst <= 450);
});

test('normalizeLearnerSummary keeps at most 3 concise lines', () => {
  const raw = 'Line 1: Level A2\nLine 2: 14 lessons done\nLine 3: Mistakes: articles\nLine 4: Should be dropped';
  const summary = normalizeLearnerSummary(raw);
  const lines = summary.split('\n');
  assert.equal(lines.length, 3);
  assert.equal(summary.includes('Line 4'), false);
});

test('buildOraSystemPrompt keeps identical immutable static prefix for prompt caching', () => {
  const sysEn = buildOraSystemPrompt({
    targetLanguage: 'انگلیسی (English)',
    learnerSummary: 'Level A1\n2 lessons done\nMistakes: none',
  });
  const sysDe = buildOraSystemPrompt({
    targetLanguage: 'آلمانی (Deutsch)',
    learnerSummary: 'Level B1\n40 lessons done\nMistakes: der/die/das',
  });
  assert.ok(sysEn.startsWith(STATIC_ORA_SYSTEM_PREFIX));
  assert.ok(sysDe.startsWith(STATIC_ORA_SYSTEM_PREFIX));
  assert.equal(
    sysEn.slice(0, STATIC_ORA_SYSTEM_PREFIX.length),
    sysDe.slice(0, STATIC_ORA_SYSTEM_PREFIX.length)
  );
});

test('buildKayaChatPayload enforces z-ai/glm-5.3-flash default, max_tokens 450/500, and low thinking budget', () => {
  assert.equal(DEFAULT_MODEL, 'z-ai/glm-5.3-flash');
  const sys = buildOraSystemPrompt({
    targetLanguage: 'آلمانی (Deutsch)',
    learnerSummary: 'سطح A2\n۱۲ درس کامل شده\nاشتباهات: جنسیت اسم‌ها',
  });
  assert.ok(sys.includes('LEARNER SNAPSHOT'));

  const standard = buildKayaChatPayload({
    model: DEFAULT_MODEL,
    systemPrompt: sys,
    history: [],
    userMessage: 'تفاوت der و die چیه؟',
    thinkingEnabled: false,
  });
  assert.equal(standard.model, 'z-ai/glm-5.3-flash');
  assert.equal(standard.max_tokens, COACH_MVP_LIMITS.maxTokensStandard);
  assert.equal(standard.reasoning.effort, 'minimal');
  assert.equal(standard.reasoning_effort, undefined);

  const deep = buildKayaChatPayload({
    model: DEFAULT_MODEL,
    systemPrompt: sys,
    history: [],
    userMessage: 'گرامر حالت آکوزاتیو رو توضیح بده',
    thinkingEnabled: true,
  });
  assert.equal(deep.max_tokens, COACH_MVP_LIMITS.maxTokensThinking);
  assert.equal(deep.reasoning.effort, undefined);
  assert.equal(deep.reasoning_effort, undefined);
  assert.ok(deep.reasoning.max_tokens > 0 && deep.reasoning.max_tokens <= 200);
});

test('parseKayaChatResponse extracts reasoning_content, inline <think>, and usage metrics', () => {
  const r1 = parseKayaChatResponse({
    choices: [{ message: { content: 'پاسخ نهایی', reasoning_content: 'تحلیل کوتاه' } }],
    usage: {
      prompt_tokens: 420,
      completion_tokens: 180,
      total_tokens: 600,
      prompt_tokens_details: { cached_tokens: 240 },
    },
  });
  assert.equal(r1.content, 'پاسخ نهایی');
  assert.equal(r1.thinkingContent, 'تحلیل کوتاه');
  assert.equal(r1.usage.totalTokens, 600);
  assert.equal(r1.usage.cachedTokens, 240);

  const r2 = parseKayaChatResponse({
    choices: [{ message: { content: '<think>فکر داخلی</think>\nسلام دوست من!' } }],
  });
  assert.equal(r2.content, 'سلام دوست من!');
  assert.equal(r2.thinkingContent, 'فکر داخلی');
});

test('KayaCoachGateway enforces 5s cooldown, 10/day quota, and separate Thinking daily quota (2/day on Free)', async () => {
  let fakeNow = Date.UTC(2026, 11, 10, 10, 0, 0);
  const requests = [];
  const mockFetch = async (url, init) => {
    const body = JSON.parse(init.body);
    requests.push({ url, body, headers: init.headers });
    return {
      ok: true,
      status: 200,
      text: async () =>
        JSON.stringify({
          choices: [{ message: { content: 'پاسخ تستی از GLM 5.3 Flash' } }],
          usage: { prompt_tokens: 300, completion_tokens: 150, total_tokens: 450 },
        }),
    };
  };

  const gw = new KayaCoachGateway({
    apiKey: 'test-key-never-real',
    baseUrl: 'https://kayaai.ir/api/v1',
    model: 'z-ai/glm-5.3-flash',
    nowFn: () => fakeNow,
    fetchFn: mockFetch,
  });

  // 1st and 2nd Thinking messages succeed
  const t1 = await gw.sendChat({
    userKey: 'user-alpha',
    targetLanguage: 'انگلیسی',
    message: 'سوال تحلیلی اول',
    thinkingEnabled: true,
  });
  assert.equal(t1.ok, true);
  assert.equal(t1.quota.usedToday, 1);
  assert.equal(t1.quota.thinkingUsedToday, 1);
  assert.equal(t1.quota.thinkingRemainingToday, 1);

  // Immediate spam after 2s is rejected
  fakeNow += 2000;
  const spam = await gw.sendChat({
    userKey: 'user-alpha',
    targetLanguage: 'انگلیسی',
    message: 'سوال سریع!',
  });
  assert.equal(spam.ok, false);
  assert.equal(spam.code, 'RATE_LIMITED');
  assert.equal(spam.retryAfterSeconds, 3);

  fakeNow += 6000;
  const t2 = await gw.sendChat({
    userKey: 'user-alpha',
    targetLanguage: 'انگلیسی',
    message: 'سوال تحلیلی دوم',
    thinkingEnabled: true,
  });
  assert.equal(t2.ok, true);
  assert.equal(t2.quota.thinkingUsedToday, 2);
  assert.equal(t2.quota.thinkingRemainingToday, 0);
  assert.equal(t2.quota.thinkingAllowed, false);

  // 3rd Thinking message is blocked with THINKING_QUOTA_EXCEEDED
  fakeNow += 6000;
  const t3 = await gw.sendChat({
    userKey: 'user-alpha',
    targetLanguage: 'انگلیسی',
    message: 'سوال تحلیلی سوم',
    thinkingEnabled: true,
  });
  assert.equal(t3.ok, false);
  assert.equal(t3.status, 429);
  assert.equal(t3.code, 'THINKING_QUOTA_EXCEEDED');

  // Standard (non-Thinking) chat STILL works up to 10 total messages!
  for (let i = 3; i <= 10; i++) {
    fakeNow += 6000;
    const res = await gw.sendChat({
      userKey: 'user-alpha',
      targetLanguage: 'انگلیسی',
      message: `پیام عادی شماره ${i}`,
      thinkingEnabled: false,
    });
    assert.equal(res.ok, true);
    assert.equal(res.quota.usedToday, i);
  }

  // 11th message today is rejected with DAILY_QUOTA_EXCEEDED
  fakeNow += 10000;
  const eleventh = await gw.sendChat({
    userKey: 'user-alpha',
    targetLanguage: 'انگلیسی',
    message: 'پیام یازدهم!',
  });
  assert.equal(eleventh.ok, false);
  assert.equal(eleventh.code, 'DAILY_QUOTA_EXCEEDED');

  // Next day resets both total and thinking quotas
  fakeNow = Date.UTC(2026, 11, 11, 0, 1, 0);
  const nextDay = await gw.sendChat({
    userKey: 'user-alpha',
    targetLanguage: 'انگلیسی',
    message: 'صبح بخیر روز جدید!',
    thinkingEnabled: true,
  });
  assert.equal(nextDay.ok, true);
  assert.equal(nextDay.quota.usedToday, 1);
  assert.equal(nextDay.quota.thinkingUsedToday, 1);
  assert.equal(nextDay.quota.thinkingRemainingToday, 1);
});

test('Subscription tiers scale quotas cleanly (free vs plus vs pro)', () => {
  const gw = new KayaCoachGateway({ apiKey: 'test-key-never-real' });
  const freeQ = gw.getQuotaSnapshot('u-free', 'free');
  const plusQ = gw.getQuotaSnapshot('u-plus', 'plus');
  const proQ = gw.getQuotaSnapshot('u-pro', 'pro');

  assert.equal(freeQ.dailyLimit, SUBSCRIPTION_TIERS.free.dailyLimit);
  assert.equal(freeQ.thinkingDailyLimit, SUBSCRIPTION_TIERS.free.thinkingDailyLimit);
  assert.equal(plusQ.dailyLimit, SUBSCRIPTION_TIERS.plus.dailyLimit);
  assert.equal(plusQ.thinkingDailyLimit, SUBSCRIPTION_TIERS.plus.thinkingDailyLimit);
  assert.equal(proQ.dailyLimit, SUBSCRIPTION_TIERS.pro.dailyLimit);
  assert.equal(proQ.thinkingDailyLimit, SUBSCRIPTION_TIERS.pro.thinkingDailyLimit);
});

test('Idempotency key prevents double upstream call and double quota charge on mobile retries', async () => {
  let upstreamCalls = 0;
  const mockFetch = async (_url, init) => {
    upstreamCalls += 1;
    const body = JSON.parse(init.body);
    return {
      ok: true,
      status: 200,
      text: async () =>
        JSON.stringify({
          choices: [{ message: { content: `Echo:${body.messages[body.messages.length - 1].content}` } }],
          usage: { prompt_tokens: 200, completion_tokens: 100, total_tokens: 300 },
        }),
    };
  };

  const gw = new KayaCoachGateway({
    apiKey: 'test-key-never-real',
    fetchFn: mockFetch,
  });

  const first = await gw.sendChat({
    userKey: 'user-retry',
    requestId: 'req-unique-001',
    targetLanguage: 'انگلیسی',
    message: 'سلام!',
  });
  assert.equal(first.ok, true);
  assert.equal(first.requestId, 'req-unique-001');
  assert.equal(upstreamCalls, 1);
  assert.equal(first.quota.usedToday, 1);

  // Retry with same requestId immediately (even within 5s cooldown!) returns cached reply without burning tokens
  const retry = await gw.sendChat({
    userKey: 'user-retry',
    requestId: 'req-unique-001',
    targetLanguage: 'انگلیسی',
    message: 'سلام!',
  });
  assert.equal(retry.ok, true);
  assert.equal(retry.idempotentReplay, true);
  assert.equal(retry.reply, first.reply);
  assert.equal(upstreamCalls, 1);
  assert.equal(gw.getQuotaSnapshot('user-retry').usedToday, 1);
});

test('50 simultaneous users receive 100% isolated replies with zero cross-user mixup under randomized latency', async () => {
  let activeUpstream = 0;
  let peakUpstream = 0;

  const mockFetch = async (_url, init) => {
    activeUpstream += 1;
    if (activeUpstream > peakUpstream) peakUpstream = activeUpstream;
    const body = JSON.parse(init.body);
    const userMsg = body.messages[body.messages.length - 1].content;
    const reqId = init.headers['X-Request-Id'];

    // Randomized delay (5ms..45ms) so responses return completely out-of-order
    const delayMs = 5 + ((Number(userMsg.replace(/\D/g, '')) * 17) % 40);
    await new Promise((r) => setTimeout(r, delayMs));
    activeUpstream -= 1;

    return {
      ok: true,
      status: 200,
      text: async () =>
        JSON.stringify({
          choices: [{ message: { content: `REPLY_FOR::${userMsg}::${reqId}` } }],
          usage: { prompt_tokens: 180, completion_tokens: 90, total_tokens: 270 },
        }),
    };
  };

  const gw = new KayaCoachGateway({
    apiKey: 'test-key-never-real',
    maxConcurrentUpstream: 10,
    fetchFn: mockFetch,
  });

  const userCount = 50;
  const tasks = Array.from({ length: userCount }, (_, i) => {
    const uid = `concurrent-user-${i + 1}`;
    const rid = `req-${i + 1}`;
    const msg = `QUESTION_${i + 1}`;
    return gw
      .sendChat({
        userKey: uid,
        requestId: rid,
        targetLanguage: 'انگلیسی',
        message: msg,
      })
      .then((res) => ({ uid, rid, msg, res }));
  });

  const results = await Promise.all(tasks);
  assert.equal(results.length, userCount);

  // Semaphore respected maxConcurrentUpstream = 10
  assert.ok(peakUpstream <= 10, `Peak concurrent upstream was ${peakUpstream}, expected <= 10`);

  // Every single user got ONLY their exact reply, exact requestId, and quota.usedToday === 1
  for (const { uid, rid, msg, res } of results) {
    assert.equal(res.ok, true, `User ${uid} failed`);
    assert.equal(res.requestId, rid);
    assert.equal(res.reply, `REPLY_FOR::${msg}::${rid}`);
    assert.equal(res.quota.usedToday, 1);
    assert.equal(res.quota.remainingToday, 9);
    assert.equal(res.usage.totalTokens, 270);
  }
});

test('KayaCoachGateway prevents same-user concurrent double-send race condition with in-flight lock', async () => {
  let resolveUpstream;
  const mockFetch = () =>
    new Promise((resolve) => {
      resolveUpstream = () =>
        resolve({
          ok: true,
          status: 200,
          text: async () =>
            JSON.stringify({ choices: [{ message: { content: 'Done' } }] }),
        });
    });

  const gw = new KayaCoachGateway({
    apiKey: 'test-key-never-real',
    fetchFn: mockFetch,
  });

  const p1 = gw.sendChat({ userKey: 'u-lock', targetLanguage: 'انگلیسی', message: 'First' });
  const p2 = gw.sendChat({ userKey: 'u-lock', targetLanguage: 'انگلیسی', message: 'Duplicate' });

  const r2 = await p2;
  assert.equal(r2.ok, false);
  assert.equal(r2.code, 'IN_FLIGHT');

  resolveUpstream();
  const r1 = await p1;
  assert.equal(r1.ok, true);
  assert.equal(r1.quota.usedToday, 1);
});

test('extractCoachMistakes parses max 2 unique mistakes, ignores identical pairs, and strips all tags cleanly', () => {
  const raw = [
    'آفرین! فقط دو نکته کوچک:',
    'برای گذشته go باید از went استفاده کنی و دو سیب می‌شود two apples.',
    '[[MISTAKE: "I goed" => "I went" | گذشته بی‌قاعده go می‌شود went]]',
    '[[mistake: two apple -> two apples | بعد از two اسم جمع می‌آید]]',
    '[[MISTAKE: I goed => I went | تکراری باید حذف شود]]',
    '[[MISTAKE: third => fixed | نباید بیش از ۲ مورد ثبت شود]]',
    '[[MISTAKE: same => same | برابر است]]',
    '[[MISTAKE: truncated without closing bracket',
  ].join('\n');

  const { cleanReply, detectedMistakes } = extractCoachMistakes(raw);
  assert.equal(cleanReply.includes('[[MISTAKE'), false);
  assert.equal(cleanReply.includes('[[mistake'), false);
  assert.ok(cleanReply.includes('آفرین! فقط دو نکته کوچک:'));
  assert.equal(detectedMistakes.length, 2);
  assert.deepEqual(detectedMistakes[0], {
    wrong: 'I goed',
    correct: 'I went',
    tipFa: 'گذشته بی‌قاعده go می‌شود went',
  });
  assert.deepEqual(detectedMistakes[1], {
    wrong: 'two apple',
    correct: 'two apples',
    tipFa: 'بعد از two اسم جمع می‌آید',
  });

  // Normal greeting without mistakes returns empty array untouched
  const normal = extractCoachMistakes('سلام! چطور می‌تونم امروز کمکت کنم؟');
  assert.equal(normal.cleanReply, 'سلام! چطور می‌تونم امروز کمکت کنم؟');
  assert.deepEqual(normal.detectedMistakes, []);
});

test('KayaCoachGateway.sendChat strips hidden mistake tags from reply and returns detectedMistakes', async () => {
  const mockFetch = async () => ({
    ok: true,
    status: 200,
    text: async () =>
      JSON.stringify({
        choices: [
          {
            message: {
              content:
                'جمله درستش اینه: I went to the park.\n[[MISTAKE: I goed to the park => I went to the park | گذشته go می‌شود went]]',
            },
          },
        ],
        usage: { prompt_tokens: 210, completion_tokens: 48, total_tokens: 258 },
      }),
  });

  const gw = new KayaCoachGateway({
    apiKey: 'test-key-never-real',
    fetchFn: mockFetch,
  });

  const res = await gw.sendChat({
    userKey: 'u-mistake-capture',
    targetLanguage: 'انگلیسی (English)',
    message: 'Yesterday I goed to the park',
  });

  assert.equal(res.ok, true);
  assert.equal(res.reply, 'جمله درستش اینه: I went to the park.');
  assert.equal(res.reply.includes('[[MISTAKE'), false);
  assert.equal(res.detectedMistakes.length, 1);
  assert.equal(res.detectedMistakes[0].wrong, 'I goed to the park');
  assert.equal(res.detectedMistakes[0].correct, 'I went to the park');
  assert.equal(res.detectedMistakes[0].tipFa, 'گذشته go می‌شود went');
});

test('KayaCoachGateway suppresses leaked reasoning_content in Standard mode and keeps it in Thinking mode', async () => {
  const mockFetch = async () => ({
    ok: true,
    status: 200,
    text: async () =>
      JSON.stringify({
        choices: [
          {
            message: {
              content: 'سلام! خوش آمدی.',
              reasoning_content: 'Internal scratchpad note',
            },
          },
        ],
        usage: { prompt_tokens: 150, completion_tokens: 30, total_tokens: 180 },
      }),
  });

  const gw = new KayaCoachGateway({
    apiKey: 'test-key-never-real',
    fetchFn: mockFetch,
  });

  const std = await gw.sendChat({
    userKey: 'u-std-mode',
    targetLanguage: 'انگلیسی (English)',
    message: 'سلام',
    thinkingEnabled: false,
  });
  assert.equal(std.ok, true);
  assert.equal(std.thinkingContent, '');

  const deep = await gw.sendChat({
    userKey: 'u-deep-mode',
    targetLanguage: 'انگلیسی (English)',
    message: 'سوال گرامری',
    thinkingEnabled: true,
  });
  assert.equal(deep.ok, true);
  assert.equal(deep.thinkingContent, 'Internal scratchpad note');
});


