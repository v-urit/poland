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
	otpManager     *MelipayamakOtpManager
	learning       *LearningService
}

func NewAuthService(
	q sqlc.Querier,
	jwtSecret string,
	verifier *auth.GoogleTokenVerifier,
	otpManager *MelipayamakOtpManager,
	learning *LearningService,
) *AuthService {
	return &AuthService{
		q:              q,
		jwtSecret:      jwtSecret,
		googleVerifier: verifier,
		otpManager:     otpManager,
		learning:       learning,
	}
}

func (s *AuthService) GoogleConfigured() bool {
	return s.googleVerifier != nil && s.googleVerifier.Configured()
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
		return nil, NewAppError(ErrServiceUnavail, "سرویس پیامک ملی‌پیامک فعال نیست.")
	}
	return s.otpManager.SendOTP(ctx, rawPhone, clientIP)
}

func (s *AuthService) VerifyPhoneOTP(ctx context.Context, rawPhone, rawCode, displayName, activeCourseID string) (*domain.AuthResult, error) {
	if s.otpManager == nil {
		return nil, NewAppError(ErrServiceUnavail, "سرویس پیامک ملی‌پیامک فعال نیست.")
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

func (s *AuthService) Register(ctx context.Context, username, email, password, displayName, activeCourseID string) (*domain.AuthResult, error) {
	cleanEmail := strings.ToLower(strings.TrimSpace(email))
	if cleanEmail != "" && (!strings.Contains(cleanEmail, "@") || len(cleanEmail) > 120) {
		return nil, NewAppError(ErrInvalidInput, "فرمت ایمیل واردشده معتبر نیست")
	}
	username = strings.ToLower(strings.TrimSpace(username))
	if username == "" && cleanEmail != "" {
		username = domain.SanitizeUsername(cleanEmail)
	}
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
	if cleanEmail != "" {
		if _, err := s.q.GetUserByEmail(ctx, cleanEmail); err == nil {
			return nil, NewAppError(ErrConflict, "این ایمیل قبلاً ثبت شده است")
		} else if !errors.Is(err, pgx.ErrNoRows) {
			return nil, err
		}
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
		Email:           cleanEmail,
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

func (s *AuthService) Login(ctx context.Context, identifier, password string) (*domain.AuthResult, error) {
	identifier = strings.ToLower(strings.TrimSpace(identifier))
	var user sqlc.User
	var err error
	if strings.Contains(identifier, "@") {
		user, err = s.q.GetUserByEmail(ctx, identifier)
	} else {
		user, err = s.q.GetUserByUsername(ctx, identifier)
	}
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, NewAppError(ErrUnauthorized, "نام کاربری/ایمیل یا رمز عبور اشتباه است")
		}
		return nil, err
	}
	if user.PasswordHash == "" || !auth.VerifyPassword(password, user.PasswordSalt, user.PasswordHash) {
		return nil, NewAppError(ErrUnauthorized, "نام کاربری/ایمیل یا رمز عبور اشتباه است")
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

func (s *AuthService) AuthWithPhone(ctx context.Context, rawPhone, password, displayName, activeCourseID string) (*domain.AuthResult, error) {
	phone := domain.NormalizePhone(rawPhone)
	if !domain.PhoneRegex.MatchString(phone) {
		return nil, NewAppError(ErrInvalidInput, "شماره تلفن معتبر وارد کنید (مثلاً 09123456789)")
	}
	if len(password) < 6 || len(password) > 128 {
		return nil, NewAppError(ErrInvalidInput, "رمز عبور باید حداقل ۶ کاراکتر باشد")
	}

	var existingID string
	err := s.learning.pool.QueryRow(ctx, `SELECT id FROM users WHERE phone = $1 LIMIT 1`, phone).Scan(&existingID)
	if err == nil && existingID != "" {
		user, err := s.q.GetUserByID(ctx, existingID)
		if err != nil {
			return nil, err
		}
		if user.PasswordHash == "" || !auth.VerifyPassword(password, user.PasswordSalt, user.PasswordHash) {
			return nil, NewAppError(ErrUnauthorized, "شماره تلفن یا رمز عبور اشتباه است")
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
	} else if err != nil && !errors.Is(err, pgx.ErrNoRows) {
		return nil, err
	}

	username, err := s.uniqueUsername(ctx, "phone_"+domain.RandomHex(4))
	if err != nil {
		return nil, err
	}
	friendCode, err := s.uniqueFriendCode(ctx)
	if err != nil {
		return nil, err
	}
	cleanName := domain.ClampString(displayName, 50)
	if cleanName == "" {
		cleanName = "زبان‌آموز پولند"
	}

	salt := domain.RandomHex(16)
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
