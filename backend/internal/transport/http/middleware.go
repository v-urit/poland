package http

import (
	"errors"
	"strings"

	"github.com/gofiber/fiber/v2"
	"poland-backend/internal/auth"
	"poland-backend/internal/service"
)

const localUserIDKey = "user_id"

func SecurityHeadersMiddleware(isProd bool, allowedOrigins map[string]bool) fiber.Handler {
	return func(c *fiber.Ctx) error {
		c.Set("X-Content-Type-Options", "nosniff")
		c.Set("X-Frame-Options", "DENY")
		c.Set("Referrer-Policy", "no-referrer")
		c.Set("Permissions-Policy", "geolocation=(), microphone=(), camera=()")
		if isProd {
			c.Set("Strict-Transport-Security", "max-age=31536000; includeSubDomains")
		}

		origin := strings.TrimSpace(c.Get("Origin"))
		c.Vary("Origin")
		if origin != "" && allowedOrigins[origin] {
			c.Set("Access-Control-Allow-Origin", origin)
			c.Set("Access-Control-Allow-Headers", "Content-Type, Authorization, X-Coach-User, X-Idempotency-Key, X-Request-Id")
			c.Set("Access-Control-Expose-Headers", "X-Request-Id, Retry-After")
			c.Set("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		}
		if c.Method() == fiber.MethodOptions {
			return c.SendStatus(fiber.StatusNoContent)
		}
		return c.Next()
	}
}

func JWTAuthMiddleware(jwtSecret string) fiber.Handler {
	return func(c *fiber.Ctx) error {
		authHeader := c.Get("Authorization")
		if !strings.HasPrefix(authHeader, "Bearer ") {
			return c.Status(fiber.StatusUnauthorized).JSON(fiber.Map{"error": "احراز هویت نامعتبر"})
		}
		uid, err := auth.VerifyJWT(strings.TrimPrefix(authHeader, "Bearer "), jwtSecret)
		if err != nil {
			return c.Status(fiber.StatusUnauthorized).JSON(fiber.Map{"error": "نشست کاربری منقضی شده یا نامعتبر است"})
		}
		c.Locals(localUserIDKey, uid)
		return c.Next()
	}
}

func currentUserID(c *fiber.Ctx) string {
	uid, _ := c.Locals(localUserIDKey).(string)
	return uid
}

func writeServiceError(c *fiber.Ctx, err error) error {
	var appErr *service.AppError
	if errors.As(err, &appErr) {
		switch {
		case errors.Is(appErr.Kind, service.ErrInvalidInput):
			return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": appErr.Message})
		case errors.Is(appErr.Kind, service.ErrUnauthorized):
			return c.Status(fiber.StatusUnauthorized).JSON(fiber.Map{"error": appErr.Message})
		case errors.Is(appErr.Kind, service.ErrForbidden):
			return c.Status(fiber.StatusForbidden).JSON(fiber.Map{"error": appErr.Message})
		case errors.Is(appErr.Kind, service.ErrNotFound):
			return c.Status(fiber.StatusNotFound).JSON(fiber.Map{"error": appErr.Message})
		case errors.Is(appErr.Kind, service.ErrConflict):
			return c.Status(fiber.StatusConflict).JSON(fiber.Map{"error": appErr.Message})
		case errors.Is(appErr.Kind, service.ErrServiceUnavail):
			return c.Status(fiber.StatusServiceUnavailable).JSON(fiber.Map{"error": appErr.Message})
		}
	}
	return c.Status(fiber.StatusInternalServerError).JSON(fiber.Map{"error": "خطای داخلی سرور"})
}
