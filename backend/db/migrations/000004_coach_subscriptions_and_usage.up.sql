-- Subscription-ready user tiers and per-request AI Coach usage ledger (tokens, thinking quota, idempotency).

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS subscription_tier TEXT NOT NULL DEFAULT 'free'
        CHECK (subscription_tier IN ('free', 'plus', 'pro')),
    ADD COLUMN IF NOT EXISTS subscription_expires_at TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS coach_usage_events (
    id                BIGSERIAL PRIMARY KEY,
    user_id           TEXT        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    request_id        TEXT        NOT NULL,
    day_key           TEXT        NOT NULL,
    tier              TEXT        NOT NULL DEFAULT 'free',
    thinking_enabled  BOOLEAN     NOT NULL DEFAULT FALSE,
    model_used        TEXT        NOT NULL DEFAULT '',
    prompt_tokens     INTEGER     NOT NULL DEFAULT 0,
    completion_tokens INTEGER     NOT NULL DEFAULT 0,
    total_tokens      INTEGER     NOT NULL DEFAULT 0,
    cached_tokens     INTEGER     NOT NULL DEFAULT 0,
    created_at_ms     BIGINT      NOT NULL,
    UNIQUE (user_id, request_id)
);

CREATE INDEX IF NOT EXISTS idx_coach_usage_user_day
    ON coach_usage_events (user_id, day_key);
