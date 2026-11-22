package http

import (
	"errors"

	"github.com/gofiber/fiber/v2"
	"poland-backend/internal/service"
)

type CoachHandler struct {
	svc *service.CoachService
}

func NewCoachHandler(svc *service.CoachService) *CoachHandler {
	return &CoachHandler{svc: svc}
}

func (h *CoachHandler) GetSettings(c *fiber.Ctx) error {
	settings, err := h.svc.GetSettings(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(settings)
}

func (h *CoachHandler) UpdateSettings(c *fiber.Ctx) error {
	var req service.UpdateCoachSettingsInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار تنظیمات نامعتبر است"})
	}
	settings, err := h.svc.UpdateSettings(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(settings)
}

func (h *CoachHandler) AnalyzeProvider(c *fiber.Ctx) error {
	var req service.AnalyzeProviderInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست آنالیز نامعتبر است"})
	}
	settings, err := h.svc.AnalyzeProviderModels(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(settings)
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

func (h *CoachHandler) SendMessage(c *fiber.Ctx) error {
	var req service.SendCoachMessageInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار پیام نامعتبر است"})
	}
	res, err := h.svc.SendMessage(c.UserContext(), currentUserID(c), c.Params("id"), req)
	if err != nil {
		var unavail *service.ModelUnavailableError
		if errors.As(err, &unavail) {
			return c.Status(fiber.StatusUnprocessableEntity).JSON(fiber.Map{
				"error":            unavail.Message,
				"modelUnavailable": true,
				"provider":         unavail.Provider,
				"model":            unavail.Model,
			})
		}
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(res)
}
