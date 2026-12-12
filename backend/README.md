# سرور رسمی «مِسترا (Mestra / Poland)» — Go Fiber v2 + PostgreSQL 16 + Docker + HTTPS خودکار

این پوشه کل بک‌اند آماده تولید (Production-Ready) را شامل می‌شود:
- **سرویس API (Go Fiber v2):** احراز هویت، همگام‌سازی پیشرفت ۷ زبان، مربی هوشمند اُرا متصل به **کایا (`z-ai/glm-5.3-flash`)** با سهمیه‌بندی سه‌سطحی (`free` / `plus` / `pro`)، بودجه جداگانه Thinking، جلوگیری از تکرار درخواست (`Idempotency`) و قفل همزمانی کاربران.
- **پایگاه‌داده PostgreSQL 16:** اجرای خودکار تمام مایگریشن‌ها (`db/migrations/*.up.sql`) در بالا آمدن سرور، داخل شبکه داخلی ایزوله (پورت `5432` به اینترنت باز نیست).
- **پروکسی HTTPS خودکار (Caddy 2):** دریافت و تمدید خودکار گواهی SSL از Let's Encrypt، فشرده‌سازی `zstd/gzip` و مسدودسازی دسترسی مستقیم به فایل‌های حساس (`.env` و `.git`).

---

## ۱. راه‌اندازی تک‌دستوری روی VPS (اوبونتو / دبیان)

کافی است پروژه (یا پوشه `backend` به‌همراه `public/audio`) را روی سرور کپی کنی و همین یک دستور را اجرا کنی:

```bash
sudo bash backend/scripts/deploy_vps.sh
```

این اسکریپت به‌صورت خودکار همه کارهای زیر را انجام می‌دهد:
1. نصب خودکار **Docker** و **Docker Compose** (در صورت نصب نبودن).
2. تنظیم فایروال **UFW** (باز گذاشتن SSH و پورت‌های `80/443` و بستن سایر پورت‌ها).
3. ساخت فایل امن `backend/.env` با دسترسی `600` و تولید خودکار رمز قوی تصادفی برای **PostgreSQL** و **JWT**.
4. دریافت دامنه (یا `:80` برای تست با IP) و دریافت مخفیانه `KAYA_API_KEY` (بدون نمایش در ترمینال).
5. همگام‌سازی فایل‌های صوتی استاتیک (در صورت وجود `public/audio`).
6. فعال‌سازی بکاپ خودکار روزانه دیتابیس (ساعت ۰۳:۳۰ UTC، نگهداری ۱۴ روز اخیر).
7. ساخت و اجرای کامل کانتینرها و بررسی سلامت `/health`.

---

## ۲. دستورات مدیریت روزانه سرور (`manage.sh`)

```bash
# مشاهده وضعیت کانتینرها، رم، دیسک و سلامت سرور
sudo bash backend/scripts/manage.sh status

# مشاهده لاگ زنده API (یا postgres / caddy)
sudo bash backend/scripts/manage.sh logs poland-api

# آپدیت کد و ری‌استارت بدون از دست رفتن دیتابیس
sudo bash backend/scripts/manage.sh update

# بکاپ دستی فوری از دیتابیس
sudo bash backend/scripts/manage.sh backup

# بازیابی دیتابیس از فایل بکاپ
sudo bash backend/scripts/manage.sh restore backend/backups/mestra_YYYYMMDD_HHMMSS.sql.gz

# مشاهده مصرف امروز پیام‌ها و توکن‌های کایا به تفکیک طرح
sudo bash backend/scripts/manage.sh usage-today

# ارتقا یا تغییر اشتراک یک کاربر (free / plus / pro) به مدت ۳۰ روز
sudo bash backend/scripts/manage.sh set-tier user@example.com plus 30

# تعویض امن کلید کایا (بدون دستکاری دستی فایل)
sudo bash backend/scripts/manage.sh rotate-kaya-key
```

---

## ۳. بررسی سلامت سرور پس از نصب

```bash
curl https://api.yourdomain.com/health
```

خروجی سالم شامل `"status": "ok"`، `"dbReady": true` و `"aiReady": true` خواهد بود.
