-- name: ListLeagueLeaderboard :many
SELECT id, display_name, friend_code, weekly_xp, total_xp, streak_days, league_tier, active_course_id
FROM users
WHERE league_tier = $1
ORDER BY weekly_xp DESC, total_xp DESC
LIMIT 30;

-- name: ListFriendIDs :many
SELECT friend_id FROM friendships WHERE user_id = $1;

-- name: ListFriendsWithProfiles :many
SELECT u.id, u.display_name, u.friend_code, u.weekly_xp, u.total_xp, u.streak_days, u.league_tier, u.active_course_id
FROM friendships f
INNER JOIN users u ON u.id = f.friend_id
WHERE f.user_id = $1
ORDER BY u.weekly_xp DESC, u.streak_days DESC;

-- name: IsFriend :one
SELECT EXISTS(
    SELECT 1 FROM friendships WHERE user_id = $1 AND friend_id = $2
) AS exists;

-- name: AddFriendship :exec
INSERT INTO friendships (user_id, friend_id)
VALUES ($1, $2)
ON CONFLICT (user_id, friend_id) DO NOTHING;

-- name: InsertFriendNudge :exec
INSERT INTO friend_nudges (from_user_id, to_user_id, from_name, message)
VALUES ($1, $2, $3, $4);

-- name: ListRecentNudges :many
SELECT id, from_user_id, to_user_id, from_name, message, created_at
FROM friend_nudges
WHERE to_user_id = $1
ORDER BY created_at DESC
LIMIT 20;
