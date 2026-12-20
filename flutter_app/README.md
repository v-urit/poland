# مِسترا | Mestra

نسخهٔ فعال اپ در همین پوشه است. نام بستهٔ دارت هنوز `poland` است. رابط فارسی از دوره‌های انگلیسی، اسپانیایی، آلمانی، فرانسوی، ترکی، عربی، روسی، چینی و ارمنی پشتیبانی می‌کند. ورود با کد پیامکی انجام می‌شود.

## اجرای اپ

در CI از Flutter 3.29.3 و برای اندروید از Java 17 استفاده می‌شود. در ریشهٔ مخزن دستورهای زیر را اجرا کنید. به‌جای نشانی نمونه، مبدأ HTTPS سرور Go را بنویسید. سرویس ارسال کد باید روی سرور تنظیم شده باشد.

```bash
cd flutter_app
flutter pub get
flutter run --dart-define=POLAND_API_BASE_URL=https://api.example.org
```

## پیش‌نمایش وب

برای دیدن تغییرات دارت، ابتدا وب را از سورس بسازید. از ریشهٔ مخزن اجرا کنید.

```bash
cd flutter_app
flutter build web --release --no-web-resources-cdn
cd ..
npm run build
npm start
```

اسکریپت npm وجود فایل‌های خروجی را بررسی می‌کند. سرور پیش‌نمایش به‌ترتیب از `flutter_app/build/web`، سپس `flutter_app/web_dist` و در نهایت `web_dist` استفاده می‌کند. خروجی‌های قدیمی ممکن است تغییرات شاخه را نداشته باشند.

## بررسی تغییرات

از ریشهٔ مخزن اجرا کنید. تست‌های ورود از پاسخ‌های شبیه‌سازی‌شده استفاده می‌کنند و پیامک نمی‌فرستند.

```bash
npm test
cd flutter_app
flutter pub get
flutter analyze --no-fatal-infos
flutter test test/mestra_regression_test.dart test/phone_otp_auth_test.dart test/duolingo_pedagogy_upgrade_test.dart
flutter build apk --debug
```

[بررسی کلاینت](../.github/workflows/verify-client.yml) فهرست کامل‌تری از تست‌ها، تصاویر نمونهٔ رابط و ساخت وب و اندروید را اجرا می‌کند. بعضی از تست‌های خارج از این فهرست به بسته‌های صوتی حجیم مخزن نیاز دارند.

## امضای اندروید

[گردش کار ساخت اندروید](../.github/workflows/build-android.yml) به چهار Action Secret نیاز دارد.

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

برای به‌روزرسانی اپ منتشرشده، از کلید امضای قبلی استفاده کنید. فایل کلید و گذرواژه‌ها را در گیت قرار ندهید. ساخت Debug به این موارد نیاز ندارد. در اجرای دستی، انتشار در GitHub Releases به‌صورت پیش‌فرض خاموش است. ارسال تگ‌های `v*` مسیر انتشار را فعال می‌کند.
