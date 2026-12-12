package http

import (
	"os"
	"path/filepath"
	"time"

	"github.com/gofiber/fiber/v2"
	"github.com/gofiber/fiber/v2/middleware/limiter"
	"github.com/gofiber/fiber/v2/middleware/logger"
	"github.com/gofiber/fiber/v2/middleware/recover"
	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/config"
	"poland-backend/internal/service"
)

func resolveStaticAudioDir(dataDir string) string {
	candidates := []string{
		filepath.Join(dataDir, "static_audio"),
		filepath.Join(".", "assets", "audio"),
		filepath.Join("..", "public", "audio"),
	}
	for _, dir := range candidates {
		if st, err := os.Stat(dir); err == nil && st.IsDir() {
			return dir
		}
	}
	return candidates[0]
}

func NewRouter(
	cfg *config.Config,
	pool *pgxpool.Pool,
	authSvc *service.AuthService,
	learningSvc *service.LearningService,
	aiSvc *service.AIService,
	coachSvc *service.CoachService,
) *fiber.App {
	app := fiber.New(fiber.Config{
		AppName:      "Poland Language Backend (Fiber + PostgreSQL)",
		BodyLimit:    3 * 1024 * 1024, // 3 MB max body (supports 1.5 MB base64 profile photos)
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
	coachH := NewCoachHandler(coachSvc)

	// Health & Store-Compliance Legal Pages
	app.Get("/health", legalH.Health)
	app.Get("/privacy", legalH.PrivacyPolicy)
	app.Get("/account-deletion", legalH.AccountDeletion)

	// Pre-generated per-language static studio MP3 packs (/audio/<lang>/<clipId>.mp3 & packs/<level>.polpack)
	staticAudioDir := resolveStaticAudioDir(cfg.DataDir)
	polpackSrv := NewPolpackAudioServer(staticAudioDir)
	app.Get("/audio/:lang/:file", polpackSrv.ServeClip)
	app.Static("/audio", staticAudioDir, fiber.Static{
		MaxAge: 31536000,
	})

	v1 := app.Group("/api/v1")

	// Public Auth endpoints
	authGroup := v1.Group("/auth", authLimiter)
	authGroup.Get("/otp/status", authH.OtpStatus)
	authGroup.Post("/otp/send", authH.SendPhoneOTP)
	authGroup.Post("/otp/verify", authH.VerifyPhoneOTP)
	authGroup.Post("/google", authH.GoogleAuth)
	authGroup.Post("/register", authH.Register)
	authGroup.Post("/login", authH.Login)
	authGroup.Post("/phone", authH.PhoneAuth)

	// Custom uploaded user profile photos (strictly sanitized & confined)
	v1.Get("/avatars/custom/:filename", learnH.ServeCustomAvatar)

	// Protected User, Learning Progress, Daily Heart Recovery, Social & Private Smart Coach endpoints
	protected := v1.Group("", JWTAuthMiddleware(cfg.JWTSecret))
	protected.Delete("/account", authH.DeleteAccount)
	protected.Get("/profile", learnH.GetProfile)
	protected.Put("/profile", learnH.SyncProfile)
	protected.Post("/profile/avatar", learnH.SetAvatar)
	protected.Delete("/profile/avatar", learnH.RemoveAvatar)
	protected.Post("/progress/lesson", learnH.CompleteLesson)
	protected.Post("/hearts/recover-free", learnH.RecoverFreeHeart)
	protected.Post("/mistakes", learnH.UpsertMistake)
	protected.Delete("/mistakes/:key", learnH.DeleteMistake)
	protected.Get("/leaderboard/weekly", learnH.WeeklyLeaderboard)
	protected.Get("/friends", learnH.ListFriends)
	protected.Post("/friends/add", learnH.AddFriend)
	protected.Post("/friends/nudge", learnH.NudgeFriend)

	// Managed Kaya AI (GLM 5.3 Flash) Smart Coach — server-enforced quota & rate limits (no user BYOK keys)
	protected.Get("/coach/quota", coachH.GetQuota)
	protected.Post("/coach/managed-chat", aiLimiter, coachH.SendManagedChat)
	protected.Get("/coach/conversations", coachH.ListConversations)
	protected.Post("/coach/conversations", coachH.CreateConversation)
	protected.Get("/coach/conversations/:id", coachH.GetConversation)
	protected.Patch("/coach/conversations/:id", coachH.UpdateConversation)
	protected.Delete("/coach/conversations/:id", coachH.DeleteConversation)
	protected.Post("/coach/conversations/:id/messages", aiLimiter, coachH.SendMessage)

	// Auxiliary Coach helpers (also routed via Kaya GLM 5.3 Flash)
	v1.Post("/coach/explain", aiLimiter, aiH.ExplainMistake)
	v1.Post("/coach/chat", aiLimiter, aiH.RoleplayChat)
	v1.Post("/coach/practice", aiLimiter, aiH.GeneratePractice)

	return app
}
