package config

import (
	"bufio"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

type Config struct {
	Port                      string
	Env                       string
	IsProd                    bool
	DatabaseURL               string
	DataDir                   string
	JWTSecret                 string
	AllowedOrigins            map[string]bool
	GeminiAPIKey              string
	GeminiModel               string
	KayaAPIKey                string
	KayaBaseURL               string
	KayaModel                 string
	KayaThinkingModel         string
	CoachDailyLimit           int
	CoachThinkingDailyLimit   int
	CoachRateLimitSeconds     int
	CoachMaxTokens            int
	CoachMaxTokensThinking    int
	CoachThinkingBudgetTokens int
	CoachMaxConcurrent        int
	MelipayamakAPIKey         string
	MelipayamakUsername       string
	MelipayamakPassword       string
	MelipayamakBodyID         int
}

func setEnvIfMissing(key, val string) {
	key = strings.TrimSpace(key)
	val = strings.TrimSpace(val)
	if key == "" || val == "" {
		return
	}
	if existing, exists := os.LookupEnv(key); !exists || strings.TrimSpace(existing) == "" {
		_ = os.Setenv(key, val)
	}
}

// loadCombinedSecretsEnv unpacks an optional single-slot secret bundle (JSON object or
// semicolon/newline-separated KEY=VALUE pairs) without overriding explicit env vars.
func loadCombinedSecretsEnv(varName string) {
	raw := strings.TrimSpace(os.Getenv(varName))
	if raw == "" {
		return
	}
	if strings.HasPrefix(raw, "{") {
		var obj map[string]any
		if err := json.Unmarshal([]byte(raw), &obj); err == nil {
			for k, v := range obj {
				if v == nil {
					continue
				}
				setEnvIfMissing(k, fmt.Sprint(v))
			}
			return
		}
	}
	replacer := strings.NewReplacer("\r\n", "\n", ";", "\n")
	for _, rawLine := range strings.Split(replacer.Replace(raw), "\n") {
		line := strings.TrimSpace(rawLine)
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		eq := strings.IndexByte(line, '=')
		if eq <= 0 {
			continue
		}
		key := strings.TrimSpace(line[:eq])
		val := strings.TrimSpace(line[eq+1:])
		if len(val) >= 2 && ((val[0] == '"' && val[len(val)-1] == '"') || (val[0] == '\'' && val[len(val)-1] == '\'')) {
			val = strings.TrimSpace(val[1 : len(val)-1])
		}
		setEnvIfMissing(key, val)
	}
}

// loadDotEnvIfPresent loads server-only `.env` files if present on disk without
// ever overriding already-set OS/Docker environment variables or logging values.
func loadDotEnvIfPresent(paths ...string) {
	for _, p := range paths {
		f, err := os.Open(p)
		if err != nil {
			continue
		}
		scanner := bufio.NewScanner(f)
		for scanner.Scan() {
			line := strings.TrimSpace(scanner.Text())
			if line == "" || strings.HasPrefix(line, "#") {
				continue
			}
			eq := strings.IndexByte(line, '=')
			if eq <= 0 {
				continue
			}
			key := strings.TrimSpace(line[:eq])
			val := strings.TrimSpace(line[eq+1:])
			if len(val) >= 2 && ((val[0] == '"' && val[len(val)-1] == '"') || (val[0] == '\'' && val[len(val)-1] == '\'')) {
				val = strings.TrimSpace(val[1 : len(val)-1])
			}
			setEnvIfMissing(key, val)
		}
		_ = f.Close()
	}
}

func envPositiveInt(key string, fallback int) int {
	raw := strings.TrimSpace(os.Getenv(key))
	if raw == "" {
		return fallback
	}
	v, err := strconv.Atoi(raw)
	if err != nil || v <= 0 {
		return fallback
	}
	return v
}

func loadCombinedJSONAliasSlots(slotNames ...string) {
	for _, slot := range slotNames {
		raw := strings.TrimSpace(os.Getenv(slot))
		if !strings.HasPrefix(raw, "{") {
			continue
		}
		var obj map[string]any
		if err := json.Unmarshal([]byte(raw), &obj); err != nil || len(obj) == 0 {
			continue
		}
		if replacement, ok := obj[slot]; ok && replacement != nil && strings.TrimSpace(fmt.Sprint(replacement)) != "" {
			_ = os.Setenv(slot, strings.TrimSpace(fmt.Sprint(replacement)))
		} else {
			_ = os.Unsetenv(slot)
		}
		for k, v := range obj {
			if k == slot || v == nil {
				continue
			}
			setEnvIfMissing(k, fmt.Sprint(v))
		}
	}
}

func Load() (*Config, error) {
	loadCombinedSecretsEnv("MESTRA_SECRETS")
	loadCombinedJSONAliasSlots("MELIPAYAMAK_API_KEY", "MELIPAYAMAK_USERNAME", "MELIPAYAMAK_PASSWORD", "MELIPAYAMAK_BODY_ID")
	loadDotEnvIfPresent(".env", "../.env")

	port := strings.TrimSpace(os.Getenv("PORT"))
	if port == "" {
		port = "8080"
	}
	envMode := strings.ToLower(strings.TrimSpace(os.Getenv("ENV")))
	if envMode == "" {
		envMode = "development"
	}
	isProd := envMode == "production"

	databaseURL := strings.TrimSpace(os.Getenv("DATABASE_URL"))
	if databaseURL == "" {
		return nil, fmt.Errorf("DATABASE_URL is required (e.g. postgres://poland:pass@postgres:5432/poland?sslmode=disable)")
	}

	dataDir := strings.TrimSpace(os.Getenv("DATA_DIR"))
	if dataDir == "" {
		dataDir = "./data"
	}

	jwtSecret := strings.TrimSpace(os.Getenv("JWT_SECRET"))
	if jwtSecret == "" {
		if isProd {
			return nil, fmt.Errorf("JWT_SECRET must be set in production mode")
		}
		buf := make([]byte, 32)
		_, _ = rand.Read(buf)
		jwtSecret = hex.EncodeToString(buf)
		log.Println("WARNING: JWT_SECRET not set; using ephemeral development secret")
	}

	geminiModel := strings.TrimSpace(os.Getenv("GEMINI_MODEL"))
	if geminiModel == "" {
		geminiModel = "gemini-2.5-flash"
	}

	kayaBaseURL := strings.TrimRight(strings.TrimSpace(os.Getenv("KAYA_BASE_URL")), "/")
	if kayaBaseURL == "" {
		kayaBaseURL = "https://kayaai.ir/api/v1"
	}
	kayaModel := strings.TrimSpace(os.Getenv("KAYA_MODEL"))
	if kayaModel == "" {
		kayaModel = "z-ai/glm-5.3-flash"
	}
	kayaThinkingModel := strings.TrimSpace(os.Getenv("KAYA_THINKING_MODEL"))
	if kayaThinkingModel == "" {
		kayaThinkingModel = kayaModel
	}

	allowedOrigins := make(map[string]bool)
	if rawOrigins := os.Getenv("ALLOWED_ORIGINS"); rawOrigins != "" {
		for _, o := range strings.Split(rawOrigins, ",") {
			if clean := strings.TrimSpace(o); clean != "" {
				allowedOrigins[clean] = true
			}
		}
	}

	return &Config{
		Port:                      port,
		Env:                       envMode,
		IsProd:                    isProd,
		DatabaseURL:               databaseURL,
		DataDir:                   dataDir,
		JWTSecret:                 jwtSecret,
		AllowedOrigins:            allowedOrigins,
		GeminiAPIKey:              strings.TrimSpace(os.Getenv("GEMINI_API_KEY")),
		GeminiModel:               geminiModel,
		KayaAPIKey:                strings.TrimSpace(os.Getenv("KAYA_API_KEY")),
		KayaBaseURL:               kayaBaseURL,
		KayaModel:                 kayaModel,
		KayaThinkingModel:         kayaThinkingModel,
		CoachDailyLimit:           envPositiveInt("COACH_DAILY_LIMIT", 10),
		CoachThinkingDailyLimit:   envPositiveInt("COACH_THINKING_DAILY_LIMIT", 2),
		CoachRateLimitSeconds:     envPositiveInt("COACH_RATE_LIMIT_SECONDS", 5),
		CoachMaxTokens:            envPositiveInt("COACH_MAX_TOKENS", 450),
		CoachMaxTokensThinking:    envPositiveInt("COACH_MAX_TOKENS_THINKING", 500),
		CoachThinkingBudgetTokens: envPositiveInt("COACH_THINKING_BUDGET_TOKENS", 180),
		CoachMaxConcurrent:        envPositiveInt("COACH_MAX_CONCURRENT_UPSTREAM", 20),
		MelipayamakAPIKey:         strings.TrimSpace(os.Getenv("MELIPAYAMAK_API_KEY")),
		MelipayamakUsername:       strings.TrimSpace(os.Getenv("MELIPAYAMAK_USERNAME")),
		MelipayamakPassword:       strings.TrimSpace(os.Getenv("MELIPAYAMAK_PASSWORD")),
		MelipayamakBodyID:         envPositiveInt("MELIPAYAMAK_BODY_ID", 412225),
	}, nil
}
