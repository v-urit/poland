-- name: ListLessonProgressByUser :many
SELECT * FROM lesson_progress
WHERE user_id = $1
ORDER BY lesson_id ASC;

-- name: GetLessonProgress :one
SELECT * FROM lesson_progress
WHERE user_id = $1 AND lesson_id = $2
LIMIT 1;

-- name: UpsertLessonProgress :one
INSERT INTO lesson_progress (user_id, lesson_id, course_id, unit_id, completions, is_golden, updated_at)
VALUES ($1, $2, $3, $4, $5, $6, NOW())
ON CONFLICT (user_id, lesson_id) DO UPDATE
SET completions = GREATEST(lesson_progress.completions, EXCLUDED.completions),
    is_golden = (GREATEST(lesson_progress.completions, EXCLUDED.completions) >= 4),
    course_id = CASE WHEN EXCLUDED.course_id <> '' THEN EXCLUDED.course_id ELSE lesson_progress.course_id END,
    unit_id = CASE WHEN EXCLUDED.unit_id <> '' THEN EXCLUDED.unit_id ELSE lesson_progress.unit_id END,
    updated_at = NOW()
RETURNING *;

-- name: ListTimedChallengesByUser :many
SELECT * FROM timed_challenges
WHERE user_id = $1
ORDER BY unit_id ASC;

-- name: UpsertTimedChallenge :one
INSERT INTO timed_challenges (user_id, unit_id, course_id, best_seconds_remaining, attempts, updated_at)
VALUES ($1, $2, $3, $4, $5, NOW())
ON CONFLICT (user_id, unit_id) DO UPDATE
SET best_seconds_remaining = GREATEST(timed_challenges.best_seconds_remaining, EXCLUDED.best_seconds_remaining),
    attempts = GREATEST(timed_challenges.attempts, EXCLUDED.attempts),
    course_id = CASE WHEN EXCLUDED.course_id <> '' THEN EXCLUDED.course_id ELSE timed_challenges.course_id END,
    updated_at = NOW()
RETURNING *;

-- name: ListDailyQuestsByUserAndDay :many
SELECT * FROM daily_quests
WHERE user_id = $1 AND date_key = $2
ORDER BY quest_id ASC;

-- name: UpsertDailyQuest :one
INSERT INTO daily_quests (
    user_id, date_key, quest_id, title_fa, subtitle_fa,
    target_count, current_count, reward_gems, claimed, updated_at
) VALUES (
    $1, $2, $3, $4, $5,
    $6, $7, $8, $9, NOW()
)
ON CONFLICT (user_id, date_key, quest_id) DO UPDATE
SET current_count = GREATEST(daily_quests.current_count, EXCLUDED.current_count),
    claimed = (daily_quests.claimed OR EXCLUDED.claimed),
    title_fa = CASE WHEN EXCLUDED.title_fa <> '' THEN EXCLUDED.title_fa ELSE daily_quests.title_fa END,
    subtitle_fa = CASE WHEN EXCLUDED.subtitle_fa <> '' THEN EXCLUDED.subtitle_fa ELSE daily_quests.subtitle_fa END,
    target_count = GREATEST(daily_quests.target_count, EXCLUDED.target_count),
    reward_gems = GREATEST(daily_quests.reward_gems, EXCLUDED.reward_gems),
    updated_at = NOW()
RETURNING *;
