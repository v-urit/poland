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
	q          sqlc.Querier
	jwtSecret  string
	otpManager *MelipayamakOtpManager
	learning   *LearningService
}

func NewAuthService(
	q sqlc.Querier,
	jwtSecret string,
	otpManager *MelipayamakOtpManager,
	learning *LearningService,
) *AuthService {
	return &AuthService{
		q:          q,
		jwtSecret:  jwtSecret,
		otpManager: otpManager,
		learning:   learning,
	}
}

func (s *AuthService) SmsOtpConfigured() bool {
	return s.otpManager != nil && s.otpManager.Configured()
}

func (s *AuthService) SmsOtpTransportMode() string {
	if s.otpManager == nil {
		return "unconfigured"
	}
	return s.otpManager.TransportMode()
}

func (s *AuthService) SendPhoneOTP(ctx context.Context, rawPhone, clientIP string) (*OtpSendResult, error) {
	if s.otpManager == nil {
		return nil, NewAppError(ErrServiceUnavail, "سرویس ارسال پیامک موقتاً در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.")
	}
	return s.otpManager.SendOTP(ctx, rawPhone, clientIP)
}

func (s *AuthService) VerifyPhoneOTP(ctx context.Context, rawPhone, rawCode, displayName, activeCourseID string) (*domain.AuthResult, error) {
	if s.otpManager == nil {
		return nil, NewAppError(ErrServiceUnavail, "سرویس ارسال پیامک موقتاً در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.")
	}
	phone, err := s.otpManager.VerifyOTP(rawPhone, rawCode)
	if err != nil {
		return nil, err
	}

	var existingID string
	rowErr := s.learning.pool.QueryRow(ctx, `SELECT id FROM users WHERE phone = $1 LIMIT 1`, phone).Scan(&existingID)
	if rowErr == nil && existingID != "" {
		user, err := s.q.GetUserByID(ctx, existingID)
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
			IsNewUser: false,
		}, nil
	} else if rowErr != nil && !errors.Is(rowErr, pgx.ErrNoRows) {
		return nil, rowErr
	}

	username, err := s.uniqueUsername(ctx, "mestra_"+domain.RandomHex(4))
	if err != nil {
		return nil, err
	}
	friendCode, err := s.uniqueFriendCode(ctx)
	if err != nil {
		return nil, err
	}
	cleanName := domain.ClampString(displayName, 50)
	if cleanName == "" {
		cleanName = "فراگیر مِسترا"
	}

	todayEpoch := time.Now().UTC().Unix() / 86400
	user, err := s.q.CreateUser(ctx, sqlc.CreateUserParams{
		ID:              domain.RandomHex(12),
		Username:        username,
		Email:           "",
		GoogleSub:       "",
		AvatarUrl:       "",
		AuthProvider:    "phone",
		DisplayName:     cleanName,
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
	if _, err := s.learning.pool.Exec(ctx, `UPDATE users SET phone = $2 WHERE id = $1`, user.ID, phone); err != nil {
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

func (s *AuthService) DeleteAccount(ctx context.Context, userID string) error {
	u, err := s.q.GetUserByID(ctx, userID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return NewAppError(ErrNotFound, "کاربر یافت نشد")
		}
		return err
	}
	s.learning.DeleteCustomAvatarFileIfOwned(u.ID, u.AvatarUrl)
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
	return "mestra_" + domain.RandomHex(5), nil
}

func (s *AuthService) uniqueFriendCode(ctx context.Context) (string, error) {
	for i := 0; i < 12; i++ {
		code := "MST-" + strings.ToUpper(domain.RandomHex(2))
		exists, err := s.q.FriendCodeExists(ctx, code)
		if err != nil {
			return "", err
		}
		if !exists {
			return code, nil
		}
	}
	return "MST-" + strings.ToUpper(domain.RandomHex(3)), nil
}
