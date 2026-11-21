-- name: ListMistakesByUser :many
SELECT * FROM user_mistakes
WHERE user_id = $1
ORDER BY created_at_ms DESC
LIMIT 120;

-- name: UpsertMistake :one
INSERT INTO user_mistakes (
    user_id, mistake_key, course_id, prompt_fa, target_text,
    correct_answer, user_wrong_answer, grammar_tip_fa, created_at_ms, updated_at
) VALUES (
    $1, $2, $3, $4, $5,
    $6, $7, $8, $9, NOW()
)
ON CONFLICT (user_id, mistake_key) DO UPDATE
SET prompt_fa = EXCLUDED.prompt_fa,
    target_text = EXCLUDED.target_text,
    correct_answer = EXCLUDED.correct_answer,
    user_wrong_answer = EXCLUDED.user_wrong_answer,
    grammar_tip_fa = EXCLUDED.grammar_tip_fa,
    created_at_ms = GREATEST(user_mistakes.created_at_ms, EXCLUDED.created_at_ms),
    updated_at = NOW()
RETURNING *;

-- name: DeleteMistakeByKey :exec
DELETE FROM user_mistakes
WHERE user_id = $1 AND mistake_key = $2;
