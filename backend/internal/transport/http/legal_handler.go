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
		"status":      status,
		"service":     "mestra-fiber-postgres-backend",
		"version":     "2.1.0",
		"dbReady":     dbReady,
		"aiReady":     h.aiSvc.Ready(),
		"smsOtpReady": h.authSvc.SmsOtpConfigured(),
		"time":        time.Now().UTC().Format(time.RFC3339),
	})
}

func (h *LegalHandler) PrivacyPolicy(c *fiber.Ctx) error {
	c.Set("Content-Type", "text/html; charset=utf-8")
	return c.SendString(`<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>سیاست حریم خصوصی — اپلیکیشن مِسترا (Mestra)</title>
<style>body{font-family:Tahoma,sans-serif;max-width:760px;margin:32px auto;padding:0 18px;line-height:1.9;color:#1f2937}h1{color:#111827}h2{color:#0f172a;margin-top:24px}</style>
</head>
<body>
<h1>سیاست حریم خصوصی اپلیکیشن یادگیری زبان مِسترا (Mestra)</h1>
<p>اپلیکیشن مِسترا (mestra.ir) به حریم خصوصی کاربران احترام می‌گذارد و تنها حداقل داده‌های لازم برای یادگیری ۹ زبان زنده دنیا (سطح A1 تا C2) و همگام‌سازی پیشرفت یادگیری را روی پایگاه‌داده امن PostgreSQL ذخیره می‌کند.</p>
<h2>۱. اطلاعات جمع‌آوری‌شده</h2>
<ul>
<li><b>شماره موبایل (ورود با کد تأیید پیامکی):</b> صرفاً برای احراز هویت امن، ایجاد حساب کاربری و بازیابی پیشرفت یادگیری شما استفاده می‌شود و هرگز در اختیار اشخاص ثالث قرار نمی‌گیرد.</li>
<li><b>پیشرفت یادگیری:</b> دروس تکمیل‌شده، کارت‌های مرور اشتباهات، مأموریت‌های روزانه، امتیازهای تجربه (XP)، لیگ هفتگی و لیست دوستان.</li>
<li><b>میکروفون و تمرین گفتاری:</b> دسترسی میکروفون تنها به درخواست کاربر برای بررسی لحظه‌ای تلفظ استفاده می‌شود و صدای شما روی سرور ذخیره نمی‌شود.</li>
<li><b>تصویر پروفایل:</b> در صورت انتخاب یا آپلود عکس اختصاصی، هر زمان که تصویر را حذف کنید، فایل آن به‌صورت کامل از سرور پاک می‌شود.</li>
</ul>
<h2>۲. امنیت داده‌ها</h2>
<p>تمامی ارتباطات اپلیکیشن با سرور مِسترا از طریق رمزنگاری HTTPS (TLS) انجام می‌شود و کلیدهای سرویس‌های پیامکی و هوش مصنوعی به‌طور انحصاری روی سرور نگهداری می‌شوند.</p>
<h2>۳. حذف دائمی حساب کاربری و تماس با پشتیبانی</h2>
<p>شما می‌توانید در هر زمان از داخل اپلیکیشن یا از طریق صفحه <a href="/account-deletion">حذف حساب کاربری</a> درخواست حذف کامل حساب و داده‌های خود را ثبت کنید. برای ارتباط با پشتیبانی می‌توانید به ایمیل <b>support@mestra.ir</b> پیام ارسال کنید.</p>
</body>
</html>`)
}

func (h *LegalHandler) AccountDeletion(c *fiber.Ctx) error {
	c.Set("Content-Type", "text/html; charset=utf-8")
	return c.SendString(`<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>حذف حساب کاربری — اپلیکیشن مِسترا (Mestra)</title>
<style>body{font-family:Tahoma,sans-serif;max-width:720px;margin:32px auto;padding:0 18px;line-height:1.9;color:#1f2937}h1{color:#dc2626}</style>
</head>
<body>
<h1>راهنمای حذف دائمی حساب کاربری در مِسترا (Mestra)</h1>
<p>برای حذف کامل و فوری حساب کاربری و تمام داده‌های مرتبط (شماره موبایل، پیشرفت دروس، کارت‌های مرور اشتباهات، امتیازها و لیست دوستان):</p>
<ol>
<li>اپلیکیشن مِسترا را باز کنید و وارد تب <b>پروفایل</b> شوید.</li>
<li>در بخش حساب کاربری، روی گزینه <b>«حذف دائمی حساب کاربری و داده‌ها»</b> بزنید و تأیید کنید.</li>
<li>تمامی اطلاعات شما به‌صورت آنی و غیرقابل بازگشت از پایگاه‌داده PostgreSQL و دستگاه پاک می‌شود.</li>
</ol>
<p>در صورت دسترسی نداشتن به اپلیکیشن، می‌توانید با ارسال شماره موبایل ثبت‌شده به ایمیل <b>support@mestra.ir</b> درخواست حذف دائمی حساب خود را ثبت کنید.</p>
</body>
</html>`)
}
