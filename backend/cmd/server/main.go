package main

import (
	"context"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/auth"
	"poland-backend/internal/config"
	"poland-backend/internal/db"
	"poland-backend/internal/db/sqlc"
	"poland-backend/internal/service"
	httptransport "poland-backend/internal/transport/http"
)

func main() {
	cfg, err := config.Load()
	if err != nil {
		log.Fatalf("FATAL config error: %v", err)
	}

	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()

	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("FATAL failed to create PostgreSQL pool: %v", err)
	}
	defer pool.Close()

	// Wait briefly for PostgreSQL readiness during container startup
	var pingErr error
	for attempt := 1; attempt <= 10; attempt++ {
		if pingErr = pool.Ping(ctx); pingErr == nil {
			break
		}
		log.Printf("Waiting for PostgreSQL (attempt %d/10): %v", attempt, pingErr)
		time.Sleep(2 * time.Second)
	}
	if pingErr != nil {
		log.Fatalf("FATAL PostgreSQL unreachable: %v", pingErr)
	}

	if err := db.RunMigrations(ctx, pool); err != nil {
		log.Fatalf("FATAL migration error: %v", err)
	}

	queries := sqlc.New(pool)
	httpClient := &http.Client{Timeout: 60 * time.Second}
	googleVerifier := auth.NewGoogleTokenVerifier(cfg.GoogleClientIDs, httpClient)

	learningSvc := service.NewLearningService(pool, queries)
	otpManager := service.NewMelipayamakOtpManager(service.MelipayamakConfig{
		APIKey:   cfg.MelipayamakAPIKey,
		Username: cfg.MelipayamakUsername,
		Password: cfg.MelipayamakPassword,
		BodyID:   cfg.MelipayamakBodyID,
	}, cfg.JWTSecret, httpClient)
	authSvc := service.NewAuthService(queries, cfg.JWTSecret, googleVerifier, otpManager, learningSvc)
	aiSvc := service.NewAIService(
		cfg.KayaAPIKey,
		cfg.KayaBaseURL,
		cfg.KayaModel,
		cfg.GeminiAPIKey,
		cfg.GeminiModel,
		cfg.CoachMaxTokens,
		httpClient,
	)
	coachSvc := service.NewCoachService(pool, service.KayaCoachConfig{
		APIKey:               cfg.KayaAPIKey,
		BaseURL:              cfg.KayaBaseURL,
		Model:                cfg.KayaModel,
		ThinkingModel:        cfg.KayaThinkingModel,
		DailyLimit:           cfg.CoachDailyLimit,
		ThinkingDailyLimit:   cfg.CoachThinkingDailyLimit,
		RateLimitSeconds:     cfg.CoachRateLimitSeconds,
		MaxTokensStandard:    cfg.CoachMaxTokens,
		MaxTokensThinking:    cfg.CoachMaxTokensThinking,
		ThinkingBudgetTokens: cfg.CoachThinkingBudgetTokens,
		MaxConcurrent:        cfg.CoachMaxConcurrent,
	}, httpClient)

	app := httptransport.NewRouter(cfg, pool, authSvc, learningSvc, aiSvc, coachSvc)

	go func() {
		log.Printf("Poland Fiber + PostgreSQL backend listening on :%s (env=%s, smsOtpReady=%v, smsOtpMode=%s, aiReady=%v, kayaModel=%s)",
			cfg.Port, cfg.Env, authSvc.SmsOtpConfigured(), authSvc.SmsOtpTransportMode(), aiSvc.Ready(), cfg.KayaModel)
		if err := app.Listen(":" + cfg.Port); err != nil {
			log.Fatalf("server error: %v", err)
		}
	}()

	stop := make(chan os.Signal, 1)
	signal.Notify(stop, syscall.SIGINT, syscall.SIGTERM)
	<-stop

	log.Println("Shutting down Poland Fiber backend gracefully...")
	if err := app.ShutdownWithTimeout(10 * time.Second); err != nil {
		log.Printf("graceful shutdown error: %v", err)
	}
}
