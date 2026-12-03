package service

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"

	"poland-backend/internal/domain"
)

type AIService struct {
	apiKey     string
	model      string
	httpClient *http.Client
}

func NewAIService(apiKey, model string, httpClient *http.Client) *AIService {
	return &AIService{
		apiKey:     apiKey,
		model:      model,
		httpClient: httpClient,
	}
}

func (s *AIService) Ready() bool {
	return s.apiKey != ""
}

func (s *AIService) ExplainMistake(ctx context.Context, targetLanguage, question, userAnswer, correctAnswer string) (string, error) {
	sys := "تو «پاندای پولند» هستی؛ یک مربی زبان صمیمی، باهوش و دقیق برای فارسی‌زبانان. اشتباه کاربر را با لحنی گرم، واضح و کوتاه به فارسی توضیح بده، نکته گرامری دقیق را بگو و یک مثال مشابه کاربردی ارائه بده."
	prompt := fmt.Sprintf("زبان هدف: %s\nسوال: %s\nپاسخ کاربر: %s\nپاسخ صحیح: %s\nچرا پاسخ کاربر اشتباه بود و چطور باید درست بگوید؟",
		domain.ClampString(targetLanguage, 40),
		domain.ClampString(question, 300),
		domain.ClampString(userAnswer, 200),
		domain.ClampString(correctAnswer, 200))
	return s.callGemini(ctx, sys, prompt, false)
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
	sys := fmt.Sprintf("تو مربی پاندای اپلیکیشن پولند هستی و در سناریوی «%s» با زبان‌آموز فارسی‌زبان به زبان %s مکالمه می‌کنی. اول یک پاسخ طبیعی و کوتاه به زبان %s بده و سپس در پاراگراف دوم با عنوان «نکته پاندا:» به فارسی اشتباهات احتمالی پیام کاربر را خیلی محترمانه اصلاح کن یا عبارت طبیعی‌تر پیشنهاد بده.", sc, lang, lang)
	prompt := fmt.Sprintf("تاریخچه مکالمه:\n%s\n\nپیام جدید کاربر:\n%s",
		domain.ClampString(history, 2000),
		domain.ClampString(message, 400))
	return s.callGemini(ctx, sys, prompt, false)
}

func (s *AIService) GeneratePracticeJSON(ctx context.Context, targetLanguage, topic, level string) (string, error) {
	sys := "تو طراح تمرین اپلیکیشن آموزش زبان «پولند» برای فارسی‌زبانان هستی. فقط و فقط JSON معتبر با کلید questions (آرایه‌ای از ۴ سوال چهارگزینه‌ای با فیلدهای prompt, targetText, options, correctAnswer, tip) تولید کن."
	prompt := fmt.Sprintf("۴ سوال استاندارد و جذاب برای یادگیری زبان %s با موضوع «%s» در سطح %s بساز. prompt و tip به فارسی روان باشند و options دقیقاً ۴ گزینه شامل correctAnswer باشند.",
		domain.ClampString(targetLanguage, 40),
		domain.ClampString(topic, 120),
		domain.ClampString(level, 40))
	return s.callGemini(ctx, sys, prompt, true)
}

func (s *AIService) callGemini(ctx context.Context, systemInstruction, userPrompt string, jsonMode bool) (string, error) {
	if s.apiKey == "" {
		return "", NewAppError(ErrServiceUnavail, "کلید GEMINI_API_KEY روی سرور VPS تنظیم نشده است")
	}
	url := fmt.Sprintf("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent?key=%s",
		s.model, s.apiKey)
	genCfg := map[string]any{}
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
	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, url, bytes.NewReader(payload))
	if err != nil {
		return "", err
	}
	httpReq.Header.Set("Content-Type", "application/json")

	resp, err := s.httpClient.Do(httpReq)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
	if resp.StatusCode >= 300 {
		return "", NewAppError(ErrServiceUnavail, fmt.Sprintf("Gemini API HTTP %d", resp.StatusCode))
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
