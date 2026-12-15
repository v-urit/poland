package http

import (
	"github.com/gofiber/fiber/v2"
	"poland-backend/internal/service"
)

type AuthHandler struct {
	authSvc *service.AuthService
}

func NewAuthHandler(authSvc *service.AuthService) *AuthHandler {
	return &AuthHandler{authSvc: authSvc}
}

func (h *AuthHandler) OtpStatus(c *fiber.Ctx) error {
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"configured":            h.authSvc.SmsOtpConfigured(),
		"provider":              "melipayamak",
		"mode":                  h.authSvc.SmsOtpTransportMode(),
		"codeLength":            6,
		"ttlSeconds":            120,
		"resendCooldownSeconds": 60,
	})
}

func (h *AuthHandler) SendPhoneOTP(c *fiber.Ctx) error {
	var req struct {
		Phone string `json:"phone"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار درخواست نامعتبر است"})
	}
	res, err := h.authSvc.SendPhoneOTP(c.UserContext(), req.Phone, c.IP())
	if err != nil {
		if rateErr, ok := err.(*service.OtpRateLimitError); ok {
			return c.Status(fiber.StatusTooManyRequests).JSON(fiber.Map{
				"error":             rateErr.Message,
				"code":              rateErr.Code,
				"retryAfterSeconds": rateErr.RetryAfterSeconds,
			})
		}
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(res)
}

func (h *AuthHandler) VerifyPhoneOTP(c *fiber.Ctx) error {
	var req struct {
		Phone          string `json:"phone"`
		Code           string `json:"code"`
		DisplayName    string `json:"displayName"`
		ActiveCourseID string `json:"activeCourseId"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار درخواست نامعتبر است"})
	}
	res, err := h.authSvc.VerifyPhoneOTP(c.UserContext(), req.Phone, req.Code, req.DisplayName, req.ActiveCourseID)
	if err != nil {
		if rateErr, ok := err.(*service.OtpRateLimitError); ok {
			return c.Status(fiber.StatusTooManyRequests).JSON(fiber.Map{
				"error": rateErr.Message,
				"code":  rateErr.Code,
			})
		}
		return writeServiceError(c, err)
	}
	status := fiber.StatusOK
	if res.IsNewUser {
		status = fiber.StatusCreated
	}
	return c.Status(status).JSON(res)
}

func (h *AuthHandler) DeleteAccount(c *fiber.Ctx) error {
	uid := currentUserID(c)
	if err := h.authSvc.DeleteAccount(c.UserContext(), uid); err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"status":  "deleted",
		"message": "حساب کاربری و تمامی داده‌های شما به‌صورت دائمی از پایگاه‌داده حذف شد.",
	})
}
