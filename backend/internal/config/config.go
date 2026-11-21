package config

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"log"
	"os"
	"strings"
)

type Config struct {
	Port            string
	Env             string
	IsProd          bool
	DatabaseURL     string
	DataDir         string
	JWTSecret       string
	GoogleClientIDs []string
	AllowedOrigins  map[string]bool
	GeminiAPIKey    string
	GeminiModel     string
	GeminiTTSModel  string
}

func Load() (*Config, error) {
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
	geminiTTSModel := strings.TrimSpace(os.Getenv("GEMINI_TTS_MODEL"))
	if geminiTTSModel == "" {
		geminiTTSModel = "gemini-2.5-flash-preview-tts"
	}

	var googleClientIDs []string
	if rawIDs := os.Getenv("GOOGLE_WEB_CLIENT_ID"); rawIDs != "" {
		for _, id := range strings.Split(rawIDs, ",") {
			if clean := strings.TrimSpace(id); clean != "" {
				googleClientIDs = append(googleClientIDs, clean)
			}
		}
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
		Port:            port,
		Env:             envMode,
		IsProd:          isProd,
		DatabaseURL:     databaseURL,
		DataDir:         dataDir,
		JWTSecret:       jwtSecret,
		GoogleClientIDs: googleClientIDs,
		AllowedOrigins:  allowedOrigins,
		GeminiAPIKey:    strings.TrimSpace(os.Getenv("GEMINI_API_KEY")),
		GeminiModel:     geminiModel,
		GeminiTTSModel:  geminiTTSModel,
	}, nil
}
