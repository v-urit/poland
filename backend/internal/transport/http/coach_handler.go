package http

import (
	"errors"
	"strconv"
	"strings"

	"github.com/gofiber/fiber/v2"
	"poland-backend/internal/service"
)

type CoachHandler struct {
	svc *service.CoachService
}

func NewCoachHandler(svc *service.CoachService) *CoachHandler {
	return &CoachHandler{svc: svc}
}

func (h *CoachHandler) GetQuota(c *fiber.Ctx) error {
	quota, err := h.svc.GetQuota(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(quota)
}

func (h *CoachHandler) ListConversations(c *fiber.Ctx) error {
	convs, err := h.svc.ListConversations(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"conversations": convs})
}

func (h *CoachHandler) CreateConversation(c *fiber.Ctx) error {
	var req service.CreateConversationInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار گفتگوی جدید نامعتبر است"})
	}
	conv, err := h.svc.CreateConversation(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusCreated).JSON(conv)
}

func (h *CoachHandler) GetConversation(c *fiber.Ctx) error {
	conv, msgs, err := h.svc.GetConversationWithMessages(c.UserContext(), currentUserID(c), c.Params("id"))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"conversation": conv,
		"messages":     msgs,
	})
}

func (h *CoachHandler) UpdateConversation(c *fiber.Ctx) error {
	var req service.UpdateConversationInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست به‌روزرسانی گفتگو نامعتبر است"})
	}
	conv, err := h.svc.UpdateConversation(c.UserContext(), currentUserID(c), c.Params("id"), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(conv)
}

func (h *CoachHandler) DeleteConversation(c *fiber.Ctx) error {
	if err := h.svc.DeleteConversation(c.UserContext(), currentUserID(c), c.Params("id")); err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"status": "deleted"})
}

func resolveHeaderRequestID(c *fiber.Ctx, bodyReqID string) string {
	if clean := strings.TrimSpace(bodyReqID); clean != "" {
		return clean
	}
	if idem := strings.TrimSpace(c.Get("X-Idempotency-Key")); idem != "" {
		return idem
	}
	return strings.TrimSpace(c.Get("X-Request-Id"))
}

func writeCoachLimitOrServiceError(c *fiber.Ctx, err error) error {
	var limitErr *service.CoachLimitError
	if errors.As(err, &limitErr) {
		if limitErr.RequestID != "" {
			c.Set("X-Request-Id", limitErr.RequestID)
		}
		if limitErr.RetryAfterSeconds > 0 {
			c.Set("Retry-After", strconv.Itoa(limitErr.RetryAfterSeconds))
		}
		status := fiber.StatusTooManyRequests
		if limitErr.Code == "SUBSCRIPTION_REQUIRED" {
			status = fiber.StatusForbidden
		}
		return c.Status(status).JSON(fiber.Map{
			"error":             limitErr.Message,
			"code":              limitErr.Code,
			"requestId":         limitErr.RequestID,
			"retryAfterSeconds": limitErr.RetryAfterSeconds,
			"quota":             limitErr.Quota,
		})
	}
	return writeServiceError(c, err)
}

func (h *CoachHandler) SendMessage(c *fiber.Ctx) error {
	var req service.SendCoachMessageInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار پیام نامعتبر است"})
	}
	req.RequestID = resolveHeaderRequestID(c, req.RequestID)
	res, err := h.svc.SendMessage(c.UserContext(), currentUserID(c), c.Params("id"), req)
	if err != nil {
		return writeCoachLimitOrServiceError(c, err)
	}
	if res.RequestID != "" {
		c.Set("X-Request-Id", res.RequestID)
	}
	return c.Status(fiber.StatusOK).JSON(res)
}

func (h *CoachHandler) SendManagedChat(c *fiber.Ctx) error {
	var req service.ManagedChatInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار پیام نامعتبر است"})
	}
	req.RequestID = resolveHeaderRequestID(c, req.RequestID)
	res, err := h.svc.SendManagedChat(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeCoachLimitOrServiceError(c, err)
	}
	if res.RequestID != "" {
		c.Set("X-Request-Id", res.RequestID)
	}
	return c.Status(fiber.StatusOK).JSON(res)
}

// Keep older Android roleplay clients on the same ledger as saved chats.
func (h *CoachHandler) Roleplay(c *fiber.Ctx) error {
	var req struct{ TargetLanguage, Scenario, History, Message string }
	if err := c.BodyParser(&req); err != nil {
		return c.SendStatus(fiber.StatusBadRequest)
	}
	res, err := h.svc.SendManagedChat(c.UserContext(), currentUserID(c), service.ManagedChatInput{
		RequestID: resolveHeaderRequestID(c, ""), TargetLanguage: req.TargetLanguage,
		ContextPrompt: req.Scenario + "\n" + req.History, Message: req.Message,
	})
	if err != nil {
		return writeCoachLimitOrServiceError(c, err)
	}
	return c.JSON(res)
}
