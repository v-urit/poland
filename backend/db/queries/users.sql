-- name: GetUserByID :one
SELECT * FROM users WHERE id = $1 LIMIT 1;

-- name: GetUserByUsername :one
SELECT * FROM users WHERE LOWER(username) = LOWER($1) LIMIT 1;

-- name: GetUserByGoogleSub :one
SELECT * FROM users WHERE google_sub = $1 AND google_sub <> '' LIMIT 1;

-- name: GetUserByEmail :one
SELECT * FROM users WHERE LOWER(email) = LOWER($1) AND email <> '' LIMIT 1;

-- name: GetUserByFriendCodeOrUsername :one
SELECT * FROM users
WHERE UPPER(friend_code) = UPPER($1) OR LOWER(username) = LOWER($1)
LIMIT 1;

-- name: UsernameExists :one
SELECT EXISTS(SELECT 1 FROM users WHERE LOWER(username) = LOWER($1)) AS exists;

-- name: FriendCodeExists :one
SELECT EXISTS(SELECT 1 FROM users WHERE UPPER(friend_code) = UPPER($1)) AS exists;

-- name: CreateUser :one
INSERT INTO users (
    id, username, email, google_sub, avatar_url, auth_provider,
    display_name, friend_code, password_salt, password_hash,
    active_course_id, total_xp, weekly_xp, league_tier,
    streak_days, last_active_day, hearts, gems, streak_freezes, double_xp_until_ms
) VALUES (
    $1, $2, $3, $4, $5, $6,
    $7, $8, $9, $10,
    $11, $12, $13, $14,
    $15, $16, $17, $18, $19, $20
)
RETURNING *;

-- name: LinkGoogleAccount :one
UPDATE users
SET google_sub = $2,
    email = CASE WHEN $3 <> '' THEN $3 ELSE email END,
    avatar_url = CASE WHEN $4 <> '' THEN $4 ELSE avatar_url END,
    auth_provider = CASE WHEN auth_provider = '' THEN 'google' ELSE auth_provider END,
    updated_at = NOW()
WHERE id = $1
RETURNING *;

-- name: UpdateUserProfileStats :one
UPDATE users
SET display_name = $2,
    active_course_id = $3,
    total_xp = $4,
    weekly_xp = $5,
    league_tier = $6,
    streak_days = $7,
    last_active_day = $8,
    hearts = $9,
    gems = $10,
    streak_freezes = $11,
    double_xp_until_ms = $12,
    updated_at = NOW()
WHERE id = $1
RETURNING *;

-- name: DeleteUser :exec
DELETE FROM users WHERE id = $1;
