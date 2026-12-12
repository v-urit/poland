package service

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"io"
	"math/big"
	"net/http"
	"net/url"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"
)

const (
	melipayamakConsoleSharedBase = "https://console.melipayamak.com/api/send/shared"
	melipayamakClassicBaseURL    = "https://rest.payamak-panel.com/api/SendSMS/SendByBaseNumber"

	otpCodeLength           = 6
	otpChallengeTTL         = 120 * time.Second
	otpResendCooldown       = 60 * time.Second
	otpMaxVerifyAttempts    = 5
	otpMaxDailyPerPhone     = 8
	otpMaxHourlyPerIP       = 15
)

var (
	iranMobileRegex = regexp.MustCompile(`^09\d{9}$`)
	digitsOnlyRegex = regexp.MustCompile(`^\d+$`)
)

type MelipayamakConfig struct {
	APIKey   string
	Username string
	Password string
	BodyID   int
}

type OtpSendResult struct {
	Sent               bool   `json:"sent"`
	Phone              string `json:"phone"`
	MaskedPhone        string `json:"maskedPhone"`
	ExpiresInSeconds   int    `json:"expiresInSeconds"`
	ResendAfterSeconds int    `json:"resendAfterSeconds"`
	CodeLength         int    `json:"codeLength"`
	Provider           string `json:"provider"`
}

type OtpRateLimitError struct {
	Code              string
	Message           string
	RetryAfterSeconds int
}

func (e *OtpRateLimitError) Error() string { return e.Message }

type otpChallenge struct {
	hash              []byte
	expiresAt         time.Time
	resendAvailableAt time.Time
	attempts          int
}

type MelipayamakOtpManager struct {
	cfg        MelipayamakConfig
	httpClient *http.Client
	hmacKey    []byte

	mu         sync.Mutex
	challenges map[string]*otpChallenge
	phoneSends map[string][]time.Time
	ipSends    map[string][]time.Time
}

func NewMelipayamakOtpManager(cfg MelipayamakConfig, jwtSecret string, client *http.Client) *MelipayamakOtpManager {
	if client == nil {
		client = &http.Client{Timeout: 15 * time.Second}
	}
	sum := sha256.Sum256([]byte("mestra_otp_v1::" + jwtSecret))
	return &MelipayamakOtpManager{
		cfg:        cfg,
		httpClient: client,
		hmacKey:    sum[:],
		challenges: make(map[string]*otpChallenge),
		phoneSends: make(map[string][]time.Time),
		ipSends:    make(map[string][]time.Time),
	}
}

func (m *MelipayamakOtpManager) TransportMode() string {
	if strings.TrimSpace(m.cfg.APIKey) != "" && m.cfg.BodyID > 0 {
		return "console"
	}
	if strings.TrimSpace(m.cfg.Username) != "" && strings.TrimSpace(m.cfg.Password) != "" && m.cfg.BodyID > 0 {
		return "classic"
	}
	return "unconfigured"
}

func (m *MelipayamakOtpManager) Configured() bool {
	return m.TransportMode() != "unconfigured"
}

func toASCIIDigits(raw string) string {
	var b strings.Builder
	for _, r := range raw {
		switch {
		case r >= '۰' && r <= '۹':
			b.WriteByte(byte('0' + (r - '۰')))
		case r >= '٠' && r <= '٩':
			b.WriteByte(byte('0' + (r - '٠')))
		default:
			b.WriteRune(r)
		}
	}
	return b.String()
}

func NormalizeIranMobile(raw string) string {
	ascii := toASCIIDigits(raw)
	var b strings.Builder
	for _, r := range ascii {
		if r >= '0' && r <= '9' {
			b.WriteRune(r)
		}
	}
	d := b.String()
	switch {
	case strings.HasPrefix(d, "0098"):
		d = "0" + d[4:]
	case strings.HasPrefix(d, "98") && len(d) == 12:
		d = "0" + d[2:]
	case len(d) == 10 && strings.HasPrefix(d, "9"):
		d = "0" + d
	}
	if !iranMobileRegex.MatchString(d) {
		return ""
	}
	return d
}

func NormalizeOtpDigits(raw string) string {
	ascii := toASCIIDigits(raw)
	var b strings.Builder
	for _, r := range ascii {
		if r >= '0' && r <= '9' {
			b.WriteRune(r)
		}
	}
	return b.String()
}

func maskIranMobile(phone string) string {
	if !iranMobileRegex.MatchString(phone) {
		return phone
	}
	return phone[:4] + "***" + phone[7:]
}

func (m *MelipayamakOtpManager) hashOtp(phone, code string) []byte {
	mac := hmac.New(sha256.New, m.hmacKey)
	mac.Write([]byte(phone + ":" + code))
	return mac.Sum(nil)
}

func generateNumericOtp() (string, error) {
	n, err := rand.Int(rand.Reader, big.NewInt(900000))
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%06d", 100000+n.Int64()), nil
}

func pruneTimes(list []time.Time, cutoff time.Time) []time.Time {
	out := list[:0]
	for _, t := range list {
		if t.After(cutoff) {
			out = append(out, t)
		}
	}
	return out
}

func mapMelipayamakErr(code string) string {
	switch strings.TrimSpace(code) {
	case "-1":
		return "دسترسی وب‌سرویس الگوی خدماتی در پنل ملی‌پیامک فعال نیست."
	case "-4":
		return "کد الگو (MELIPAYAMAK_BODY_ID) نامعتبر است یا هنوز توسط ملی‌پیامک تأیید نشده است."
	case "-5":
		return "تعداد متغیرهای متن الگو با کد ارسالی مطابقت ندارد (الگو باید یک متغیر {0} داشته باشد)."
	case "-10":
		return "در متن الگو نباید لینک وجود داشته باشد."
	case "-110":
		return "پنل ملی‌پیامک استفاده از ApiKey به‌جای رمز عبور را الزامی کرده است."
	case "0":
		return "نام کاربری یا کلید API ملی‌پیامک نادرست است."
	case "2":
		return "اعتبار پیامکی پنل ملی‌پیامک کافی نیست."
	case "35":
		return "شماره در لیست سیاه مخابرات است؛ لطفاً از پترن خط خدماتی اشتراکی ملی‌پیامک استفاده کنید."
	default:
		return "ارسال پیامک از طریق ملی‌پیامک با خطا مواجه شد. لطفاً لحظاتی بعد دوباره تلاش کنید."
	}
}

func (m *MelipayamakOtpManager) SendOTP(ctx context.Context, rawPhone, clientIP string) (*OtpSendResult, error) {
	phone := NormalizeIranMobile(rawPhone)
	if phone == "" {
		return nil, NewAppError(ErrInvalidInput, "شماره موبایل معتبر وارد کنید (مثلاً 09123456789).")
	}
	if !m.Configured() {
		return nil, NewAppError(ErrServiceUnavail, "سرویس پیامک ملی‌پیامک هنوز روی سرور پیکربندی نشده است. متغیرهای MELIPAYAMAK_API_KEY و MELIPAYAMAK_BODY_ID را تنظیم کنید.")
	}

	now := time.Now().UTC()
	ipKey := strings.TrimSpace(clientIP)
	if ipKey == "" {
		ipKey = "unknown"
	}

	m.mu.Lock()
	if existing, ok := m.challenges[phone]; ok && now.Before(existing.resendAvailableAt) {
		waitSec := int(existing.resendAvailableAt.Sub(now).Seconds()) + 1
		m.mu.Unlock()
		return nil, &OtpRateLimitError{
			Code:              "OTP_COOLDOWN",
			RetryAfterSeconds: waitSec,
			Message:           fmt.Sprintf("لطفاً %d ثانیه دیگر برای ارسال مجدد کد صبر کنید.", waitSec),
		}
	}
	phoneHist := pruneTimes(m.phoneSends[phone], now.Add(-24*time.Hour))
	m.phoneSends[phone] = phoneHist
	if len(phoneHist) >= otpMaxDailyPerPhone {
		m.mu.Unlock()
		return nil, &OtpRateLimitError{
			Code:              "OTP_DAILY_LIMIT",
			RetryAfterSeconds: 3600,
			Message:           "سقف روزانه دریافت کد تأیید برای این شماره پر شده است. لطفاً فردا دوباره تلاش کنید.",
		}
	}
	ipHist := pruneTimes(m.ipSends[ipKey], now.Add(-1*time.Hour))
	m.ipSends[ipKey] = ipHist
	if len(ipHist) >= otpMaxHourlyPerIP {
		m.mu.Unlock()
		return nil, &OtpRateLimitError{
			Code:              "OTP_IP_LIMIT",
			RetryAfterSeconds: 600,
			Message:           "تعداد درخواست‌های کد تأیید از این دستگاه بیش از حد مجاز است. کمی بعد تلاش کنید.",
		}
	}
	m.mu.Unlock()

	code, err := generateNumericOtp()
	if err != nil {
		return nil, err
	}

	if err := m.dispatchSMS(ctx, phone, code); err != nil {
		return nil, err
	}

	m.mu.Lock()
	m.phoneSends[phone] = append(pruneTimes(m.phoneSends[phone], now.Add(-24*time.Hour)), now)
	m.ipSends[ipKey] = append(pruneTimes(m.ipSends[ipKey], now.Add(-1*time.Hour)), now)
	m.challenges[phone] = &otpChallenge{
		hash:              m.hashOtp(phone, code),
		expiresAt:         now.Add(otpChallengeTTL),
		resendAvailableAt: now.Add(otpResendCooldown),
		attempts:          0,
	}
	m.mu.Unlock()

	return &OtpSendResult{
		Sent:               true,
		Phone:              phone,
		MaskedPhone:        maskIranMobile(phone),
		ExpiresInSeconds:   int(otpChallengeTTL.Seconds()),
		ResendAfterSeconds: int(otpResendCooldown.Seconds()),
		CodeLength:         otpCodeLength,
		Provider:           "melipayamak",
	}, nil
}

func (m *MelipayamakOtpManager) VerifyOTP(rawPhone, rawCode string) (string, error) {
	phone := NormalizeIranMobile(rawPhone)
	if phone == "" {
		return "", NewAppError(ErrInvalidInput, "شماره موبایل معتبر وارد کنید.")
	}
	code := NormalizeOtpDigits(rawCode)
	if len(code) != otpCodeLength {
		return "", NewAppError(ErrInvalidInput, "کد تأیید باید دقیقاً ۶ رقم باشد.")
	}

	now := time.Now().UTC()
	m.mu.Lock()
	defer m.mu.Unlock()

	ch, ok := m.challenges[phone]
	if !ok || now.After(ch.expiresAt) {
		delete(m.challenges, phone)
		return "", NewAppError(ErrInvalidInput, "کد تأیید منقضی شده یا نامعتبر است؛ لطفاً کد جدید دریافت کنید.")
	}
	if ch.attempts >= otpMaxVerifyAttempts {
		delete(m.challenges, phone)
		return "", &OtpRateLimitError{
			Code:    "OTP_TOO_MANY_ATTEMPTS",
			Message: "تعداد تلاش‌های اشتباه بیش از حد مجاز است؛ لطفاً کد جدید دریافت کنید.",
		}
	}

	if !hmac.Equal(m.hashOtp(phone, code), ch.hash) {
		ch.attempts++
		left := otpMaxVerifyAttempts - ch.attempts
		if left <= 0 {
			delete(m.challenges, phone)
			return "", &OtpRateLimitError{
				Code:    "OTP_TOO_MANY_ATTEMPTS",
				Message: "کد تأیید اشتباه بود و منقضی شد؛ لطفاً کد جدید دریافت کنید.",
			}
		}
		return "", NewAppError(ErrUnauthorized, fmt.Sprintf("کد تأیید اشتباه است (%d تلاش باقی‌مانده).", left))
	}

	// Strictly single-use
	delete(m.challenges, phone)
	return phone, nil
}

func (m *MelipayamakOtpManager) dispatchSMS(ctx context.Context, phone, code string) error {
	mode := m.TransportMode()
	switch mode {
	case "console":
		endpoint := melipayamakConsoleSharedBase + "/" + url.PathEscape(strings.TrimSpace(m.cfg.APIKey))
		bodyBytes, _ := json.Marshal(map[string]any{
			"bodyId": m.cfg.BodyID,
			"to":     phone,
			"args":   []string{code},
		})
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(bodyBytes))
		if err != nil {
			return err
		}
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Accept", "application/json")
		resp, err := m.httpClient.Do(req)
		if err != nil {
			return NewAppError(ErrServiceUnavail, "ارتباط با سامانه ملی‌پیامک برقرار نشد. لطفاً لحظاتی بعد دوباره تلاش کنید.")
		}
		defer resp.Body.Close()
		raw, _ := io.ReadAll(io.LimitReader(resp.Body, 8192))
		var parsed map[string]any
		_ = json.Unmarshal(raw, &parsed)
		if resp.StatusCode < 200 || resp.StatusCode >= 300 {
			return NewAppError(ErrServiceUnavail, mapMelipayamakErr(fmt.Sprint(parsed["status"])))
		}
		recStr := strings.TrimSpace(fmt.Sprint(parsed["recId"]))
		if strings.HasPrefix(recStr, "-") {
			return NewAppError(ErrServiceUnavail, mapMelipayamakErr(recStr))
		}
		return nil

	case "classic":
		bodyBytes, _ := json.Marshal(map[string]any{
			"username": strings.TrimSpace(m.cfg.Username),
			"password": strings.TrimSpace(m.cfg.Password),
			"text":     code,
			"to":       phone,
			"bodyId":   m.cfg.BodyID,
		})
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, melipayamakClassicBaseURL, bytes.NewReader(bodyBytes))
		if err != nil {
			return err
		}
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Accept", "application/json")
		resp, err := m.httpClient.Do(req)
		if err != nil {
			return NewAppError(ErrServiceUnavail, "ارتباط با سامانه ملی‌پیامک برقرار نشد. لطفاً لحظاتی بعد دوباره تلاش کنید.")
		}
		defer resp.Body.Close()
		raw, _ := io.ReadAll(io.LimitReader(resp.Body, 8192))
		var parsed struct {
			Value     string `json:"Value"`
			RetStatus int    `json:"RetStatus"`
		}
		_ = json.Unmarshal(raw, &parsed)
		val := strings.TrimSpace(parsed.Value)
		if resp.StatusCode < 200 || resp.StatusCode >= 300 || !(digitsOnlyRegex.MatchString(val) && len(val) >= 10) {
			if parsed.RetStatus != 1 || len(val) < 10 {
				return NewAppError(ErrServiceUnavail, mapMelipayamakErr(val))
			}
		}
		return nil

	default:
		return NewAppError(ErrServiceUnavail, "سرویس پیامک ملی‌پیامک پیکربندی نشده است.")
	}
}

func ParseBodyIDEnv(raw string) int {
	v, err := strconv.Atoi(strings.TrimSpace(raw))
	if err != nil || v <= 0 {
		return 0
	}
	return v
}
