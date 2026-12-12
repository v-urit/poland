DROP INDEX IF EXISTS idx_coach_usage_user_day;
DROP TABLE IF EXISTS coach_usage_events;

ALTER TABLE users
    DROP COLUMN IF EXISTS subscription_expires_at,
    DROP COLUMN IF EXISTS subscription_tier;
