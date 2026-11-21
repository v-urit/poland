# سرور رسمی «پولند (Poland)» — Go Fiber v2 + PostgreSQL 16 + SQLC + Migrations

این بک‌اند با **معماری تمیز (Clean Architecture)** و استاندارد تولید (Production-Grade) برای پشتیبانی از اپلیکیشن اندروید پولند (۷ زبان از A1 تا C2) پیاده‌سازی شده است.

## معماری و فناوری‌ها
- **فریم‌ورک HTTP:** `Go Fiber v2` با Rate Limiting، هدرهای امنیتی، بازیابی خطا و Graceful Shutdown.
- **پایگاه‌داده:** `PostgreSQL 16` با درایور سریع `pgx/v5` و Connection Pool.
- **کوئری‌های ایمن (SQLC):** فایل‌های `sqlc.yaml` و `db/queries/*.sql` به‌همراه کدهای تولیدشده در `internal/db/sqlc/` (کاملاً آماده ساخت بدون نیاز به مرحله اضافه؛ و قابل بازتولید با دستور `sqlc generate`).
- **مایگریشن نسخه‌بندی‌شده:** فایل‌های `db/migrations/000001_init_schema.up.sql` و `.down.sql` که هنگام بالا آمدن سرور به‌صورت تراکنشی و با قفل Advisory اجرا و در جدول `schema_migrations` ثبت می‌شوند.
- **ذخیره‌سازی کامل در PostgreSQL:**
  - `users`: پروفایل، ورود گوگل (RS256 + JWKS + Nonce)، نام کاربری/رمز عبور، XP، لیگ، استریک، قلب، الماس و فریز استریک
  - `lesson_progress`: پیشرفت ۴مرحله‌ای و طلایی شدن همه درس‌های ۷ زبان
  - `timed_challenges`: بهترین رکورد چالش‌های زمان‌دار هر یونیت
  - `user_mistakes`: کارت‌های مرور اشتباهات به تفکیک هر زبان (همگام‌سازی کامل دوطرفه و حذف خودکار پس از تسلط)
  - `daily_quests`: مأموریت‌های روزانه و وضعیت دریافت جایزه
  - `friendships` و `friend_nudges`: دوستی‌های دوطرفه، جدول لیگ هفتگی و یادآور دوستان

## ساختار لایه‌ها (Clean Architecture)
- `cmd/server`: نقطه ورود برنامه، اتصال به PostgreSQL، اجرای خودکار مایگریشن‌ها و راه‌اندازی Fiber
- `db/migrations`: فایل‌های SQL مایگریشن (سازگار با `golang-migrate`)
- `db/queries`: کوئری‌های تایپ‌سیف برای `sqlc`
- `internal/config`: خواندن و اعتبارسنجی متغیرهای محیطی
- `internal/db`: اجرای خودکار مایگریشن‌ها و لایه `sqlc`
- `internal/domain`: مدل‌های دامنه، DTOها و توابع اعتبارسنجی
- `internal/auth`: صدور و بررسی JWT (HS256) و تأیید رمزنگاری‌شده توکن گوگل (RS256)
- `internal/service`: منطق کسب‌وکار (`AuthService`, `LearningService`, `AIService`)
- `internal/transport/http`: هندلرها، میدل‌ویرها و روتر Fiber v2

## راه‌اندازی سریع روی VPS با Docker Compose + PostgreSQL + HTTPS خودکار
```bash
cd backend
cp .env.example .env
# مقادیر POSTGRES_PASSWORD، JWT_SECRET، GOOGLE_WEB_CLIENT_ID، API_DOMAIN و GEMINI_API_KEY را وارد کنید
docker compose up -d --build
```

بررسی سلامت سرور و اتصال به PostgreSQL:
```bash
curl https://api.yourdomain.com/health
```
خروجی باید شامل `"status": "ok"`، `"dbReady": true`، `"googleAuthReady": true` و `"aiReady": true` باشد.

## بازتولید کدهای SQLC پس از تغییر کوئری‌ها (اختیاری)
```bash
sqlc generate
```
