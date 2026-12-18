package service

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math"
	"net/http"
	"regexp"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/domain"
)

const (
	ProviderKayaManaged = "kaya_managed"

	coachMaxHistoryChars = 650

	// Immutable static prefix placed FIRST in every system prompt for automatic prefix prompt caching.
	staticOraSystemPrefix = "You are Ora (اُرا), an expert, patient, warm language teacher in the Mestra (مِسترا) app for Persian-speaking learners.\n" +
		"Core teaching & formatting rules:\n" +
		"1. Explain grammar, vocabulary, and usage clearly and precisely in natural, fluent Persian like a real classroom teacher.\n" +
		"2. Present each target-language sentence or example cleanly (ideally on its own line or blockquote `>`) with its Persian meaning clearly separated underneath or after a dash—never cram awkward nested symbols like `**...** *(...)*` together.\n" +
		"3. Gently correct learner mistakes with the exact corrected sentence and a clear, concise Persian reason.\n" +
		"4. Keep answers structured, concise, and easy to scan: use short paragraphs, bullets, Markdown tables for grammar/conjugation comparisons, and fenced blocks (```) for copyable templates or dialogues (never ramble or repeat yourself).\n" +
		"5. Only if the learner makes a clear grammar, spelling, or vocabulary mistake in the target language, append at most 2 hidden lines at the very end: [[MISTAKE: <wrong> => <correct> | <brief Persian tip>]]. Never emit this tag for greetings, Persian-only questions, or correct sentences."
)

type SubscriptionTierConfig struct {
	Tier                 string
	TierLabelFa          string
	DailyLimit           int
	ThinkingDailyLimit   int
	RateLimit            time.Duration
	MaxContextMessages   int
	MaxInputTokens       int
	MaxInputChars        int
	MaxSummaryChars      int
	MaxCurriculumChars   int
	MaxTokensStandard    int
	MaxTokensThinking    int
	ThinkingBudgetTokens int
	DailyTokenLimit      int
}

type KayaCoachConfig struct {
	APIKey               string
	BaseURL              string
	Model                string
	ThinkingModel        string
	DailyLimit           int
	ThinkingDailyLimit   int
	RateLimitSeconds     int
	MaxTokensStandard    int
	MaxTokensThinking    int
	ThinkingBudgetTokens int
	MaxConcurrent        int
}

type CoachUsageDTO struct {
	PromptTokens     int `json:"promptTokens"`
	CompletionTokens int `json:"completionTokens"`
	TotalTokens      int `json:"totalTokens"`
	CachedTokens     int `json:"cachedTokens"`
}

type CoachQuotaDTO struct {
	Tier                   string `json:"tier"`
	TierLabelFa            string `json:"tierLabelFa"`
	DailyLimit             int    `json:"dailyLimit"`
	UsedToday              int    `json:"usedToday"`
	RemainingToday         int    `json:"remainingToday"`
	ThinkingDailyLimit     int    `json:"thinkingDailyLimit"`
	ThinkingUsedToday      int    `json:"thinkingUsedToday"`
	ThinkingRemainingToday int    `json:"thinkingRemainingToday"`
	ThinkingAllowed        bool   `json:"thinkingAllowed"`
	DailyTokenLimit        int    `json:"dailyTokenLimit"`
	TokensUsedToday        int    `json:"tokensUsedToday"`
	CooldownSeconds        int    `json:"cooldownSeconds"`
	CooldownRemainingMs    int64  `json:"cooldownRemainingMs"`
	MaxInputChars          int    `json:"maxInputChars"`
	ContextWindowMessages  int    `json:"contextWindowMessages"`
	MaxTokens              int    `json:"maxTokens"`
	MaxTokensThinking      int    `json:"maxTokensThinking"`
	Model                  string `json:"model"`
	ThinkingModel          string `json:"thinkingModel"`
	AIReady                bool   `json:"aiReady"`
	ResetsAtIso            string `json:"resetsAtIso"`
	ResetsAtMs             int64  `json:"resetsAtMs"`
}

type CoachLimitError struct {
	Code              string
	Message           string
	RequestID         string
	RetryAfterSeconds int
	Quota             CoachQuotaDTO
}

func (e *CoachLimitError) Error() string { return e.Message }

type CoachConversationDTO struct {
	ID              string `json:"id"`
	CourseID        string `json:"courseId"`
	Title           string `json:"title"`
	ContextEnabled  bool   `json:"contextEnabled"`
	CefrLevel       string `json:"cefrLevel"`
	UnitID          string `json:"unitId"`
	LessonID        string `json:"lessonId"`
	ThinkingDefault bool   `json:"thinkingDefault"`
	CreatedAtMs     int64  `json:"createdAtMs"`
	UpdatedAtMs     int64  `json:"updatedAtMs"`
	LastMessage     string `json:"lastMessage,omitempty"`
}

type CoachMessageDTO struct {
	ID              string `json:"id"`
	ConversationID  string `json:"conversationId"`
	Role            string `json:"role"`
	Content         string `json:"content"`
	ThinkingContent string `json:"thinkingContent,omitempty"`
	ThinkingEnabled bool   `json:"thinkingEnabled"`
	ModelUsed       string `json:"modelUsed,omitempty"`
	ProviderUsed    string `json:"providerUsed,omitempty"`
	CreatedAtMs     int64  `json:"createdAtMs"`
}

type CreateConversationInput struct {
	CourseID        string `json:"courseId"`
	Title           string `json:"title"`
	ContextEnabled  bool   `json:"contextEnabled"`
	CefrLevel       string `json:"cefrLevel"`
	UnitID          string `json:"unitId"`
	LessonID        string `json:"lessonId"`
	ThinkingDefault bool   `json:"thinkingDefault"`
}

type UpdateConversationInput struct {
	Title           *string `json:"title"`
	ContextEnabled  *bool   `json:"contextEnabled"`
	CefrLevel       *string `json:"cefrLevel"`
	UnitID          *string `json:"unitId"`
	LessonID        *string `json:"lessonId"`
	ThinkingDefault *bool   `json:"thinkingDefault"`
}

type SendCoachMessageInput struct {
	RequestID       string `json:"requestId"`
	Content         string `json:"content"`
	ThinkingEnabled bool   `json:"thinkingEnabled"`
	TargetLanguage  string `json:"targetLanguage"`
	LearnerSummary  string `json:"learnerSummary"`
	ContextPrompt   string `json:"contextPrompt"`
}

type CoachDetectedMistakeDTO struct {
	Wrong   string `json:"wrong"`
	Correct string `json:"correct"`
	TipFa   string `json:"tipFa,omitempty"`
}

type SendCoachMessageResult struct {
	RequestID        string                    `json:"requestId"`
	UserMessage      CoachMessageDTO           `json:"userMessage"`
	AssistantMessage CoachMessageDTO           `json:"assistantMessage"`
	DetectedMistakes []CoachDetectedMistakeDTO `json:"detectedMistakes,omitempty"`
	Usage            CoachUsageDTO             `json:"usage"`
	Quota            CoachQuotaDTO             `json:"quota"`
}

type ManagedHistoryTurn struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type ManagedChatInput struct {
	RequestID       string               `json:"requestId"`
	Message         string               `json:"message"`
	TargetLanguage  string               `json:"targetLanguage"`
	LearnerSummary  string               `json:"learnerSummary"`
	ContextPrompt   string               `json:"contextPrompt"`
	ThinkingEnabled bool                 `json:"thinkingEnabled"`
	History         []ManagedHistoryTurn `json:"history"`
}

type ManagedChatResult struct {
	RequestID        string                    `json:"requestId"`
	Reply            string                    `json:"reply"`
	DetectedMistakes []CoachDetectedMistakeDTO `json:"detectedMistakes,omitempty"`
	ThinkingContent  string                    `json:"thinkingContent,omitempty"`
	ThinkingUsed     bool                      `json:"thinkingUsed"`
	ModelUsed        string                    `json:"modelUsed"`
	ProviderUsed     string                    `json:"providerUsed"`
	Usage            CoachUsageDTO             `json:"usage"`
	Quota            CoachQuotaDTO             `json:"quota"`
}

type userRateState struct {
	dayKey                 string
	ephemeralCount         int
	ephemeralThinkingCount int
	ephemeralTokens        int
	lastRequestTime        time.Time
	inFlight               bool
}

type idempotencyEntry struct {
	expiresAt time.Time
	managed   *ManagedChatResult
	persisted *SendCoachMessageResult
}

type dailyUsageCounts struct {
	totalMessages int
	thinkingCount int
	totalTokens   int
}

type CoachService struct {
	pool              *pgxpool.Pool
	httpClient        *http.Client
	kayaAPIKey        string
	kayaBaseURL       string
	kayaModel         string
	kayaThinkingModel string
	tiers             map[string]SubscriptionTierConfig
	upstreamSem       chan struct{}

	mu          sync.Mutex
	userStates  map[string]*userRateState
	idempotency map[string]idempotencyEntry
}

func NewCoachService(pool *pgxpool.Pool, cfg KayaCoachConfig, client *http.Client) *CoachService {
	if client == nil {
		client = &http.Client{Timeout: 50 * time.Second}
	}
	model := strings.TrimSpace(cfg.Model)
	if model == "" {
		model = DefaultKayaModel
	}
	thinkingModel := strings.TrimSpace(cfg.ThinkingModel)
	if thinkingModel == "" {
		thinkingModel = model
	}

	maxStd := cfg.MaxTokensStandard
	if maxStd <= 0 {
		maxStd = 450
	}
	maxThink := cfg.MaxTokensThinking
	if maxThink <= 0 {
		maxThink = 500
	}
	thinkBudget := cfg.ThinkingBudgetTokens
	if thinkBudget <= 0 {
		thinkBudget = 180
	}
	maxConcurrent := cfg.MaxConcurrent
	if maxConcurrent <= 0 {
		maxConcurrent = 20
	}

	tiers := map[string]SubscriptionTierConfig{
		"free": {
			Tier:                 "free",
			TierLabelFa:          "طرح رایگان",
			DailyLimit:           0,
			ThinkingDailyLimit:   0,
			RateLimit:            0,
			MaxContextMessages:   10,
			MaxInputTokens:       1800,
			MaxInputChars:        1000,
			MaxSummaryChars:      480,
			MaxCurriculumChars:   1400,
			MaxTokensStandard:    maxStd,
			MaxTokensThinking:    maxThink,
			ThinkingBudgetTokens: thinkBudget,
			DailyTokenLimit:      25000,
		},
		"plus": {
			Tier:                 "plus",
			TierLabelFa:          "اشتراک پلاس",
			DailyLimit:           50,
			ThinkingDailyLimit:   0,
			RateLimit:            0,
			MaxContextMessages:   12,
			MaxInputTokens:       2600,
			MaxInputChars:        1000,
			MaxSummaryChars:      600,
			MaxCurriculumChars:   1800,
			MaxTokensStandard:    600,
			MaxTokensThinking:    750,
			ThinkingBudgetTokens: 260,
			DailyTokenLimit:      0,
		},
		"pro": {
			Tier:                 "pro",
			TierLabelFa:          "اشتراک حرفه‌ای",
			DailyLimit:           -1,
			ThinkingDailyLimit:   -1,
			RateLimit:            0,
			MaxContextMessages:   16,
			MaxInputTokens:       3600,
			MaxInputChars:        1000,
			MaxSummaryChars:      720,
			MaxCurriculumChars:   2200,
			MaxTokensStandard:    800,
			MaxTokensThinking:    1000,
			ThinkingBudgetTokens: 360,
			DailyTokenLimit:      0,
		},
	}

	return &CoachService{
		pool:              pool,
		httpClient:        client,
		kayaAPIKey:        strings.TrimSpace(cfg.APIKey),
		kayaBaseURL:       sanitizeKayaBaseURL(cfg.BaseURL),
		kayaModel:         model,
		kayaThinkingModel: thinkingModel,
		tiers:             tiers,
		upstreamSem:       make(chan struct{}, maxConcurrent),
		userStates:        make(map[string]*userRateState),
		idempotency:       make(map[string]idempotencyEntry),
	}
}

func utcDayBounds(now time.Time) (dayKey string, startMs int64, resetTime time.Time) {
	u := now.UTC()
	start := time.Date(u.Year(), u.Month(), u.Day(), 0, 0, 0, 0, time.UTC)
	reset := start.Add(24 * time.Hour)
	return start.Format("2006-01-02"), start.UnixMilli(), reset
}

// estimateTokens uses a conservative Unicode/Persian-aware heuristic so long messages
// cannot exceed the per-tier input token budget (~1,800 tokens on Free).
func estimateTokens(text string) int {
	if text == "" {
		return 0
	}
	asciiChars := 0
	nonAsciiChars := 0
	for _, r := range text {
		if r <= 127 {
			asciiChars++
		} else {
			nonAsciiChars++
		}
	}
	return int(math.Ceil(float64(asciiChars)/4.0+float64(nonAsciiChars)/2.2)) + 4
}

func trimHistoryDualBudget(raw []ManagedHistoryTurn, maxMessages, maxHistoryTokens int) []ManagedHistoryTurn {
	if len(raw) == 0 || maxMessages <= 0 {
		return nil
	}
	cleaned := make([]ManagedHistoryTurn, 0, len(raw))
	for _, h := range raw {
		role := strings.TrimSpace(h.Role)
		if role != "user" && role != "assistant" {
			continue
		}
		if c := domain.ClampString(h.Content, coachMaxHistoryChars); c != "" {
			cleaned = append(cleaned, ManagedHistoryTurn{Role: role, Content: c})
		}
	}
	if len(cleaned) > maxMessages {
		cleaned = cleaned[len(cleaned)-maxMessages:]
	}
	if maxHistoryTokens <= 0 || len(cleaned) == 0 {
		return cleaned
	}

	selectedRev := make([]ManagedHistoryTurn, 0, len(cleaned))
	runningTokens := 0
	for i := len(cleaned) - 1; i >= 0; i-- {
		t := cleaned[i]
		cost := estimateTokens(t.Content)
		if len(selectedRev) > 0 && runningTokens+cost > maxHistoryTokens {
			break
		}
		selectedRev = append(selectedRev, t)
		runningTokens += cost
	}
	// Reverse back into chronological order
	for i, j := 0, len(selectedRev)-1; i < j; i, j = i+1, j-1 {
		selectedRev[i], selectedRev[j] = selectedRev[j], selectedRev[i]
	}
	return selectedRev
}

func (s *CoachService) resolveUserTier(ctx context.Context, userID string, now time.Time) SubscriptionTierConfig {
	tierName := "free"
	if s.pool != nil && userID != "" {
		var dbTier string
		var expiresAt *time.Time
		err := s.pool.QueryRow(ctx, `
			SELECT COALESCE(subscription_tier, 'free'), subscription_expires_at
			FROM users
			WHERE id = $1
		`, userID).Scan(&dbTier, &expiresAt)
		if err == nil {
			clean := strings.ToLower(strings.TrimSpace(dbTier))
			if clean == "plus" || clean == "pro" {
				if expiresAt == nil || expiresAt.After(now) {
					tierName = clean
				}
			}
		}
	}
	if cfg, ok := s.tiers[tierName]; ok {
		return cfg
	}
	return s.tiers["free"]
}

func (s *CoachService) loadPersistedUsageToday(ctx context.Context, userID, dayKey string, dayStartMs int64) (dailyUsageCounts, error) {
	if s.pool == nil {
		return dailyUsageCounts{}, nil
	}
	// Primary ledger: coach_usage_events (tracks both persisted and managed chats + exact tokens + thinking count)
	var ledger dailyUsageCounts
	err := s.pool.QueryRow(ctx, `
		SELECT COUNT(*),
		       COALESCE(SUM(CASE WHEN thinking_enabled THEN 1 ELSE 0 END), 0),
		       COALESCE(SUM(total_tokens), 0)
		FROM coach_usage_events
		WHERE user_id = $1 AND day_key = $2
	`, userID, dayKey).Scan(&ledger.totalMessages, &ledger.thinkingCount, &ledger.totalTokens)
	if err == nil {
		return ledger, nil
	}

	return dailyUsageCounts{}, err
}

func (s *CoachService) recordUsageEvent(
	ctx context.Context, tx pgx.Tx,
	userID, requestID, dayKey, tier string,
	thinkingEnabled bool,
	modelUsed string,
	usage CoachUsageDTO,
	createdAtMs int64,
) error {
	if s.pool == nil {
		return nil
	}
	exec := s.pool.Exec
	if tx != nil {
		exec = tx.Exec
	}
	_, err := exec(ctx, `
		INSERT INTO coach_usage_events
			(user_id, request_id, day_key, tier, thinking_enabled, model_used, prompt_tokens, completion_tokens, total_tokens, cached_tokens, created_at_ms)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
	`, userID, requestID, dayKey, tier, thinkingEnabled, modelUsed,
		usage.PromptTokens, usage.CompletionTokens, usage.TotalTokens, usage.CachedTokens, createdAtMs)
	return err
}

func (s *CoachService) getOrInitStateLocked(userID, dayKey string) *userRateState {
	st, ok := s.userStates[userID]
	if !ok {
		st = &userRateState{dayKey: dayKey}
		s.userStates[userID] = st
	} else if st.dayKey != dayKey {
		st.dayKey = dayKey
		st.ephemeralCount = 0
		st.ephemeralThinkingCount = 0
		st.ephemeralTokens = 0
	}
	return st
}

func (s *CoachService) getCachedIdempotency(userID, requestID string, now time.Time) (idempotencyEntry, bool) {
	if requestID == "" {
		return idempotencyEntry{}, false
	}
	key := userID + "::" + requestID
	s.mu.Lock()
	defer s.mu.Unlock()
	ent, ok := s.idempotency[key]
	if !ok {
		return idempotencyEntry{}, false
	}
	if now.After(ent.expiresAt) {
		delete(s.idempotency, key)
		return idempotencyEntry{}, false
	}
	return ent, true
}

func (s *CoachService) saveIdempotency(userID, requestID string, ent idempotencyEntry) {
	if requestID == "" {
		return
	}
	key := userID + "::" + requestID
	now := time.Now().UTC()
	ent.expiresAt = now.Add(60 * time.Second)
	s.mu.Lock()
	s.idempotency[key] = ent
	if len(s.idempotency) > 4000 {
		for k, v := range s.idempotency {
			if now.After(v.expiresAt) {
				delete(s.idempotency, k)
			}
		}
	}
	s.mu.Unlock()
}

func (s *CoachService) buildQuotaDTO(
	tier SubscriptionTierConfig,
	usedToday, thinkingUsed, tokensUsed int,
	cooldownRemainingMs int64,
	resetTime time.Time,
) CoachQuotaDTO {
	if usedToday < 0 {
		usedToday = 0
	}
	if thinkingUsed < 0 {
		thinkingUsed = 0
	}
	if tokensUsed < 0 {
		tokensUsed = 0
	}
	remaining := tier.DailyLimit - usedToday
	if remaining < 0 {
		remaining = 0
	}
	thinkingRem := tier.ThinkingDailyLimit - thinkingUsed
	if thinkingRem < 0 {
		thinkingRem = 0
	}
	if cooldownRemainingMs < 0 {
		cooldownRemainingMs = 0
	}
	return CoachQuotaDTO{
		Tier:                   tier.Tier,
		TierLabelFa:            tier.TierLabelFa,
		DailyLimit:             tier.DailyLimit,
		UsedToday:              usedToday,
		RemainingToday:         remaining,
		ThinkingDailyLimit:     tier.ThinkingDailyLimit,
		ThinkingUsedToday:      thinkingUsed,
		ThinkingRemainingToday: thinkingRem,
		ThinkingAllowed:        tier.Tier == "pro",
		DailyTokenLimit:        tier.DailyTokenLimit,
		TokensUsedToday:        tokensUsed,
		CooldownSeconds:        int(tier.RateLimit.Seconds()),
		CooldownRemainingMs:    cooldownRemainingMs,
		MaxInputChars:          tier.MaxInputChars,
		ContextWindowMessages:  tier.MaxContextMessages,
		MaxTokens:              tier.MaxTokensStandard,
		MaxTokensThinking:      tier.MaxTokensThinking,
		Model:                  s.kayaModel,
		ThinkingModel:          s.kayaThinkingModel,
		AIReady:                s.kayaAPIKey != "",
		ResetsAtIso:            resetTime.Format(time.RFC3339),
		ResetsAtMs:             resetTime.UnixMilli(),
	}
}

func (s *CoachService) GetQuota(ctx context.Context, userID string) (CoachQuotaDTO, error) {
	now := time.Now().UTC()
	dayKey, dayStartMs, resetTime := utcDayBounds(now)
	tier := s.resolveUserTier(ctx, userID, now)
	dbUsage, err := s.loadPersistedUsageToday(ctx, userID, dayKey, dayStartMs)
	if err != nil {
		return CoachQuotaDTO{}, err
	}

	s.mu.Lock()
	st := s.getOrInitStateLocked(userID, dayKey)
	totalUsed := dbUsage.totalMessages
	thinkingUsed := dbUsage.thinkingCount
	tokensUsed := dbUsage.totalTokens
	if s.pool == nil {
		totalUsed += st.ephemeralCount
		thinkingUsed += st.ephemeralThinkingCount
		tokensUsed += st.ephemeralTokens
	}
	var cooldownRem int64
	if !st.lastRequestTime.IsZero() {
		elapsed := now.Sub(st.lastRequestTime)
		if elapsed < tier.RateLimit {
			cooldownRem = (tier.RateLimit - elapsed).Milliseconds()
		}
	}
	s.mu.Unlock()

	return s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, cooldownRem, resetTime), nil
}

// acquireUserSlot enforces per-user single in-flight lock, cooldown, daily messages,
// separate Thinking daily quota, and daily token safety cap BEFORE calling Kaya AI.
func (s *CoachService) acquireUserSlot(
	ctx context.Context,
	userID, requestID string,
	thinkingEnabled bool,
) (tier SubscriptionTierConfig, dayKey string, commitLocal func(tokens int), release func(), err error) {
	now := time.Now().UTC()
	dayKey, dayStartMs, resetTime := utcDayBounds(now)
	tier = s.resolveUserTier(ctx, userID, now)
	dbUsage, dbErr := s.loadPersistedUsageToday(ctx, userID, dayKey, dayStartMs)
	if dbErr != nil {
		return tier, dayKey, nil, nil, dbErr
	}

	s.mu.Lock()
	defer s.mu.Unlock()

	st := s.getOrInitStateLocked(userID, dayKey)
	totalUsed := dbUsage.totalMessages
	thinkingUsed := dbUsage.thinkingCount
	tokensUsed := dbUsage.totalTokens
	if s.pool == nil {
		totalUsed += st.ephemeralCount
		thinkingUsed += st.ephemeralThinkingCount
		tokensUsed += st.ephemeralTokens
	}

	var cooldownRem int64
	if !st.lastRequestTime.IsZero() {
		elapsed := now.Sub(st.lastRequestTime)
		if elapsed < tier.RateLimit {
			cooldownRem = (tier.RateLimit - elapsed).Milliseconds()
		}
	}

	if st.inFlight {
		return tier, dayKey, nil, nil, &CoachLimitError{
			Code:              "IN_FLIGHT",
			RequestID:         requestID,
			Message:           "پیام قبلی هنوز در حال پردازش است؛ لطفاً چند لحظه صبر کنید.",
			RetryAfterSeconds: 2,
			Quota:             s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, cooldownRem, resetTime),
		}
	}

	if cooldownRem > 0 {
		waitSec := int(math.Ceil(float64(cooldownRem) / 1000.0))
		if waitSec < 1 {
			waitSec = 1
		}
		return tier, dayKey, nil, nil, &CoachLimitError{
			Code:              "RATE_LIMITED",
			RequestID:         requestID,
			Message:           fmt.Sprintf("برای جلوگیری از ارسال پیاپی، لطفاً %d ثانیه صبر کن و دوباره پیام بفرست.", waitSec),
			RetryAfterSeconds: waitSec,
			Quota:             s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, cooldownRem, resetTime),
		}
	}

	if tier.Tier == "free" {
		return tier, dayKey, nil, nil, &CoachLimitError{
			Code: "SUBSCRIPTION_REQUIRED", RequestID: requestID,
			Message: "برای گفتگو با اُرا اشتراک لازم است.",
			Quota: s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, 0, resetTime),
		}
	}
	if tier.DailyLimit >= 0 && totalUsed >= tier.DailyLimit {
		return tier, dayKey, nil, nil, &CoachLimitError{
			Code:              "DAILY_QUOTA_EXCEEDED",
			RequestID:         requestID,
			Message:           fmt.Sprintf("سهمیه امروز تو (%d پیام در روز) کامل شده است. فردا دوباره سهمیه‌ات شارژ می‌شود!", tier.DailyLimit),
			RetryAfterSeconds: 0,
			Quota:             s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, 0, resetTime),
		}
	}

	if thinkingEnabled && tier.ThinkingDailyLimit >= 0 && thinkingUsed >= tier.ThinkingDailyLimit {
		return tier, dayKey, nil, nil, &CoachLimitError{
			Code:              "THINKING_QUOTA_EXCEEDED",
			RequestID:         requestID,
			Message:           fmt.Sprintf("سهمیه «تحلیل عمیق‌تر» امروز تو (%d بار در روز) تمام شده؛ اما همچنان می‌توانی در حالت سریع و عادی گفتگو کنی.", tier.ThinkingDailyLimit),
			RetryAfterSeconds: 0,
			Quota:             s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, 0, resetTime),
		}
	}

	if tier.DailyTokenLimit > 0 && tokensUsed >= tier.DailyTokenLimit {
		return tier, dayKey, nil, nil, &CoachLimitError{
			Code:              "DAILY_TOKEN_CAP_EXCEEDED",
			RequestID:         requestID,
			Message:           "سقف مصرف هوشمند امروز تو پر شده است. فردا سهمیه جدیدت فعال می‌شود!",
			RetryAfterSeconds: 0,
			Quota:             s.buildQuotaDTO(tier, totalUsed, thinkingUsed, tokensUsed, 0, resetTime),
		}
	}

	st.inFlight = true
	st.lastRequestTime = now

	var once sync.Once
	releaseFn := func() {
		once.Do(func() {
			s.mu.Lock()
			st.inFlight = false
			s.mu.Unlock()
		})
	}
	commitLocalFn := func(tokens int) {
		once.Do(func() {
			s.mu.Lock()
			if s.pool == nil {
				st.ephemeralCount++
				if thinkingEnabled {
					st.ephemeralThinkingCount++
				}
				if tokens > 0 {
					st.ephemeralTokens += tokens
				}
			}
			st.inFlight = false
			s.mu.Unlock()
		})
	}
	return tier, dayKey, commitLocalFn, releaseFn, nil
}

// --- User-Scoped Conversations CRUD ---

func (s *CoachService) ListConversations(ctx context.Context, userID string) ([]CoachConversationDTO, error) {
	rows, err := s.pool.Query(ctx, `
		SELECT c.id, c.course_id, c.title, c.context_enabled, c.cefr_level, c.unit_id, c.lesson_id,
		       c.thinking_default, c.created_at_ms, c.updated_at_ms,
		       COALESCE((SELECT m.content FROM coach_messages m WHERE m.conversation_id = c.id ORDER BY m.created_at_ms DESC LIMIT 1), '')
		FROM coach_conversations c
		WHERE c.user_id = $1
		ORDER BY c.updated_at_ms DESC
		LIMIT 100
	`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	list := make([]CoachConversationDTO, 0)
	for rows.Next() {
		var c CoachConversationDTO
		if err := rows.Scan(
			&c.ID, &c.CourseID, &c.Title, &c.ContextEnabled, &c.CefrLevel, &c.UnitID, &c.LessonID,
			&c.ThinkingDefault, &c.CreatedAtMs, &c.UpdatedAtMs, &c.LastMessage,
		); err != nil {
			return nil, err
		}
		list = append(list, c)
	}
	return list, rows.Err()
}

func (s *CoachService) CreateConversation(ctx context.Context, userID string, in CreateConversationInput) (CoachConversationDTO, error) {
	nowMs := time.Now().UTC().UnixMilli()
	title := domain.ClampString(in.Title, 120)
	if title == "" {
		title = "گفتگوی جدید با مربی اُرا"
	}
	conv := CoachConversationDTO{
		ID:              "conv_" + domain.RandomHex(10),
		CourseID:        domain.ValidCourseID(in.CourseID),
		Title:           title,
		ContextEnabled:  in.ContextEnabled,
		CefrLevel:       domain.ClampString(in.CefrLevel, 16),
		UnitID:          domain.ClampString(in.UnitID, 2048),
		LessonID:        domain.ClampString(in.LessonID, 8192),
		ThinkingDefault: in.ThinkingDefault,
		CreatedAtMs:     nowMs,
		UpdatedAtMs:     nowMs,
	}
	_, err := s.pool.Exec(ctx, `
		INSERT INTO coach_conversations
			(id, user_id, course_id, title, context_enabled, cefr_level, unit_id, lesson_id, thinking_default, created_at_ms, updated_at_ms)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
	`, conv.ID, userID, conv.CourseID, conv.Title, conv.ContextEnabled, conv.CefrLevel, conv.UnitID, conv.LessonID, conv.ThinkingDefault, conv.CreatedAtMs, conv.UpdatedAtMs)
	if err != nil {
		return CoachConversationDTO{}, err
	}
	return conv, nil
}

func (s *CoachService) GetConversationWithMessages(ctx context.Context, userID, convID string) (CoachConversationDTO, []CoachMessageDTO, error) {
	var conv CoachConversationDTO
	err := s.pool.QueryRow(ctx, `
		SELECT id, course_id, title, context_enabled, cefr_level, unit_id, lesson_id, thinking_default, created_at_ms, updated_at_ms
		FROM coach_conversations
		WHERE id = $1 AND user_id = $2
	`, convID, userID).Scan(
		&conv.ID, &conv.CourseID, &conv.Title, &conv.ContextEnabled, &conv.CefrLevel, &conv.UnitID, &conv.LessonID,
		&conv.ThinkingDefault, &conv.CreatedAtMs, &conv.UpdatedAtMs,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return CoachConversationDTO{}, nil, NewAppError(ErrNotFound, "گفتگو یافت نشد")
		}
		return CoachConversationDTO{}, nil, err
	}

	rows, err := s.pool.Query(ctx, `
		SELECT id, conversation_id, role, content, thinking_content, thinking_enabled, model_used, provider_used, created_at_ms
		FROM coach_messages
		WHERE conversation_id = $1 AND user_id = $2
		ORDER BY created_at_ms ASC
		LIMIT 250
	`, convID, userID)
	if err != nil {
		return CoachConversationDTO{}, nil, err
	}
	defer rows.Close()

	msgs := make([]CoachMessageDTO, 0)
	for rows.Next() {
		var m CoachMessageDTO
		if err := rows.Scan(
			&m.ID, &m.ConversationID, &m.Role, &m.Content, &m.ThinkingContent,
			&m.ThinkingEnabled, &m.ModelUsed, &m.ProviderUsed, &m.CreatedAtMs,
		); err != nil {
			return CoachConversationDTO{}, nil, err
		}
		msgs = append(msgs, m)
	}
	return conv, msgs, rows.Err()
}

func (s *CoachService) UpdateConversation(ctx context.Context, userID, convID string, in UpdateConversationInput) (CoachConversationDTO, error) {
	conv, _, err := s.GetConversationWithMessages(ctx, userID, convID)
	if err != nil {
		return CoachConversationDTO{}, err
	}
	if in.Title != nil {
		if t := domain.ClampString(*in.Title, 120); t != "" {
			conv.Title = t
		}
	}
	if in.ContextEnabled != nil {
		conv.ContextEnabled = *in.ContextEnabled
	}
	if in.CefrLevel != nil {
		conv.CefrLevel = domain.ClampString(*in.CefrLevel, 16)
	}
	if in.UnitID != nil {
		conv.UnitID = domain.ClampString(*in.UnitID, 2048)
	}
	if in.LessonID != nil {
		conv.LessonID = domain.ClampString(*in.LessonID, 8192)
	}
	if in.ThinkingDefault != nil {
		conv.ThinkingDefault = *in.ThinkingDefault
	}
	conv.UpdatedAtMs = time.Now().UTC().UnixMilli()

	_, err = s.pool.Exec(ctx, `
		UPDATE coach_conversations
		SET title = $3, context_enabled = $4, cefr_level = $5, unit_id = $6, lesson_id = $7, thinking_default = $8, updated_at_ms = $9
		WHERE id = $1 AND user_id = $2
	`, convID, userID, conv.Title, conv.ContextEnabled, conv.CefrLevel, conv.UnitID, conv.LessonID, conv.ThinkingDefault, conv.UpdatedAtMs)
	if err != nil {
		return CoachConversationDTO{}, err
	}
	return conv, nil
}

func (s *CoachService) DeleteConversation(ctx context.Context, userID, convID string) error {
	tag, err := s.pool.Exec(ctx, `DELETE FROM coach_conversations WHERE id = $1 AND user_id = $2`, convID, userID)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return NewAppError(ErrNotFound, "گفتگو یافت نشد")
	}
	return nil
}

func normalizeThreeLineSummary(raw string, maxChars int) string {
	lines := strings.Split(strings.ReplaceAll(raw, "\r\n", "\n"), "\n")
	clean := make([]string, 0, 3)
	for _, line := range lines {
		t := strings.TrimSpace(line)
		if t == "" {
			continue
		}
		clean = append(clean, t)
		if len(clean) == 3 {
			break
		}
	}
	return domain.ClampString(strings.Join(clean, "\n"), maxChars)
}

func buildOraCoachSystemPrompt(targetLang, learnerSummary, curriculumContext string, tier SubscriptionTierConfig) string {
	lang := domain.ClampString(targetLang, 64)
	if lang == "" {
		lang = "انگلیسی (English)"
	}
	var sb strings.Builder
	// Immutable static prefix FIRST so Kaya / GLM prefix prompt caching hits across users
	sb.WriteString(staticOraSystemPrefix)
	sb.WriteString("\n\nTARGET LANGUAGE: ")
	sb.WriteString(lang)
	sb.WriteString("\n")

	if summary := normalizeThreeLineSummary(learnerSummary, tier.MaxSummaryChars); summary != "" {
		sb.WriteString("\nLEARNER SNAPSHOT (3-line memory):\n")
		sb.WriteString(summary)
		sb.WriteString("\n")
	}

	if ctxText := domain.ClampString(curriculumContext, tier.MaxCurriculumChars); ctxText != "" {
		sb.WriteString("\nACTIVE CURRICULUM FOCUS (user selected):\n")
		sb.WriteString(ctxText)
		sb.WriteString("\nStay strictly aligned with this language standard, topic, and unit progress.\n")
	}
	return sb.String()
}

var (
	coachMistakeTagRegex       = regexp.MustCompile(`(?i)\[\[\s*MISTAKE\s*:\s*([^\]]+?)\s*\]\]`)
	coachTruncatedMistakeRegex = regexp.MustCompile(`(?is)\[\[\s*MISTAKE\s*:.*$`)
	coachMistakeArrowRegex     = regexp.MustCompile(`^(.*?)(?:=>|->|→)(.*)$`)
	coachMultiBlankLineRegex   = regexp.MustCompile(`\n{3,}`)
)

func stripMistakeQuotes(raw string) string {
	return strings.TrimSpace(strings.Trim(strings.TrimSpace(raw), "\"'`«»"))
}

func extractCoachMistakes(raw string) (string, []CoachDetectedMistakeDTO) {
	if strings.TrimSpace(raw) == "" {
		return "", nil
	}

	matches := coachMistakeTagRegex.FindAllStringSubmatch(raw, -1)
	detected := make([]CoachDetectedMistakeDTO, 0, 2)
	seen := make(map[string]struct{}, 2)

	for _, m := range matches {
		if len(detected) >= 2 {
			break
		}
		if len(m) < 2 {
			continue
		}
		body := strings.TrimSpace(m[1])
		if body == "" {
			continue
		}
		pairPart := body
		tipPart := ""
		if idx := strings.Index(body, "|"); idx >= 0 {
			pairPart = strings.TrimSpace(body[:idx])
			tipPart = strings.TrimSpace(body[idx+1:])
		}
		arrow := coachMistakeArrowRegex.FindStringSubmatch(pairPart)
		if len(arrow) < 3 {
			continue
		}
		wrong := domain.ClampString(stripMistakeQuotes(arrow[1]), 120)
		correct := domain.ClampString(stripMistakeQuotes(arrow[2]), 120)
		tipFa := domain.ClampString(stripMistakeQuotes(tipPart), 160)
		if wrong == "" || correct == "" || strings.EqualFold(wrong, correct) {
			continue
		}
		key := strings.ToLower(wrong) + "=>" + strings.ToLower(correct)
		if _, exists := seen[key]; exists {
			continue
		}
		seen[key] = struct{}{}
		detected = append(detected, CoachDetectedMistakeDTO{
			Wrong:   wrong,
			Correct: correct,
			TipFa:   tipFa,
		})
	}

	clean := coachMistakeTagRegex.ReplaceAllString(raw, "")
	clean = coachTruncatedMistakeRegex.ReplaceAllString(clean, "")
	clean = coachMultiBlankLineRegex.ReplaceAllString(clean, "\n\n")
	clean = strings.TrimSpace(clean)
	return clean, detected
}

// SendMessage persists user + assistant messages for a saved conversation using Kaya AI
// with tiered subscription limits, separate Thinking quota, idempotency, and concurrency isolation.
func (s *CoachService) SendMessage(ctx context.Context, userID, convID string, in SendCoachMessageInput) (SendCoachMessageResult, error) {
	reqID := domain.ClampString(in.RequestID, 96)
	if reqID == "" {
		reqID = "req_" + domain.RandomHex(12)
	}
	if cached, ok := s.getCachedIdempotency(userID, reqID, time.Now().UTC()); ok && cached.persisted != nil {
		return *cached.persisted, nil
	}

	if s.kayaAPIKey == "" {
		return SendCoachMessageResult{}, NewAppError(ErrServiceUnavail, "سرویس مربی هوشمند موقتاً در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.")
	}

	conv, history, err := s.GetConversationWithMessages(ctx, userID, convID)
	if err != nil {
		return SendCoachMessageResult{}, err
	}

	tier, dayKey, commitLocal, release, err := s.acquireUserSlot(ctx, userID, reqID, in.ThinkingEnabled)
	if err != nil {
		return SendCoachMessageResult{}, err
	}
	defer release()

	text := strings.TrimSpace(in.Content)
	if utf8.RuneCountInString(text) > tier.MaxInputChars {
		return SendCoachMessageResult{}, NewAppError(ErrInvalidInput, "حداکثر طول پیام ۱۰۰۰ نویسه است.")
	}
	if text == "" {
		return SendCoachMessageResult{}, NewAppError(ErrInvalidInput, "متن پیام نمی‌تواند خالی باشد")
	}

	targetLang := domain.ClampString(in.TargetLanguage, 64)
	if targetLang == "" {
		targetLang = conv.CourseID
	}
	curriculumCtx := ""
	if conv.ContextEnabled {
		curriculumCtx = in.ContextPrompt
	}
	sysPrompt := buildOraCoachSystemPrompt(targetLang, in.LearnerSummary, curriculumCtx, tier)

	rawTurns := make([]ManagedHistoryTurn, 0, len(history))
	for _, h := range history {
		rawTurns = append(rawTurns, ManagedHistoryTurn{Role: h.Role, Content: h.Content})
	}
	fixedTokens := estimateTokens(sysPrompt) + estimateTokens(text)
	historyBudget := tier.MaxInputTokens - fixedTokens
	if historyBudget < 240 {
		historyBudget = 240
	}
	turns := trimHistoryDualBudget(rawTurns, tier.MaxContextMessages, historyBudget)
	turns = append(turns, ManagedHistoryTurn{Role: "user", Content: text})

	selectedModel := s.kayaModel
	if in.ThinkingEnabled {
		selectedModel = s.kayaThinkingModel
	}

	rawReplyText, thinkingText, usage, callErr := s.callKayaChat(ctx, reqID, selectedModel, sysPrompt, turns, in.ThinkingEnabled, tier)
	if callErr != nil {
		return SendCoachMessageResult{}, callErr
	}
	if !in.ThinkingEnabled {
		thinkingText = ""
	}
	replyText, detectedMistakes := extractCoachMistakes(rawReplyText)
	if replyText == "" {
		return SendCoachMessageResult{}, NewAppError(ErrServiceUnavail, "پاسخ خالی از مربی هوشمند دریافت شد؛ لطفاً دوباره تلاش کن.")
	}
	if usage.TotalTokens <= 0 {
		usage.TotalTokens = estimateTokens(sysPrompt) + estimateTokens(text) + estimateTokens(rawReplyText)
	}

	nowMs := time.Now().UTC().UnixMilli()
	userMsg := CoachMessageDTO{
		ID:              "msg_" + domain.RandomHex(10),
		ConversationID:  convID,
		Role:            "user",
		Content:         text,
		ThinkingEnabled: in.ThinkingEnabled,
		CreatedAtMs:     nowMs,
	}
	replyMs := nowMs + 1
	assistantMsg := CoachMessageDTO{
		ID:              "msg_" + domain.RandomHex(10),
		ConversationID:  convID,
		Role:            "assistant",
		Content:         replyText,
		ThinkingContent: thinkingText,
		ThinkingEnabled: in.ThinkingEnabled,
		ModelUsed:       selectedModel,
		ProviderUsed:    ProviderKayaManaged,
		CreatedAtMs:     replyMs,
	}

	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return SendCoachMessageResult{}, err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	_, err = tx.Exec(ctx, `
		INSERT INTO coach_messages (id, conversation_id, user_id, role, content, thinking_content, thinking_enabled, model_used, provider_used, created_at_ms)
		VALUES ($1, $2, $3, 'user', $4, '', $5, '', '', $6),
		       ($7, $2, $3, 'assistant', $8, $9, $5, $10, $11, $12)
	`, userMsg.ID, convID, userID, userMsg.Content, in.ThinkingEnabled, userMsg.CreatedAtMs,
		assistantMsg.ID, assistantMsg.Content, assistantMsg.ThinkingContent, assistantMsg.ModelUsed, assistantMsg.ProviderUsed, assistantMsg.CreatedAtMs)
	if err != nil {
		return SendCoachMessageResult{}, err
	}

	newTitle := conv.Title
	if len(history) == 0 && (conv.Title == "" || conv.Title == "گفتگوی جدید با مربی اُرا" || conv.Title == "گفتگوی جدید با مربی پاندا") {
		newTitle = domain.ClampString(text, 48)
	}
	_, err = tx.Exec(ctx, `
		UPDATE coach_conversations SET title = $3, updated_at_ms = $4 WHERE id = $1 AND user_id = $2
	`, convID, userID, newTitle, replyMs)
	if err != nil {
		return SendCoachMessageResult{}, err
	}
	if err := s.recordUsageEvent(ctx, tx, userID, reqID, dayKey, tier.Tier, in.ThinkingEnabled, selectedModel, usage, replyMs); err != nil {
		return SendCoachMessageResult{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return SendCoachMessageResult{}, err
	}

	commitLocal(usage.TotalTokens)

	quota, _ := s.GetQuota(ctx, userID)
	result := SendCoachMessageResult{
		RequestID:        reqID,
		UserMessage:      userMsg,
		AssistantMessage: assistantMsg,
		DetectedMistakes: detectedMistakes,
		Usage:            usage,
		Quota:            quota,
	}
	if in.RequestID != "" {
		resCopy := result
		s.saveIdempotency(userID, reqID, idempotencyEntry{persisted: &resCopy})
	}
	return result, nil
}

// SendManagedChat handles stateless / client-synced conversations with identical tiered guardrails & idempotency.
func (s *CoachService) SendManagedChat(ctx context.Context, userID string, in ManagedChatInput) (ManagedChatResult, error) {
	reqID := domain.ClampString(in.RequestID, 96)
	if reqID == "" {
		reqID = "req_" + domain.RandomHex(12)
	}
	if cached, ok := s.getCachedIdempotency(userID, reqID, time.Now().UTC()); ok && cached.managed != nil {
		return *cached.managed, nil
	}

	if s.kayaAPIKey == "" {
		return ManagedChatResult{}, NewAppError(ErrServiceUnavail, "سرویس مربی هوشمند موقتاً در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.")
	}

	tier, dayKey, commitLocal, release, err := s.acquireUserSlot(ctx, userID, reqID, in.ThinkingEnabled)
	if err != nil {
		return ManagedChatResult{}, err
	}
	defer release()

	text := strings.TrimSpace(in.Message)
	if utf8.RuneCountInString(text) > tier.MaxInputChars {
		return ManagedChatResult{}, NewAppError(ErrInvalidInput, "حداکثر طول پیام ۱۰۰۰ نویسه است.")
	}
	if text == "" {
		return ManagedChatResult{}, NewAppError(ErrInvalidInput, "متن پیام نمی‌تواند خالی باشد")
	}

	sysPrompt := buildOraCoachSystemPrompt(in.TargetLanguage, in.LearnerSummary, in.ContextPrompt, tier)

	fixedTokens := estimateTokens(sysPrompt) + estimateTokens(text)
	historyBudget := tier.MaxInputTokens - fixedTokens
	if historyBudget < 240 {
		historyBudget = 240
	}
	turns := trimHistoryDualBudget(in.History, tier.MaxContextMessages, historyBudget)
	turns = append(turns, ManagedHistoryTurn{Role: "user", Content: text})

	selectedModel := s.kayaModel
	if in.ThinkingEnabled {
		selectedModel = s.kayaThinkingModel
	}

	rawReplyText, thinkingText, usage, callErr := s.callKayaChat(ctx, reqID, selectedModel, sysPrompt, turns, in.ThinkingEnabled, tier)
	if callErr != nil {
		return ManagedChatResult{}, callErr
	}
	if !in.ThinkingEnabled {
		thinkingText = ""
	}
	replyText, detectedMistakes := extractCoachMistakes(rawReplyText)
	if replyText == "" {
		return ManagedChatResult{}, NewAppError(ErrServiceUnavail, "پاسخ خالی از مربی هوشمند دریافت شد؛ لطفاً دوباره تلاش کن.")
	}
	if usage.TotalTokens <= 0 {
		usage.TotalTokens = estimateTokens(sysPrompt) + estimateTokens(text) + estimateTokens(rawReplyText)
	}

	nowMs := time.Now().UTC().UnixMilli()
	if err := s.recordUsageEvent(ctx, nil, userID, reqID, dayKey, tier.Tier, in.ThinkingEnabled, selectedModel, usage, nowMs); err != nil {
		return ManagedChatResult{}, err
	}
	commitLocal(usage.TotalTokens)

	quota, _ := s.GetQuota(ctx, userID)
	result := ManagedChatResult{
		RequestID:        reqID,
		Reply:            replyText,
		DetectedMistakes: detectedMistakes,
		ThinkingContent:  thinkingText,
		ThinkingUsed:     in.ThinkingEnabled,
		ModelUsed:        selectedModel,
		ProviderUsed:     ProviderKayaManaged,
		Usage:            usage,
		Quota:            quota,
	}
	if in.RequestID != "" {
		resCopy := result
		s.saveIdempotency(userID, reqID, idempotencyEntry{managed: &resCopy})
	}
	return result, nil
}

func splitThinkTags(raw string) (answer string, thought string) {
	lower := strings.ToLower(raw)
	start := strings.Index(lower, "<think>")
	end := strings.Index(lower, "</think>")
	if start >= 0 && end > start {
		thought = strings.TrimSpace(raw[start+7 : end])
		cleaned := strings.TrimSpace(raw[:start] + raw[end+8:])
		if cleaned != "" {
			return cleaned, thought
		}
	}
	return strings.TrimSpace(raw), ""
}

func (s *CoachService) callKayaChat(
	ctx context.Context,
	requestID, model, systemPrompt string,
	turns []ManagedHistoryTurn,
	thinkingEnabled bool,
	tier SubscriptionTierConfig,
) (string, string, CoachUsageDTO, error) {
	// Acquire global upstream concurrency semaphore with request context cancellation support
	select {
	case s.upstreamSem <- struct{}{}:
		defer func() { <-s.upstreamSem }()
	case <-ctx.Done():
		return "", "", CoachUsageDTO{}, NewAppError(ErrServiceUnavail, "درخواست لغو شد یا زمان انتظار به پایان رسید")
	}

	msgs := make([]map[string]any, 0, len(turns)+1)
	msgs = append(msgs, map[string]any{
		"role":    "system",
		"content": systemPrompt,
	})
	for _, t := range turns {
		msgs = append(msgs, map[string]any{
			"role":    t.Role,
			"content": t.Content,
		})
	}

	maxTokens := tier.MaxTokensStandard
	if thinkingEnabled {
		maxTokens = tier.MaxTokensThinking
	}
	payload := map[string]any{
		"model":       model,
		"messages":    msgs,
		"temperature": 0.65,
		"max_tokens":  maxTokens,
	}
	if thinkingEnabled {
		// Kaya AI rejects combining `effort` and `max_tokens`; send only `max_tokens` to cap thinking budget cleanly.
		payload["reasoning"] = map[string]any{
			"max_tokens": tier.ThinkingBudgetTokens,
		}
	} else {
		// Verified on Kaya AI (`z-ai/glm-5.3-flash`): `effort: "minimal"` returns HTTP 200 with 0 reasoning_tokens.
		payload["reasoning"] = map[string]any{
			"effort": "minimal",
		}
	}

	rawBody, _ := json.Marshal(payload)
	endpoint := s.kayaBaseURL + "/chat/completions"
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(rawBody))
	if err != nil {
		return "", "", CoachUsageDTO{}, err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+s.kayaAPIKey)
	if requestID != "" {
		req.Header.Set("X-Request-Id", requestID)
	}

	resp, err := s.httpClient.Do(req)
	if err != nil {
		return "", "", CoachUsageDTO{}, NewAppError(ErrServiceUnavail, "اتصال به سرویس هوش مصنوعی برقرار نشد")
	}
	defer resp.Body.Close()
	bodyBytes, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if resp.StatusCode == http.StatusTooManyRequests {
			return "", "", CoachUsageDTO{}, NewAppError(ErrServiceUnavail, "سرور هوش مصنوعی لحظه‌ای شلوغ است؛ چند ثانیه بعد دوباره تلاش کن.")
		}
		return "", "", CoachUsageDTO{}, NewAppError(ErrServiceUnavail, fmt.Sprintf("خطای سرویس هوش مصنوعی (کد %d)", resp.StatusCode))
	}

	var parsed struct {
		Choices []struct {
			Message struct {
				Content          string `json:"content"`
				Reasoning        string `json:"reasoning"`
				ReasoningContent string `json:"reasoning_content"`
			} `json:"message"`
		} `json:"choices"`
		Usage struct {
			PromptTokens        int `json:"prompt_tokens"`
			CompletionTokens    int `json:"completion_tokens"`
			TotalTokens         int `json:"total_tokens"`
			PromptTokensDetails struct {
				CachedTokens int `json:"cached_tokens"`
			} `json:"prompt_tokens_details"`
		} `json:"usage"`
	}
	if err := json.Unmarshal(bodyBytes, &parsed); err != nil || len(parsed.Choices) == 0 {
		return "", "", CoachUsageDTO{}, NewAppError(ErrServiceUnavail, "پاسخ خالی از مدل دریافت شد")
	}

	usage := CoachUsageDTO{
		PromptTokens:     parsed.Usage.PromptTokens,
		CompletionTokens: parsed.Usage.CompletionTokens,
		TotalTokens:      parsed.Usage.TotalTokens,
		CachedTokens:     parsed.Usage.PromptTokensDetails.CachedTokens,
	}
	if usage.TotalTokens <= 0 {
		usage.TotalTokens = usage.PromptTokens + usage.CompletionTokens
	}

	msg := parsed.Choices[0].Message
	thought := strings.TrimSpace(msg.ReasoningContent)
	if thought == "" {
		thought = strings.TrimSpace(msg.Reasoning)
	}
	content := strings.TrimSpace(msg.Content)
	if thought == "" {
		content, thought = splitThinkTags(content)
	}
	if content == "" {
		return "", "", usage, NewAppError(ErrServiceUnavail, "پاسخ خالی از مربی هوشمند دریافت شد")
	}
	return content, thought, usage, nil
}
