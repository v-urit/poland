package http

import (
	"time"

	"github.com/gofiber/fiber/v2"
	"github.com/jackc/pgx/v5/pgxpool"
	"poland-backend/internal/service"
)

type LegalHandler struct {
	pool    *pgxpool.Pool
	authSvc *service.AuthService
	aiSvc   *service.AIService
}

func NewLegalHandler(pool *pgxpool.Pool, authSvc *service.AuthService, aiSvc *service.AIService) *LegalHandler {
	return &LegalHandler{pool: pool, authSvc: authSvc, aiSvc: aiSvc}
}

func (h *LegalHandler) Health(c *fiber.Ctx) error {
	dbReady := h.pool != nil && h.pool.Ping(c.UserContext()) == nil
	status := "ok"
	code := fiber.StatusOK
	if !dbReady {
		status = "degraded"
		code = fiber.StatusServiceUnavailable
	}
	return c.Status(code).JSON(fiber.Map{
		"status":          status,
		"service":         "poland-fiber-postgres-backend",
		"version":         "2.0.0",
		"dbReady":         dbReady,
		"aiReady":         h.aiSvc.Ready(),
		"googleAuthReady": h.authSvc.GoogleConfigured(),
		"time":            time.Now().UTC().Format(time.RFC3339),
	})
}

func (h *LegalHandler) PrivacyPolicy(c *fiber.Ctx) error {
	c.Set("Content-Type", "text/html; charset=utf-8")
	return c.SendString(`<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>سیاست حریم خصوصی — اپلیکیشن پولند (Poland)</title>
<style>body{font-family:Tahoma,sans-serif;max-width:760px;margin:32px auto;padding:0 18px;line-height:1.9;color:#1f2937}h1{color:#16a34a}h2{color:#0f172a;margin-top:24px}</style>
</head>
<body>
<h1>سیاست حریم خصوصی اپلیکیشن یادگیری زبان پولند (Poland)</h1>
<p>اپلیکیشن پولند به حریم خصوصی کاربران احترام می‌گذارد و تنها حداقل داده‌های لازم برای یادگیری ۷ زبان (A1 تا C2) و همگام‌سازی پیشرفت را روی پایگاه‌داده PostgreSQL ذخیره می‌کند.</p>
<h2>۱. اطلاعات جمع‌آوری‌شده</h2>
<ul>
<li>اطلاعات ورود با حساب گوگل (نام، ایمیل و تصویر پروفایل) صرفاً برای ایجاد حساب و بازیابی پیشرفت روی دستگاه‌های جدید.</li>
<li>پیشرفت دروس، کارت‌های مرور اشتباهات، مأموریت‌های روزانه، امتیازهای تجربه (XP)، لیگ هفتگی و لیست دوستان.</li>
<li>صدای تمرین گفتاری صرفاً در لحظه بررسی تلفظ استفاده می‌شود و روی سرور ذخیره نمی‌شود.</li>
</ul>
<h2>۲. امنیت داده‌ها</h2>
<p>تمامی ارتباطات از طریق رمزنگاری HTTPS (TLS) انجام می‌شود، رمزهای عبور به‌صورت هش‌شده ذخیره می‌شوند و کلیدهای سرویس هوش مصنوعی هرگز داخل اپلیکیشن قرار نمی‌گیرند.</p>
<h2>۳. حذف دائمی حساب کاربری</h2>
<p>شما می‌توانید در هر زمان از داخل اپلیکیشن (بخش پروفایل ← حذف دائمی حساب کاربری) کل حساب و داده‌های خود را برای همیشه از سرور پاک کنید.</p>
</body>
</html>`)
}

func (h *LegalHandler) AccountDeletion(c *fiber.Ctx) error {
	c.Set("Content-Type", "text/html; charset=utf-8")
	return c.SendString(`<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>حذف حساب کاربری — اپلیکیشن پولند (Poland)</title>
<style>body{font-family:Tahoma,sans-serif;max-width:720px;margin:32px auto;padding:0 18px;line-height:1.9;color:#1f2937}h1{color:#dc2626}</style>
</head>
<body>
<h1>راهنمای حذف دائمی حساب کاربری در پولند (Poland)</h1>
<p>برای حذف کامل و فوری حساب کاربری و تمام داده‌های مرتبط (ایمیل، پیشرفت دروس، کارت‌های مرور اشتباهات، امتیازها و لیست دوستان):</p>
<ol>
<li>اپلیکیشن پولند را باز کنید و وارد تب <b>پروفایل</b> شوید.</li>
<li>در بخش حساب کاربری، روی گزینه <b>«حذف دائمی حساب کاربری و داده‌ها»</b> بزنید و تأیید کنید.</li>
<li>تمامی اطلاعات شما به‌صورت آنی و غیرقابل بازگشت از پایگاه‌داده PostgreSQL و دستگاه پاک می‌شود.</li>
</ol>
</body>
</html>`)
}
