package http

import (
	"net/url"
	"strings"

	"github.com/gofiber/fiber/v2"
	"poland-backend/internal/domain"
	"poland-backend/internal/service"
)

type LearningHandler struct {
	svc *service.LearningService
}

func NewLearningHandler(svc *service.LearningService) *LearningHandler {
	return &LearningHandler{svc: svc}
}

func (h *LearningHandler) GetProfile(c *fiber.Ctx) error {
	profile, err := h.svc.GetProfile(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(profile)
}

func (h *LearningHandler) SyncProfile(c *fiber.Ctx) error {
	var req domain.ProfileSyncInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار داده نامعتبر است"})
	}
	profile, err := h.svc.SyncProfile(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(profile)
}

func (h *LearningHandler) CompleteLesson(c *fiber.Ctx) error {
	var req domain.LessonCompleteInput
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	profile, becameGolden, err := h.svc.CompleteLesson(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"profile":      profile,
		"becameGolden": becameGolden,
	})
}

func (h *LearningHandler) RecoverFreeHeart(c *fiber.Ctx) error {
	profile, err := h.svc.RecoverFreeHeart(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"profile": profile,
		"message": "۱ جان رایگان امروز با موفقیت بازیابی شد!",
	})
}

func (h *LearningHandler) UpsertMistake(c *fiber.Ctx) error {
	var req domain.MistakeDTO
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار کارت مرور نامعتبر است"})
	}
	saved, err := h.svc.UpsertMistake(c.UserContext(), currentUserID(c), req)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(saved)
}

func (h *LearningHandler) DeleteMistake(c *fiber.Ctx) error {
	rawKey := c.Params("key")
	key, err := url.PathUnescape(rawKey)
	if err != nil || key == "" {
		key = rawKey
	}
	if err := h.svc.DeleteMistake(c.UserContext(), currentUserID(c), key); err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"status": "deleted"})
}

func (h *LearningHandler) WeeklyLeaderboard(c *fiber.Ctx) error {
	tier, entries, err := h.svc.WeeklyLeaderboard(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"leagueTier": tier,
		"entries":    entries,
	})
}

func (h *LearningHandler) ListFriends(c *fiber.Ctx) error {
	code, friends, err := h.svc.ListFriends(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"myFriendCode": code,
		"friends":      friends,
	})
}

func (h *LearningHandler) AddFriend(c *fiber.Ctx) error {
	var req struct {
		Query      string `json:"query"`
		FriendCode string `json:"friendCode"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	q := req.Query
	if q == "" {
		q = req.FriendCode
	}
	added, err := h.svc.AddFriend(c.UserContext(), currentUserID(c), q)
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"added": added})
}

func (h *LearningHandler) NudgeFriend(c *fiber.Ctx) error {
	var req struct {
		TargetUserID string `json:"targetUserId"`
		Message      string `json:"message"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "درخواست نامعتبر"})
	}
	if err := h.svc.NudgeFriend(c.UserContext(), currentUserID(c), req.TargetUserID, req.Message); err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{"status": "sent"})
}

func (h *LearningHandler) SetAvatar(c *fiber.Ctx) error {
	var req struct {
		PresetID    string `json:"presetId"`
		ImageBase64 string `json:"imageBase64"`
	}
	if err := c.BodyParser(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "ساختار درخواست عکس پروفایل نامعتبر است"})
	}
	uid := currentUserID(c)
	var (
		profile domain.PublicUserProfile
		err     error
	)
	if strings.TrimSpace(req.PresetID) != "" {
		profile, err = h.svc.SetPresetAvatar(c.UserContext(), uid, req.PresetID)
	} else if strings.TrimSpace(req.ImageBase64) != "" {
		profile, err = h.svc.UploadCustomAvatar(c.UserContext(), uid, req.ImageBase64)
	} else {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{"error": "لطفاً یک تصویر پیش‌فرض یا فایل عکس ارسال کنید"})
	}
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"avatarUrl": profile.AvatarURL,
		"profile":   profile,
	})
}

func (h *LearningHandler) RemoveAvatar(c *fiber.Ctx) error {
	deletedFromServer, profile, err := h.svc.RemoveAvatar(c.UserContext(), currentUserID(c))
	if err != nil {
		return writeServiceError(c, err)
	}
	return c.Status(fiber.StatusOK).JSON(fiber.Map{
		"deletedFromServer": deletedFromServer,
		"avatarUrl":         profile.AvatarURL,
		"profile":           profile,
	})
}

func (h *LearningHandler) ServeCustomAvatar(c *fiber.Ctx) error {
	targetPath, err := h.svc.ResolveCustomAvatarFile(c.Params("filename"))
	if err != nil {
		return writeServiceError(c, err)
	}
	c.Set("X-Content-Type-Options", "nosniff")
	c.Set("Cache-Control", "public, max-age=86400")
	return c.SendFile(targetPath)
}
