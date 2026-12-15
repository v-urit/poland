package service

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"

	"poland-backend/internal/domain"
)

const (
	DefaultKayaBaseURL = "https://kayaai.ir/api/v1"
	DefaultKayaModel   = "z-ai/glm-5.3-flash"
)

func sanitizeKayaBaseURL(raw string) string {
	candidate := strings.TrimRight(strings.TrimSpace(raw), "/")
	if candidate == "" {
		return DefaultKayaBaseURL
	}
	parsed, err := url.Parse(candidate)
	if err != nil || (parsed.Scheme != "https" && parsed.Scheme != "http") {
		return DefaultKayaBaseURL
	}
	host := strings.ToLower(parsed.Hostname())
	if host == "" || host == "localhost" || host == "127.0.0.1" || host == "::1" || host == "169.254.169.254" ||
		strings.HasPrefix(host, "10.") || strings.HasPrefix(host, "192.168.") {
		return DefaultKayaBaseURL
	}
	return candidate
}

type AIService struct {
	kayaAPIKey   string
	kayaBaseURL  string
	kayaModel    string
	geminiAPIKey string
	geminiModel  string
	maxTokens    int
	httpClient   *http.Client
}

func NewAIService(kayaAPIKey, kayaBaseURL, kayaModel, geminiAPIKey, geminiModel string, maxTokens int, httpClient *http.Client) *AIService {
	if strings.TrimSpace(kayaModel) == "" {
		kayaModel = DefaultKayaModel
	}
	if maxTokens <= 0 {
		maxTokens = 450
	}
	return &AIService{
		kayaAPIKey:   strings.TrimSpace(kayaAPIKey),
		kayaBaseURL:  sanitizeKayaBaseURL(kayaBaseURL),
		kayaModel:    strings.TrimSpace(kayaModel),
		geminiAPIKey: strings.TrimSpace(geminiAPIKey),
		geminiModel:  strings.TrimSpace(geminiModel),
		maxTokens:    maxTokens,
		httpClient:   httpClient,
	}
}

func (s *AIService) Ready() bool {
	return s.kayaAPIKey != "" || s.geminiAPIKey != ""
}

func (s *AIService) ExplainMistake(ctx context.Context, targetLanguage, question, userAnswer, correctAnswer string) (string, error) {
	sys := "تو «اُرا»، مربی هوشمند زبان اپلیکیشن مِسترا برای فارسی‌زبانان هستی. اشتباه کاربر را با لحنی گرم، واضح و کوتاه به فارسی توضیح بده، نکته گرامری دقیق را بگو و یک مثال مشابه کاربردی ارائه بده."
	prompt := fmt.Sprintf("زبان هدف: %s\nسوال: %s\nپاسخ کاربر: %s\nپاسخ صحیح: %s\nچرا پاسخ کاربر اشتباه بود و چطور باید درست بگوید؟",
		domain.ClampString(targetLanguage, 40),
		domain.ClampString(question, 300),
		domain.ClampString(userAnswer, 200),
		domain.ClampString(correctAnswer, 200))
	return s.callModel(ctx, sys, prompt, false, s.maxTokens)
}

func (s *AIService) RoleplayChat(ctx context.Context, targetLanguage, scenario, history, message string) (string, error) {
	lang := domain.ClampString(targetLanguage, 40)
	if lang == "" {
		lang = "انگلیسی"
	}
	sc := domain.ClampString(scenario, 100)
	if sc == "" {
		sc = "مکالمه روزمره"
	}
	sys := fmt.Sprintf("تو «اُرا»، مربی زبان اپلیکیشن مِسترا هستی و در سناریوی «%s» با زبان‌آموز فارسی‌زبان به زبان %s مکالمه می‌کنی. اول یک پاسخ طبیعی و کوتاه به زبان %s بده و سپس در پاراگراف دوم با عنوان «نکته اُرا:» به فارسی اشتباهات احتمالی پیام کاربر را خیلی محترمانه اصلاح کن یا عبارت طبیعی‌تر پیشنهاد بده.", sc, lang, lang)
	prompt := fmt.Sprintf("تاریخچه مکالمه:\n%s\n\nپیام جدید کاربر:\n%s",
		domain.ClampString(history, 1600),
		domain.ClampString(message, 400))
	return s.callModel(ctx, sys, prompt, false, s.maxTokens)
}

func (s *AIService) GeneratePracticeJSON(ctx context.Context, targetLanguage, topic, level string) (string, error) {
	sys := "تو طراح تمرین اپلیکیشن آموزش زبان «مِسترا» برای فارسی‌زبانان هستی. فقط و فقط JSON معتبر با کلید questions (آرایه‌ای از ۴ سوال چهارگزینه‌ای با فیلدهای prompt, targetText, options, correctAnswer, tip) تولید کن."
	prompt := fmt.Sprintf("۴ سوال استاندارد و جذاب برای یادگیری زبان %s با موضوع «%s» در سطح %s بساز. prompt و tip به فارسی روان باشند و options دقیقاً ۴ گزینه شامل correctAnswer باشند.",
		domain.ClampString(targetLanguage, 40),
		domain.ClampString(topic, 120),
		domain.ClampString(level, 40))
	return s.callModel(ctx, sys, prompt, true, 700)
}

func (s *AIService) callModel(ctx context.Context, systemInstruction, userPrompt string, jsonMode bool, maxTokens int) (string, error) {
	if s.kayaAPIKey != "" {
		return s.callKaya(ctx, systemInstruction, userPrompt, jsonMode, maxTokens)
	}
	if s.geminiAPIKey != "" {
		return s.callGemini(ctx, systemInstruction, userPrompt, jsonMode)
	}
	return "", NewAppError(ErrServiceUnavail, "سرویس هوش مصنوعی موقتاً در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.")
}

func (s *AIService) callKaya(ctx context.Context, systemInstruction, userPrompt string, jsonMode bool, maxTokens int) (string, error) {
	if maxTokens <= 0 {
		maxTokens = s.maxTokens
	}
	bodyMap := map[string]any{
		"model":       s.kayaModel,
		"temperature": 0.65,
		"max_tokens":  maxTokens,
		"messages": []map[string]string{
			{"role": "system", "content": systemInstruction},
			{"role": "user", "content": userPrompt},
		},
		"reasoning": map[string]any{"effort": "minimal"},
	}
	if jsonMode {
		bodyMap["response_format"] = map[string]string{"type": "json_object"}
	}
	payload, _ := json.Marshal(bodyMap)
	endpoint := s.kayaBaseURL + "/chat/completions"
	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(payload))
	if err != nil {
		return "", err
	}
	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("Authorization", "Bearer "+s.kayaAPIKey)

	resp, err := s.httpClient.Do(httpReq)
	if err != nil {
		return "", NewAppError(ErrServiceUnavail, "ارتباط با سرویس هوش مصنوعی برقرار نشد")
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
	if resp.StatusCode >= 300 {
		return "", NewAppError(ErrServiceUnavail, fmt.Sprintf("Kaya AI HTTP %d", resp.StatusCode))
	}
	var parsed struct {
		Choices []struct {
			Message struct {
				Content string `json:"content"`
			} `json:"message"`
		} `json:"choices"`
	}
	if err := json.Unmarshal(raw, &parsed); err != nil || len(parsed.Choices) == 0 {
		return "", NewAppError(ErrServiceUnavail, "پاسخ خالی از مربی هوشمند دریافت شد")
	}
	content, _ := splitThinkTags(strings.TrimSpace(parsed.Choices[0].Message.Content))
	if content == "" {
		return "", NewAppError(ErrServiceUnavail, "پاسخ خالی از مربی هوشمند دریافت شد")
	}
	return content, nil
}

func (s *AIService) callGemini(ctx context.Context, systemInstruction, userPrompt string, jsonMode bool) (string, error) {
	endpoint := fmt.Sprintf("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent", url.PathEscape(s.geminiModel))
	genCfg := map[string]any{"maxOutputTokens": s.maxTokens}
	if jsonMode {
		genCfg["responseMimeType"] = "application/json"
	}
	bodyMap := map[string]any{
		"system_instruction": map[string]any{
			"parts": []map[string]string{{"text": systemInstruction}},
		},
		"contents": []map[string]any{
			{
				"role":  "user",
				"parts": []map[string]string{{"text": userPrompt}},
			},
		},
		"generationConfig": genCfg,
	}
	payload, _ := json.Marshal(bodyMap)
	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(payload))
	if err != nil {
		return "", err
	}
	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("x-goog-api-key", s.geminiAPIKey)

	resp, err := s.httpClient.Do(httpReq)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
	if resp.StatusCode >= 300 {
		return "", NewAppError(ErrServiceUnavail, fmt.Sprintf("AI API HTTP %d", resp.StatusCode))
	}
	var parsed struct {
		Candidates []struct {
			Content struct {
				Parts []struct {
					Text string `json:"text"`
				} `json:"parts"`
			} `json:"content"`
		} `json:"candidates"`
	}
	if err := json.Unmarshal(raw, &parsed); err != nil {
		return "", err
	}
	if len(parsed.Candidates) == 0 || len(parsed.Candidates[0].Content.Parts) == 0 {
		return "", NewAppError(ErrServiceUnavail, "پاسخ خالی از مربی هوشمند دریافت شد")
	}
	return strings.TrimSpace(parsed.Candidates[0].Content.Parts[0].Text), nil
}
