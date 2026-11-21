package http

import (
	"time"

	"github.com/gofiber/fiber/v2"
	"github.com/gofiber/fiber/v2/middleware/limiter"
	"github.com/gofiber/fiber/v2/middleware/logger"
	"github.com/gofiber/fiber/v2/middleware/recover"
	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/config"
	"poland-backend/internal/service"
)

func NewRouter(
	cfg *config.Config,
	pool *pgxpool.Pool,
	authSvc *service.AuthService,
	learningSvc *service.LearningService,
	aiSvc *service.AIService,
) *fiber.App {
	app := fiber.New(fiber.Config{
		AppName:      "Poland Language Backend (Fiber + PostgreSQL)",
		BodyLimit:    1 * 1024 * 1024, // 1 MB max body
		ReadTimeout:  30 * time.Second,
		WriteTimeout: 90 * time.Second,
		IdleTimeout:  120 * time.Second,
		ProxyHeader:  "X-Forwarded-For",
	})

	app.Use(recover.New())
	app.Use(logger.New())
	app.Use(SecurityHeadersMiddleware(cfg.IsProd, cfg.AllowedOrigins))

	authLimiter := limiter.New(limiter.Config{
		Max:        25,
		Expiration: time.Minute,
		LimitReached: func(c *fiber.Ctx) error {
			return c.Status(fiber.StatusTooManyRequests).JSON(fiber.Map{
				"error": "تعداد درخواست‌ها زیاد است؛ کمی بعد دوباره تلاش کنید",
			})
		},
	})

	aiLimiter := limiter.New(limiter.Config{
		Max:        90,
		Expiration: time.Minute,
		LimitReached: func(c *fiber.Ctx) error {
			return c.Status(fiber.StatusTooManyRequests).JSON(fiber.Map{
				"error": "محدودیت نرخ درخواست هوش مصنوعی و صدا؛ لحظه‌ای صبر کنید",
			})
		},
	})

	legalH := NewLegalHandler(pool, authSvc, aiSvc)
	authH := NewAuthHandler(authSvc)
	learnH := NewLearningHandler(learningSvc)
	aiH := NewAIHandler(aiSvc)

	// Health & Store-Compliance Legal Pages
	app.Get("/health", legalH.Health)
	app.Get("/privacy", legalH.PrivacyPolicy)
	app.Get("/account-deletion", legalH.AccountDeletion)

	v1 := app.Group("/api/v1")

	// Public Auth endpoints
	authGroup := v1.Group("/auth", authLimiter)
	authGroup.Post("/google", authH.GoogleAuth)
	authGroup.Post("/register", authH.Register)
	authGroup.Post("/login", authH.Login)

	// Protected User, Learning Progress, Review Cards (Mistakes) & Social endpoints
	protected := v1.Group("", JWTAuthMiddleware(cfg.JWTSecret))
	protected.Delete("/account", authH.DeleteAccount)
	protected.Get("/profile", learnH.GetProfile)
	protected.Put("/profile", learnH.SyncProfile)
	protected.Post("/progress/lesson", learnH.CompleteLesson)
	protected.Post("/mistakes", learnH.UpsertMistake)
	protected.Delete("/mistakes/:key", learnH.DeleteMistake)
	protected.Get("/leaderboard/weekly", learnH.WeeklyLeaderboard)
	protected.Get("/friends", learnH.ListFriends)
	protected.Post("/friends/add", learnH.AddFriend)
	protected.Post("/friends/nudge", learnH.NudgeFriend)

	// Smart Panda Coach & 7-Language Studio TTS
	v1.Post("/coach/explain", aiLimiter, aiH.ExplainMistake)
	v1.Post("/coach/chat", aiLimiter, aiH.RoleplayChat)
	v1.Post("/coach/practice", aiLimiter, aiH.GeneratePractice)
	v1.Post("/tts", aiLimiter, aiH.SynthesizeSpeech)

	return app
}
