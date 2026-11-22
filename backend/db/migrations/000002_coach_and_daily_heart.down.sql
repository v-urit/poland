DROP INDEX IF EXISTS idx_coach_messages_conv_created;
DROP TABLE IF EXISTS coach_messages;
DROP INDEX IF EXISTS idx_coach_conversations_user_updated;
DROP TABLE IF EXISTS coach_conversations;
DROP TABLE IF EXISTS coach_user_settings;
ALTER TABLE users DROP COLUMN IF EXISTS last_free_heart_recovery_day;
