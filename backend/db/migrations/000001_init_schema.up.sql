-- 000001_init_schema.up.sql
-- Poland Language Learning Platform — Normalized PostgreSQL Schema

CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    username TEXT NOT NULL UNIQUE,
    email TEXT NOT NULL DEFAULT '',
    google_sub TEXT NOT NULL DEFAULT '',
    avatar_url TEXT NOT NULL DEFAULT '',
    auth_provider TEXT NOT NULL DEFAULT 'password',
    display_name TEXT NOT NULL,
    friend_code TEXT NOT NULL UNIQUE,
    password_salt TEXT NOT NULL DEFAULT '',
    password_hash TEXT NOT NULL DEFAULT '',
    active_course_id TEXT NOT NULL DEFAULT 'en',
    total_xp INTEGER NOT NULL DEFAULT 0 CHECK (total_xp >= 0),
    weekly_xp INTEGER NOT NULL DEFAULT 0 CHECK (weekly_xp >= 0),
    league_tier TEXT NOT NULL DEFAULT 'BRONZE',
    streak_days INTEGER NOT NULL DEFAULT 1 CHECK (streak_days >= 0),
    last_active_day BIGINT NOT NULL DEFAULT 0,
    hearts INTEGER NOT NULL DEFAULT 5 CHECK (hearts >= 0 AND hearts <= 10),
    gems INTEGER NOT NULL DEFAULT 150 CHECK (gems >= 0),
    streak_freezes INTEGER NOT NULL DEFAULT 1 CHECK (streak_freezes >= 0),
    double_xp_until_ms BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_google_sub_unique
    ON users (google_sub)
    WHERE google_sub <> '';

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email_lower_unique
    ON users (LOWER(email))
    WHERE email <> '';

CREATE INDEX IF NOT EXISTS idx_users_league_rank
    ON users (league_tier, weekly_xp DESC, total_xp DESC);

CREATE TABLE IF NOT EXISTS lesson_progress (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    lesson_id TEXT NOT NULL,
    course_id TEXT NOT NULL DEFAULT 'en',
    unit_id TEXT NOT NULL DEFAULT '',
    completions INTEGER NOT NULL DEFAULT 0 CHECK (completions >= 0 AND completions <= 4),
    is_golden BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, lesson_id)
);

CREATE INDEX IF NOT EXISTS idx_lesson_progress_user_course
    ON lesson_progress (user_id, course_id);

CREATE TABLE IF NOT EXISTS timed_challenges (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    unit_id TEXT NOT NULL,
    course_id TEXT NOT NULL DEFAULT 'en',
    best_seconds_remaining INTEGER NOT NULL DEFAULT 0 CHECK (best_seconds_remaining >= 0),
    attempts INTEGER NOT NULL DEFAULT 1 CHECK (attempts >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, unit_id)
);

CREATE TABLE IF NOT EXISTS user_mistakes (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    mistake_key TEXT NOT NULL,
    course_id TEXT NOT NULL,
    prompt_fa TEXT NOT NULL,
    target_text TEXT NOT NULL,
    correct_answer TEXT NOT NULL,
    user_wrong_answer TEXT NOT NULL DEFAULT '',
    grammar_tip_fa TEXT NOT NULL DEFAULT '',
    created_at_ms BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, mistake_key)
);

CREATE INDEX IF NOT EXISTS idx_user_mistakes_user_course
    ON user_mistakes (user_id, course_id, created_at_ms DESC);

CREATE TABLE IF NOT EXISTS daily_quests (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    date_key BIGINT NOT NULL,
    quest_id TEXT NOT NULL,
    title_fa TEXT NOT NULL DEFAULT '',
    subtitle_fa TEXT NOT NULL DEFAULT '',
    target_count INTEGER NOT NULL DEFAULT 1 CHECK (target_count > 0),
    current_count INTEGER NOT NULL DEFAULT 0 CHECK (current_count >= 0),
    reward_gems INTEGER NOT NULL DEFAULT 0 CHECK (reward_gems >= 0),
    claimed BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, date_key, quest_id)
);

CREATE TABLE IF NOT EXISTS friendships (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    friend_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id <> friend_id)
);

CREATE INDEX IF NOT EXISTS idx_friendships_friend
    ON friendships (friend_id);

CREATE TABLE IF NOT EXISTS friend_nudges (
    id BIGSERIAL PRIMARY KEY,
    from_user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    to_user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    from_name TEXT NOT NULL,
    message TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_friend_nudges_to_user
    ON friend_nudges (to_user_id, created_at DESC);
