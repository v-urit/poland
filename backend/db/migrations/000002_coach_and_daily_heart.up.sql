-- Migration 000002: Once-per-day free heart recovery + Per-user Smart Coach conversations, messages, and multi-provider BYOK settings

ALTER TABLE users
    ADD COLUMN IF NOT EXISTS last_free_heart_recovery_day BIGINT NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS coach_user_settings (
    user_id         TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    active_provider TEXT NOT NULL DEFAULT 'poland_default',
    providers_json  JSONB NOT NULL DEFAULT '{}'::jsonb,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS coach_conversations (
    id               TEXT PRIMARY KEY,
    user_id          TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    course_id        TEXT NOT NULL DEFAULT 'en',
    title            TEXT NOT NULL,
    context_enabled  BOOLEAN NOT NULL DEFAULT FALSE,
    cefr_level       TEXT NOT NULL DEFAULT '',
    unit_id          TEXT NOT NULL DEFAULT '',
    lesson_id        TEXT NOT NULL DEFAULT '',
    thinking_default BOOLEAN NOT NULL DEFAULT FALSE,
    created_at_ms    BIGINT NOT NULL,
    updated_at_ms    BIGINT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_coach_conversations_user_updated
    ON coach_conversations(user_id, updated_at_ms DESC);

CREATE TABLE IF NOT EXISTS coach_messages (
    id               TEXT PRIMARY KEY,
    conversation_id  TEXT NOT NULL REFERENCES coach_conversations(id) ON DELETE CASCADE,
    user_id          TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role             TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
    content          TEXT NOT NULL,
    thinking_content TEXT NOT NULL DEFAULT '',
    thinking_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    model_used       TEXT NOT NULL DEFAULT '',
    provider_used    TEXT NOT NULL DEFAULT '',
    created_at_ms    BIGINT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_coach_messages_conv_created
    ON coach_messages(conversation_id, created_at_ms ASC);
