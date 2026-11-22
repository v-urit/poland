package service

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"poland-backend/internal/domain"
)

const defaultServerTTSCacheMaxBytes int64 = 500 * 1024 * 1024 // 500 MB shared LRU cap

type AIService struct {
	apiKey           string
	model            string
	ttsModel         string
	cacheDir         string
	maxCacheBytes    int64
	cacheMu          sync.Mutex
	httpClient       *http.Client
}

type TTSResult struct {
	AudioBase64 string `json:"audioBase64"`
	SampleRate  int    `json:"sampleRate"`
	MimeType    string `json:"mimeType"`
	Cached      bool   `json:"cached"`
}

func NewAIService(apiKey, model, ttsModel, dataDir string, httpClient *http.Client) *AIService {
	cacheDir := filepath.Join(dataDir, "tts_cache")
	_ = os.MkdirAll(cacheDir, 0o750)
	if entries, err := os.ReadDir(cacheDir); err == nil {
		for _, entry := range entries {
			if !entry.IsDir() && !strings.HasPrefix(entry.Name(), "studio_v5_") {
				_ = os.Remove(filepath.Join(cacheDir, entry.Name()))
			}
		}
	}
	maxBytes := defaultServerTTSCacheMaxBytes
	if rawMB := strings.TrimSpace(os.Getenv("TTS_CACHE_MAX_MB")); rawMB != "" {
		if mb, err := strconv.ParseInt(rawMB, 10, 64); err == nil && mb >= 20 {
			maxBytes = mb * 1024 * 1024
		}
	}
	return &AIService{
		apiKey:        apiKey,
		model:         model,
		ttsModel:      ttsModel,
		cacheDir:      cacheDir,
		maxCacheBytes: maxBytes,
		httpClient:    httpClient,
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

func detectAudioMime(raw []byte) string {
	if len(raw) >= 4 && raw[0] == 'R' && raw[1] == 'I' && raw[2] == 'F' && raw[3] == 'F' {
		return "audio/wav"
	}
	return "audio/pcm"
}

func (s *AIService) pruneTTSCache(protectedPath string) {
	s.cacheMu.Lock()
	defer s.cacheMu.Unlock()

	entries, err := os.ReadDir(s.cacheDir)
	if err != nil {
		return
	}
	type cacheFile struct {
		path    string
		size    int64
		modTime time.Time
	}
	files := make([]cacheFile, 0, len(entries))
	var total int64
	for _, entry := range entries {
		if entry.IsDir() {
			continue
		}
		info, err := entry.Info()
		if err != nil {
			continue
		}
		fullPath := filepath.Join(s.cacheDir, entry.Name())
		total += info.Size()
		files = append(files, cacheFile{path: fullPath, size: info.Size(), modTime: info.ModTime()})
	}
	if total <= s.maxCacheBytes {
		return
	}
	sort.Slice(files, func(i, j int) bool {
		return files[i].modTime.Before(files[j].modTime)
	})
	target := (s.maxCacheBytes * 85) / 100
	for _, f := range files {
		if total <= target {
			break
		}
		if f.path == protectedPath {
			continue
		}
		if err := os.Remove(f.path); err == nil {
			total -= f.size
		}
	}
}

func (s *AIService) SynthesizeSpeech(ctx context.Context, text, languageTag, requestedVoice string, slow bool) (*TTSResult, error) {
	cleanText := strings.TrimSpace(text)
	if cleanText == "" || len(cleanText) > 400 {
		return nil, NewAppError(ErrInvalidInput, "متن صوتی نامعتبر است")
	}
	if s.apiKey == "" {
		return nil, NewAppError(ErrServiceUnavail, "کلید GEMINI_API_KEY روی سرور تنظیم نشده است")
	}

	langCode := strings.ToLower(strings.Split(strings.TrimSpace(languageTag), "-")[0])
	defaultVoiceByLang := map[string]string{
		"en": "Sulafat",
		"es": "Aoede",
		"de": "Orus",
		"zh": "Zephyr",
		"ar": "Charon",
		"ru": "Kore",
		"fr": "Leda",
		"tr": "Puck",
		"hy": "Vindemiatrix",
	}
	langPromptSpec := map[string]string{
		"en": "standard American English with crisp, natural studio articulation",
		"es": "standard clear Spanish with pure vowels and distinct, natural consonant pronunciation",
		"de": "standard Hochdeutsch German with crisp consonant endings and exact umlaut pronunciation",
		"zh": "standard Putonghua Mandarin Chinese with accurate, crystal-clear tones and natural pacing",
		"ar": "clear Modern Standard Arabic (Al-Fusha) with accurate vowel articulation and distinct consonants",
		"ru": "standard Moscow Russian with accurate word stress and crisp consonant pronunciation",
		"fr": "standard Metropolitan French with natural liaisons, clear nasal vowels, and crisp enunciation",
		"tr": "standard Istanbul Turkish with pure vowel harmony, crisp consonants, and natural soft-g lengthening",
		"hy": "standard Eastern Armenian (Yerevan) with clear consonant distinctions and natural intonation",
	}
	allowedVoices := map[string]bool{
		"Sulafat": true, "Aoede": true, "Orus": true,
		"Zephyr": true, "Charon": true, "Kore": true, "Leda": true,
		"Puck": true, "Vindemiatrix": true,
	}

	voice := strings.TrimSpace(requestedVoice)
	if !allowedVoices[voice] {
		if v, ok := defaultVoiceByLang[langCode]; ok {
			voice = v
		} else {
			voice = "Sulafat"
		}
	}
	spec, ok := langPromptSpec[langCode]
	if !ok {
		spec = langPromptSpec["en"]
	}

	keyHash := sha256.Sum256([]byte(fmt.Sprintf("studio_v5|%s|%s|%v|%s", languageTag, voice, slow, cleanText)))
	cachePath := filepath.Join(s.cacheDir, "studio_v5_"+hex.EncodeToString(keyHash[:])+".bin")
	legacyPcmPath := filepath.Join(s.cacheDir, "studio_v5_"+hex.EncodeToString(keyHash[:])+".pcm")
	for _, pathCandidate := range []string{cachePath, legacyPcmPath} {
		if cached, err := os.ReadFile(pathCandidate); err == nil && len(cached) > 0 {
			now := time.Now()
			_ = os.Chtimes(pathCandidate, now, now)
			return &TTSResult{
				AudioBase64: base64.StdEncoding.EncodeToString(cached),
				SampleRate:  24000,
				MimeType:    detectAudioMime(cached),
				Cached:      true,
			}, nil
		}
	}

	ttsPrompt := fmt.Sprintf("Read the following text warmly, clearly, and naturally in %s. Output only the spoken phrase: %s", spec, cleanText)
	if slow {
		ttsPrompt = fmt.Sprintf("Read the following text slowly, clearly, and distinctly word by word in %s. Output only the spoken phrase: %s", spec, cleanText)
	}

	modelsToTry := []string{s.ttsModel}
	if s.ttsModel != "gemini-2.5-flash-preview-tts" {
		modelsToTry = append(modelsToTry, "gemini-2.5-flash-preview-tts")
	}

	var lastStatus int
	for _, modelName := range modelsToTry {
		url := fmt.Sprintf("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent?key=%s",
			modelName, s.apiKey)
		bodyMap := map[string]any{
			"contents": []map[string]any{
				{"role": "user", "parts": []map[string]string{{"text": ttsPrompt}}},
			},
			"generationConfig": map[string]any{
				"responseModalities": []string{"AUDIO"},
				"speechConfig": map[string]any{
					"voiceConfig": map[string]any{
						"prebuiltVoiceConfig": map[string]string{"voiceName": voice},
					},
				},
			},
		}
		payload, _ := json.Marshal(bodyMap)
		httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, url, bytes.NewReader(payload))
		if err != nil {
			return nil, err
		}
		httpReq.Header.Set("Content-Type", "application/json")
		httpReq.Header.Set("User-Agent", "aistudio-build")

		resp, err := s.httpClient.Do(httpReq)
		if err != nil {
			return nil, NewAppError(ErrServiceUnavail, "خطا در ارتباط با سرویس صدای استودیویی")
		}
		raw, _ := io.ReadAll(io.LimitReader(resp.Body, 4*1024*1024))
		resp.Body.Close()

		lastStatus = resp.StatusCode
		if resp.StatusCode == http.StatusNotFound || resp.StatusCode == http.StatusBadRequest {
			continue
		}
		if resp.StatusCode >= 300 {
			return nil, NewAppError(ErrServiceUnavail, fmt.Sprintf("خطای سرویس صوتی (%d)", resp.StatusCode))
		}

		var parsed struct {
			Candidates []struct {
				Content struct {
					Parts []struct {
						InlineData *struct {
							MimeType string `json:"mimeType"`
							Data     string `json:"data"`
						} `json:"inlineData"`
					} `json:"parts"`
				} `json:"content"`
			} `json:"candidates"`
		}
		if err := json.Unmarshal(raw, &parsed); err != nil {
			return nil, NewAppError(ErrServiceUnavail, "پاسخ صوتی قابل پردازش نبود")
		}
		for _, c := range parsed.Candidates {
			for _, p := range c.Content.Parts {
				if p.InlineData != nil && p.InlineData.Data != "" {
					audioBytes, err := base64.StdEncoding.DecodeString(p.InlineData.Data)
					mime := "audio/pcm"
					if err == nil && len(audioBytes) > 0 {
						mime = detectAudioMime(audioBytes)
						_ = os.WriteFile(cachePath, audioBytes, 0o600)
						s.pruneTTSCache(cachePath)
					}
					return &TTSResult{
						AudioBase64: p.InlineData.Data,
						SampleRate:  24000,
						MimeType:    mime,
						Cached:      false,
					}, nil
				}
			}
		}
	}
	if lastStatus >= 300 {
		return nil, NewAppError(ErrServiceUnavail, fmt.Sprintf("خطای سرویس صوتی (%d)", lastStatus))
	}
	return nil, NewAppError(ErrServiceUnavail, "صدایی از سرویس تولید نشد")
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
