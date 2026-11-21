package service

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"poland-backend/internal/auth"
	"poland-backend/internal/db/sqlc"
	"poland-backend/internal/domain"
)

var (
	ErrInvalidInput   = errors.New("invalid_input")
	ErrUnauthorized   = errors.New("unauthorized")
	ErrConflict       = errors.New("conflict")
	ErrNotFound       = errors.New("not_found")
	ErrForbidden      = errors.New("forbidden")
	ErrServiceUnavail = errors.New("service_unavailable")
)

type AppError struct {
	Kind    error
	Message string
}

func (e *AppError) Error() string { return e.Message }
func (e *AppError) Unwrap() error { return e.Kind }

func NewAppError(kind error, msg string) *AppError {
	return &AppError{Kind: kind, Message: msg}
}

type AuthService struct {
	q              sqlc.Querier
	jwtSecret      string
	googleVerifier *auth.GoogleTokenVerifier
	learning       *LearningService
}

func NewAuthService(q sqlc.Querier, jwtSecret string, verifier *auth.GoogleTokenVerifier, learning *LearningService) *AuthService {
	return &AuthService{
		q:              q,
		jwtSecret:      jwtSecret,
		googleVerifier: verifier,
		learning:       learning,
	}
}

func (s *AuthService) GoogleConfigured() bool {
	return s.googleVerifier != nil && s.googleVerifier.Configured()
}

func (s *AuthService) AuthWithGoogle(ctx context.Context, idToken, nonce, activeCourseID, fallbackName string) (*domain.AuthResult, error) {
	if strings.TrimSpace(idToken) == "" {
		return nil, NewAppError(ErrInvalidInput, "توکن ورود گوگل ارسال نشده است")
	}
	claims, err := s.googleVerifier.Verify(ctx, idToken, nonce)
	if err != nil {
		return nil, NewAppError(ErrUnauthorized, err.Error())
	}

	email := strings.ToLower(strings.TrimSpace(claims.Email))
	googleName := domain.ClampString(claims.Name, 50)
	if googleName == "" {
		googleName = domain.ClampString(claims.GivenName, 50)
	}
	if googleName == "" {
		googleName = domain.ClampString(fallbackName, 50)
	}
	if googleName == "" {
		googleName = "زبان‌آموز پولند"
	}

	safeAvatarURL := ""
	if trimmedPic := strings.TrimSpace(claims.Picture); strings.HasPrefix(strings.ToLower(trimmedPic), "https://") {
		safeAvatarURL = domain.ClampString(trimmedPic, 400)
	}

	var user sqlc.User
	found := false
	if u, err := s.q.GetUserByGoogleSub(ctx, claims.Sub); err == nil {
		user = u
		found = true
	} else if !errors.Is(err, pgx.ErrNoRows) {
		return nil, err
	}

	if !found && email != "" {
		if u, err := s.q.GetUserByEmail(ctx, email); err == nil {
			user = u
			found = true
		} else if !errors.Is(err, pgx.ErrNoRows) {
			return nil, err
		}
	}

	isNewUser := false
	if !found {
		isNewUser = true
		username, err := s.uniqueUsername(ctx, domain.SanitizeUsername(email))
		if err != nil {
			return nil, err
		}
		friendCode, err := s.uniqueFriendCode(ctx)
		if err != nil {
			return nil, err
		}
		todayEpoch := time.Now().UTC().Unix() / 86400
		user, err = s.q.CreateUser(ctx, sqlc.CreateUserParams{
			ID:              domain.RandomHex(12),
			Username:        username,
			Email:           email,
			GoogleSub:       claims.Sub,
			AvatarUrl:       safeAvatarURL,
			AuthProvider:    "google",
			DisplayName:     googleName,
			FriendCode:      friendCode,
			PasswordSalt:    "",
			PasswordHash:    "",
			ActiveCourseID:  domain.ValidCourseID(activeCourseID),
			TotalXp:         0,
			WeeklyXp:        0,
			LeagueTier:      "BRONZE",
			StreakDays:      1,
			LastActiveDay:   todayEpoch,
			Hearts:          5,
			Gems:            150,
			StreakFreezes:   1,
			DoubleXpUntilMs: 0,
		})
		if err != nil {
			return nil, err
		}
	} else {
		updated, err := s.q.LinkGoogleAccount(ctx, sqlc.LinkGoogleAccountParams{
			ID:        user.ID,
			GoogleSub: claims.Sub,
			Email:     email,
			AvatarUrl: safeAvatarURL,
		})
		if err != nil {
			return nil, err
		}
		user = updated
	}

	token, err := auth.IssueJWT(user.ID, s.jwtSecret)
	if err != nil {
		return nil, err
	}
	profile, err := s.learning.BuildPublicProfile(ctx, user)
	if err != nil {
		return nil, err
	}
	return &domain.AuthResult{
		Token:     token,
		Profile:   profile,
		IsNewUser: isNewUser,
	}, nil
}

func (s *AuthService) Register(ctx context.Context, username, password, displayName, activeCourseID string) (*domain.AuthResult, error) {
	username = strings.ToLower(strings.TrimSpace(username))
	if !domain.UsernameRegex.MatchString(username) {
		return nil, NewAppError(ErrInvalidInput, "نام کاربری باید بین ۳ تا ۳۲ حرف انگلیسی/عدد باشد")
	}
	if len(password) < 6 || len(password) > 128 {
		return nil, NewAppError(ErrInvalidInput, "رمز عبور باید حداقل ۶ کاراکتر باشد")
	}
	exists, err := s.q.UsernameExists(ctx, username)
	if err != nil {
		return nil, err
	}
	if exists {
		return nil, NewAppError(ErrConflict, "این نام کاربری قبلاً ثبت شده است")
	}

	displayName = domain.ClampString(displayName, 50)
	if displayName == "" {
		displayName = username
	}
	friendCode, err := s.uniqueFriendCode(ctx)
	if err != nil {
		return nil, err
	}

	salt := domain.RandomHex(16)
	todayEpoch := time.Now().UTC().Unix() / 86400
	user, err := s.q.CreateUser(ctx, sqlc.CreateUserParams{
		ID:              domain.RandomHex(12),
		Username:        username,
		Email:           "",
		GoogleSub:       "",
		AvatarUrl:       "",
		AuthProvider:    "password",
		DisplayName:     displayName,
		FriendCode:      friendCode,
		PasswordSalt:    salt,
		PasswordHash:    auth.HashPassword(password, salt),
		ActiveCourseID:  domain.ValidCourseID(activeCourseID),
		TotalXp:         0,
		WeeklyXp:        0,
		LeagueTier:      "BRONZE",
		StreakDays:      1,
		LastActiveDay:   todayEpoch,
		Hearts:          5,
		Gems:            150,
		StreakFreezes:   1,
		DoubleXpUntilMs: 0,
	})
	if err != nil {
		return nil, err
	}

	token, err := auth.IssueJWT(user.ID, s.jwtSecret)
	if err != nil {
		return nil, err
	}
	profile, err := s.learning.BuildPublicProfile(ctx, user)
	if err != nil {
		return nil, err
	}
	return &domain.AuthResult{
		Token:     token,
		Profile:   profile,
		IsNewUser: true,
	}, nil
}

func (s *AuthService) Login(ctx context.Context, username, password string) (*domain.AuthResult, error) {
	username = strings.ToLower(strings.TrimSpace(username))
	user, err := s.q.GetUserByUsername(ctx, username)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, NewAppError(ErrUnauthorized, "نام کاربری یا رمز عبور اشتباه است")
		}
		return nil, err
	}
	if user.PasswordHash == "" || !auth.VerifyPassword(password, user.PasswordSalt, user.PasswordHash) {
		return nil, NewAppError(ErrUnauthorized, "نام کاربری یا رمز عبور اشتباه است")
	}

	token, err := auth.IssueJWT(user.ID, s.jwtSecret)
	if err != nil {
		return nil, err
	}
	profile, err := s.learning.BuildPublicProfile(ctx, user)
	if err != nil {
		return nil, err
	}
	return &domain.AuthResult{
		Token:     token,
		Profile:   profile,
		IsNewUser: false,
	}, nil
}

func (s *AuthService) DeleteAccount(ctx context.Context, userID string) error {
	if _, err := s.q.GetUserByID(ctx, userID); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return err
	}
	return s.q.DeleteUser(ctx, userID)
}

func (s *AuthService) uniqueUsername(ctx context.Context, base string) (string, error) {
	candidate := base
	for i := 0; i < 12; i++ {
		exists, err := s.q.UsernameExists(ctx, candidate)
		if err != nil {
			return "", err
		}
		if !exists {
			return candidate, nil
		}
		candidate = fmt.Sprintf("%s_%s", base, domain.RandomHex(2))
	}
	return "poland_" + domain.RandomHex(5), nil
}

func (s *AuthService) uniqueFriendCode(ctx context.Context) (string, error) {
	for i := 0; i < 12; i++ {
		code := "PLD-" + strings.ToUpper(domain.RandomHex(2))
		exists, err := s.q.FriendCodeExists(ctx, code)
		if err != nil {
			return "", err
		}
		if !exists {
			return code, nil
		}
	}
	return "PLD-" + strings.ToUpper(domain.RandomHex(3)), nil
}
