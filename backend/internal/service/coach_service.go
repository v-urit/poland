package service

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"sort"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/domain"
)

// Supported BYOK AI provider IDs (allowlisted to prevent SSRF)
const (
	ProviderPolandDefault  = "poland_default"
	ProviderGoogleAIStudio = "google_ai_studio"
	ProviderOpenRouter     = "openrouter"
	ProviderOpenCode       = "opencode"
	ProviderClaude         = "claude"
	ProviderOpenAI         = "openai"
)

type ModelUnavailableError struct {
	Provider string
	Model    string
	Message  string
}

func (e *ModelUnavailableError) Error() string { return e.Message }

type CoachModelInfo struct {
	ID          string `json:"id"`
	DisplayName string `json:"displayName"`
	Unavailable bool   `json:"unavailable,omitempty"`
}

// Stored in PostgreSQL JSONB (API keys are AES-256-GCM encrypted at rest)
type storedProviderConfig struct {
	EncryptedKey      string           `json:"encryptedKey,omitempty"`
	KeyHint           string           `json:"keyHint,omitempty"`
	SelectedModel     string           `json:"selectedModel,omitempty"`
	AvailableModels   []CoachModelInfo `json:"availableModels,omitempty"`
	UnavailableModels []string         `json:"unavailableModels,omitempty"`
	LastAnalyzedAtMs  int64            `json:"lastAnalyzedAtMs,omitempty"`
}

// Public settings returned to the authenticated owner only (raw API keys are NEVER returned)
type CoachProviderPublicConfig struct {
	Provider          string           `json:"provider"`
	HasAPIKey         bool             `json:"hasApiKey"`
	KeyHint           string           `json:"keyHint,omitempty"`
	SelectedModel     string           `json:"selectedModel"`
	AvailableModels   []CoachModelInfo `json:"availableModels"`
	UnavailableModels []string         `json:"unavailableModels"`
	LastAnalyzedAtMs  int64            `json:"lastAnalyzedAtMs"`
}

type CoachUserSettingsDTO struct {
	ActiveProvider string                               `json:"activeProvider"`
	Providers      map[string]CoachProviderPublicConfig `json:"providers"`
}

type UpdateCoachSettingsInput struct {
	ActiveProvider string `json:"activeProvider"`
	Provider       string `json:"provider"`
	APIKey         string `json:"apiKey"`
	ClearAPIKey    bool   `json:"clearApiKey"`
	SelectedModel  string `json:"selectedModel"`
}

type AnalyzeProviderInput struct {
	Provider string `json:"provider"`
	APIKey   string `json:"apiKey"` // Optional: uses saved key if empty
}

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
	Content         string `json:"content"`
	ThinkingEnabled bool   `json:"thinkingEnabled"`
	TargetLanguage  string `json:"targetLanguage"`
	ContextPrompt   string `json:"contextPrompt"` // Sent only when user enables & selects curriculum sidebar context
}

type SendCoachMessageResult struct {
	UserMessage      CoachMessageDTO `json:"userMessage"`
	AssistantMessage CoachMessageDTO `json:"assistantMessage"`
}

type CoachService struct {
	pool          *pgxpool.Pool
	httpClient    *http.Client
	encKey        [32]byte
	defaultAPIKey string
	defaultModel  string
}

func NewCoachService(pool *pgxpool.Pool, secretMaterial, defaultGeminiKey, defaultGeminiModel string, client *http.Client) *CoachService {
	if client == nil {
		client = &http.Client{Timeout: 60 * time.Second}
	}
	if strings.TrimSpace(defaultGeminiModel) == "" {
		defaultGeminiModel = "gemini-2.5-flash"
	}
	return &CoachService{
		pool:          pool,
		httpClient:    client,
		encKey:        sha256.Sum256([]byte("poland-coach-byok-v1:" + secretMaterial)),
		defaultAPIKey: strings.TrimSpace(defaultGeminiKey),
		defaultModel:  strings.TrimSpace(defaultGeminiModel),
	}
}

func isValidProvider(p string) bool {
	switch p {
	case ProviderPolandDefault, ProviderGoogleAIStudio, ProviderOpenRouter, ProviderOpenCode, ProviderClaude, ProviderOpenAI:
		return true
	default:
		return false
	}
}

func (s *CoachService) encryptSecret(plaintext string) (string, error) {
	if plaintext == "" {
		return "", nil
	}
	block, err := aes.NewCipher(s.encKey[:])
	if err != nil {
		return "", err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return "", err
	}
	nonce := make([]byte, gcm.NonceSize())
	if _, err := io.ReadFull(rand.Reader, nonce); err != nil {
		return "", err
	}
	sealed := gcm.Seal(nonce, nonce, []byte(plaintext), nil)
	return base64.StdEncoding.EncodeToString(sealed), nil
}

func (s *CoachService) decryptSecret(encoded string) (string, error) {
	if strings.TrimSpace(encoded) == "" {
		return "", nil
	}
	raw, err := base64.StdEncoding.DecodeString(encoded)
	if err != nil {
		return "", err
	}
	block, err := aes.NewCipher(s.encKey[:])
	if err != nil {
		return "", err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return "", err
	}
	ns := gcm.NonceSize()
	if len(raw) < ns {
		return "", errors.New("invalid ciphertext")
	}
	plain, err := gcm.Open(nil, raw[:ns], raw[ns:], nil)
	if err != nil {
		return "", err
	}
	return string(plain), nil
}

func maskKeyHint(key string) string {
	k := strings.TrimSpace(key)
	if len(k) <= 8 {
		return "••••"
	}
	return k[:4] + "••••" + k[len(k)-4:]
}

func (s *CoachService) loadRawSettings(ctx context.Context, userID string) (string, map[string]storedProviderConfig, error) {
	var active string
	var rawJSON []byte
	err := s.pool.QueryRow(ctx,
		`SELECT active_provider, providers_json FROM coach_user_settings WHERE user_id = $1`,
		userID,
	).Scan(&active, &rawJSON)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return ProviderPolandDefault, make(map[string]storedProviderConfig), nil
		}
		return "", nil, err
	}
	if !isValidProvider(active) {
		active = ProviderPolandDefault
	}
	providers := make(map[string]storedProviderConfig)
	if len(rawJSON) > 0 {
		_ = json.Unmarshal(rawJSON, &providers)
	}
	return active, providers, nil
}

func (s *CoachService) saveRawSettings(ctx context.Context, userID, active string, providers map[string]storedProviderConfig) error {
	if !isValidProvider(active) {
		active = ProviderPolandDefault
	}
	raw, err := json.Marshal(providers)
	if err != nil {
		return err
	}
	_, err = s.pool.Exec(ctx, `
		INSERT INTO coach_user_settings (user_id, active_provider, providers_json, updated_at)
		VALUES ($1, $2, $3::jsonb, NOW())
		ON CONFLICT (user_id) DO UPDATE SET
			active_provider = EXCLUDED.active_provider,
			providers_json = EXCLUDED.providers_json,
			updated_at = NOW()
	`, userID, active, string(raw))
	return err
}

func toPublicSettings(active string, providers map[string]storedProviderConfig) CoachUserSettingsDTO {
	out := CoachUserSettingsDTO{
		ActiveProvider: active,
		Providers:      make(map[string]CoachProviderPublicConfig),
	}
	allProviders := []string{
		ProviderPolandDefault,
		ProviderGoogleAIStudio,
		ProviderOpenRouter,
		ProviderOpenCode,
		ProviderClaude,
		ProviderOpenAI,
	}
	for _, pid := range allProviders {
		cfg := providers[pid]
		unavailSet := make(map[string]bool, len(cfg.UnavailableModels))
		for _, m := range cfg.UnavailableModels {
			unavailSet[m] = true
		}
		models := make([]CoachModelInfo, 0, len(cfg.AvailableModels))
		for _, m := range cfg.AvailableModels {
			m.Unavailable = unavailSet[m.ID]
			models = append(models, m)
		}
		unavailList := cfg.UnavailableModels
		if unavailList == nil {
			unavailList = []string{}
		}
		out.Providers[pid] = CoachProviderPublicConfig{
			Provider:          pid,
			HasAPIKey:         cfg.EncryptedKey != "",
			KeyHint:           cfg.KeyHint,
			SelectedModel:     cfg.SelectedModel,
			AvailableModels:   models,
			UnavailableModels: unavailList,
			LastAnalyzedAtMs:  cfg.LastAnalyzedAtMs,
		}
	}
	return out
}

func (s *CoachService) GetSettings(ctx context.Context, userID string) (CoachUserSettingsDTO, error) {
	active, providers, err := s.loadRawSettings(ctx, userID)
	if err != nil {
		return CoachUserSettingsDTO{}, err
	}
	return toPublicSettings(active, providers), nil
}

func (s *CoachService) UpdateSettings(ctx context.Context, userID string, in UpdateCoachSettingsInput) (CoachUserSettingsDTO, error) {
	active, providers, err := s.loadRawSettings(ctx, userID)
	if err != nil {
		return CoachUserSettingsDTO{}, err
	}
	if in.ActiveProvider != "" {
		if !isValidProvider(in.ActiveProvider) {
			return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "سرویس‌دهنده هوش مصنوعی نامعتبر است")
		}
		active = in.ActiveProvider
	}
	if in.Provider != "" {
		if !isValidProvider(in.Provider) {
			return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "سرویس‌دهنده هوش مصنوعی نامعتبر است")
		}
		cfg := providers[in.Provider]
		if in.ClearAPIKey {
			cfg.EncryptedKey = ""
			cfg.KeyHint = ""
			cfg.AvailableModels = nil
			cfg.UnavailableModels = nil
			cfg.SelectedModel = ""
			cfg.LastAnalyzedAtMs = 0
		} else if trimmedKey := strings.TrimSpace(in.APIKey); trimmedKey != "" {
			if len(trimmedKey) > 512 {
				return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "کلید API بیش از حد طولانی است")
			}
			enc, err := s.encryptSecret(trimmedKey)
			if err != nil {
				return CoachUserSettingsDTO{}, err
			}
			cfg.EncryptedKey = enc
			cfg.KeyHint = maskKeyHint(trimmedKey)
			cfg.UnavailableModels = nil
		}
		if sel := strings.TrimSpace(in.SelectedModel); sel != "" {
			cfg.SelectedModel = domain.ClampString(sel, 160)
		}
		providers[in.Provider] = cfg
	}
	if err := s.saveRawSettings(ctx, userID, active, providers); err != nil {
		return CoachUserSettingsDTO{}, err
	}
	return toPublicSettings(active, providers), nil
}

// AnalyzeProviderModels performs a ONE-TIME discovery against the provider's /models endpoint,
// saves the encrypted key & discovered models, and clears stale unavailability flags.
func (s *CoachService) AnalyzeProviderModels(ctx context.Context, userID string, in AnalyzeProviderInput) (CoachUserSettingsDTO, error) {
	if !isValidProvider(in.Provider) || in.Provider == ProviderPolandDefault {
		return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "لطفاً یکی از سرویس‌دهنده‌های API مستقل را انتخاب کنید")
	}
	active, providers, err := s.loadRawSettings(ctx, userID)
	if err != nil {
		return CoachUserSettingsDTO{}, err
	}
	cfg := providers[in.Provider]

	apiKey := strings.TrimSpace(in.APIKey)
	if apiKey != "" {
		if len(apiKey) > 512 {
			return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "کلید API نامعتبر است")
		}
		enc, err := s.encryptSecret(apiKey)
		if err != nil {
			return CoachUserSettingsDTO{}, err
		}
		cfg.EncryptedKey = enc
		cfg.KeyHint = maskKeyHint(apiKey)
	} else {
		if cfg.EncryptedKey == "" {
			return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "ابتدا کلید API خود را وارد کنید")
		}
		apiKey, err = s.decryptSecret(cfg.EncryptedKey)
		if err != nil || apiKey == "" {
			return CoachUserSettingsDTO{}, NewAppError(ErrInvalidInput, "کلید API ذخیره‌شده قابل خواندن نیست؛ لطفاً دوباره وارد کنید")
		}
	}

	models, err := s.discoverModels(ctx, in.Provider, apiKey)
	if err != nil {
		return CoachUserSettingsDTO{}, err
	}
	cfg.AvailableModels = models
	cfg.UnavailableModels = []string{}
	cfg.LastAnalyzedAtMs = time.Now().UTC().UnixMilli()

	// Ensure selectedModel is valid inside discovered models
	selectedStillPresent := false
	for _, m := range models {
		if m.ID == cfg.SelectedModel {
			selectedStillPresent = true
			break
		}
	}
	if !selectedStillPresent && len(models) > 0 {
		cfg.SelectedModel = models[0].ID
	}

	providers[in.Provider] = cfg
	active = in.Provider
	if err := s.saveRawSettings(ctx, userID, active, providers); err != nil {
		return CoachUserSettingsDTO{}, err
	}
	return toPublicSettings(active, providers), nil
}

func (s *CoachService) discoverModels(ctx context.Context, provider, apiKey string) ([]CoachModelInfo, error) {
	switch provider {
	case ProviderGoogleAIStudio:
		reqURL := "https://generativelanguage.googleapis.com/v1beta/models?pageSize=100&key=" + url.QueryEscape(apiKey)
		req, err := http.NewRequestWithContext(ctx, http.MethodGet, reqURL, nil)
		if err != nil {
			return nil, err
		}
		resp, err := s.httpClient.Do(req)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "اتصال به Google AI Studio برقرار نشد")
		}
		defer resp.Body.Close()
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
		if resp.StatusCode == http.StatusUnauthorized || resp.StatusCode == http.StatusForbidden || resp.StatusCode == http.StatusBadRequest {
			return nil, NewAppError(ErrInvalidInput, "کلید Google AI Studio نامعتبر است یا دسترسی ندارد")
		}
		if resp.StatusCode < 200 || resp.StatusCode >= 300 {
			return nil, NewAppError(ErrServiceUnavail, "خطا در دریافت فهرست مدل‌های Google AI Studio")
		}
		var parsed struct {
			Models []struct {
				Name                       string   `json:"name"`
				DisplayName                string   `json:"displayName"`
				SupportedGenerationMethods []string `json:"supportedGenerationMethods"`
			} `json:"models"`
		}
		if err := json.Unmarshal(body, &parsed); err != nil {
			return nil, NewAppError(ErrServiceUnavail, "پاسخ نامعتبر از Google AI Studio")
		}
		var out []CoachModelInfo
		for _, m := range parsed.Models {
			supportsGen := false
			for _, method := range m.SupportedGenerationMethods {
				if method == "generateContent" {
					supportsGen = true
					break
				}
			}
			if !supportsGen {
				continue
			}
			id := strings.TrimPrefix(m.Name, "models/")
			lower := strings.ToLower(id)
			if strings.Contains(lower, "embedding") || strings.Contains(lower, "aqa") || strings.Contains(lower, "imagen") || strings.Contains(lower, "tts") || strings.Contains(lower, "veo") {
				continue
			}
			label := strings.TrimSpace(m.DisplayName)
			if label == "" {
				label = id
			}
			out = append(out, CoachModelInfo{ID: id, DisplayName: label})
		}
		sort.Slice(out, func(i, j int) bool { return out[i].ID > out[j].ID })
		if len(out) == 0 {
			return nil, NewAppError(ErrNotFound, "هیچ مدل متنی در دسترس برای این کلید Google AI Studio یافت نشد")
		}
		return out, nil

	case ProviderOpenRouter:
		// Validate key first so unauthorized keys fail immediately
		authReq, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://openrouter.ai/api/v1/auth/key", nil)
		authReq.Header.Set("Authorization", "Bearer "+apiKey)
		authResp, err := s.httpClient.Do(authReq)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "اتصال به OpenRouter برقرار نشد")
		}
		authResp.Body.Close()
		if authResp.StatusCode == http.StatusUnauthorized || authResp.StatusCode == http.StatusForbidden {
			return nil, NewAppError(ErrInvalidInput, "کلید API سرویس OpenRouter نامعتبر است")
		}
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://openrouter.ai/api/v1/models", nil)
		req.Header.Set("Authorization", "Bearer "+apiKey)
		resp, err := s.httpClient.Do(req)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "خطا در دریافت مدل‌های OpenRouter")
		}
		defer resp.Body.Close()
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 4*1024*1024))
		var parsed struct {
			Data []struct {
				ID   string `json:"id"`
				Name string `json:"name"`
			} `json:"data"`
		}
		if err := json.Unmarshal(body, &parsed); err != nil {
			return nil, NewAppError(ErrServiceUnavail, "پاسخ نامعتبر از OpenRouter")
		}
		var out []CoachModelInfo
		for _, m := range parsed.Data {
			if m.ID == "" {
				continue
			}
			label := strings.TrimSpace(m.Name)
			if label == "" {
				label = m.ID
			}
			out = append(out, CoachModelInfo{ID: m.ID, DisplayName: label})
			if len(out) >= 120 {
				break
			}
		}
		return out, nil

	case ProviderOpenCode:
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://opencode.ai/zen/v1/models", nil)
		req.Header.Set("Authorization", "Bearer "+apiKey)
		resp, err := s.httpClient.Do(req)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "اتصال به OpenCode برقرار نشد")
		}
		defer resp.Body.Close()
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
		if resp.StatusCode == http.StatusUnauthorized || resp.StatusCode == http.StatusForbidden {
			return nil, NewAppError(ErrInvalidInput, "کلید API سرویس OpenCode نامعتبر است")
		}
		if resp.StatusCode < 200 || resp.StatusCode >= 300 {
			return nil, NewAppError(ErrServiceUnavail, "خطا در دریافت مدل‌های OpenCode")
		}
		var parsed struct {
			Data []struct {
				ID string `json:"id"`
			} `json:"data"`
		}
		if err := json.Unmarshal(body, &parsed); err != nil {
			return nil, NewAppError(ErrServiceUnavail, "پاسخ نامعتبر از OpenCode")
		}
		var out []CoachModelInfo
		for _, m := range parsed.Data {
			if strings.TrimSpace(m.ID) != "" {
				out = append(out, CoachModelInfo{ID: m.ID, DisplayName: m.ID})
			}
		}
		if len(out) == 0 {
			return nil, NewAppError(ErrNotFound, "مدلی برای این کلید OpenCode یافت نشد")
		}
		return out, nil

	case ProviderClaude:
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://api.anthropic.com/v1/models", nil)
		req.Header.Set("x-api-key", apiKey)
		req.Header.Set("anthropic-version", "2023-06-01")
		resp, err := s.httpClient.Do(req)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "اتصال به Anthropic Claude برقرار نشد")
		}
		defer resp.Body.Close()
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
		if resp.StatusCode == http.StatusUnauthorized || resp.StatusCode == http.StatusForbidden {
			return nil, NewAppError(ErrInvalidInput, "کلید API کلاد (Anthropic) نامعتبر است")
		}
		if resp.StatusCode < 200 || resp.StatusCode >= 300 {
			return nil, NewAppError(ErrServiceUnavail, "خطا در دریافت مدل‌های کلاد")
		}
		var parsed struct {
			Data []struct {
				ID          string `json:"id"`
				DisplayName string `json:"display_name"`
			} `json:"data"`
		}
		if err := json.Unmarshal(body, &parsed); err != nil {
			return nil, NewAppError(ErrServiceUnavail, "پاسخ نامعتبر از Anthropic")
		}
		var out []CoachModelInfo
		for _, m := range parsed.Data {
			if m.ID == "" {
				continue
			}
			label := strings.TrimSpace(m.DisplayName)
			if label == "" {
				label = m.ID
			}
			out = append(out, CoachModelInfo{ID: m.ID, DisplayName: label})
		}
		return out, nil

	case ProviderOpenAI:
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://api.openai.com/v1/models", nil)
		req.Header.Set("Authorization", "Bearer "+apiKey)
		resp, err := s.httpClient.Do(req)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "اتصال به OpenAI برقرار نشد")
		}
		defer resp.Body.Close()
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
		if resp.StatusCode == http.StatusUnauthorized || resp.StatusCode == http.StatusForbidden {
			return nil, NewAppError(ErrInvalidInput, "کلید API سرویس OpenAI نامعتبر است")
		}
		if resp.StatusCode < 200 || resp.StatusCode >= 300 {
			return nil, NewAppError(ErrServiceUnavail, "خطا در دریافت مدل‌های OpenAI")
		}
		var parsed struct {
			Data []struct {
				ID string `json:"id"`
			} `json:"data"`
		}
		if err := json.Unmarshal(body, &parsed); err != nil {
			return nil, NewAppError(ErrServiceUnavail, "پاسخ نامعتبر از OpenAI")
		}
		var out []CoachModelInfo
		for _, m := range parsed.Data {
			lower := strings.ToLower(m.ID)
			if !(strings.HasPrefix(lower, "gpt-") || strings.HasPrefix(lower, "o1") || strings.HasPrefix(lower, "o3") || strings.HasPrefix(lower, "o4") || strings.HasPrefix(lower, "chatgpt")) {
				continue
			}
			if strings.Contains(lower, "audio") || strings.Contains(lower, "realtime") || strings.Contains(lower, "transcribe") || strings.Contains(lower, "tts") || strings.Contains(lower, "image") || strings.Contains(lower, "embedding") {
				continue
			}
			out = append(out, CoachModelInfo{ID: m.ID, DisplayName: m.ID})
		}
		sort.Slice(out, func(i, j int) bool { return out[i].ID > out[j].ID })
		if len(out) == 0 {
			return nil, NewAppError(ErrNotFound, "هیچ مدل متنی در دسترس برای این کلید OpenAI یافت نشد")
		}
		return out, nil
	}
	return nil, NewAppError(ErrInvalidInput, "سرویس‌دهنده پشتیبانی نمی‌شود")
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
		title = "گفتگوی جدید با مربی پاندا"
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

// SendMessage persists the user's message, calls the user's selected provider/model directly
// (WITHOUT re-checking /models beforehand!), handles per-message thinking, marks a model unavailable
// ONLY if the upstream API returns a model-unavailability error, and persists the assistant reply.
func (s *CoachService) SendMessage(ctx context.Context, userID, convID string, in SendCoachMessageInput) (SendCoachMessageResult, error) {
	text := domain.ClampString(in.Content, 4000)
	if text == "" {
		return SendCoachMessageResult{}, NewAppError(ErrInvalidInput, "متن پیام نمی‌تواند خالی باشد")
	}

	conv, history, err := s.GetConversationWithMessages(ctx, userID, convID)
	if err != nil {
		return SendCoachMessageResult{}, err
	}

	activeProvider, providers, err := s.loadRawSettings(ctx, userID)
	if err != nil {
		return SendCoachMessageResult{}, err
	}

	provider := activeProvider
	var apiKey, modelID string
	if provider == ProviderPolandDefault {
		if s.defaultAPIKey == "" {
			return SendCoachMessageResult{}, NewAppError(ErrServiceUnavail, "سرویس پیش‌فرض سرور تنظیم نشده است. می‌توانید در تنظیمات مربی کلید API شخصی خود را متصل کنید.")
		}
		apiKey = s.defaultAPIKey
		modelID = s.defaultModel
	} else {
		cfg := providers[provider]
		if cfg.EncryptedKey == "" {
			return SendCoachMessageResult{}, NewAppError(ErrInvalidInput, "برای این سرویس‌دهنده هنوز کلید API ثبت نشده است")
		}
		apiKey, err = s.decryptSecret(cfg.EncryptedKey)
		if err != nil || apiKey == "" {
			return SendCoachMessageResult{}, NewAppError(ErrInvalidInput, "کلید API قابل بازیابی نیست؛ لطفاً دوباره ثبت کنید")
		}
		modelID = strings.TrimSpace(cfg.SelectedModel)
		if modelID == "" && len(cfg.AvailableModels) > 0 {
			modelID = cfg.AvailableModels[0].ID
		}
		if modelID == "" {
			return SendCoachMessageResult{}, NewAppError(ErrInvalidInput, "ابتدا از تنظیمات مربی، مدل‌های در دسترس را آنالیز و یک مدل انتخاب کنید")
		}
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

	// Build system instruction — ONLY include curriculum sidebar context if conv.ContextEnabled is true!
	targetLang := domain.ClampString(in.TargetLanguage, 60)
	if targetLang == "" {
		targetLang = conv.CourseID
	}
	var sysBuilder strings.Builder
	sysBuilder.WriteString("You are Poland's friendly, structured language coach helping a Persian-speaking learner practice ")
	sysBuilder.WriteString(targetLang)
	sysBuilder.WriteString(".\nRespond naturally in ")
	sysBuilder.WriteString(targetLang)
	sysBuilder.WriteString(" with helpful concise Persian explanations/translations when useful. Gently correct grammar mistakes.\n")
	if conv.ContextEnabled && strings.TrimSpace(in.ContextPrompt) != "" {
		sysBuilder.WriteString("\n--- ACTIVE CURRICULUM CONTEXT (USER OPTED IN) ---\n")
		sysBuilder.WriteString(domain.ClampString(in.ContextPrompt, 2400))
		sysBuilder.WriteString("\nStay strictly aligned with this selected CEFR level, unit, lesson, and learner progress.\n")
	}

	// Trim history to last 16 messages + new user message
	recent := history
	if len(recent) > 16 {
		recent = recent[len(recent)-16:]
	}
	chatTurns := append(append([]CoachMessageDTO{}, recent...), userMsg)

	replyText, thinkingText, callErr := s.callProviderChat(ctx, provider, apiKey, modelID, sysBuilder.String(), chatTurns, in.ThinkingEnabled)
	if callErr != nil {
		var unavailErr *ModelUnavailableError
		if errors.As(callErr, &unavailErr) && provider != ProviderPolandDefault {
			// Record model unavailability in DB so the user sees it immediately without re-polling /models every turn
			cfg := providers[provider]
			already := false
			for _, u := range cfg.UnavailableModels {
				if u == modelID {
					already = true
					break
				}
			}
			if !already {
				cfg.UnavailableModels = append(cfg.UnavailableModels, modelID)
				providers[provider] = cfg
				_ = s.saveRawSettings(ctx, userID, activeProvider, providers)
			}
		}
		return SendCoachMessageResult{}, callErr
	}

	replyMs := time.Now().UTC().UnixMilli()
	if replyMs <= nowMs {
		replyMs = nowMs + 1
	}
	assistantMsg := CoachMessageDTO{
		ID:              "msg_" + domain.RandomHex(10),
		ConversationID:  convID,
		Role:            "assistant",
		Content:         replyText,
		ThinkingContent: thinkingText,
		ThinkingEnabled: in.ThinkingEnabled,
		ModelUsed:       modelID,
		ProviderUsed:    provider,
		CreatedAtMs:     replyMs,
	}

	// Persist both messages atomically and auto-title new conversations from first user turn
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
	if len(history) == 0 && (conv.Title == "" || conv.Title == "گفتگوی جدید با مربی پاندا") {
		newTitle = domain.ClampString(text, 48)
	}
	_, err = tx.Exec(ctx, `
		UPDATE coach_conversations SET title = $3, updated_at_ms = $4 WHERE id = $1 AND user_id = $2
	`, convID, userID, newTitle, replyMs)
	if err != nil {
		return SendCoachMessageResult{}, err
	}
	if err := tx.Commit(ctx); err != nil {
		return SendCoachMessageResult{}, err
	}

	return SendCoachMessageResult{
		UserMessage:      userMsg,
		AssistantMessage: assistantMsg,
	}, nil
}

func looksLikeModelUnavailable(statusCode int, body string) bool {
	if statusCode == http.StatusNotFound || statusCode == http.StatusGone {
		return true
	}
	if statusCode == http.StatusBadRequest || statusCode == http.StatusForbidden {
		lower := strings.ToLower(body)
		markers := []string{
			"model_not_found",
			"model not found",
			"is not found",
			"does not exist",
			"not supported for generatecontent",
			"model is deprecated",
			"deprecated",
			"no access to model",
			"not available for this",
			"model unavailable",
		}
		for _, m := range markers {
			if strings.Contains(lower, m) {
				return true
			}
		}
	}
	return false
}

func (s *CoachService) callProviderChat(
	ctx context.Context,
	provider, apiKey, modelID, systemPrompt string,
	turns []CoachMessageDTO,
	thinkingEnabled bool,
) (string, string, error) {
	switch provider {
	case ProviderPolandDefault, ProviderGoogleAIStudio:
		return s.callGeminiChat(ctx, provider, apiKey, modelID, systemPrompt, turns, thinkingEnabled)
	case ProviderClaude:
		return s.callClaudeChat(ctx, apiKey, modelID, systemPrompt, turns, thinkingEnabled)
	case ProviderOpenRouter:
		return s.callOpenAICompatChat(ctx, ProviderOpenRouter, "https://openrouter.ai/api/v1/chat/completions", apiKey, modelID, systemPrompt, turns, thinkingEnabled)
	case ProviderOpenCode:
		return s.callOpenAICompatChat(ctx, ProviderOpenCode, "https://opencode.ai/zen/v1/chat/completions", apiKey, modelID, systemPrompt, turns, thinkingEnabled)
	case ProviderOpenAI:
		return s.callOpenAICompatChat(ctx, ProviderOpenAI, "https://api.openai.com/v1/chat/completions", apiKey, modelID, systemPrompt, turns, thinkingEnabled)
	default:
		return "", "", NewAppError(ErrInvalidInput, "سرویس‌دهنده نامعتبر است")
	}
}

func (s *CoachService) callGeminiChat(
	ctx context.Context,
	provider, apiKey, modelID, systemPrompt string,
	turns []CoachMessageDTO,
	thinkingEnabled bool,
) (string, string, error) {
	contents := make([]map[string]any, 0, len(turns))
	for _, t := range turns {
		role := "user"
		if t.Role == "assistant" {
			role = "model"
		}
		contents = append(contents, map[string]any{
			"role":  role,
			"parts": []map[string]any{{"text": t.Content}},
		})
	}

	genCfg := map[string]any{
		"temperature": 0.7,
	}
	lowerModel := strings.ToLower(modelID)
	isGemini25 := strings.HasPrefix(lowerModel, "gemini-2.5")
	isGemini3Or4 := strings.HasPrefix(lowerModel, "gemini-3") || strings.HasPrefix(lowerModel, "gemini-4")
	if thinkingEnabled {
		if isGemini25 {
			genCfg["thinkingConfig"] = map[string]any{
				"thinkingBudget":  4096,
				"includeThoughts": true,
			}
		} else if isGemini3Or4 {
			genCfg["thinkingConfig"] = map[string]any{
				"thinkingLevel":   "HIGH",
				"includeThoughts": true,
			}
		}
	} else {
		if isGemini25 {
			genCfg["thinkingConfig"] = map[string]any{
				"thinkingBudget": 0,
			}
		} else if isGemini3Or4 {
			genCfg["thinkingConfig"] = map[string]any{
				"thinkingLevel": "LOW",
			}
		}
	}

	payload := map[string]any{
		"systemInstruction": map[string]any{
			"parts": []map[string]any{{"text": systemPrompt}},
		},
		"contents":         contents,
		"generationConfig": genCfg,
	}
	rawBody, _ := json.Marshal(payload)

	endpoint := fmt.Sprintf("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent", url.PathEscape(modelID))
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(rawBody))
	if err != nil {
		return "", "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("x-goog-api-key", apiKey)

	resp, err := s.httpClient.Do(req)
	if err != nil {
		return "", "", NewAppError(ErrServiceUnavail, "اتصال به Google AI Studio برقرار نشد")
	}
	defer resp.Body.Close()
	bodyBytes, _ := io.ReadAll(io.LimitReader(resp.Body, 4*1024*1024))
	bodyStr := string(bodyBytes)

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if looksLikeModelUnavailable(resp.StatusCode, bodyStr) {
			return "", "", &ModelUnavailableError{
				Provider: provider,
				Model:    modelID,
				Message:  fmt.Sprintf("مدل «%s» دیگر برای این کلید API در دسترس نیست. لطفاً از تنظیمات مربی مدل دیگری انتخاب کنید.", modelID),
			}
		}
		return "", "", NewAppError(ErrServiceUnavail, fmt.Sprintf("خطای Google AI Studio (کد %d)", resp.StatusCode))
	}

	var parsed struct {
		Candidates []struct {
			Content struct {
				Parts []struct {
					Text    string `json:"text"`
					Thought bool   `json:"thought"`
				} `json:"parts"`
			} `json:"content"`
		} `json:"candidates"`
	}
	if err := json.Unmarshal(bodyBytes, &parsed); err != nil || len(parsed.Candidates) == 0 {
		return "", "", NewAppError(ErrServiceUnavail, "پاسخ خالی از Google AI Studio دریافت شد")
	}
	var answerParts, thoughtParts []string
	for _, p := range parsed.Candidates[0].Content.Parts {
		if strings.TrimSpace(p.Text) == "" {
			continue
		}
		if p.Thought {
			thoughtParts = append(thoughtParts, p.Text)
		} else {
			answerParts = append(answerParts, p.Text)
		}
	}
	return strings.TrimSpace(strings.Join(answerParts, "\n")), strings.TrimSpace(strings.Join(thoughtParts, "\n")), nil
}

func (s *CoachService) callClaudeChat(
	ctx context.Context,
	apiKey, modelID, systemPrompt string,
	turns []CoachMessageDTO,
	thinkingEnabled bool,
) (string, string, error) {
	msgs := make([]map[string]any, 0, len(turns))
	for _, t := range turns {
		msgs = append(msgs, map[string]any{
			"role":    t.Role,
			"content": t.Content,
		})
	}
	payload := map[string]any{
		"model":      modelID,
		"max_tokens": 4096,
		"system":     systemPrompt,
		"messages":   msgs,
	}
	if thinkingEnabled {
		payload["thinking"] = map[string]any{
			"type":          "enabled",
			"budget_tokens": 2048,
		}
	}
	rawBody, _ := json.Marshal(payload)

	req, err := http.NewRequestWithContext(ctx, http.MethodPost, "https://api.anthropic.com/v1/messages", bytes.NewReader(rawBody))
	if err != nil {
		return "", "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("x-api-key", apiKey)
	req.Header.Set("anthropic-version", "2023-06-01")

	resp, err := s.httpClient.Do(req)
	if err != nil {
		return "", "", NewAppError(ErrServiceUnavail, "اتصال به Claude برقرار نشد")
	}
	defer resp.Body.Close()
	bodyBytes, _ := io.ReadAll(io.LimitReader(resp.Body, 4*1024*1024))
	bodyStr := string(bodyBytes)

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if looksLikeModelUnavailable(resp.StatusCode, bodyStr) {
			return "", "", &ModelUnavailableError{
				Provider: ProviderClaude,
				Model:    modelID,
				Message:  fmt.Sprintf("مدل «%s» دیگر برای این کلید API در دسترس نیست. لطفاً از تنظیمات مربی مدل دیگری انتخاب کنید.", modelID),
			}
		}
		return "", "", NewAppError(ErrServiceUnavail, fmt.Sprintf("خطای کلاد (کد %d)", resp.StatusCode))
	}

	var parsed struct {
		Content []struct {
			Type     string `json:"type"`
			Text     string `json:"text"`
			Thinking string `json:"thinking"`
		} `json:"content"`
	}
	if err := json.Unmarshal(bodyBytes, &parsed); err != nil {
		return "", "", NewAppError(ErrServiceUnavail, "پاسخ نامعتبر از Claude")
	}
	var answerParts, thoughtParts []string
	for _, block := range parsed.Content {
		if block.Type == "thinking" && strings.TrimSpace(block.Thinking) != "" {
			thoughtParts = append(thoughtParts, block.Thinking)
		} else if block.Type == "text" && strings.TrimSpace(block.Text) != "" {
			answerParts = append(answerParts, block.Text)
		}
	}
	return strings.TrimSpace(strings.Join(answerParts, "\n")), strings.TrimSpace(strings.Join(thoughtParts, "\n")), nil
}

func (s *CoachService) callOpenAICompatChat(
	ctx context.Context,
	provider, endpoint, apiKey, modelID, systemPrompt string,
	turns []CoachMessageDTO,
	thinkingEnabled bool,
) (string, string, error) {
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
	payload := map[string]any{
		"model":    modelID,
		"messages": msgs,
	}
	lowerModel := strings.ToLower(modelID)
	if provider == ProviderOpenRouter {
		if thinkingEnabled {
			payload["reasoning"] = map[string]any{"effort": "high"}
		} else {
			payload["reasoning"] = map[string]any{"effort": "none"}
		}
	} else if provider == ProviderOpenCode {
		if thinkingEnabled {
			payload["reasoning_effort"] = "high"
		}
	} else if provider == ProviderOpenAI {
		if thinkingEnabled && (strings.HasPrefix(lowerModel, "o1") || strings.HasPrefix(lowerModel, "o3") || strings.HasPrefix(lowerModel, "o4") || strings.HasPrefix(lowerModel, "gpt-5")) {
			payload["reasoning_effort"] = "medium"
		}
	}
	rawBody, _ := json.Marshal(payload)

	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(rawBody))
	if err != nil {
		return "", "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+apiKey)
	if provider == ProviderOpenRouter {
		req.Header.Set("HTTP-Referer", "https://poland.app")
		req.Header.Set("X-Title", "Poland Language App")
	}

	resp, err := s.httpClient.Do(req)
	if err != nil {
		return "", "", NewAppError(ErrServiceUnavail, "اتصال به سرویس هوش مصنوعی برقرار نشد")
	}
	defer resp.Body.Close()
	bodyBytes, _ := io.ReadAll(io.LimitReader(resp.Body, 4*1024*1024))
	bodyStr := string(bodyBytes)

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if looksLikeModelUnavailable(resp.StatusCode, bodyStr) {
			return "", "", &ModelUnavailableError{
				Provider: provider,
				Model:    modelID,
				Message:  fmt.Sprintf("مدل «%s» دیگر برای این کلید API در دسترس نیست. لطفاً از تنظیمات مربی مدل دیگری انتخاب کنید.", modelID),
			}
		}
		return "", "", NewAppError(ErrServiceUnavail, fmt.Sprintf("خطای سرویس %s (کد %d)", provider, resp.StatusCode))
	}

	var parsed struct {
		Choices []struct {
			Message struct {
				Content          string `json:"content"`
				Reasoning        string `json:"reasoning"`
				ReasoningContent string `json:"reasoning_content"`
			} `json:"message"`
		} `json:"choices"`
	}
	if err := json.Unmarshal(bodyBytes, &parsed); err != nil || len(parsed.Choices) == 0 {
		return "", "", NewAppError(ErrServiceUnavail, "پاسخ خالی از مدل دریافت شد")
	}
	msg := parsed.Choices[0].Message
	thought := strings.TrimSpace(msg.ReasoningContent)
	if thought == "" {
		thought = strings.TrimSpace(msg.Reasoning)
	}
	return strings.TrimSpace(msg.Content), thought, nil
}
