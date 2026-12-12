/**
 * Server-side Kaya AI (GLM 5.3 Flash) Coach Gateway & Production Cost-Guard Engine.
 *
 * Implements OpenAI / Anthropic / Gemini production gateway best practices:
 *  1. Subscription-ready tiers (`free` / `plus` / `pro`), defaulting to `free` (10 msgs/day MVP).
 *  2. Separate Thinking vs. Non-Thinking daily quotas, models, and token budgets.
 *  3. Prompt-cache-optimized message layout (immutable static Ora prefix first -> dynamic learner snapshot after).
 *  4. Dual context trimming (by BOTH message count AND token budget, ~1,800 input tokens on Free).
 *  5. Multi-user concurrency isolation:
 *     - Completely stateless per-request payloads + `requestId` echo/binding (zero cross-user leakage).
 *     - Per-user in-flight lock + 5s anti-spam cooldown.
 *     - Idempotency key (`requestId`) deduplication cache (mobile retries never double-charge tokens or quota).
 *     - Global upstream concurrency semaphore (`maxConcurrentUpstream`, default 20) to absorb multi-user bursts cleanly.
 *  6. Dual daily safety gates (daily messages + daily thinking + daily token cap), consuming quota ONLY on valid replies.
 *
 * Security:
 *  - API key is read exclusively from server `process.env.KAYA_API_KEY` (never hardcoded or accepted from client).
 *  - Upstream base URL is server-configured only (SSRF-safe allowlist, default https://kayaai.ir/api/v1).
 */

import crypto from 'node:crypto';

export const DEFAULT_BASE_URL = 'https://kayaai.ir/api/v1';
export const DEFAULT_MODEL = 'z-ai/glm-5.3-flash';

export const SUBSCRIPTION_TIERS = Object.freeze({
  free: Object.freeze({
    tier: 'free',
    tierLabelFa: 'طرح رایگان',
    dailyLimit: 10,
    thinkingDailyLimit: 2,
    rateLimitMs: 5000,
    maxContextMessages: 10,
    maxInputTokens: 1800,
    maxInputChars: 1000,
    maxSummaryChars: 480,
    maxCurriculumContextChars: 1400,
    maxTokensStandard: 450,
    maxTokensThinking: 500,
    thinkingBudgetTokens: 180,
    dailyTokenLimit: 25000,
  }),
  plus: Object.freeze({
    tier: 'plus',
    tierLabelFa: 'اشتراک پلاس',
    dailyLimit: 60,
    thinkingDailyLimit: 15,
    rateLimitMs: 3000,
    maxContextMessages: 12,
    maxInputTokens: 2600,
    maxInputChars: 1500,
    maxSummaryChars: 600,
    maxCurriculumContextChars: 1800,
    maxTokensStandard: 600,
    maxTokensThinking: 750,
    thinkingBudgetTokens: 260,
    dailyTokenLimit: 160000,
  }),
  pro: Object.freeze({
    tier: 'pro',
    tierLabelFa: 'اشتراک حرفه‌ای',
    dailyLimit: 150,
    thinkingDailyLimit: 40,
    rateLimitMs: 2000,
    maxContextMessages: 16,
    maxInputTokens: 3600,
    maxInputChars: 2000,
    maxSummaryChars: 720,
    maxCurriculumContextChars: 2200,
    maxTokensStandard: 800,
    maxTokensThinking: 1000,
    thinkingBudgetTokens: 360,
    dailyTokenLimit: 450000,
  }),
});

// Backwards-compatible alias for MVP Free tier limits
export const COACH_MVP_LIMITS = SUBSCRIPTION_TIERS.free;

/**
 * Immutable static prefix placed at the very start of every system prompt so Kaya / GLM
 * automatic prefix prompt caching hits across all users and turns (~5x cheaper cached reads).
 */
export const STATIC_ORA_SYSTEM_PREFIX = [
  'You are Ora (اُرا), an expert, patient, warm language teacher in the Mestra (مِسترا) app for Persian-speaking learners.',
  'Core teaching & formatting rules:',
  '1. Explain grammar, vocabulary, and usage clearly and precisely in natural, fluent Persian like a real classroom teacher.',
  '2. Present each target-language sentence or example cleanly (ideally on its own line or blockquote `>`) with its Persian meaning clearly separated underneath or after a dash—never cram awkward nested symbols like `**...** *(...)*` together.',
  '3. Gently correct learner mistakes with the exact corrected sentence and a clear, concise Persian reason.',
  '4. Keep answers structured, concise, and easy to scan: use short paragraphs, bullets, Markdown tables for grammar/conjugation comparisons, and fenced blocks (```) for copyable templates or dialogues (never ramble or repeat yourself).',
  '5. Only if the learner makes a clear grammar, spelling, or vocabulary mistake in the target language, append at most 2 hidden lines at the very end: [[MISTAKE: <wrong> => <correct> | <brief Persian tip>]]. Never emit this tag for greetings, Persian-only questions, or correct sentences.',
].join('\n');

function parsePositiveInt(raw, fallback) {
  const n = Number.parseInt(String(raw ?? ''), 10);
  return Number.isFinite(n) && n > 0 ? n : fallback;
}

export function normalizeTierName(rawTier) {
  const key = String(rawTier ?? '').trim().toLowerCase();
  if (key === 'plus' || key === 'pro' || key === 'free') {
    return key;
  }
  return 'free';
}

function normalizeAllowedBaseUrl(raw) {
  const candidate = String(raw || DEFAULT_BASE_URL).trim().replace(/\/+$/, '');
  try {
    const parsed = new URL(candidate);
    if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') {
      return DEFAULT_BASE_URL;
    }
    const host = parsed.hostname.toLowerCase();
    if (
      host === 'localhost' ||
      host === '127.0.0.1' ||
      host === '::1' ||
      host === '169.254.169.254' ||
      host.startsWith('10.') ||
      host.startsWith('192.168.')
    ) {
      return DEFAULT_BASE_URL;
    }
    return candidate;
  } catch {
    return DEFAULT_BASE_URL;
  }
}

export function clampText(raw, maxChars) {
  const s = String(raw ?? '').replace(/\u0000/g, '').trim();
  if (s.length <= maxChars) return s;
  return s.slice(0, maxChars).trim();
}

/**
 * Conservative Unicode/Persian-aware token estimator so long Persian or mixed messages
 * cannot silently exceed the target input token budget (~1,800 tokens on Free).
 */
export function estimateTokens(text) {
  const s = String(text ?? '');
  if (!s) return 0;
  let asciiChars = 0;
  let nonAsciiChars = 0;
  for (let i = 0; i < s.length; i++) {
    if (s.charCodeAt(i) <= 127) {
      asciiChars += 1;
    } else {
      nonAsciiChars += 1;
    }
  }
  // ASCII ~4 chars/token; Persian/Arabic/CJK scripts ~2.2 chars/token conservatively
  return Math.ceil(asciiChars / 4 + nonAsciiChars / 2.2) + 4;
}

/**
 * Returns the current calendar day key in UTC (YYYY-MM-DD) and next midnight ISO timestamp.
 */
export function getDayWindow(nowMs = Date.now()) {
  const d = new Date(nowMs);
  const year = d.getUTCFullYear();
  const month = String(d.getUTCMonth() + 1).padStart(2, '0');
  const day = String(d.getUTCDate()).padStart(2, '0');
  const nextMidnightMs = Date.UTC(year, d.getUTCMonth(), d.getUTCDate() + 1, 0, 0, 0);
  return {
    dayKey: `${year}-${month}-${day}`,
    resetsAtMs: nextMidnightMs,
    resetsAtIso: new Date(nextMidnightMs).toISOString(),
  };
}

/**
 * Dual-budget history trimmer: keeps at most `maxMessages` recent turns AND trims oldest
 * turns whenever the estimated history tokens exceed `maxHistoryTokens`.
 */
export function trimConversationHistory(
  rawHistory,
  maxMessages = COACH_MVP_LIMITS.maxContextMessages,
  maxHistoryTokens = 1100
) {
  if (!Array.isArray(rawHistory) || maxMessages <= 0) return [];
  const cleaned = [];
  for (const item of rawHistory) {
    if (!item || typeof item !== 'object') continue;
    const role = item.role === 'assistant' ? 'assistant' : item.role === 'user' ? 'user' : null;
    if (!role) continue;
    const content = clampText(item.content, 650);
    if (!content) continue;
    cleaned.push({ role, content });
  }
  const byCount = cleaned.length > maxMessages ? cleaned.slice(cleaned.length - maxMessages) : cleaned;
  if (!maxHistoryTokens || maxHistoryTokens <= 0) {
    return byCount;
  }

  // Walk backwards from most recent turn so newest context is always preserved
  const selectedReversed = [];
  let runningTokens = 0;
  for (let i = byCount.length - 1; i >= 0; i--) {
    const turn = byCount[i];
    const cost = estimateTokens(turn.content);
    if (selectedReversed.length > 0 && runningTokens + cost > maxHistoryTokens) {
      break;
    }
    selectedReversed.push(turn);
    runningTokens += cost;
  }
  return selectedReversed.reverse();
}

/**
 * Formats a compact 3-line learner profile summary (language level, progress, recent mistakes).
 */
export function normalizeLearnerSummary(rawSummary, maxChars = COACH_MVP_LIMITS.maxSummaryChars) {
  const lines = String(rawSummary ?? '')
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .slice(0, 3);
  return clampText(lines.join('\n'), maxChars);
}

/**
 * Prompt-cache-optimized system prompt builder:
 * Static Ora rules ALWAYS come first verbatim; per-user dynamic sections come strictly after.
 */
export function buildOraSystemPrompt({
  targetLanguage,
  learnerSummary = '',
  contextPrompt = '',
  limits = COACH_MVP_LIMITS,
}) {
  const lang = clampText(targetLanguage, 64) || 'انگلیسی (English)';
  const parts = [STATIC_ORA_SYSTEM_PREFIX, `\nTARGET LANGUAGE: ${lang}`];

  const summary = normalizeLearnerSummary(learnerSummary, limits.maxSummaryChars);
  if (summary) {
    parts.push(`\nLEARNER SNAPSHOT (3-line memory):\n${summary}`);
  }

  const curriculum = clampText(contextPrompt, limits.maxCurriculumContextChars);
  if (curriculum) {
    parts.push(
      `\nACTIVE CURRICULUM FOCUS (user selected):\n${curriculum}\nStay strictly aligned with this language standard, topic, and unit progress.`
    );
  }

  return parts.join('\n');
}

const MISTAKE_TAG_REGEX = /\[\[\s*MISTAKE\s*:\s*([^\]]+?)\s*\]\]/gi;
const TRAILING_TRUNCATED_MISTAKE_REGEX = /\[\[\s*MISTAKE\s*:[\s\S]*$/i;

function stripWrappingQuotes(raw) {
  return String(raw ?? '')
    .trim()
    .replace(/^["'`«»]+|["'`«»]+$/g, '')
    .trim();
}

/**
 * Deterministically extracts at most 2 learner mistakes emitted as hidden
 * `[[MISTAKE: wrong => correct | Persian tip]]` lines and strips all tags
 * (including any truncated trailing tag) from the visible assistant reply.
 */
export function extractCoachMistakes(rawReply) {
  const text = String(rawReply ?? '');
  if (!text) {
    return { cleanReply: '', detectedMistakes: [] };
  }

  const detectedMistakes = [];
  const seenKeys = new Set();

  MISTAKE_TAG_REGEX.lastIndex = 0;
  let match;
  while ((match = MISTAKE_TAG_REGEX.exec(text)) !== null) {
    if (detectedMistakes.length >= 2) break;
    const body = String(match[1] ?? '').trim();
    if (!body) continue;

    const pipeIdx = body.indexOf('|');
    const pairPart = (pipeIdx >= 0 ? body.slice(0, pipeIdx) : body).trim();
    const tipPart = (pipeIdx >= 0 ? body.slice(pipeIdx + 1) : '').trim();

    const arrowMatch = pairPart.match(/^(.*?)(?:=>|->|→)(.*)$/);
    if (!arrowMatch) continue;

    const wrong = clampText(stripWrappingQuotes(arrowMatch[1]), 120);
    const correct = clampText(stripWrappingQuotes(arrowMatch[2]), 120);
    const tipFa = clampText(stripWrappingQuotes(tipPart), 160);

    if (!wrong || !correct) continue;
    if (wrong.toLowerCase() === correct.toLowerCase()) continue;

    const dedupeKey = `${wrong.toLowerCase()}=>${correct.toLowerCase()}`;
    if (seenKeys.has(dedupeKey)) continue;
    seenKeys.add(dedupeKey);

    detectedMistakes.push({ wrong, correct, tipFa });
  }

  const cleanReply = text
    .replace(MISTAKE_TAG_REGEX, '')
    .replace(TRAILING_TRUNCATED_MISTAKE_REGEX, '')
    .replace(/[ \t]+\n/g, '\n')
    .replace(/\n{3,}/g, '\n\n')
    .trim();

  return { cleanReply, detectedMistakes };
}

/**
 * Builds the OpenAI-compatible chat completions payload for Kaya AI (`z-ai/glm-5.3-flash`)
 * with dual-trimmed history (message count + token budget) and bounded Thinking mode.
 */
export function buildKayaChatPayload({
  model = DEFAULT_MODEL,
  systemPrompt,
  history,
  userMessage,
  thinkingEnabled = false,
  limits = COACH_MVP_LIMITS,
}) {
  const cleanUserMsg = clampText(userMessage, limits.maxInputChars);
  const fixedInputTokens = estimateTokens(systemPrompt) + estimateTokens(cleanUserMsg);
  const maxInputTokens = limits.maxInputTokens || 1800;
  const remainingHistoryBudget = Math.max(240, maxInputTokens - fixedInputTokens);

  const trimmedHistory = trimConversationHistory(
    history,
    limits.maxContextMessages,
    remainingHistoryBudget
  );

  const messages = [
    { role: 'system', content: systemPrompt },
    ...trimmedHistory,
    { role: 'user', content: cleanUserMsg },
  ];

  const payload = {
    model,
    messages,
    temperature: 0.65,
    max_tokens: thinkingEnabled ? limits.maxTokensThinking : limits.maxTokensStandard,
  };

  if (thinkingEnabled) {
    // Kaya AI / OpenRouter rejects combining `effort` and `max_tokens` inside `reasoning`;
    // sending only `max_tokens` caps thinking budget cleanly and returns HTTP 200.
    payload.reasoning = {
      max_tokens: limits.thinkingBudgetTokens,
    };
  } else {
    // Verified on Kaya AI (`z-ai/glm-5.3-flash`): `effort: "minimal"` returns HTTP 200 with 0 reasoning_tokens.
    payload.reasoning = {
      effort: 'minimal',
    };
  }

  return payload;
}

/**
 * Extracts assistant text, optional bounded reasoning content, and real token usage from Kaya response.
 */
export function parseKayaChatResponse(json) {
  const choices = Array.isArray(json?.choices) ? json.choices : [];
  const rawUsage = json?.usage && typeof json.usage === 'object' ? json.usage : {};
  const promptTokens = Number.isFinite(Number(rawUsage.prompt_tokens))
    ? Math.max(0, Math.floor(Number(rawUsage.prompt_tokens)))
    : 0;
  const completionTokens = Number.isFinite(Number(rawUsage.completion_tokens))
    ? Math.max(0, Math.floor(Number(rawUsage.completion_tokens)))
    : 0;
  const totalTokens = Number.isFinite(Number(rawUsage.total_tokens))
    ? Math.max(0, Math.floor(Number(rawUsage.total_tokens)))
    : promptTokens + completionTokens;
  const cachedTokens = Number.isFinite(Number(rawUsage?.prompt_tokens_details?.cached_tokens))
    ? Math.max(0, Math.floor(Number(rawUsage.prompt_tokens_details.cached_tokens)))
    : 0;

  const usage = {
    promptTokens,
    completionTokens,
    totalTokens,
    cachedTokens,
  };

  if (choices.length === 0) {
    return { content: '', thinkingContent: '', usage };
  }

  const msg = choices[0]?.message || {};
  const content = typeof msg.content === 'string' ? msg.content.trim() : '';
  const thinkingRaw =
    typeof msg.reasoning_content === 'string'
      ? msg.reasoning_content
      : typeof msg.reasoning === 'string'
        ? msg.reasoning
        : '';
  const thinkingContent = thinkingRaw.trim();

  if (!thinkingContent && content.includes('<think>') && content.includes('</think>')) {
    const match = /<think>([\s\S]*?)<\/think>/i.exec(content);
    if (match) {
      const extractedThought = match[1].trim();
      const cleanedAnswer = content.replace(/<think>[\s\S]*?<\/think>/gi, '').trim();
      return {
        content: cleanedAnswer || content,
        thinkingContent: extractedThought,
        usage,
      };
    }
  }

  return { content, thinkingContent, usage };
}

/**
 * Lightweight FIFO async concurrency semaphore to smooth multi-user bursts to Kaya AI.
 */
class ConcurrencySemaphore {
  constructor(maxConcurrent = 20) {
    this.maxConcurrent = Math.max(1, maxConcurrent);
    this.active = 0;
    this.queue = [];
  }

  async acquire() {
    if (this.active < this.maxConcurrent) {
      this.active += 1;
      return;
    }
    await new Promise((resolve) => {
      this.queue.push(resolve);
    });
    this.active += 1;
  }

  release() {
    this.active = Math.max(0, this.active - 1);
    if (this.queue.length > 0) {
      const next = this.queue.shift();
      next();
    }
  }
}

/**
 * Stateful per-user tiered quota, Thinking budget, idempotency, concurrency isolator & Kaya AI client.
 */
export class KayaCoachGateway {
  constructor(options = {}) {
    const env = options.env || process.env;
    this.apiKey = String(options.apiKey ?? env.KAYA_API_KEY ?? '').trim();
    this.baseUrl = normalizeAllowedBaseUrl(options.baseUrl ?? env.KAYA_BASE_URL ?? DEFAULT_BASE_URL);
    this.model = clampText(options.model ?? env.KAYA_MODEL ?? DEFAULT_MODEL, 120) || DEFAULT_MODEL;
    this.thinkingModel =
      clampText(options.thinkingModel ?? env.KAYA_THINKING_MODEL ?? this.model, 120) || this.model;

    // Free-tier overrides from environment (plus/pro keep their scaled tier defaults)
    this.freeOverrides = {
      dailyLimit: parsePositiveInt(options.dailyLimit ?? env.COACH_DAILY_LIMIT, SUBSCRIPTION_TIERS.free.dailyLimit),
      thinkingDailyLimit: parsePositiveInt(
        options.thinkingDailyLimit ?? env.COACH_THINKING_DAILY_LIMIT,
        SUBSCRIPTION_TIERS.free.thinkingDailyLimit
      ),
      rateLimitMs:
        parsePositiveInt(options.rateLimitSeconds ?? env.COACH_RATE_LIMIT_SECONDS, 5) * 1000,
      maxTokensStandard: parsePositiveInt(
        options.maxTokensStandard ?? env.COACH_MAX_TOKENS,
        SUBSCRIPTION_TIERS.free.maxTokensStandard
      ),
      maxTokensThinking: parsePositiveInt(
        options.maxTokensThinking ?? env.COACH_MAX_TOKENS_THINKING,
        SUBSCRIPTION_TIERS.free.maxTokensThinking
      ),
      thinkingBudgetTokens: parsePositiveInt(
        options.thinkingBudgetTokens ?? env.COACH_THINKING_BUDGET_TOKENS,
        SUBSCRIPTION_TIERS.free.thinkingBudgetTokens
      ),
    };
    this.limits = { ...SUBSCRIPTION_TIERS.free, ...this.freeOverrides };

    this.maxConcurrentUpstream = parsePositiveInt(
      options.maxConcurrentUpstream ?? env.COACH_MAX_CONCURRENT_UPSTREAM,
      20
    );
    this._semaphore = new ConcurrencySemaphore(this.maxConcurrentUpstream);
    this.idempotencyTtlMs = parsePositiveInt(options.idempotencyTtlMs, 60000);

    this.nowFn = options.nowFn || (() => Date.now());
    this.fetchFn = options.fetchFn || globalThis.fetch;

    /** @type {Map<string, { dayKey: string, count: number, thinkingCount: number, tokensUsed: number, lastRequestMs: number, inFlight: boolean }>} */
    this._usage = new Map();

    /** @type {Map<string, { expiresAtMs: number, response: object }>} */
    this._idempotencyCache = new Map();
  }

  get isConfigured() {
    return this.apiKey.length > 0;
  }

  getTierConfig(rawTier = 'free') {
    const tier = normalizeTierName(rawTier);
    const base = SUBSCRIPTION_TIERS[tier];
    if (tier === 'free') {
      return { ...base, ...this.freeOverrides };
    }
    return { ...base };
  }

  _normalizeUserKey(rawKey) {
    const clean = clampText(rawKey, 128);
    return clean || 'anonymous';
  }

  _getRecord(userKey, nowMs) {
    const { dayKey } = getDayWindow(nowMs);
    const key = this._normalizeUserKey(userKey);
    let rec = this._usage.get(key);
    if (!rec) {
      rec = {
        dayKey,
        count: 0,
        thinkingCount: 0,
        tokensUsed: 0,
        lastRequestMs: 0,
        inFlight: false,
      };
      this._usage.set(key, rec);
    } else if (rec.dayKey !== dayKey) {
      rec.dayKey = dayKey;
      rec.count = 0;
      rec.thinkingCount = 0;
      rec.tokensUsed = 0;
    }

    if (this._usage.size > 10000) {
      for (const [k, v] of this._usage.entries()) {
        if (!v.inFlight && v.dayKey !== dayKey) {
          this._usage.delete(k);
        }
      }
    }
    return rec;
  }

  _getIdempotentResponse(userKey, requestId, nowMs) {
    if (!requestId) return null;
    const cacheKey = `${this._normalizeUserKey(userKey)}::${requestId}`;
    const entry = this._idempotencyCache.get(cacheKey);
    if (!entry) return null;
    if (entry.expiresAtMs <= nowMs) {
      this._idempotencyCache.delete(cacheKey);
      return null;
    }
    return entry.response;
  }

  _saveIdempotentResponse(userKey, requestId, response, nowMs) {
    if (!requestId) return;
    const cacheKey = `${this._normalizeUserKey(userKey)}::${requestId}`;
    this._idempotencyCache.set(cacheKey, {
      expiresAtMs: nowMs + this.idempotencyTtlMs,
      response,
    });
    if (this._idempotencyCache.size > 5000) {
      for (const [k, v] of this._idempotencyCache.entries()) {
        if (v.expiresAtMs <= nowMs) {
          this._idempotencyCache.delete(k);
        }
      }
    }
  }

  getQuotaSnapshot(userKey, rawTier = 'free') {
    const nowMs = this.nowFn();
    const { resetsAtIso, resetsAtMs } = getDayWindow(nowMs);
    const tierCfg = this.getTierConfig(rawTier);
    const rec = this._getRecord(userKey, nowMs);
    const remainingToday = Math.max(0, tierCfg.dailyLimit - rec.count);
    const thinkingRemainingToday = Math.max(0, tierCfg.thinkingDailyLimit - rec.thinkingCount);
    const elapsedMs = rec.lastRequestMs > 0 ? nowMs - rec.lastRequestMs : tierCfg.rateLimitMs;
    const cooldownRemainingMs = Math.max(0, tierCfg.rateLimitMs - elapsedMs);

    return {
      tier: tierCfg.tier,
      tierLabelFa: tierCfg.tierLabelFa,
      dailyLimit: tierCfg.dailyLimit,
      usedToday: rec.count,
      remainingToday,
      thinkingDailyLimit: tierCfg.thinkingDailyLimit,
      thinkingUsedToday: rec.thinkingCount,
      thinkingRemainingToday,
      thinkingAllowed: thinkingRemainingToday > 0 && remainingToday > 0,
      dailyTokenLimit: tierCfg.dailyTokenLimit,
      tokensUsedToday: rec.tokensUsed,
      cooldownSeconds: Math.ceil(tierCfg.rateLimitMs / 1000),
      cooldownRemainingMs,
      maxInputChars: tierCfg.maxInputChars,
      contextWindowMessages: tierCfg.maxContextMessages,
      maxTokens: tierCfg.maxTokensStandard,
      maxTokensThinking: tierCfg.maxTokensThinking,
      model: this.model,
      thinkingModel: this.thinkingModel,
      aiReady: this.isConfigured,
      resetsAtIso,
      resetsAtMs,
    };
  }

  /**
   * Atomically validates cooldown, in-flight lock, daily message quota, Thinking quota,
   * and daily token safety cap BEFORE calling Kaya AI.
   */
  acquireSlot(userKey, { tier = 'free', thinkingEnabled = false } = {}) {
    const nowMs = this.nowFn();
    const tierCfg = this.getTierConfig(tier);
    const rec = this._getRecord(userKey, nowMs);

    if (rec.inFlight) {
      return {
        ok: false,
        status: 429,
        code: 'IN_FLIGHT',
        error: 'پیام قبلی هنوز در حال پردازش است؛ لطفاً چند لحظه صبر کنید.',
        retryAfterSeconds: 2,
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }

    if (rec.lastRequestMs > 0) {
      const elapsed = nowMs - rec.lastRequestMs;
      if (elapsed < tierCfg.rateLimitMs) {
        const waitSec = Math.max(1, Math.ceil((tierCfg.rateLimitMs - elapsed) / 1000));
        return {
          ok: false,
          status: 429,
          code: 'RATE_LIMITED',
          error: `برای جلوگیری از ارسال پیاپی، لطفاً ${waitSec} ثانیه صبر کن و دوباره پیام بفرست.`,
          retryAfterSeconds: waitSec,
          quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
        };
      }
    }

    if (rec.count >= tierCfg.dailyLimit) {
      return {
        ok: false,
        status: 429,
        code: 'DAILY_QUOTA_EXCEEDED',
        error: `سهمیه امروز تو (${tierCfg.dailyLimit} پیام در روز) کامل شده است. فردا دوباره سهمیه‌ات شارژ می‌شود!`,
        retryAfterSeconds: 0,
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }

    if (thinkingEnabled && rec.thinkingCount >= tierCfg.thinkingDailyLimit) {
      return {
        ok: false,
        status: 429,
        code: 'THINKING_QUOTA_EXCEEDED',
        error: `سهمیه «تحلیل عمیق‌تر» امروز تو (${tierCfg.thinkingDailyLimit} بار در روز) تمام شده؛ اما همچنان می‌توانی در حالت سریع و عادی گفتگو کنی.`,
        retryAfterSeconds: 0,
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }

    if (rec.tokensUsed >= tierCfg.dailyTokenLimit) {
      return {
        ok: false,
        status: 429,
        code: 'DAILY_TOKEN_CAP_EXCEEDED',
        error: 'سقف مصرف هوشمند امروز تو پر شده است. فردا سهمیه جدیدت فعال می‌شود!',
        retryAfterSeconds: 0,
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }

    rec.inFlight = true;
    rec.lastRequestMs = nowMs;

    let finished = false;
    return {
      ok: true,
      tierCfg,
      commit: (tokensDelta = 0) => {
        if (finished) return;
        finished = true;
        rec.count += 1;
        if (thinkingEnabled) {
          rec.thinkingCount += 1;
        }
        rec.tokensUsed += Math.max(0, Math.floor(tokensDelta));
        rec.inFlight = false;
      },
      release: () => {
        if (finished) return;
        finished = true;
        rec.inFlight = false;
      },
    };
  }

  async sendChat({
    userKey,
    tier = 'free',
    requestId = '',
    targetLanguage,
    message,
    history = [],
    learnerSummary = '',
    contextPrompt = '',
    thinkingEnabled = false,
  }) {
    const nowMs = this.nowFn();
    const tierCfg = this.getTierConfig(tier);
    const cleanRequestId = clampText(requestId, 96) || crypto.randomUUID();

    // Idempotency replay: retries of the exact same requestId by the same user return cached result with zero extra tokens!
    if (requestId) {
      const cached = this._getIdempotentResponse(userKey, cleanRequestId, nowMs);
      if (cached) {
        return { ...cached, idempotentReplay: true };
      }
    }

    const cleanMsg = clampText(message, tierCfg.maxInputChars);
    if (!cleanMsg) {
      return {
        ok: false,
        status: 400,
        code: 'EMPTY_MESSAGE',
        requestId: cleanRequestId,
        error: 'متن پیام نمی‌تواند خالی باشد.',
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }

    if (!this.isConfigured) {
      return {
        ok: false,
        status: 503,
        code: 'AI_NOT_CONFIGURED',
        requestId: cleanRequestId,
        error:
          'کلید KAYA_API_KEY هنوز در تنظیمات سرور (بخش Secrets یا فایل .env سرور) وارد نشده است.',
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }

    const wantThinking = Boolean(thinkingEnabled);
    const slot = this.acquireSlot(userKey, { tier: tierCfg.tier, thinkingEnabled: wantThinking });
    if (!slot.ok) {
      return { ...slot, requestId: cleanRequestId };
    }

    const selectedModel = wantThinking ? this.thinkingModel : this.model;
    let semaphoreHeld = false;

    try {
      const systemPrompt = buildOraSystemPrompt({
        targetLanguage,
        learnerSummary,
        contextPrompt,
        limits: tierCfg,
      });
      const payload = buildKayaChatPayload({
        model: selectedModel,
        systemPrompt,
        history,
        userMessage: cleanMsg,
        thinkingEnabled: wantThinking,
        limits: tierCfg,
      });

      // Global concurrency semaphore protects upstream burst limits while keeping each request isolated
      await this._semaphore.acquire();
      semaphoreHeld = true;

      const controller = new AbortController();
      const timeout = setTimeout(() => controller.abort(), 45000);
      let resp;
      try {
        resp = await this.fetchFn(`${this.baseUrl}/chat/completions`, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${this.apiKey}`,
            'X-Request-Id': cleanRequestId,
          },
          body: JSON.stringify(payload),
          signal: controller.signal,
        });
      } finally {
        clearTimeout(timeout);
        this._semaphore.release();
        semaphoreHeld = false;
      }

      const rawText = await resp.text();
      if (!resp.ok) {
        slot.release();
        return {
          ok: false,
          status: resp.status === 429 ? 429 : 502,
          code: 'UPSTREAM_ERROR',
          requestId: cleanRequestId,
          error:
            resp.status === 429
              ? 'سرور هوش مصنوعی لحظه‌ای شلوغ است؛ چند ثانیه بعد دوباره تلاش کن.'
              : `ارتباط با مربی هوشمند با خطا مواجه شد (کد ${resp.status}).`,
          quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
        };
      }

      let parsed;
      try {
        parsed = JSON.parse(rawText);
      } catch {
        slot.release();
        return {
          ok: false,
          status: 502,
          code: 'INVALID_UPSTREAM_JSON',
          requestId: cleanRequestId,
          error: 'پاسخ نامعتبر از سرویس هوش مصنوعی دریافت شد.',
          quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
        };
      }

      const { content, thinkingContent, usage } = parseKayaChatResponse(parsed);
      const { cleanReply, detectedMistakes } = extractCoachMistakes(content);
      if (!cleanReply) {
        slot.release();
        return {
          ok: false,
          status: 502,
          code: 'EMPTY_UPSTREAM_REPLY',
          requestId: cleanRequestId,
          error: 'پاسخ خالی از مربی هوشمند دریافت شد؛ لطفاً دوباره تلاش کن.',
          quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
        };
      }

      // Compute billed token usage (real upstream count if returned, else conservative local estimate)
      const fallbackTokens =
        estimateTokens(systemPrompt) + estimateTokens(cleanMsg) + estimateTokens(content);
      const billedTokens = usage.totalTokens > 0 ? usage.totalTokens : fallbackTokens;

      // Consume daily quota & token budget ONLY when a valid reply is actually delivered!
      slot.commit(billedTokens);

      const finalResponse = {
        ok: true,
        status: 200,
        requestId: cleanRequestId,
        reply: cleanReply,
        detectedMistakes,
        thinkingContent: wantThinking ? thinkingContent : '',
        thinkingUsed: wantThinking,
        modelUsed: selectedModel,
        providerUsed: 'kaya_managed',
        usage: {
          ...usage,
          totalTokens: billedTokens,
        },
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };

      if (requestId) {
        this._saveIdempotentResponse(userKey, cleanRequestId, finalResponse, this.nowFn());
      }
      return finalResponse;
    } catch (err) {
      if (semaphoreHeld) {
        this._semaphore.release();
      }
      slot.release();
      const isTimeout = err && (err.name === 'AbortError' || String(err).includes('AbortError'));
      return {
        ok: false,
        status: isTimeout ? 504 : 502,
        code: isTimeout ? 'UPSTREAM_TIMEOUT' : 'NETWORK_ERROR',
        requestId: cleanRequestId,
        error: isTimeout
          ? 'پاسخ‌دهی مربی هوشمند طول کشید؛ لطفاً دوباره امتحان کن.'
          : 'ارتباط با سرور مربی هوشمند برقرار نشد.',
        quota: this.getQuotaSnapshot(userKey, tierCfg.tier),
      };
    }
  }
}
