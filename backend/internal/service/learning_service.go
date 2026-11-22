package service

import (
	"context"
	"encoding/base64"
	"errors"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/db/sqlc"
	"poland-backend/internal/domain"
)

const (
	customAvatarURLPrefix = "/api/v1/avatars/custom/"
	customAvatarDirRel    = "uploads/avatars"
	maxCustomAvatarBytes  = 1536 * 1024 // 1.5 MB
)

type LearningService struct {
	pool *pgxpool.Pool
	q    *sqlc.Queries
}

func NewLearningService(pool *pgxpool.Pool, q *sqlc.Queries) *LearningService {
	return &LearningService{pool: pool, q: q}
}

type rowQueryer interface {
	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
}

func (s *LearningService) BuildPublicProfile(ctx context.Context, u sqlc.User) (domain.PublicUserProfile, error) {
	return s.buildPublicProfileWithQueries(ctx, s.q, s.pool, u)
}

func (s *LearningService) buildPublicProfileWithQueries(ctx context.Context, q sqlc.Querier, rq rowQueryer, u sqlc.User) (domain.PublicUserProfile, error) {
	var lastFreeHeartDay int64
	var phone string
	_ = rq.QueryRow(ctx, `SELECT last_free_heart_recovery_day, COALESCE(phone, '') FROM users WHERE id = $1`, u.ID).Scan(&lastFreeHeartDay, &phone)

	lessons, err := q.ListLessonProgressByUser(ctx, u.ID)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	lessonMap := make(map[string]int, len(lessons))
	for _, l := range lessons {
		lessonMap[l.LessonID] = int(l.Completions)
	}

	timed, err := q.ListTimedChallengesByUser(ctx, u.ID)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	timedMap := make(map[string]int, len(timed))
	for _, tc := range timed {
		timedMap[tc.UnitID] = int(tc.BestSecondsRemaining)
	}

	mistakesRows, err := q.ListMistakesByUser(ctx, u.ID)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	mistakes := make([]domain.MistakeDTO, 0, len(mistakesRows))
	for _, m := range mistakesRows {
		mistakes = append(mistakes, domain.MistakeDTO{
			MistakeKey:      m.MistakeKey,
			CourseID:        m.CourseID,
			PromptFa:        m.PromptFa,
			TargetText:      m.TargetText,
			CorrectAnswer:   m.CorrectAnswer,
			UserWrongAnswer: m.UserWrongAnswer,
			GrammarTipFa:    m.GrammarTipFa,
			CreatedAtMs:     m.CreatedAtMs,
		})
	}

	todayEpoch := time.Now().UTC().Unix() / 86400
	questsRows, err := q.ListDailyQuestsByUserAndDay(ctx, sqlc.ListDailyQuestsByUserAndDayParams{
		UserID:  u.ID,
		DateKey: todayEpoch,
	})
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	quests := make([]domain.QuestDTO, 0, len(questsRows))
	for _, dq := range questsRows {
		quests = append(quests, domain.QuestDTO{
			QuestID:      dq.QuestID,
			DateKey:      dq.DateKey,
			TitleFa:      dq.TitleFa,
			SubtitleFa:   dq.SubtitleFa,
			TargetCount:  int(dq.TargetCount),
			CurrentCount: int(dq.CurrentCount),
			RewardGems:   int(dq.RewardGems),
			Claimed:      dq.Claimed,
		})
	}

	return domain.PublicUserProfile{
		ID:              u.ID,
		Username:        u.Username,
		Email:           u.Email,
		Phone:           phone,
		AvatarURL:       u.AvatarUrl,
		AuthProvider:    u.AuthProvider,
		DisplayName:     u.DisplayName,
		FriendCode:      u.FriendCode,
		ActiveCourseID:  u.ActiveCourseID,
		TotalXP:         int(u.TotalXp),
		WeeklyXP:        int(u.WeeklyXp),
		LeagueTier:      u.LeagueTier,
		StreakDays:      int(u.StreakDays),
		LastActiveDay:   u.LastActiveDay,
		Hearts:                   int(u.Hearts),
		Gems:                     int(u.Gems),
		StreakFreezes:            int(u.StreakFreezes),
		DoubleXPUntilMs:          u.DoubleXpUntilMs,
		LastFreeHeartRecoveryDay: lastFreeHeartDay,
		LessonProgress:           lessonMap,
		TimedBest:                timedMap,
		Mistakes:                 mistakes,
		DailyQuests:              quests,
	}, nil
}

func (s *LearningService) GetProfile(ctx context.Context, userID string) (domain.PublicUserProfile, error) {
	u, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return domain.PublicUserProfile{}, err
	}
	return s.BuildPublicProfile(ctx, u)
}

func (s *LearningService) SyncProfile(ctx context.Context, userID string, req domain.ProfileSyncInput) (domain.PublicUserProfile, error) {
	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	qtx := s.q.WithTx(tx)
	u, err := qtx.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return domain.PublicUserProfile{}, err
	}

	displayName := u.DisplayName
	if name := domain.ClampString(req.DisplayName, 50); name != "" {
		displayName = name
	}
	activeCourse := u.ActiveCourseID
	if req.ActiveCourseID != "" {
		activeCourse = domain.ValidCourseID(req.ActiveCourseID)
	}

	totalXP := int(u.TotalXp)
	if req.TotalXP > totalXP && req.TotalXP <= totalXP+100000 {
		totalXP = req.TotalXP
	}
	weeklyXP := int(u.WeeklyXp)
	if req.WeeklyXP > weeklyXP && req.WeeklyXP <= weeklyXP+50000 {
		weeklyXP = req.WeeklyXP
	}
	leagueTier := domain.ComputeLeagueTier(weeklyXP)

	streakDays := int(u.StreakDays)
	if req.StreakDays > 0 && req.StreakDays < 5000 {
		streakDays = req.StreakDays
	}
	lastActiveDay := u.LastActiveDay
	if req.LastActiveDay > lastActiveDay {
		lastActiveDay = req.LastActiveDay
	}
	hearts := int(u.Hearts)
	if req.Hearts >= 0 && req.Hearts <= 10 {
		hearts = req.Hearts
	}
	gems := int(u.Gems)
	if req.Gems >= 0 && req.Gems <= 1000000 {
		gems = req.Gems
	}
	streakFreezes := int(u.StreakFreezes)
	if req.StreakFreezes >= 0 && req.StreakFreezes <= 20 {
		streakFreezes = req.StreakFreezes
	}
	doubleXPUntil := u.DoubleXpUntilMs
	if req.DoubleXPUntilMs > doubleXPUntil {
		doubleXPUntil = req.DoubleXPUntilMs
	}

	updatedUser, err := qtx.UpdateUserProfileStats(ctx, sqlc.UpdateUserProfileStatsParams{
		ID:              userID,
		DisplayName:     displayName,
		ActiveCourseID:  activeCourse,
		TotalXp:         int32(totalXP),
		WeeklyXp:        int32(weeklyXP),
		LeagueTier:      leagueTier,
		StreakDays:      int32(streakDays),
		LastActiveDay:   lastActiveDay,
		Hearts:          int32(hearts),
		Gems:            int32(gems),
		StreakFreezes:   int32(streakFreezes),
		DoubleXpUntilMs: doubleXPUntil,
	})
	if err != nil {
		return domain.PublicUserProfile{}, err
	}

	// Never let client downgrade last_free_heart_recovery_day; only advance monotonically up to today
	todayEpoch := time.Now().UTC().Unix() / 86400
	if req.LastFreeHeartRecoveryDay > 0 && req.LastFreeHeartRecoveryDay <= todayEpoch {
		_, err = tx.Exec(ctx,
			`UPDATE users SET last_free_heart_recovery_day = GREATEST(last_free_heart_recovery_day, $2) WHERE id = $1`,
			userID, req.LastFreeHeartRecoveryDay,
		)
		if err != nil {
			return domain.PublicUserProfile{}, err
		}
	}

	for lessonID, count := range req.LessonProgress {
		if len(lessonID) > 0 && len(lessonID) <= 64 && count >= 0 && count <= 4 {
			_, err = qtx.UpsertLessonProgress(ctx, sqlc.UpsertLessonProgressParams{
				UserID:      userID,
				LessonID:    lessonID,
				CourseID:    courseFromPrefix(lessonID, activeCourse),
				UnitID:      "",
				Completions: int32(count),
				IsGolden:    count >= 4,
			})
			if err != nil {
				return domain.PublicUserProfile{}, err
			}
		}
	}

	for unitID, bestSec := range req.TimedBestScores {
		if len(unitID) > 0 && len(unitID) <= 64 && bestSec >= 0 && bestSec <= 600 {
			_, err = qtx.UpsertTimedChallenge(ctx, sqlc.UpsertTimedChallengeParams{
				UserID:               userID,
				UnitID:               unitID,
				CourseID:             courseFromPrefix(unitID, activeCourse),
				BestSecondsRemaining: int32(bestSec),
				Attempts:             1,
			})
			if err != nil {
				return domain.PublicUserProfile{}, err
			}
		}
	}

	for _, m := range req.Mistakes {
		key := domain.ClampString(m.MistakeKey, 128)
		target := domain.ClampString(m.TargetText, 300)
		answer := domain.ClampString(m.CorrectAnswer, 300)
		if key == "" || target == "" || answer == "" {
			continue
		}
		createdMs := m.CreatedAtMs
		if createdMs <= 0 {
			createdMs = time.Now().UTC().UnixMilli()
		}
		_, err = qtx.UpsertMistake(ctx, sqlc.UpsertMistakeParams{
			UserID:          userID,
			MistakeKey:      key,
			CourseID:        domain.ValidCourseID(m.CourseID),
			PromptFa:        domain.ClampString(m.PromptFa, 300),
			TargetText:      target,
			CorrectAnswer:   answer,
			UserWrongAnswer: domain.ClampString(m.UserWrongAnswer, 300),
			GrammarTipFa:    domain.ClampString(m.GrammarTipFa, 400),
			CreatedAtMs:     createdMs,
		})
		if err != nil {
			return domain.PublicUserProfile{}, err
		}
	}

	for _, dq := range req.DailyQuests {
		qid := domain.ClampString(dq.QuestID, 64)
		if qid == "" || dq.DateKey <= 0 || dq.TargetCount <= 0 {
			continue
		}
		current := dq.CurrentCount
		if current < 0 {
			current = 0
		}
		if current > dq.TargetCount {
			current = dq.TargetCount
		}
		reward := dq.RewardGems
		if reward < 0 || reward > 500 {
			reward = 40
		}
		_, err = qtx.UpsertDailyQuest(ctx, sqlc.UpsertDailyQuestParams{
			UserID:       userID,
			DateKey:      dq.DateKey,
			QuestID:      qid,
			TitleFa:      domain.ClampString(dq.TitleFa, 120),
			SubtitleFa:   domain.ClampString(dq.SubtitleFa, 200),
			TargetCount:  int32(dq.TargetCount),
			CurrentCount: int32(current),
			RewardGems:   int32(reward),
			Claimed:      dq.Claimed,
		})
		if err != nil {
			return domain.PublicUserProfile{}, err
		}
	}

	profile, err := s.buildPublicProfileWithQueries(ctx, qtx, tx, updatedUser)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return domain.PublicUserProfile{}, err
	}
	return profile, nil
}

// RecoverFreeHeart enforces strictly 1 free heart recovery per UTC calendar day per account in PostgreSQL.
func (s *LearningService) RecoverFreeHeart(ctx context.Context, userID string) (domain.PublicUserProfile, error) {
	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	var currentHearts int32
	var lastRecoveryDay int64
	err = tx.QueryRow(ctx,
		`SELECT hearts, last_free_heart_recovery_day FROM users WHERE id = $1 FOR UPDATE`,
		userID,
	).Scan(&currentHearts, &lastRecoveryDay)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return domain.PublicUserProfile{}, err
	}

	todayEpoch := time.Now().UTC().Unix() / 86400
	if lastRecoveryDay >= todayEpoch {
		return domain.PublicUserProfile{}, NewAppError(ErrConflict, "امروز قبلاً بازیابی رایگان جان را برای این حساب انجام داده‌اید. فردا دوباره می‌توانید از آن استفاده کنید.")
	}

	nextHearts := currentHearts + 1
	if nextHearts > 5 {
		nextHearts = 5
	}
	_, err = tx.Exec(ctx,
		`UPDATE users SET hearts = $2, last_free_heart_recovery_day = $3, updated_at = NOW() WHERE id = $1`,
		userID, nextHearts, todayEpoch,
	)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}

	qtx := s.q.WithTx(tx)
	updatedUser, err := qtx.GetUserByID(ctx, userID)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	profile, err := s.buildPublicProfileWithQueries(ctx, qtx, tx, updatedUser)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return domain.PublicUserProfile{}, err
	}
	return profile, nil
}

func (s *LearningService) CompleteLesson(ctx context.Context, userID string, req domain.LessonCompleteInput) (domain.PublicUserProfile, bool, error) {
	if req.EarnedXP < 0 || req.EarnedXP > 500 {
		req.EarnedXP = 25
	}
	if req.EarnedGems < 0 || req.EarnedGems > 200 {
		req.EarnedGems = 15
	}
	if req.SecondsLeft < 0 || req.SecondsLeft > 600 {
		req.SecondsLeft = 0
	}

	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return domain.PublicUserProfile{}, false, err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	qtx := s.q.WithTx(tx)
	u, err := qtx.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, false, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return domain.PublicUserProfile{}, false, err
	}

	todayEpoch := time.Now().UTC().Unix() / 86400
	streakDays := int(u.StreakDays)
	streakFreezes := int(u.StreakFreezes)
	if u.LastActiveDay == todayEpoch-1 {
		streakDays++
	} else if u.LastActiveDay < todayEpoch-1 {
		if streakFreezes > 0 && u.LastActiveDay == todayEpoch-2 {
			streakFreezes--
		} else {
			streakDays = 1
		}
	}
	totalXP := int(u.TotalXp) + req.EarnedXP
	weeklyXP := int(u.WeeklyXp) + req.EarnedXP
	gems := int(u.Gems) + req.EarnedGems
	leagueTier := domain.ComputeLeagueTier(weeklyXP)

	courseID := u.ActiveCourseID
	if req.CourseID != "" {
		courseID = domain.ValidCourseID(req.CourseID)
	}

	updatedUser, err := qtx.UpdateUserProfileStats(ctx, sqlc.UpdateUserProfileStatsParams{
		ID:              userID,
		DisplayName:     u.DisplayName,
		ActiveCourseID:  courseID,
		TotalXp:         int32(totalXP),
		WeeklyXp:        int32(weeklyXP),
		LeagueTier:      leagueTier,
		StreakDays:      int32(streakDays),
		LastActiveDay:   todayEpoch,
		Hearts:          u.Hearts,
		Gems:            int32(gems),
		StreakFreezes:   int32(streakFreezes),
		DoubleXpUntilMs: u.DoubleXpUntilMs,
	})
	if err != nil {
		return domain.PublicUserProfile{}, false, err
	}

	becameGolden := false
	if req.IsTimedBoss && req.UnitID != "" && len(req.UnitID) <= 64 {
		_, err = qtx.UpsertTimedChallenge(ctx, sqlc.UpsertTimedChallengeParams{
			UserID:               userID,
			UnitID:               req.UnitID,
			CourseID:             courseFromPrefix(req.UnitID, courseID),
			BestSecondsRemaining: int32(req.SecondsLeft),
			Attempts:             1,
		})
		if err != nil {
			return domain.PublicUserProfile{}, false, err
		}
	} else if req.LessonID != "" && len(req.LessonID) <= 64 {
		var prev int32
		if existing, err := qtx.GetLessonProgress(ctx, sqlc.GetLessonProgressParams{
			UserID:   userID,
			LessonID: req.LessonID,
		}); err == nil {
			prev = existing.Completions
		} else if !errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, false, err
		}
		next := prev + 1
		if next > 4 {
			next = 4
		}
		becameGolden = prev < 4 && next == 4
		_, err = qtx.UpsertLessonProgress(ctx, sqlc.UpsertLessonProgressParams{
			UserID:      userID,
			LessonID:    req.LessonID,
			CourseID:    courseFromPrefix(req.LessonID, courseID),
			UnitID:      domain.ClampString(req.UnitID, 64),
			Completions: next,
			IsGolden:    next >= 4,
		})
		if err != nil {
			return domain.PublicUserProfile{}, false, err
		}
	}

	profile, err := s.buildPublicProfileWithQueries(ctx, qtx, tx, updatedUser)
	if err != nil {
		return domain.PublicUserProfile{}, false, err
	}
	if err := tx.Commit(ctx); err != nil {
		return domain.PublicUserProfile{}, false, err
	}
	return profile, becameGolden, nil
}

func (s *LearningService) UpsertMistake(ctx context.Context, userID string, m domain.MistakeDTO) (domain.MistakeDTO, error) {
	key := domain.ClampString(m.MistakeKey, 128)
	target := domain.ClampString(m.TargetText, 300)
	answer := domain.ClampString(m.CorrectAnswer, 300)
	if key == "" || target == "" || answer == "" {
		return domain.MistakeDTO{}, NewAppError(ErrInvalidInput, "اطلاعات کارت مرور ناقص است")
	}
	createdMs := m.CreatedAtMs
	if createdMs <= 0 {
		createdMs = time.Now().UTC().UnixMilli()
	}
	row, err := s.q.UpsertMistake(ctx, sqlc.UpsertMistakeParams{
		UserID:          userID,
		MistakeKey:      key,
		CourseID:        domain.ValidCourseID(m.CourseID),
		PromptFa:        domain.ClampString(m.PromptFa, 300),
		TargetText:      target,
		CorrectAnswer:   answer,
		UserWrongAnswer: domain.ClampString(m.UserWrongAnswer, 300),
		GrammarTipFa:    domain.ClampString(m.GrammarTipFa, 400),
		CreatedAtMs:     createdMs,
	})
	if err != nil {
		return domain.MistakeDTO{}, err
	}
	return domain.MistakeDTO{
		MistakeKey:      row.MistakeKey,
		CourseID:        row.CourseID,
		PromptFa:        row.PromptFa,
		TargetText:      row.TargetText,
		CorrectAnswer:   row.CorrectAnswer,
		UserWrongAnswer: row.UserWrongAnswer,
		GrammarTipFa:    row.GrammarTipFa,
		CreatedAtMs:     row.CreatedAtMs,
	}, nil
}

func (s *LearningService) DeleteMistake(ctx context.Context, userID, mistakeKey string) error {
	key := domain.ClampString(mistakeKey, 128)
	if key == "" {
		return NewAppError(ErrInvalidInput, "شناسه کارت مرور نامعتبر است")
	}
	return s.q.DeleteMistakeByKey(ctx, sqlc.DeleteMistakeByKeyParams{
		UserID:     userID,
		MistakeKey: key,
	})
}

func (s *LearningService) WeeklyLeaderboard(ctx context.Context, userID string) (string, []domain.LeaderboardEntry, error) {
	me, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return "", nil, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return "", nil, err
	}
	friendIDs, err := s.q.ListFriendIDs(ctx, userID)
	if err != nil {
		return "", nil, err
	}
	friendSet := make(map[string]bool, len(friendIDs))
	for _, id := range friendIDs {
		friendSet[id] = true
	}

	rows, err := s.q.ListLeagueLeaderboard(ctx, me.LeagueTier)
	if err != nil {
		return "", nil, err
	}
	entries := make([]domain.LeaderboardEntry, 0, len(rows))
	for _, r := range rows {
		entries = append(entries, domain.LeaderboardEntry{
			UserID:         r.ID,
			DisplayName:    r.DisplayName,
			FriendCode:     r.FriendCode,
			WeeklyXP:       int(r.WeeklyXp),
			TotalXP:        int(r.TotalXp),
			StreakDays:     int(r.StreakDays),
			LeagueTier:     r.LeagueTier,
			ActiveCourseID: r.ActiveCourseID,
			IsFriend:       friendSet[r.ID],
			IsCurrentUser:  r.ID == me.ID,
		})
	}
	return me.LeagueTier, entries, nil
}

func (s *LearningService) ListFriends(ctx context.Context, userID string) (string, []domain.LeaderboardEntry, error) {
	me, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return "", nil, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return "", nil, err
	}
	rows, err := s.q.ListFriendsWithProfiles(ctx, userID)
	if err != nil {
		return "", nil, err
	}
	friends := make([]domain.LeaderboardEntry, 0, len(rows))
	for _, r := range rows {
		friends = append(friends, domain.LeaderboardEntry{
			UserID:         r.ID,
			DisplayName:    r.DisplayName,
			FriendCode:     r.FriendCode,
			WeeklyXP:       int(r.WeeklyXp),
			TotalXP:        int(r.TotalXp),
			StreakDays:     int(r.StreakDays),
			LeagueTier:     r.LeagueTier,
			ActiveCourseID: r.ActiveCourseID,
			IsFriend:       true,
			IsCurrentUser:  false,
		})
	}
	return me.FriendCode, friends, nil
}

func (s *LearningService) AddFriend(ctx context.Context, userID, query string) (domain.LeaderboardEntry, error) {
	clean := strings.TrimSpace(query)
	if len(clean) < 3 {
		return domain.LeaderboardEntry{}, NewAppError(ErrInvalidInput, "کد دوستی یا نام کاربری را کامل وارد کنید")
	}
	target, err := s.q.GetUserByFriendCodeOrUsername(ctx, clean)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.LeaderboardEntry{}, NewAppError(ErrNotFound, "کاربری با این کد دوستی یا نام کاربری پیدا نشد")
		}
		return domain.LeaderboardEntry{}, err
	}
	if target.ID == userID {
		return domain.LeaderboardEntry{}, NewAppError(ErrInvalidInput, "این کد دوستی متعلق به خودتان است")
	}

	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return domain.LeaderboardEntry{}, err
	}
	defer func() { _ = tx.Rollback(ctx) }()
	qtx := s.q.WithTx(tx)

	if err := qtx.AddFriendship(ctx, sqlc.AddFriendshipParams{UserID: userID, FriendID: target.ID}); err != nil {
		return domain.LeaderboardEntry{}, err
	}
	if err := qtx.AddFriendship(ctx, sqlc.AddFriendshipParams{UserID: target.ID, FriendID: userID}); err != nil {
		return domain.LeaderboardEntry{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return domain.LeaderboardEntry{}, err
	}

	return domain.LeaderboardEntry{
		UserID:         target.ID,
		DisplayName:    target.DisplayName,
		FriendCode:     target.FriendCode,
		WeeklyXP:       int(target.WeeklyXp),
		TotalXP:        int(target.TotalXp),
		StreakDays:     int(target.StreakDays),
		LeagueTier:     target.LeagueTier,
		ActiveCourseID: target.ActiveCourseID,
		IsFriend:       true,
		IsCurrentUser:  false,
	}, nil
}

func (s *LearningService) NudgeFriend(ctx context.Context, userID, targetUserID, message string) error {
	me, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return err
	}
	if _, err := s.q.GetUserByID(ctx, targetUserID); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return NewAppError(ErrNotFound, "دوست مورد نظر یافت نشد")
		}
		return err
	}
	ok, err := s.q.IsFriend(ctx, sqlc.IsFriendParams{UserID: userID, FriendID: targetUserID})
	if err != nil {
		return err
	}
	if !ok {
		return NewAppError(ErrForbidden, "فقط برای دوستان تأییدشده می‌توانید یادآور بفرستید")
	}
	msg := domain.ClampString(message, 160)
	if msg == "" {
		msg = "پاندا منتظرته! امروز یه درس بخون استریکت نسوزه 🔥"
	}
	return s.q.InsertFriendNudge(ctx, sqlc.InsertFriendNudgeParams{
		FromUserID: me.ID,
		ToUserID:   targetUserID,
		FromName:   me.DisplayName,
		Message:    msg,
	})
}

func (s *LearningService) SetPresetAvatar(ctx context.Context, userID, presetID string) (domain.PublicUserProfile, error) {
	cleanID := strings.TrimSpace(presetID)
	if !domain.IsValidAvatarPreset(cleanID) {
		return domain.PublicUserProfile{}, NewAppError(ErrInvalidInput, "شناسه تصویر پیش‌فرض معتبر نیست (باید بین ۱ تا ۴۰ باشد)")
	}
	u, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return domain.PublicUserProfile{}, err
	}
	if strings.TrimSpace(u.AvatarUrl) != "" {
		return domain.PublicUserProfile{}, NewAppError(ErrConflict, "برای تغییر عکس پروفایل، ابتدا عکس فعلی را حذف کنید")
	}

	if _, err := s.pool.Exec(ctx, `UPDATE users SET avatar_url = $2, updated_at = NOW() WHERE id = $1`, userID, cleanID); err != nil {
		return domain.PublicUserProfile{}, err
	}
	return s.GetProfile(ctx, userID)
}

func (s *LearningService) UploadCustomAvatar(ctx context.Context, userID, imageBase64 string) (domain.PublicUserProfile, error) {
	u, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return domain.PublicUserProfile{}, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return domain.PublicUserProfile{}, err
	}
	if strings.TrimSpace(u.AvatarUrl) != "" {
		return domain.PublicUserProfile{}, NewAppError(ErrConflict, "برای تغییر عکس پروفایل، ابتدا عکس فعلی را حذف کنید")
	}

	rawB64 := strings.TrimSpace(imageBase64)
	if idx := strings.Index(rawB64, ","); idx >= 0 && strings.HasPrefix(strings.ToLower(rawB64), "data:image/") {
		rawB64 = rawB64[idx+1:]
	}
	if rawB64 == "" {
		return domain.PublicUserProfile{}, NewAppError(ErrInvalidInput, "داده تصویر ارسال نشده است")
	}
	data, err := base64.StdEncoding.DecodeString(rawB64)
	if err != nil {
		return domain.PublicUserProfile{}, NewAppError(ErrInvalidInput, "فرمت تصویر نامعتبر است")
	}
	if len(data) == 0 || len(data) > maxCustomAvatarBytes {
		return domain.PublicUserProfile{}, NewAppError(ErrInvalidInput, "حجم تصویر باید کمتر از ۱.۵ مگابایت باشد")
	}

	mime := http.DetectContentType(data)
	var ext string
	switch mime {
	case "image/jpeg":
		ext = "jpg"
	case "image/png":
		ext = "png"
	case "image/webp":
		ext = "webp"
	default:
		return domain.PublicUserProfile{}, NewAppError(ErrInvalidInput, "فقط فرمت‌های JPG، PNG و WebP مجاز هستند")
	}

	baseDir, err := filepath.Abs(customAvatarDirRel)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	if err := os.MkdirAll(baseDir, 0o750); err != nil {
		return domain.PublicUserProfile{}, err
	}

	filename := userID + "_" + domain.RandomHex(8) + "." + ext
	if !domain.CustomAvatarFilenameRegex.MatchString(filename) {
		return domain.PublicUserProfile{}, NewAppError(ErrInvalidInput, "نام فایل نامعتبر است")
	}
	targetPath, err := confinedAvatarPath(baseDir, filename)
	if err != nil {
		return domain.PublicUserProfile{}, err
	}
	if err := os.WriteFile(targetPath, data, 0o640); err != nil {
		return domain.PublicUserProfile{}, err
	}

	avatarURL := customAvatarURLPrefix + filename
	if _, err := s.pool.Exec(ctx, `UPDATE users SET avatar_url = $2, updated_at = NOW() WHERE id = $1`, userID, avatarURL); err != nil {
		_ = os.Remove(targetPath)
		return domain.PublicUserProfile{}, err
	}
	return s.GetProfile(ctx, userID)
}

// RemoveAvatar detaches the user's current profile picture.
// If it was a user-uploaded custom photo, it is physically deleted from the server too.
// If it was one of the 40 built-in server presets, it is NEVER deleted from the server.
func (s *LearningService) RemoveAvatar(ctx context.Context, userID string) (bool, domain.PublicUserProfile, error) {
	u, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return false, domain.PublicUserProfile{}, NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return false, domain.PublicUserProfile{}, err
	}

	current := strings.TrimSpace(u.AvatarUrl)
	deletedFromServer := false
	if strings.HasPrefix(current, customAvatarURLPrefix) {
		deletedFromServer = s.DeleteCustomAvatarFileIfOwned(userID, current)
	}
	// Note: If domain.IsValidAvatarPreset(current), never delete anything on the server!

	if _, err := s.pool.Exec(ctx, `UPDATE users SET avatar_url = '', updated_at = NOW() WHERE id = $1`, userID); err != nil {
		return false, domain.PublicUserProfile{}, err
	}
	profile, err := s.GetProfile(ctx, userID)
	if err != nil {
		return deletedFromServer, domain.PublicUserProfile{}, err
	}
	return deletedFromServer, profile, nil
}

func (s *LearningService) DeleteCustomAvatarFileIfOwned(userID, avatarURL string) bool {
	if !strings.HasPrefix(avatarURL, customAvatarURLPrefix) {
		return false
	}
	filename := strings.TrimPrefix(avatarURL, customAvatarURLPrefix)
	if !domain.CustomAvatarFilenameRegex.MatchString(filename) {
		return false
	}
	if !strings.HasPrefix(filename, userID+"_") {
		return false
	}
	baseDir, err := filepath.Abs(customAvatarDirRel)
	if err != nil {
		return false
	}
	targetPath, err := confinedAvatarPath(baseDir, filename)
	if err != nil {
		return false
	}
	if err := os.Remove(targetPath); err != nil && !errors.Is(err, os.ErrNotExist) {
		return false
	}
	return true
}

func (s *LearningService) ResolveCustomAvatarFile(filename string) (string, error) {
	clean := strings.TrimSpace(filename)
	if !domain.CustomAvatarFilenameRegex.MatchString(clean) {
		return "", NewAppError(ErrNotFound, "تصویر یافت نشد")
	}
	baseDir, err := filepath.Abs(customAvatarDirRel)
	if err != nil {
		return "", err
	}
	targetPath, err := confinedAvatarPath(baseDir, clean)
	if err != nil {
		return "", NewAppError(ErrNotFound, "تصویر یافت نشد")
	}
	if _, err := os.Stat(targetPath); err != nil {
		return "", NewAppError(ErrNotFound, "تصویر یافت نشد")
	}
	return targetPath, nil
}

func confinedAvatarPath(baseDir, filename string) (string, error) {
	joined, err := filepath.Abs(filepath.Join(baseDir, filename))
	if err != nil {
		return "", err
	}
	prefix := baseDir + string(filepath.Separator)
	if !strings.HasPrefix(joined, prefix) {
		return "", NewAppError(ErrForbidden, "مسیر فایل غیرمجاز است")
	}
	return joined, nil
}

func courseFromPrefix(id, fallback string) string {
	parts := strings.SplitN(strings.ToLower(id), "_", 2)
	if len(parts) > 0 {
		switch parts[0] {
		case "en", "de", "fr", "es", "zh", "ar", "ru", "tr", "hy":
			return parts[0]
		}
	}
	return domain.ValidCourseID(fallback)
}
