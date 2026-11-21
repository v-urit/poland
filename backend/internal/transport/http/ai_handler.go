package http

import (
	"encoding/json"

	"github.com/gofiber/fiber/v2"
	"poland-backend/internal/service"
)

type AIHandler struct {
	aiSvc *service.AIService
}

func NewAIHandler(aiSvc *service.AIService) *AIHandler {
	return &AIHandler{aiSvc: aiSvc}
}

func (h *AIHandler) ExplainMistake(c *fiber.Ctx) error {
	var req struct {
		TargetLanguage string `json:"targetLanguage"`
		Question       string `json:"question"`
		UserAnswer     string `json:"userAnswer"`
		CorrectAnswer  string `json:"correctAnswer"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	reply, err := h.aiSvc.ExplainMistake(c.UserContext(), req.TargetLanguage, req.Question, req.UserAnswer, req.CorrectAnswer)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"reply": reply})
}

func (h *AIHandler) RoleplayChat(c *fiber.Ctx) error {
	var req struct {
		TargetLanguage string `json:"targetLanguage"`
		Scenario       string `json:"scenario"`
		History        string `json:"history"`
		Message        string `json:"message"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	reply, err := h.aiSvc.RoleplayChat(c.UserContext(), req.TargetLanguage, req.Scenario, req.History, req.Message)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"reply": reply})
}

func (h *AIHandler) GeneratePractice(c *fiber.Ctx) error {
	var req struct {
		TargetLanguage string `json:"targetLanguage"`
		Topic          string `json:"topic"`
		Level          string `json:"level"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	rawJSON, err := h.aiSvc.GeneratePracticeJSON(c.UserContext(), req.TargetLanguage, req.Topic, req.Level)
	if err != nil {
		return writeServiceError(c, err)
	}
	var parsed map[string]any
	if err := json.Unmarshal([]byte(rawJSON), &parsed); err != nil {
		return c.Status(fiber.StatusOK).JSON(fiber.Map{"questions": []any{}})
	}
	return c.Status(fiber.StatusOK).JSON(parsed)
}

func (h *AIHandler) SynthesizeSpeech(c *fiber.Ctx) error {
	var req struct {
		Text        string `json:"text"`
		LanguageTag string `json:"languageTag"`
		Slow        bool   `json:"slow"`
		VoiceName   string `json:"voiceName"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	res, err := h.aiSvc.SynthesizeSpeech(c.UserContext(), req.Text, req.LanguageTag, req.VoiceName, req.Slow)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(res)
}
