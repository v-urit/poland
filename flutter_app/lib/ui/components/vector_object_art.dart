import 'dart:math' as math;
import 'dart:typed_data';
import '../../system/level_art_pack.dart';
import 'package:flutter/material.dart';
import '../../data/curriculum/visual_concept_catalog.dart';

/// Shared lesson illustrations with vector and symbol fallbacks.
class VectorObjectArt extends StatelessWidget {
  static const columns = 8;
  static const featuredCount = 48;
  static const pageSize = 64;

  // Explicit positions keep saved concepts stable if the enum is reordered.
  static const artwork = <VisualConceptId, int>{
    VisualConceptId.u1f347: 0, // 🍇
    VisualConceptId.u1f353: 1, // 🍓
    VisualConceptId.u1f351: 2, // 🍑
    VisualConceptId.u1f349: 3, // 🍉
    VisualConceptId.u1f34d: 4, // 🍍
    VisualConceptId.u1f352: 5, // 🍒
    VisualConceptId.u1f350: 6, // 🍐
    VisualConceptId.u1f34b: 7, // 🍋
    VisualConceptId.u1f345: 8, // 🍅
    VisualConceptId.u1f954: 9, // 🥔
    VisualConceptId.u1f955: 10, // 🥕
    VisualConceptId.u1f952: 11, // 🥒
    VisualConceptId.u1f9c5: 12, // 🧅
    VisualConceptId.bellPepper: 13, // 🫑
    VisualConceptId.u1f9c4: 14, // 🧄
    VisualConceptId.u1f346: 15, // 🍆
    VisualConceptId.u1f469_200d_2695_fe0f: 16, // 👩‍⚕️
    VisualConceptId.u1f468_200d_1f373: 17, // 👨‍🍳
    VisualConceptId.u1f469_200d_1f692: 18, // 👩‍🚒
    VisualConceptId.u1f468_200d_1f680: 19, // 👨‍🚀
    VisualConceptId.u1f469_200d_1f3eb: 20, // 👩‍🏫
    VisualConceptId.u1f46e: 21, // 👮
    VisualConceptId.nurse: 22, // پرستار
    VisualConceptId.engineer: 23, // مهندس
    VisualConceptId.u1f695: 24, // 🚕
    VisualConceptId.u1f681: 25, // 🚁
    VisualConceptId.u26f5: 26, // ⛵
    VisualConceptId.u1f691: 27, // 🚑
    VisualConceptId.u1f680: 28, // 🚀
    VisualConceptId.u1f69c: 29, // 🚜
    VisualConceptId.u1f687: 30, // 🚇
    VisualConceptId.car: 31, // 🚗
    VisualConceptId.u1f418: 32, // 🐘
    VisualConceptId.u1f407: 33, // 🐇
    VisualConceptId.u1f412: 34, // 🐒
    VisualConceptId.u1f992: 35, // 🦒
    VisualConceptId.u1f42f: 36, // 🐯
    VisualConceptId.u1f98a: 37, // 🦊
    VisualConceptId.u1f411: 38, // 🐑
    VisualConceptId.u1f410: 39, // 🐐
    VisualConceptId.u1f414: 40, // 🐔
    VisualConceptId.u1f986: 41, // 🦆
    VisualConceptId.u1f422: 42, // 🐢
    VisualConceptId.u1f438: 43, // 🐸
    VisualConceptId.u1f981: 44, // 🦁
    VisualConceptId.u1f43b: 45, // 🐻
    VisualConceptId.u1f416: 46, // 🐖
    VisualConceptId.u1f98b: 47, // 🦋
    // words_0.webp
    VisualConceptId.water: 48, // آب
    VisualConceptId.tea: 49, // چای
    VisualConceptId.coffee: 50, // قهوه
    VisualConceptId.milk: 51, // شیر
    VisualConceptId.sugar: 52, // شکر
    VisualConceptId.cookie: 53, // بیسکویت
    VisualConceptId.bread: 54, // نان
    VisualConceptId.apple: 55, // سیب
    VisualConceptId.banana: 56, // موز
    VisualConceptId.orange: 57, // پرتقال
    VisualConceptId.egg: 58, // تخم‌مرغ
    VisualConceptId.cheese: 59, // پنیر
    VisualConceptId.soup: 60, // سوپ
    VisualConceptId.rice: 61, // برنج
    VisualConceptId.meat: 62, // گوشت
    VisualConceptId.fish: 63, // ماهی
    VisualConceptId.cake: 64, // کیک
    VisualConceptId.juice: 65, // آبمیوه
    VisualConceptId.salt: 66, // نمک
    VisualConceptId.iceCream: 67, // بستنی
    VisualConceptId.pizza: 68, // پیتزا
    VisualConceptId.salad: 69, // سالاد
    VisualConceptId.honey: 70, // عسل
    VisualConceptId.butter: 71, // کره
    VisualConceptId.cat: 72, // گربه
    VisualConceptId.dog: 73, // سگ
    VisualConceptId.bird: 74, // پرنده
    VisualConceptId.horse: 75, // اسب
    VisualConceptId.cow: 76, // گاو
    VisualConceptId.book: 77, // کتاب
    VisualConceptId.pen: 78, // خودکار
    VisualConceptId.key: 79, // کلید
    VisualConceptId.phone: 80, // گوشی
    VisualConceptId.bag: 81, // کیف
    VisualConceptId.cup: 82, // فنجان
    VisualConceptId.chair: 83, // صندلی
    VisualConceptId.table: 84, // میز
    VisualConceptId.bed: 85, // تخت
    VisualConceptId.door: 86, // در
    VisualConceptId.window: 87, // پنجره
    VisualConceptId.clock: 88, // ساعت
    VisualConceptId.watch: 89, // ساعت مچی
    VisualConceptId.camera: 90, // دوربین
    VisualConceptId.computer: 91, // رایانه
    VisualConceptId.letter: 92, // نامه
    VisualConceptId.newspaper: 93, // روزنامه
    VisualConceptId.money: 94, // پول
    VisualConceptId.ticket: 95, // بلیط
    VisualConceptId.passport: 96, // گذرنامه
    VisualConceptId.gift: 97, // هدیه
    VisualConceptId.umbrella: 98, // چتر
    VisualConceptId.glasses: 99, // عینک
    VisualConceptId.hat: 100, // کلاه
    VisualConceptId.shirt: 101, // پیراهن
    VisualConceptId.shoe: 102, // کفش
    VisualConceptId.mirror: 103, // آینه
    VisualConceptId.lamp: 104, // چراغ
    VisualConceptId.bus: 105, // اتوبوس
    VisualConceptId.train: 106, // قطار
    VisualConceptId.airplane: 107, // هواپیما
    VisualConceptId.bicycle: 108, // دوچرخه
    VisualConceptId.ship: 109, // کشتی
    VisualConceptId.house: 110, // خانه
    VisualConceptId.school: 111, // مدرسه
    // words_1.webp
    VisualConceptId.hospital: 112, // بیمارستان
    VisualConceptId.shop: 113, // فروشگاه
    VisualConceptId.restaurant: 114, // رستوران
    VisualConceptId.hotel: 115, // هتل
    VisualConceptId.park: 116, // پارک
    VisualConceptId.airport: 117, // فرودگاه
    VisualConceptId.sun: 118, // خورشید
    VisualConceptId.moon: 119, // ماه
    VisualConceptId.star: 120, // ستاره
    VisualConceptId.rain: 121, // باران
    VisualConceptId.snow: 122, // برف
    VisualConceptId.fire: 123, // آتش
    VisualConceptId.tree: 124, // درخت
    VisualConceptId.flower: 125, // گل
    VisualConceptId.mountain: 126, // کوه
    VisualConceptId.sea: 127, // دریا
    VisualConceptId.u1f466: 128, // پسر
    VisualConceptId.u1f467: 129, // دختر
    VisualConceptId.u1f468: 130, // مرد
    VisualConceptId.u1f469: 131, // زن
    VisualConceptId.u1f476: 132, // نوزاد
    VisualConceptId.u1f9d2: 133, // کودک
    VisualConceptId.u1f474: 134, // پدربزرگ
    VisualConceptId.u1f475: 135, // مادربزرگ
    VisualConceptId.u1f46a: 136, // خانواده
    VisualConceptId.u1f465: 137, // مردم
    VisualConceptId.u1f46b: 138, // دوستان
    VisualConceptId.u1f477: 139, // کارگر
    VisualConceptId.u1f473: 140, // مرد عمامه‌دار
    VisualConceptId.u1f575: 141, // کارآگاه
    VisualConceptId.u1f469_200d_1f393: 142, // دانشجو
    VisualConceptId.u1f468_200d_2708_fe0f: 143, // خلبان
    VisualConceptId.u1f469_200d_1f52c: 144, // دانشمند
    VisualConceptId.u1f468_200d_1f33e: 145, // کشاورز
    VisualConceptId.u1f468_200d_1f3a8: 146, // نقاش
    VisualConceptId.u1f468_200d_1f527: 147, // مکانیک
    VisualConceptId.u1f468_200d_1f4bb: 148, // برنامه‌نویس
    VisualConceptId.u1f469_200d_1f4bc: 149, // کارمند
    VisualConceptId.u1f934: 150, // شاه
    VisualConceptId.u1f478: 151, // شاهزاده خانم
    VisualConceptId.u1f385: 152, // بابانوئل
    VisualConceptId.u1f470: 153, // عروس
    VisualConceptId.u1f935: 154, // داماد
    VisualConceptId.u1f442: 155, // گوش
    VisualConceptId.u1f443: 156, // بینی
    VisualConceptId.u1f441: 157, // چشم
    VisualConceptId.u1f440: 158, // چشم‌ها
    VisualConceptId.u1f444: 159, // دهان
    VisualConceptId.u1f445: 160, // زبان دهان
    VisualConceptId.u1f9b7: 161, // دندان
    VisualConceptId.u270b: 162, // دست
    VisualConceptId.u1f44a: 163, // مشت
    VisualConceptId.u1f9b6: 164, // پا
    VisualConceptId.u1f9b5: 165, // ساق پا
    VisualConceptId.u1f4aa: 166, // بازو
    VisualConceptId.u1f463: 167, // ردپا
    VisualConceptId.u1f9e0: 168, // مغز
    VisualConceptId.u2764: 169, // قلب
    VisualConceptId.u1fa78: 170, // خون
    VisualConceptId.u1f9b4: 171, // استخوان
    VisualConceptId.u1f480: 172, // جمجمه
    VisualConceptId.u1fac1: 173, // ریه
    VisualConceptId.u1f464: 174, // نیم‌رخ
    VisualConceptId.u1f48a: 175, // دارو
    // words_2.webp
    VisualConceptId.u1f489: 176, // سرنگ
    VisualConceptId.u1fa7a: 177, // گوشی پزشکی
    VisualConceptId.u1fa79: 178, // چسب زخم
    VisualConceptId.u1f9a0: 179, // میکروب
    VisualConceptId.u1f321: 180, // دماسنج
    VisualConceptId.u1f637: 181, // ماسک
    VisualConceptId.u1f912: 182, // تب
    VisualConceptId.u1f927: 183, // عطسه
    VisualConceptId.u1f9bd: 184, // ویلچر
    VisualConceptId.u1f348: 185, // خربزه
    VisualConceptId.u1f95d: 186, // کیوی
    VisualConceptId.u1f96d: 187, // انبه
    VisualConceptId.u1f965: 188, // نارگیل
    VisualConceptId.u1f951: 189, // آووکادو
    VisualConceptId.u1f96c: 190, // کاهو
    VisualConceptId.u1f966: 191, // کلم‌بروکلی
    VisualConceptId.u1f336: 192, // فلفل
    VisualConceptId.u1f33d: 193, // ذرت
    VisualConceptId.u1fad8: 194, // لوبیا
    VisualConceptId.u1f344: 195, // قارچ
    VisualConceptId.u1f95c: 196, // بادام‌زمینی
    VisualConceptId.u1f330: 197, // شاه‌بلوط
    VisualConceptId.u1fad2: 198, // زیتون
    VisualConceptId.u1f950: 199, // کروسان
    VisualConceptId.u1f95e: 200, // پنکیک
    VisualConceptId.u1f956: 201, // نان باگت
    VisualConceptId.u1f96a: 202, // ساندویچ
    VisualConceptId.u1f354: 203, // همبرگر
    VisualConceptId.u1f35f: 204, // سیب‌زمینی سرخ‌کرده
    VisualConceptId.u1f32d: 205, // هات‌داگ
    VisualConceptId.u1f357: 206, // گوشت مرغ
    VisualConceptId.u1f969: 207, // استیک
    VisualConceptId.u1f35d: 208, // ماکارونی
    VisualConceptId.u1f35c: 209, // رشته‌فرنگی
    VisualConceptId.u1f363: 210, // سوشی
    VisualConceptId.u1f364: 211, // میگو
    VisualConceptId.u1f36b: 212, // شکلات
    VisualConceptId.u1f36c: 213, // آب‌نبات
    VisualConceptId.u1f36d: 214, // آب‌نبات چوبی
    VisualConceptId.u1f369: 215, // دونات
    VisualConceptId.u1f37f: 216, // پاپ‌کورن
    VisualConceptId.u1f9ca: 217, // یخ
    VisualConceptId.u1f964: 218, // نوشابه
    VisualConceptId.u1f37d: 219, // بشقاب
    VisualConceptId.u1f374: 220, // چنگال
    VisualConceptId.u1f944: 221, // قاشق
    VisualConceptId.u1f52a: 222, // چاقو
    VisualConceptId.u1f963: 223, // کاسه
    VisualConceptId.u1f373: 224, // ماهیتابه
    VisualConceptId.u1fad6: 225, // قوری
    VisualConceptId.u1f962: 226, // چوب غذاخوری
    VisualConceptId.u1f372: 227, // قابلمه
    VisualConceptId.u1fad7: 228, // ریختن آب
    VisualConceptId.u1f413: 229, // خروس
    VisualConceptId.u1f425: 230, // جوجه
    VisualConceptId.u1f9a2: 231, // قو
    VisualConceptId.u1f989: 232, // جغد
    VisualConceptId.u1f985: 233, // عقاب
    VisualConceptId.u1f427: 234, // پنگوئن
    VisualConceptId.u1f99c: 235, // طوطی
    VisualConceptId.u1f9a9: 236, // فلامینگو
    VisualConceptId.u1f99a: 237, // طاووس
    VisualConceptId.u1f983: 238, // بوقلمون
    VisualConceptId.u1f987: 239, // خفاش
    // words_3.webp
    VisualConceptId.u1f42d: 240, // موش
    VisualConceptId.u1f439: 241, // همستر
    VisualConceptId.u1f43f: 242, // سنجاب
    VisualConceptId.u1f993: 243, // گورخر
    VisualConceptId.u1f98f: 244, // کرگدن
    VisualConceptId.u1f99b: 245, // اسب آبی
    VisualConceptId.u1f406: 246, // پلنگ
    VisualConceptId.u1f43a: 247, // گرگ
    VisualConceptId.u1f98c: 248, // گوزن
    VisualConceptId.u1f42b: 249, // شتر
    VisualConceptId.u1f42a: 250, // شتر یک‌کوهانه
    VisualConceptId.u1f998: 251, // کانگورو
    VisualConceptId.u1f40d: 252, // مار
    VisualConceptId.u1f40a: 253, // تمساح
    VisualConceptId.u1f98e: 254, // مارمولک
    VisualConceptId.u1f988: 255, // کوسه
    VisualConceptId.u1f42c: 256, // دلفین
    VisualConceptId.u1f433: 257, // نهنگ
    VisualConceptId.u1f419: 258, // هشت‌پا
    VisualConceptId.u1f980: 259, // خرچنگ
    VisualConceptId.u1f41a: 260, // صدف
    VisualConceptId.u1f40c: 261, // حلزون
    VisualConceptId.u1f41d: 262, // زنبور
    VisualConceptId.u1f41c: 263, // مورچه
    VisualConceptId.u1f41e: 264, // کفشدوزک
    VisualConceptId.u1f577: 265, // عنکبوت
    VisualConceptId.u1f99f: 266, // پشه
    VisualConceptId.u1fab0: 267, // مگس
    VisualConceptId.u2601: 268, // ابر
    VisualConceptId.u1f4a8: 269, // باد
    VisualConceptId.u1f32b: 270, // مه
    VisualConceptId.u26c8: 271, // رعدوبرق
    VisualConceptId.u1f308: 272, // رنگین‌کمان
    VisualConceptId.u1f30a: 273, // موج
    VisualConceptId.u1f4a7: 274, // قطره
    VisualConceptId.u1f30d: 275, // کره زمین
    VisualConceptId.u1f30b: 276, // آتشفشان
    VisualConceptId.u1f3dd: 277, // جزیره
    VisualConceptId.u1f3d6: 278, // ساحل
    VisualConceptId.u1f3dc: 279, // بیابان
    VisualConceptId.u1f3de: 280, // طبیعت
    VisualConceptId.u1f332: 281, // درخت کاج
    VisualConceptId.u1f333: 282, // درخت برگ‌ریز
    VisualConceptId.u1f334: 283, // نخل
    VisualConceptId.u1f331: 284, // گیاه
    VisualConceptId.u1f33f: 285, // گیاه دارویی
    VisualConceptId.u1f335: 286, // کاکتوس
    VisualConceptId.u1f342: 287, // پاییز
    VisualConceptId.u1f343: 288, // برگ
    VisualConceptId.u1f338: 289, // بهار
    VisualConceptId.u1f33b: 290, // آفتابگردان
    VisualConceptId.u1f339: 291, // گل رز
    VisualConceptId.u1f337: 292, // لاله
    VisualConceptId.u1f33e: 293, // گندم
    VisualConceptId.u1faa8: 294, // سنگ
    VisualConceptId.u1f305: 295, // طلوع
    VisualConceptId.u1f307: 296, // غروب
    VisualConceptId.u1f303: 297, // شب
    VisualConceptId.u1f30c: 298, // کهکشان
    VisualConceptId.u2604: 299, // شهاب‌سنگ
    VisualConceptId.u1fa90: 300, // سیاره
    VisualConceptId.u26a1: 301, // برق
    VisualConceptId.u1f456: 302, // شلوار
    VisualConceptId.u1f457: 303, // پیراهن زنانه
    // words_4.webp
    VisualConceptId.u1f455: 304, // تی‌شرت
    VisualConceptId.u1f9e5: 305, // پالتو
    VisualConceptId.u1f9e3: 306, // شال‌گردن
    VisualConceptId.u1f9e4: 307, // دستکش
    VisualConceptId.u1f9e6: 308, // جوراب
    VisualConceptId.u1f97e: 309, // چکمه
    VisualConceptId.u1f45f: 310, // کفش ورزشی
    VisualConceptId.u1f460: 311, // کفش پاشنه‌بلند
    VisualConceptId.u1f461: 312, // صندل
    VisualConceptId.u1f454: 313, // کراوات
    VisualConceptId.u1f451: 314, // تاج
    VisualConceptId.u1f48d: 315, // انگشتر
    VisualConceptId.u1f48e: 316, // الماس
    VisualConceptId.u1f576: 317, // عینک آفتابی
    VisualConceptId.u1f392: 318, // کوله‌پشتی
    VisualConceptId.u1f45b: 319, // کیف پول
    VisualConceptId.u1f9f3: 320, // چمدان
    VisualConceptId.u1f682: 321, // لوکوموتیو
    VisualConceptId.u1f68b: 322, // تراموا
    VisualConceptId.u1f689: 323, // ایستگاه قطار
    VisualConceptId.u1f68f: 324, // ایستگاه اتوبوس
    VisualConceptId.u1f6f5: 325, // اسکوتر
    VisualConceptId.u1f3cd: 326, // موتورسیکلت
    VisualConceptId.u1f69a: 327, // کامیون
    VisualConceptId.u1f692: 328, // ماشین آتش‌نشانی
    VisualConceptId.u1f693: 329, // ماشین پلیس
    VisualConceptId.u1f690: 330, // ون
    VisualConceptId.u1f6f0: 331, // ماهواره
    VisualConceptId.u1f6a4: 332, // قایق
    VisualConceptId.u2693: 333, // لنگر
    VisualConceptId.u1f6a6: 334, // چراغ راهنمایی
    VisualConceptId.u1f6a7: 335, // ساخت‌وساز
    VisualConceptId.u1f6e3: 336, // بزرگراه
    VisualConceptId.u26fd: 337, // پمپ بنزین
    VisualConceptId.u1f5fa: 338, // نقشه
    VisualConceptId.u1f9ed: 339, // قطب‌نما
    VisualConceptId.u1f6eb: 340, // پرواز
    VisualConceptId.u1f6ec: 341, // فرود
    VisualConceptId.u1f3d9: 342, // شهر
    VisualConceptId.u1f309: 343, // پل
    VisualConceptId.u1f3e2: 344, // ساختمان
    VisualConceptId.u1f3e6: 345, // بانک
    VisualConceptId.u1f3db: 346, // موزه
    VisualConceptId.u1f3eb: 347, // دبیرستان
    VisualConceptId.u1f3ea: 348, // سوپرمارکت
    VisualConceptId.u1f3ed: 349, // کارخانه
    VisualConceptId.u1f3f0: 350, // قلعه
    VisualConceptId.u26ea: 351, // کلیسا
    VisualConceptId.u1f54c: 352, // مسجد
    VisualConceptId.u26fa: 353, // چادر مسافرتی
    VisualConceptId.u1f3d5: 354, // اردوگاه
    VisualConceptId.u26f2: 355, // فواره
    VisualConceptId.u1f3a1: 356, // چرخ‌وفلک
    VisualConceptId.u1f3a2: 357, // ترن هوایی
    VisualConceptId.u1f3aa: 358, // سیرک
    VisualConceptId.u1f3df: 359, // ورزشگاه
    VisualConceptId.u1f3d7: 360, // جرثقیل
    VisualConceptId.u1f3e1: 361, // خانه باغ
    VisualConceptId.u1f393: 362, // دانشگاه
    VisualConceptId.u1f3ac: 363, // سینما
    VisualConceptId.u1f3ad: 364, // تئاتر
    VisualConceptId.u1f6d7: 365, // آسانسور
    VisualConceptId.u1f6bb: 366, // سرویس بهداشتی
    VisualConceptId.u1f4fa: 367, // تلویزیون
    // words_5.webp
    VisualConceptId.u1f4fb: 368, // رادیو
    VisualConceptId.u1f6cb: 369, // مبل
    VisualConceptId.u1f6bd: 370, // توالت
    VisualConceptId.u1f6c1: 371, // وان
    VisualConceptId.u1f6bf: 372, // دوش
    VisualConceptId.u1f9fc: 373, // صابون
    VisualConceptId.u1faa5: 374, // مسواک
    VisualConceptId.u1f9fd: 375, // اسفنج
    VisualConceptId.u1f9f9: 376, // جارو
    VisualConceptId.u1f9fa: 377, // سبد
    VisualConceptId.u1faa3: 378, // سطل
    VisualConceptId.u1f5d1: 379, // سطل زباله
    VisualConceptId.u1f9fb: 380, // دستمال کاغذی
    VisualConceptId.u1f9f8: 381, // عروسک
    VisualConceptId.u1f56f: 382, // شمع
    VisualConceptId.u1f526: 383, // چراغ قوه
    VisualConceptId.u1f50c: 384, // دوشاخه
    VisualConceptId.u1f50b: 385, // باتری
    VisualConceptId.u1f514: 386, // زنگ
    VisualConceptId.u1f5bc: 387, // تابلو
    VisualConceptId.u1fa9c: 388, // نردبان
    VisualConceptId.u1f512: 389, // قفل
    VisualConceptId.u1f528: 390, // چکش
    VisualConceptId.u1f527: 391, // آچار
    VisualConceptId.u1fa9b: 392, // پیچ‌گوشتی
    VisualConceptId.u1f9f2: 393, // آهنربا
    VisualConceptId.u26cf: 394, // کلنگ
    VisualConceptId.u1fa93: 395, // تبر
    VisualConceptId.u1f9f1: 396, // آجر
    VisualConceptId.u1f9ef: 397, // کپسول آتش‌نشانی
    VisualConceptId.u1f4e6: 398, // جعبه
    VisualConceptId.u1f9f5: 399, // نخ
    VisualConceptId.u1faa1: 400, // سوزن
    VisualConceptId.u2702: 401, // قیچی
    VisualConceptId.u270f: 402, // مداد
    VisualConceptId.u1f58d: 403, // مداد شمعی
    VisualConceptId.u1f4cf: 404, // خط‌کش
    VisualConceptId.u1f4d0: 405, // گونیا
    VisualConceptId.u1f4ce: 406, // گیره کاغذ
    VisualConceptId.u1f4cc: 407, // پونز
    VisualConceptId.u1f4c1: 408, // پوشه
    VisualConceptId.u1f4c4: 409, // کاغذ
    VisualConceptId.u1f4d3: 410, // دفتر
    VisualConceptId.u1f4da: 411, // کتابخانه
    VisualConceptId.u1f4c5: 412, // تقویم
    VisualConceptId.u1f50d: 413, // ذره‌بین
    VisualConceptId.u1f52c: 414, // میکروسکوپ
    VisualConceptId.u1f52d: 415, // تلسکوپ
    VisualConceptId.u1f9ea: 416, // لوله آزمایش
    VisualConceptId.u1f9ec: 417, // دی‌ان‌ای
    VisualConceptId.u2328: 418, // صفحه‌کلید
    VisualConceptId.u1f5b1: 419, // ماوس
    VisualConceptId.u1f5a8: 420, // چاپگر
    VisualConceptId.u1f5a5: 421, // مانیتور
    VisualConceptId.u1f4be: 422, // دیسک
    VisualConceptId.u1f4c0: 423, // دی‌وی‌دی
    VisualConceptId.u1f3a4: 424, // میکروفون
    VisualConceptId.u1f3a7: 425, // هدفون
    VisualConceptId.u1f4e7: 426, // ایمیل
    VisualConceptId.u1f4ac: 427, // پیام
    VisualConceptId.u1f4de: 428, // تلفن ثابت
    VisualConceptId.u1f4b3: 429, // کارت بانکی
    VisualConceptId.u1fa99: 430, // سکه
    VisualConceptId.u1f9fe: 431, // رسید
    // words_6.webp
    VisualConceptId.u1f6d2: 432, // سبد خرید
    VisualConceptId.u23f3: 433, // ساعت شنی
    VisualConceptId.u23f0: 434, // ساعت زنگ‌دار
    VisualConceptId.u23f1: 435, // کرنومتر
    VisualConceptId.u26bd: 436, // فوتبال
    VisualConceptId.u1f3c0: 437, // بسکتبال
    VisualConceptId.u1f3d0: 438, // والیبال
    VisualConceptId.u1f3be: 439, // تنیس
    VisualConceptId.u26be: 440, // بیسبال
    VisualConceptId.u1f3d3: 441, // پینگ‌پنگ
    VisualConceptId.u1f3f8: 442, // بدمینتون
    VisualConceptId.u1f94a: 443, // بوکس
    VisualConceptId.u1f3ca: 444, // شنا
    VisualConceptId.u1f3c3: 445, // دویدن
    VisualConceptId.u1f6b6: 446, // پیاده‌روی
    VisualConceptId.u1f6b4: 447, // دوچرخه‌سواری
    VisualConceptId.u26f7: 448, // اسکی
    VisualConceptId.u1f3c4: 449, // موج‌سواری
    VisualConceptId.u1f3f9: 450, // تیراندازی با کمان
    VisualConceptId.u1f3c6: 451, // جام
    VisualConceptId.u1f947: 452, // مدال طلا
    VisualConceptId.u1f3af: 453, // هدف
    VisualConceptId.u1f3b2: 454, // تاس
    VisualConceptId.u1f3ae: 455, // بازی ویدیویی
    VisualConceptId.u1f9e9: 456, // پازل
    VisualConceptId.u265f: 457, // شطرنج
    VisualConceptId.u1f3b9: 458, // پیانو
    VisualConceptId.u1f3bb: 459, // ویولن
    VisualConceptId.u1f3b8: 460, // گیتار
    VisualConceptId.u1f3ba: 461, // ترومپت
    VisualConceptId.u1f941: 462, // طبل
    VisualConceptId.u1f3b5: 463, // موسیقی
    VisualConceptId.u1f3a8: 464, // هنر
    VisualConceptId.u1f388: 465, // بادکنک
    VisualConceptId.u1f389: 466, // جشن
    VisualConceptId.u270d: 467, // نوشتن
    VisualConceptId.u1f5e3: 468, // صحبت کردن
    VisualConceptId.u1f4ad: 469, // فکر کردن
    VisualConceptId.u1f634: 470, // خوابیدن
    VisualConceptId.u1f44b: 471, // دست تکان دادن
    VisualConceptId.u1f91d: 472, // دست دادن
    VisualConceptId.u1f44f: 473, // تشویق کردن
    VisualConceptId.u1f64f: 474, // دعا کردن
    VisualConceptId.u1f483: 475, // رقصیدن
    VisualConceptId.u1f933: 476, // سلفی گرفتن
    VisualConceptId.u1f602: 477, // خندیدن
    VisualConceptId.u1f622: 478, // گریه کردن
    VisualConceptId.u1f621: 479, // عصبانی
    VisualConceptId.u1f628: 480, // ترسیده
    VisualConceptId.u1f62e: 481, // متعجب
    VisualConceptId.u1f61e: 482, // غمگین
    VisualConceptId.u1f60a: 483, // لبخند
    VisualConceptId.u1f62b: 484, // خسته
    VisualConceptId.u1f976: 485, // سرد
    VisualConceptId.u1f975: 486, // گرم
    VisualConceptId.u1f534: 487, // قرمز
    VisualConceptId.u1f7e0: 488, // نارنجی
    VisualConceptId.u1f7e1: 489, // زرد
    VisualConceptId.u1f7e2: 490, // سبز
    VisualConceptId.u1f535: 491, // آبی
    VisualConceptId.u1f7e3: 492, // بنفش
    VisualConceptId.u1f7e4: 493, // قهوه‌ای
    VisualConceptId.u26ab: 494, // سیاه
    VisualConceptId.u26aa: 495, // سفید
    // words_7.webp
    VisualConceptId.kitchen: 496, // آشپزخانه
    VisualConceptId.bedroom: 497, // اتاق‌خواب
    VisualConceptId.livingRoom: 498, // اتاق نشیمن
    VisualConceptId.balcony: 499, // بالکن
    VisualConceptId.fridge: 500, // یخچال
    VisualConceptId.washer: 501, // ماشین لباسشویی
    VisualConceptId.iron: 502, // اتو
    VisualConceptId.tap: 503, // شیر آب
    VisualConceptId.pillow: 504, // بالش
    VisualConceptId.blanket: 505, // پتو
    VisualConceptId.towel: 506, // حوله
    VisualConceptId.rug: 507, // فرش
    VisualConceptId.curtains: 508, // پرده
    VisualConceptId.wardrobe: 509, // کمد
    VisualConceptId.shelf: 510, // قفسه
    VisualConceptId.stairs: 511, // پله
    VisualConceptId.village: 512, // روستا
    VisualConceptId.street: 513, // خیابان
    VisualConceptId.crossroads: 514, // چهارراه
    VisualConceptId.sidewalk: 515, // پیاده‌رو
    VisualConceptId.classroom: 516, // کلاس درس
    VisualConceptId.postOffice: 517, // اداره پست
    VisualConceptId.bakery: 518, // نانوایی
    VisualConceptId.laboratory: 519, // آزمایشگاه
    VisualConceptId.forest: 520, // جنگل
    VisualConceptId.river: 521, // رودخانه
    VisualConceptId.lake: 522, // دریاچه
    VisualConceptId.waterfall: 523, // آبشار
    VisualConceptId.cave: 524, // غار
    VisualConceptId.grass: 525, // چمن
    VisualConceptId.farm: 526, // مزرعه
    VisualConceptId.harbor: 527, // بندر
    VisualConceptId.pupil: 528, // دانش‌آموز
    VisualConceptId.driver: 529, // راننده
    VisualConceptId.tourist: 530, // گردشگر
    VisualConceptId.waiter: 531, // پیشخدمت
    VisualConceptId.dentist: 532, // دندانپزشک
    VisualConceptId.journalist: 533, // روزنامه‌نگار
    VisualConceptId.judge: 534, // قاضی
    VisualConceptId.director: 535, // کارگردان
    VisualConceptId.reading: 536, // خواندن
    VisualConceptId.eating: 537, // خوردن
    VisualConceptId.drinking: 538, // نوشیدن
    VisualConceptId.listening: 539, // گوش دادن
    VisualConceptId.cough: 540, // سرفه
    VisualConceptId.cleaning: 541, // تمیز کردن
    VisualConceptId.repair: 542, // تعمیر کردن
    VisualConceptId.shopping: 543, // خرید کردن
    VisualConceptId.charger: 544, // شارژر
    VisualConceptId.earbuds: 545, // هندزفری
    VisualConceptId.tablet: 546, // تبلت
    VisualConceptId.drone: 547, // پهپاد
    VisualConceptId.socket: 548, // پریز برق
    VisualConceptId.speaker: 549, // بلندگو
    VisualConceptId.magazine: 550, // مجله
    VisualConceptId.statue: 551, // مجسمه
    VisualConceptId.skirt: 552, // دامن
    VisualConceptId.sweater: 553, // پلیور
    VisualConceptId.belt: 554, // کمربند
    VisualConceptId.suit: 555, // کت و شلوار
    VisualConceptId.yogurt: 556, // ماست
    VisualConceptId.flour: 557, // آرد
    VisualConceptId.cookingOil: 558, // روغن خوراکی
    VisualConceptId.fruit: 559, // میوه
    VisualConceptId.mother: 560, // مادر
    VisualConceptId.father: 561, // پدر
    VisualConceptId.guest: 562, // مهمان
    VisualConceptId.author: 563, // نویسنده
    VisualConceptId.actor: 564, // بازیگر
    VisualConceptId.singer: 565, // خواننده
    VisualConceptId.surgeon: 566, // جراح
    VisualConceptId.pharmacist: 567, // داروساز
    VisualConceptId.architect: 568, // معمار
    VisualConceptId.electrician: 569, // برق‌کار
    VisualConceptId.accountant: 570, // حسابدار
    VisualConceptId.seller: 571, // فروشنده
    VisualConceptId.passenger: 572, // مسافر
    VisualConceptId.pedestrian: 573, // عابر پیاده
    VisualConceptId.customer: 574, // مشتری
    VisualConceptId.orchestra: 575, // ارکستر
    VisualConceptId.head: 576, // سر
    VisualConceptId.hair: 577, // مو
    VisualConceptId.knee: 578, // زانو
    VisualConceptId.neck: 579, // گردن
    VisualConceptId.finger: 580, // انگشت
    VisualConceptId.beard: 581, // ریش
    VisualConceptId.abdomen: 582, // شکم
    VisualConceptId.spine: 583, // ستون فقرات
    VisualConceptId.liver: 584, // کبد
    VisualConceptId.kidney: 585, // کلیه
    VisualConceptId.stomach: 586, // معده
    VisualConceptId.headache: 587, // سردرد
    VisualConceptId.jamJar: 588, // مربا
    VisualConceptId.vinegar: 589, // سرکه
    VisualConceptId.almond: 590, // بادام
    VisualConceptId.mint: 591, // نعناع
    VisualConceptId.cinnamon: 592, // دارچین
    VisualConceptId.cabbage: 593, // کلم
    VisualConceptId.sauce: 594, // سس
    VisualConceptId.lunch: 595, // ناهار
    VisualConceptId.dinner: 596, // شام
    VisualConceptId.napkin: 597, // دستمال سفره
    VisualConceptId.wall: 598, // دیوار
    VisualConceptId.yard: 599, // حیاط
    VisualConceptId.hallway: 600, // راهرو
    VisualConceptId.drawer: 601, // کشو
    VisualConceptId.vacuumCleaner: 602, // جاروبرقی
    VisualConceptId.microwave: 603, // مایکروویو
    VisualConceptId.bottle: 604, // بطری
    VisualConceptId.pocket: 605, // جیب
    VisualConceptId.button: 606, // دکمه
    VisualConceptId.eraser: 607, // پاک‌کن
    VisualConceptId.helmet: 608, // کلاه ایمنی
    VisualConceptId.seatbelt: 609, // کمربند ایمنی
    VisualConceptId.postcard: 610, // کارت‌پستال
    VisualConceptId.robot: 611, // ربات
    VisualConceptId.hill: 612, // تپه
    VisualConceptId.valley: 613, // دره
    VisualConceptId.glacier: 614, // یخچال طبیعی
    VisualConceptId.hail: 615, // تگرگ
    VisualConceptId.drought: 616, // خشکسالی
    VisualConceptId.branchTwig: 617, // شاخه درخت
    VisualConceptId.summer: 618, // تابستان
    VisualConceptId.winter: 619, // زمستان
    VisualConceptId.tunnel: 620, // تونل
    VisualConceptId.cableCar: 621, // تله‌کابین
    VisualConceptId.swimmingPool: 622, // استخر
    VisualConceptId.zoo: 623, // باغ‌وحش
    // words_9.webp
    VisualConceptId.customs: 624, // گمرک
    VisualConceptId.townSquare: 625, // میدان
    VisualConceptId.neighborhood: 626, // محله
    VisualConceptId.railPlatform: 627, // سکوی قطار
    VisualConceptId.hotelReception: 628, // پذیرش هتل
    VisualConceptId.room: 629, // اتاق
    VisualConceptId.streetCorner: 630, // گوشه خیابان
    VisualConceptId.apartment: 631, // آپارتمان
    VisualConceptId.identityBadge: 632, // کارت شناسایی
    VisualConceptId.boardingPass: 633, // کارت پرواز
    VisualConceptId.manuscript: 634, // نسخه خطی
    VisualConceptId.prescription: 635, // نسخه پزشک
    VisualConceptId.menuBook: 636, // منوی غذا
    VisualConceptId.duduk: 637, // دودوک
    VisualConceptId.throat: 638, // گلو
    VisualConceptId.jacket: 639, // ژاکت
    VisualConceptId.tools: 640, // ابزار
    VisualConceptId.contractDoc: 641, // قرارداد
    VisualConceptId.resumeDoc: 642, // رزومه کاری
    VisualConceptId.invitationCard: 643, // دعوت‌نامه
    VisualConceptId.device: 644, // دستگاه
    VisualConceptId.mainCourse: 645, // غذای اصلی
    VisualConceptId.country: 646, // کشور
    VisualConceptId.capitalCity: 647, // پایتخت
    VisualConceptId.translator: 648, // مترجم
    VisualConceptId.inventor: 649, // مخترع
    VisualConceptId.coworker: 650, // همکار
    VisualConceptId.sportsTeam: 651, // تیم
    VisualConceptId.brother: 652, // برادر
    VisualConceptId.sister: 653, // خواهر
    VisualConceptId.aunt: 654, // عمه
    VisualConceptId.uncle: 655, // عمو
    VisualConceptId.vocabBeerMug: 656, // آبجو
    VisualConceptId.vocabCloseupEyebrow: 657, // ابرو
    VisualConceptId.vocabHotelRoom: 658, // اتاق هتل
    VisualConceptId.vocabGasStove: 659, // اجاق گاز
    VisualConceptId.vocabBeautySalon: 660, // آرایشگاه زنانه
    VisualConceptId.vocabBarberShop: 661, // آرایشگاه مردانه
    VisualConceptId.vocabHairdresserHoldingScissors: 662, // آرایشگر
    VisualConceptId.vocabToyTrain: 663, // اسباب‌بازی
    VisualConceptId.vocabProfessorLecturing: 664, // استاد دانشگاه
    VisualConceptId.vocabSkyWithClouds: 665, // آسمان
    VisualConceptId.vocabTearDropOnCheek: 666, // اشک
    VisualConceptId.vocabPomegranateCutOpen: 667, // انار
    VisualConceptId.vocabSubwayStation: 668, // ایستگاه مترو
    VisualConceptId.vocabTicketBooth: 669, // باجه بلیت‌فروشی
    VisualConceptId.vocabFarmersMarket: 670, // بازار روز
    VisualConceptId.vocabMerchantWithGoods: 671, // بازرگان
    VisualConceptId.vocabSoccerPlayer: 672, // بازیکن
    VisualConceptId.vocabFitnessGym: 673, // باشگاه ورزشی
    VisualConceptId.vocabHouseRooftop: 674, // بام
    VisualConceptId.vocabSpaceHeater: 675, // بخاری
    VisualConceptId.vocabFullBodyPersonDressed: 676, // بدن
    VisualConceptId.vocabHairbrush: 677, // برس
    VisualConceptId.vocabParcel: 678, // بسته
    VisualConceptId.vocabTreeLinedBoulevard: 679, // بلوار
    VisualConceptId.vocabBlouse: 680, // بلوز
    VisualConceptId.vocabGasolineCan: 681, // بنزین
    VisualConceptId.vocabClothingBoutique: 682, // بوتیک
    VisualConceptId.vocabBorekPastry: 683, // بورک
    VisualConceptId.vocabHospitalPatient: 684, // بیمار
    VisualConceptId.vocabBlackboard: 685, // تخته سیاه
    VisualConceptId.vocabBusTerminal: 686, // ترمینال اتوبوس‌رانی
    VisualConceptId.vocabPostageStamp: 687, // تمبر
    VisualConceptId.vocabTortillas: 688, // تورتیا
    VisualConceptId.vocabColorfulBall: 689, // توپ
    VisualConceptId.vocabSuburbanHouses: 690, // حومه شهر
    VisualConceptId.vocabPetDogWithCollar: 691, // حیوان خانگی
    VisualConceptId.vocabWhippedCreamBowl: 692, // خامه
    VisualConceptId.vocabSoilPile: 693, // خاک
    VisualConceptId.vocabDatesFruit: 694, // خرما
    VisualConceptId.vocabExitDoorArrowOut: 695, // خروجی
    VisualConceptId.vocabStew: 696, // خورش
    VisualConceptId.vocabDumplings: 697, // دامپلینگ
    VisualConceptId.vocabGardenGate: 698, // دروازه
    VisualConceptId.vocabGrassyPlains: 699, // دشت
    VisualConceptId.vocabStuffedGrapeLeaves: 700, // دلمه سنتی ارمنی
    VisualConceptId.vocabSlippers: 701, // دمپایی
    VisualConceptId.vocabYogurtDrinkMint: 702, // دوغ
    VisualConceptId.vocabCompanyBoss: 703, // رئیس
    VisualConceptId.vocabTourGuide: 704, // راهنما
    VisualConceptId.vocabPassportVisaStamp: 705, // روادید
    VisualConceptId.vocabHeadscarf: 706, // روسری
    VisualConceptId.vocabOliveOilBottleOlives: 707, // روغن زیتون
    VisualConceptId.vocabGarbageBags: 708, // زباله
    VisualConceptId.vocabApricots: 709, // زردآلو
    VisualConceptId.vocabAdultCouple: 710, // زوج
    VisualConceptId.vocabBasement: 711, // زیرزمین
    VisualConceptId.vocabFreshHerbs: 712, // سبزی خوردن
    VisualConceptId.vocabRoomCeilingLamp: 713, // سقف داخلی
    VisualConceptId.vocabSausages: 714, // سوسیس
    VisualConceptId.vocabSouvenirSnowGlobe: 715, // سوغاتی
    VisualConceptId.vocabSesameSimitRing: 716, // سیمیت
    VisualConceptId.vocabClothedChestHighlighted: 717, // سینه
    VisualConceptId.vocabKitchenSink: 718, // سینک ظرفشویی
    VisualConceptId.vocabShampoo: 719, // شامپو
    VisualConceptId.vocabShoulderHighlighted: 720, // شانه
    VisualConceptId.vocabWineGlass: 721, // شراب
    VisualConceptId.vocabMedicineSyrupSpoon: 722, // شربت دارویی
    VisualConceptId.vocabShorts: 723, // شلوارک
    VisualConceptId.vocabSandPile: 724, // شن
    VisualConceptId.vocabTownHall: 725, // شهرداری
    VisualConceptId.vocabRadiator: 726, // شوفاژ
    VisualConceptId.vocabAssortedSweets: 727, // شیرینی‌جات
    VisualConceptId.vocabRockCliff: 728, // صخره
    VisualConceptId.vocabSingleBookPage: 729, // صفحه کتاب
    VisualConceptId.vocabArmchair: 730, // صندلی راحتی دسته‌دار
    VisualConceptId.vocabCashRegister: 731, // صندوق پرداخت
    VisualConceptId.vocabHumanFace: 732, // صورت
    VisualConceptId.vocabOven: 733, // فر
    VisualConceptId.vocabPaperForm: 734, // فرم اداری
    VisualConceptId.vocabDictionary: 735, // فرهنگ لغت
    VisualConceptId.vocabBlackPepperGrinder: 736, // فلفل سیاه
    VisualConceptId.vocabButcherShop: 737, // قصابی
    VisualConceptId.vocabLips: 738, // لب
    VisualConceptId.vocabPajamas: 739, // لباس خواب
    VisualConceptId.vocabOpenDishwasher: 740, // ماشین ظرفشویی
    VisualConceptId.vocabOnePieceSwimsuitGarmentOnly: 741, // مایو
    VisualConceptId.vocabDiploma: 742, // مدرک تحصیلی
    VisualConceptId.vocabBorderCheckpoint: 743, // مرز
    VisualConceptId.vocabSeagull: 744, // مرغ دریایی
    VisualConceptId.vocabShoppingMall: 745, // مرکز خرید
    VisualConceptId.vocabDowntown: 746, // مرکز شهر
    VisualConceptId.vocabDoctorOffice: 747, // مطب پزشک
    VisualConceptId.vocabBedsheet: 748, // ملحفه
    VisualConceptId.vocabQueen: 749, // ملکه
    VisualConceptId.vocabSecretary: 750, // منشی
    VisualConceptId.vocabGuesthouse: 751, // مهمانسرا
    VisualConceptId.vocabMusician: 752, // موسیقیدان
    VisualConceptId.vocabSnack: 753, // میان‌وعده
    VisualConceptId.vocabStudyDesk: 754, // میز تحریر
    VisualConceptId.vocabFruitShop: 755, // میوه‌فروشی
    VisualConceptId.vocabBaoBun: 756, // نان بخارپز مغزدار
    VisualConceptId.vocabLavashFlatbread: 757, // نان لواش سنتی ارمنی
    VisualConceptId.vocabCarpenter: 758, // نجار
    VisualConceptId.vocabTeenagerWithBackpack: 759, // نوجوان
    VisualConceptId.vocabTwoParentsWithChild: 760, // والدین
    VisualConceptId.vocabRailCarriage: 761, // واگن
    VisualConceptId.vocabEntranceDoorwayArrowIn: 762, // ورودی
    VisualConceptId.vocabLawyer: 763, // وکیل
    VisualConceptId.vocabShopWindow: 764, // ویترین مغازه
    VisualConceptId.vocabFabricRolls: 765, // پارچه
    VisualConceptId.vocabParkingLot: 766, // پارکینگ
    VisualConceptId.vocabClothedBackOfAdult: 767, // پشت
    VisualConceptId.vocabWoolYarn: 768, // پشم
    VisualConceptId.vocabCottonBolls: 769, // پنبه
    VisualConceptId.vocabSkinCrossSection: 770, // پوست
    VisualConceptId.vocabLeatherSwatches: 771, // چرم
    VisualConceptId.vocabNaturalWaterSpring: 772, // چشمه
    VisualConceptId.vocabWoodLogs: 773, // چوب
    VisualConceptId.vocabCardigan: 774, // ژاکت جلوباز
    VisualConceptId.vocabKebabSkewers: 775, // کباب
    VisualConceptId.vocabPigeon: 776, // کبوتر
    VisualConceptId.vocabBlazer: 777, // کت تک
    VisualConceptId.vocabTextbook: 778, // کتاب درسی
    VisualConceptId.vocabBookstore: 779, // کتاب‌فروشی
    VisualConceptId.vocabKettle: 780, // کتری
    VisualConceptId.vocabStackedDoubleTeapot: 781, // کتری و قوری دوقلو
    VisualConceptId.vocabFerry: 782, // کشتی مسافربری شهری
    VisualConceptId.vocabParquetFloor: 783, // کف اتاق
    VisualConceptId.vocabSoleOfFoot: 784, // کف پا
    VisualConceptId.vocabKnittedHat: 785, // کلاه بافتنی
    VisualConceptId.vocabWaistBeltOnClothedAdult: 786, // کمر
    VisualConceptId.vocabMeatballs: 787, // کوفته
    VisualConceptId.vocabAirConditioner: 788, // کولر
    VisualConceptId.vocabAlley: 789, // کوچه
    VisualConceptId.vocabShoppingBag: 790, // کیسه خرید
    VisualConceptId.vocabZebraCrossing: 791, // گذرگاه عابر پیاده
    VisualConceptId.vocabNecklace: 792, // گردنبند
    VisualConceptId.vocabWalnuts: 793, // گردو
    VisualConceptId.vocabSparrow: 794, // گنجشک
    VisualConceptId.vocabDrivingLicenseWithCarSymbol: 795, // گواهینامه رانندگی
    VisualConceptId.vocabRawBeef: 796, // گوشت گاو
    VisualConceptId.vocabEarrings: 797, // گوشواره
    VisualConceptId.vocabTheaterStage: 798, // صحنه نمایش
    VisualConceptId.vocabBachelorDiplomaWithCap: 799, // مدرک کارشناسی
    VisualConceptId.vocabFoldedBoxerBriefsGarmentOnly: 800, // لباس زیر
    VisualConceptId.vocabClinic: 801, // مرکز درمانی
    VisualConceptId.vocabStudentDormitory: 802, // خوابگاه دانشجویی
    VisualConceptId.vocabToaster: 803, // توستر
    VisualConceptId.vocabRoadLane: 804, // خط عبوری جاده
    VisualConceptId.vocabProcessedMeats: 805, // فراورده‌های گوشتی
    VisualConceptId.vocabBulgurBowl: 806, // بلغور گندم
    VisualConceptId.vocabStationExit: 807, // در خروجی ایستگاه
    VisualConceptId.vocabChain: 808, // زنجیر
    VisualConceptId.vocabSoySauce: 809, // سس سویا
    VisualConceptId.vocabBathroomWashbasin: 810, // روشویی
    VisualConceptId.vocabSchoolBenchDesk: 811, // نیمکت کلاس
    VisualConceptId.vocabBulletTrain: 812, // قطار تندرو
    VisualConceptId.vocabMountainRidge: 813, // خط‌الرأس کوه
    VisualConceptId.vocabDriedTobaccoLeaves: 814, // دخانیات
    VisualConceptId.vocabMemoryCard: 815, // کارت حافظه
    VisualConceptId.vocabPoliticianAtPodium: 816, // سیاستمدار
    VisualConceptId.vocabMonastery: 817, // مجموعه صومعه تاریخی
    VisualConceptId.vocabAncientRuins: 818, // ویرانه تاریخی
    VisualConceptId.vocabSeniorProfessor: 819, // استاد تمام دانشگاه
    VisualConceptId.vocabSpaResort: 820, // شهرک آب‌درمانی و استراحتگاهی
    VisualConceptId.vocabStandardCertificate: 821, // گواهینامه استاندارد
    VisualConceptId.vocabConcreteBlock: 822, // بتن ساختمانی
    VisualConceptId.vocabLoggia: 823, // ایوان فرورفته و سرپوشیده
    VisualConceptId.vocabSmartBusShelter: 824, // ایستگاه هوشمند حمل‌ونقل
    VisualConceptId.vocabWirelessCharger: 825, // شارژر بی‌سیم
    VisualConceptId.vocabWildlifeBridgeOverHighway: 826, // گذرگاه حیات‌وحش
    VisualConceptId.vocabNutsAndBolts: 827, // پیچ و مهره
    VisualConceptId.vocabCastIronSkillet: 828, // چدن
    VisualConceptId.vocabLavaFlow: 829, // گدازه آتشفشانی
    VisualConceptId.vocabCrystalCluster: 830, // کریستال و بلور خالص
    VisualConceptId.vocabBiogasPlant: 831, // نیروگاه بیوگاز
    VisualConceptId.vocabPeacekeeperBlueHelmet: 832, // نیروی حافظ صلح
    VisualConceptId.vocabPetroglyphStone: 833, // سنگ‌نگاره
    VisualConceptId.vocabCarbonNanotubeLattice: 834, // نانولوله کربنی
    VisualConceptId.vocabParkPavilion: 835, // کوشک
    VisualConceptId.vocabAncientChineseBotanicalEncyclopedia: 836, // دایرةالمعارف گیاه‌شناسی
    VisualConceptId.vocabOrnateHistoricalEntertainmentHouse: 837, // عشرت‌کده
    VisualConceptId.vocabBraidedRiver: 838, // رودخانه گیسوبافته
    VisualConceptId.vocabOceanCrustCrossSection: 839, // سنگ‌کره اقیانوسی
    VisualConceptId.vocabPatentDocumentWithLightbulb: 840, // گواهی ثبت اختراع
    VisualConceptId.vocabSubmarine: 841, // زیردریایی
    VisualConceptId.lexFan: 842, // پنکه
    VisualConceptId.lexIronNail: 843, // میخ
    VisualConceptId.lexStorageRoom: 844, // انباری
    VisualConceptId.lexPlumber: 845, // لوله‌کش
    VisualConceptId.lexLentils: 846, // عدس
    VisualConceptId.lexChickpeas: 847, // نخود
    VisualConceptId.lexSpinach: 848, // اسفناج
    VisualConceptId.lexParsley: 849, // جعفری
    VisualConceptId.lexFigs: 850, // انجیر
    VisualConceptId.lexMixedNuts: 851, // آجیل
    VisualConceptId.lexYeastGranules: 852, // خمیرمایه
    VisualConceptId.lexSaffron: 853, // زعفران
    VisualConceptId.lexCuminSeeds: 854, // زیره
    VisualConceptId.lexGinger: 855, // زنجبیل
    VisualConceptId.lexSesameSeeds: 856, // کنجد
    VisualConceptId.lexPistachios: 857, // پسته
    VisualConceptId.lexCurrencyExchangeKiosk: 858, // صرافی
    VisualConceptId.lexOintmentTube: 859, // پماد
    VisualConceptId.lexGauzeDressing: 860, // پانسمان
    VisualConceptId.lexVaccineVial: 861, // واکسن
    VisualConceptId.lexBicepsMuscle: 862, // ماهیچه
    VisualConceptId.lexSanitizer: 863, // ضدعفونی‌کننده
    VisualConceptId.lexTailor: 864, // خیاط
    VisualConceptId.lexTvPresenter: 865, // مجری
    VisualConceptId.lexOasis: 866, // واحه
    VisualConceptId.lexSproutingSeed: 867, // بذر
    VisualConceptId.lexPoetWithQuill: 868, // شاعر
    VisualConceptId.lexSportsCoach: 869, // مربی
    VisualConceptId.lexReferee: 870, // داور
    VisualConceptId.lexChampionTrophy: 871, // قهرمان
    VisualConceptId.lexMattress: 872, // تشک
    VisualConceptId.lexGarage: 873, // گاراژ
    VisualConceptId.lexFence: 874, // حصار
    VisualConceptId.lexKindergarten: 875, // مهدکودک
    VisualConceptId.lexAppetizer: 876, // پیش‌غذا
    VisualConceptId.lexGreenPeas: 877, // نخودفرنگی
    VisualConceptId.lexTablecloth: 878, // رومیزی
    VisualConceptId.lexCrockery: 879, // ظروف
    VisualConceptId.lexNewsstand: 880, // کیوسک
    VisualConceptId.lexDryCleaners: 881, // خشکشویی
    VisualConceptId.lexAutoWorkshop: 882, // تعمیرگاه
    VisualConceptId.lexHostel: 883, // هاستل
    VisualConceptId.lexBaker: 884, // نانوا
    VisualConceptId.lexBinder: 885, // زونکن
    VisualConceptId.lexReportCard: 886, // کارنامه
    VisualConceptId.lexToothpaste: 887, // خمیردندان
    VisualConceptId.lexAudience: 888, // تماشاگران
    VisualConceptId.lexPalace: 889, // کاخ
    VisualConceptId.lexTower: 890, // برج
    VisualConceptId.lexLightningBolt: 891, // آذرخش
    VisualConceptId.lexMeadow: 892, // چمنزار
    VisualConceptId.lexStream: 893, // جویبار
    VisualConceptId.lexRoots: 894, // ریشه
    VisualConceptId.lexSilkFabric: 895, // ابریشم
    VisualConceptId.lexZipper: 896, // زیپ
    VisualConceptId.lexShirtSleeve: 897, // آستین
    VisualConceptId.lexShirtCollar: 898, // یقه
    VisualConceptId.lexJewelry: 899, // زیورآلات
    VisualConceptId.lexCashier: 900, // صندوقدار
    VisualConceptId.lexChart: 901, // نمودار
    VisualConceptId.lexMotel: 902, // متل
    VisualConceptId.lexLogCabin: 903, // کابین
    VisualConceptId.lexBrakeDisc: 904, // ترمز
    VisualConceptId.lexEngine: 905, // موتور
    VisualConceptId.lexEmbassy: 906, // سفارتخانه
    VisualConceptId.lexFoldedBrochure: 907, // بروشور
    VisualConceptId.lexDoorHandle: 908, // دستگیره
    VisualConceptId.lexGlue: 909, // چسب
    VisualConceptId.lexTreasureChest: 910, // صندوقچه
    VisualConceptId.lexRazorBlade: 911, // تیغه
    VisualConceptId.lexChimney: 912, // دودکش
    VisualConceptId.lexCushion: 913, // کوسن
    VisualConceptId.lexKitchenCabinet: 914, // کابینت
    VisualConceptId.lexFireplace: 915, // شومینه
    VisualConceptId.lexDough: 916, // خمیر
    VisualConceptId.lexMulberry: 917, // توت
    VisualConceptId.lexGroceryStore: 918, // خواربارفروشی
    VisualConceptId.lexBarbecueGrill: 919, // کباب‌پز
    VisualConceptId.lexOmelet: 920, // املت
    VisualConceptId.lexChinHighlighted: 921, // چانه
    VisualConceptId.lexCheekHighlighted: 922, // گونه
    VisualConceptId.lexElbow: 923, // آرنج
    VisualConceptId.lexForeheadHighlighted: 924, // پیشانی
    VisualConceptId.lexCoal: 925, // زغال‌سنگ
    VisualConceptId.lexMud: 926, // گِل‌ولای
    VisualConceptId.lexFurSwatch: 927, // خز
    VisualConceptId.lexPond: 928, // برکه
    VisualConceptId.lexShrub: 929, // بوته
    VisualConceptId.lexMountainPeak: 930, // قله
    VisualConceptId.lexFlood: 931, // سیل
    VisualConceptId.lexBeetle: 932, // حشره
    VisualConceptId.lexBamboo: 933, // بامبو
    VisualConceptId.lexCable: 934, // کابل
    VisualConceptId.lexCalculator: 935, // ماشین‌حساب
    VisualConceptId.lexFlute: 936, // فلوت
    VisualConceptId.lexFramedPortrait: 937, // پرتره
    VisualConceptId.lexPhotographer: 938, // عکاس
    VisualConceptId.lexCourtroom: 939, // دادگاه
    VisualConceptId.lexGuard: 940, // نگهبان
    VisualConceptId.lexPrison: 941, // زندان
    VisualConceptId.lexPoliceOfficer: 942, // افسر
    VisualConceptId.lexSkyscraper: 943, // آسمان‌خراش
    VisualConceptId.lexDawn: 944, // سپیده‌دم
    VisualConceptId.lexHam: 945, // ژامبون
    VisualConceptId.lexBananaMilkshake: 946, // شیرموز
    VisualConceptId.lexTapas: 947, // تاپاس
    VisualConceptId.lexTerrace: 948, // تراس
    VisualConceptId.lexPeninsula: 949, // شبه‌جزیره
    VisualConceptId.lexConsulate: 950, // کنسولگری
    VisualConceptId.lexArtery: 951, // سرخرگ
    VisualConceptId.lexGumsAndTeeth: 952, // لثه
    VisualConceptId.lexPlateau: 953, // فلات
    VisualConceptId.lexResort: 954, // تفرجگاه
    VisualConceptId.lexFlowerBud: 955, // غنچه
    VisualConceptId.lexProcessorChip: 956, // پردازنده
    VisualConceptId.lexCalligrapher: 957, // خوشنویس
    VisualConceptId.lexEmbroidery: 958, // گلدوزی
    VisualConceptId.lexAtomModel: 959, // اتم
    VisualConceptId.lexMoleculeModel: 960, // مولکول
    VisualConceptId.lexLaserBeam: 961, // لیزر
    VisualConceptId.lexAmmoniteFossil: 962, // فسیل‌ها
    VisualConceptId.lexWorkshop: 963, // کارگاه
    VisualConceptId.lexCerealGrains: 964, // غلات
    VisualConceptId.lexMoss: 965, // خزه
    VisualConceptId.lexGreenhouse: 966, // گلخانه
    VisualConceptId.lexCompostBin: 967, // کمپوست
    VisualConceptId.lexGazelle: 968, // آهو
    VisualConceptId.lexWebcam: 969, // وب‌کم
    VisualConceptId.lexPoster: 970, // پوستر
    VisualConceptId.lexIntestines: 971, // روده
    VisualConceptId.lexNerve: 972, // عصب
    VisualConceptId.lexBacteria: 973, // باکتری
    VisualConceptId.lexSunscreen: 974, // ضدآفتاب
    VisualConceptId.lexTowTruck: 975, // امدادخودرو
    VisualConceptId.lexJanitor: 976, // سرایدار
    VisualConceptId.lexAntibioticCapsules: 977, // آنتی‌بیوتیک
    VisualConceptId.lexSensor: 978, // حسگر
    VisualConceptId.lexYShapedAntibody: 979, // پادتن
    VisualConceptId.lexWatercolorPalette: 980, // آبرنگ
    VisualConceptId.lexProsecutor: 981, // دادستان
    VisualConceptId.lexParliamentChamber: 982, // پارلمان
    VisualConceptId.lexMinistryBuilding: 983, // وزارتخانه
    VisualConceptId.lexDiplomat: 984, // سفیر
    VisualConceptId.lexEncyclopedia: 985, // دانشنامه
    VisualConceptId.lexGenerator: 986, // ژنراتور
    VisualConceptId.lexForestRanger: 987, // جنگلبان
    VisualConceptId.lexCistern: 988, // آب‌انبار
    VisualConceptId.lexMidwife: 989, // ماما
    VisualConceptId.lexMountaineer: 990, // کوه‌نورد
    VisualConceptId.lexOverpass: 991, // روگذر
    VisualConceptId.lexDiode: 992, // دیود
    VisualConceptId.lexGyroscope: 993, // ژیروسکوپ
    VisualConceptId.lexTransistor: 994, // ترانزیستور
    VisualConceptId.lexFilmDirector: 995, // فیلم‌ساز
    VisualConceptId.lexStoryboard: 996, // استوری‌برد
    VisualConceptId.lexTeleprompter: 997, // اتوکیو
    VisualConceptId.lexEarthEmbankment: 998, // خاکریز
    VisualConceptId.lexPlankton: 999, // پلانکتون
    VisualConceptId.lexPowerInverter: 1000, // اینورتر
    VisualConceptId.lexAnkleTendon: 1001, // تاندون
    VisualConceptId.lexPancreas: 1002, // لوزالمعده
    VisualConceptId.lexSynapse: 1003, // سیناپس
    VisualConceptId.lexDentalImplant: 1004, // ایمپلنت
    VisualConceptId.lexProstheticLeg: 1005, // پروتز
    VisualConceptId.lexEsophagus: 1006, // مری
    VisualConceptId.lexCerebellum: 1007, // مخچه
    VisualConceptId.lexGouachePaintPots: 1008, // گواش
    VisualConceptId.lexArtStudio: 1009, // آتلیه
    VisualConceptId.lexMuqarnasVault: 1010, // مقرنس
    VisualConceptId.lexQanatCutaway: 1011, // قنات
    VisualConceptId.lexPapyrus: 1012, // پاپیروس
    VisualConceptId.lexSavanna: 1013, // ساوانا
    VisualConceptId.lexZiggurat: 1014, // زیگورات
    VisualConceptId.lexAstrolabe: 1015, // اسطرلاب
    VisualConceptId.lexSupercomputer: 1016, // ابررایانه
    VisualConceptId.lexSemiconductorWafer: 1017, // نیمه‌رسانا
    VisualConceptId.lexMicroplasticFragments: 1018, // میکروپلاستیک
    VisualConceptId.lexSenator: 1019, // سناتور
    VisualConceptId.lexHologram: 1020, // هولوگرام
    VisualConceptId.lexCameraAperture: 1021, // دیافراگم
    VisualConceptId.lexOhmmeter: 1022, // اهم‌سنج
    VisualConceptId.lexFullereneBallMolecule: 1023, // فولرن
    VisualConceptId.lexMedicalAutoclave: 1024, // اتوکلاو
    VisualConceptId.lexGeode: 1025, // ژئود
    VisualConceptId.lexMagma: 1026, // ماگما
    VisualConceptId.lexDiatom: 1027, // دیاتومه
    VisualConceptId.lexCaldera: 1028, // کالدرا
    VisualConceptId.lexGlacialMoraine: 1029, // یخرفت
    VisualConceptId.lexMycelium: 1030, // میسلیوم
    VisualConceptId.lexStent: 1031, // استنت
    VisualConceptId.lexAorta: 1032, // آئورت
    VisualConceptId.lexCatheter: 1033, // کاتتر
    VisualConceptId.lexMitochondrion: 1034, // میتوکندری
    VisualConceptId.lexLymphocyte: 1035, // لنفوسیت
    VisualConceptId.lexElectronicSocket: 1036, // سوکت
    VisualConceptId.lexPalimpsest: 1037, // پالیمپسست
    VisualConceptId.lexGrapheneHexagonalSheet: 1038, // گرافن
    VisualConceptId.lexCorundumCrystal: 1039, // کرندوم
    VisualConceptId.lexChloroplast: 1040, // کلروپلاست
    VisualConceptId.lexAcropolis: 1041, // آکروپولیس
    VisualConceptId.lexBlindArch: 1042, // طاق‌نما
    VisualConceptId.lexRefinery: 1043, // پالایشگاه
    VisualConceptId.lexMarbleBust: 1044, // نیم‌تنه
    VisualConceptId.lexStoneTablet: 1045, // لوح
    VisualConceptId.lexTomboloBeachIsland: 1046, // تومبولو
    VisualConceptId.lexGrabenFaultValley: 1047, // گرابن
    VisualConceptId.lexSphalerite: 1048, // اسفالریت
    VisualConceptId.lexAzurite: 1049, // آزوریت
    VisualConceptId.lexBismuthCrystal: 1050, // بیسموت
    VisualConceptId.lexHematite: 1051, // هماتیت
    VisualConceptId.lexMalachite: 1052, // مالاکیت
    VisualConceptId.lexOlivine: 1053, // الیوین
    VisualConceptId.lexAragonite: 1054, // آراگونیت
    VisualConceptId.lexQuartzite: 1055, // کوارتزیت
    VisualConceptId.lexDolomite: 1056, // دولومیت
    VisualConceptId.lexMuscoviteMica: 1057, // مسکوویت
    VisualConceptId.cardBackgammon: 1058, // تخته‌نرد
    VisualConceptId.cardTemple: 1059, // معبد
    VisualConceptId.cardCaravanserai: 1060, // کاروانسرا
    VisualConceptId.cardCourier: 1061, // پیک
    VisualConceptId.cardWeighingScale: 1062, // ترازو
    VisualConceptId.cardAthlete: 1063, // ورزشکار
    VisualConceptId.cardLibrarian: 1064, // کتابدار
    VisualConceptId.cardResearcher: 1065, // پژوهشگر
    VisualConceptId.cardSculptor: 1066, // مجسمه‌ساز
    VisualConceptId.cardArmenianKhachkarCrossStone: 1067, // خاچکار
    VisualConceptId.cardDancer: 1068, // رقصنده
    VisualConceptId.cardHall: 1069, // تالار
    VisualConceptId.cardFireworks: 1070, // آتش‌بازی
    VisualConceptId.cardArmenianGataPastry: 1071, // گاتا
    VisualConceptId.cardArtGallery: 1072, // نگارخانه
    VisualConceptId.cardComposer: 1073, // آهنگساز
    VisualConceptId.cardPipe: 1074, // لوله
    VisualConceptId.cardClothesHanger: 1075, // چوب‌لباسی
    VisualConceptId.cardPorridge: 1076, // حریره
    VisualConceptId.cardPelmeni: 1077, // پلمنی
    VisualConceptId.cardColdCuts: 1078, // کالباس
    VisualConceptId.cardBeetroot: 1079, // چغندر
    VisualConceptId.cardSourCherries: 1080, // آلبالو
    VisualConceptId.cardScrew: 1081, // پیچ
    VisualConceptId.cardFootpath: 1082, // کورهراه
    VisualConceptId.cardThyme: 1083, // آویشن
    VisualConceptId.cardHazelnuts: 1084, // فندق
    VisualConceptId.cardBaklava: 1085, // باقلوا
    VisualConceptId.cardTurkishDelight: 1086, // راحت‌الحلقوم
    VisualConceptId.cardWire: 1087, // سیم
    VisualConceptId.cardRope: 1088, // طناب
    VisualConceptId.cardFlowerVase: 1089, // گلدان
    VisualConceptId.cardCobbler: 1090, // کفاش
    VisualConceptId.cardLocksmith: 1091, // کلیدساز
    VisualConceptId.cardLinen: 1092, // کتان
    VisualConceptId.cardDenim: 1093, // جین
    VisualConceptId.cardVelvet: 1094, // مخمل
    VisualConceptId.cardRaincoat: 1095, // بارانی
    VisualConceptId.cardBracelet: 1096, // دستبند
    VisualConceptId.cardPerfume: 1097, // عطر
    VisualConceptId.cardMinibus: 1098, // مینی‌بوس
    VisualConceptId.cardTurkishSharedTaxi: 1099, // دولموش
    VisualConceptId.cardArticulatedBus: 1100, // متروبوس
    VisualConceptId.cardWindshieldWiper: 1101, // برف‌پاک‌کن
    VisualConceptId.cardCarTransporter: 1102, // خودروبر
    VisualConceptId.cardElementarySchool: 1103, // دبستان
    VisualConceptId.cardWarehouse: 1104, // انبار
    VisualConceptId.cardBaglamaLute: 1105, // باغلاما
    VisualConceptId.cardReedFlute: 1106, // نی
    VisualConceptId.cardBay: 1107, // خلیج
    VisualConceptId.cardVineyard: 1108, // تاکستان
    VisualConceptId.cardTofu: 1109, // توفو
    VisualConceptId.cardTreadmill: 1110, // تردمیل
    VisualConceptId.cardPanda: 1111, // پاندا
    VisualConceptId.cardPasture: 1112, // چراگاه
    VisualConceptId.cardStork: 1113, // لک‌لک
    VisualConceptId.cardSwallowBird: 1114, // پرستو
    VisualConceptId.cardHedgehog: 1115, // جوجه‌تیغی
    VisualConceptId.cardShepherd: 1116, // چوپان
    VisualConceptId.cardWing: 1117, // بال
    VisualConceptId.cardFeather: 1118, // پر
    VisualConceptId.cardBirdBeak: 1119, // نوک
    VisualConceptId.cardPaw: 1120, // پنجه
    VisualConceptId.cardCatTail: 1121, // دم
    VisualConceptId.cardCopperCoil: 1122, // مس
    VisualConceptId.cardIronIngot: 1123, // آهن
    VisualConceptId.cardGoldBars: 1124, // طلا
    VisualConceptId.cardSilverBars: 1125, // نقره
    VisualConceptId.cardAvalanche: 1126, // بهمن
    VisualConceptId.cardSteppe: 1127, // استپ
    VisualConceptId.cardTaiga: 1128, // تایگا
    VisualConceptId.cardTundra: 1129, // توندرا
    VisualConceptId.cardDew: 1130, // شبنم
    VisualConceptId.cardCello: 1131, // ویولنسل
    VisualConceptId.cardArchive: 1132, // بایگانی
    VisualConceptId.cardVein: 1133, // رگ
    VisualConceptId.cardTornado: 1134, // گردباد
    VisualConceptId.cardPowerPlant: 1135, // نیروگاه
    VisualConceptId.cardFertilizerBag: 1136, // کود
    VisualConceptId.cardBoutiqueHotel: 1137, // بوتیک‌هتل
    VisualConceptId.cardTownship: 1138, // شهرک
    VisualConceptId.cardUnderpass: 1139, // زیرگذر
    VisualConceptId.cardPedestrianStreet: 1140, // پیاده‌راه
    VisualConceptId.cardBarcode: 1141, // بارکد
    VisualConceptId.cardTennisRacket: 1142, // راکت
    VisualConceptId.cardPolarRegion: 1143, // قطب
    VisualConceptId.cardSkeleton: 1144, // استخوان‌بندی
    VisualConceptId.cardCropField: 1145, // کشتزار
    VisualConceptId.cardGoalkeeper: 1146, // دروازه‌بان
    VisualConceptId.cardStreetCleaner: 1147, // پاکبان
    VisualConceptId.cardIndustrialMachinery: 1148, // ماشین‌آلات
    VisualConceptId.cardChromosome: 1149, // فام‌تن
    VisualConceptId.cardKneeLigament: 1150, // رباط
    VisualConceptId.cardTsunami: 1151, // سونامی
    VisualConceptId.cardInscribedStone: 1152, // سنگ‌نوشته
    VisualConceptId.cardAncientCityState: 1153, // دولت‌شهر
    VisualConceptId.cardAncientPostalStation: 1154, // چاپارخانه
    VisualConceptId.cardTotemPole: 1155, // توتم
    VisualConceptId.cardBasRelief: 1156, // نقش‌برجسته
    VisualConceptId.cardPigmentPowder: 1157, // رنگدانه
    VisualConceptId.cardSilhouette: 1158, // سایه‌نما
    VisualConceptId.cardAnchorage: 1159, // لنگرگاه
    VisualConceptId.cardOilTanker: 1160, // نفتکش
    VisualConceptId.cardBarge: 1161, // بارج
    VisualConceptId.cardMicrocontroller: 1162, // میکروکنترلر
    VisualConceptId.cardLidarScanner: 1163, // لیدار
    VisualConceptId.cardBiochar: 1164, // زیست‌زغال
    VisualConceptId.cardPeatBog: 1165, // پوده‌زار
    VisualConceptId.cardBasilica: 1166, // باسیلیکا
    VisualConceptId.cardSupernova: 1167, // ابرنواختر
    VisualConceptId.cardPulsar: 1168, // تپ‌اختر
    VisualConceptId.cardQuasar: 1169, // اختروش
    VisualConceptId.cardRadioTelescope: 1170, // رادیوتلسکوپ
    VisualConceptId.cardFamilyTree: 1171, // شجره‌نامه
    VisualConceptId.cardTitanite: 1172, // تیتانیت
    VisualConceptId.cardAlbite: 1173, // آلبیت
    VisualConceptId.cardAmphibole: 1174, // آمفیبول
    VisualConceptId.cardBarite: 1175, // باریتین
    VisualConceptId.cardBiotiteMica: 1176, // بیوتیت
    VisualConceptId.cardCassiterite: 1177, // کاسی‌تریت
    VisualConceptId.cardEpidote: 1178, // اپیدوت
    VisualConceptId.cardStibnite: 1179, // استیبنیت
    VisualConceptId.cardIlmenite: 1180, // ایلمنیت
    VisualConceptId.cardMolybdenite: 1181, // مولیبدنیت
    VisualConceptId.cardPyroxene: 1182, // پیروکسن
    VisualConceptId.cardPlagioclase: 1183, // پلاژیوکلاز
    VisualConceptId.breadRoll: 1184, // نان گرد کوچک
    VisualConceptId.ankleBoot: 1185, // نیم‌بوت
    VisualConceptId.dressShoes: 1186, // کفش مجلسی یا رسمی
    VisualConceptId.baseballCap: 1187, // کلاه نقاب‌دار
    VisualConceptId.handbag: 1188, // کیف دستی
    VisualConceptId.vitamins: 1189, // ویتامین
    VisualConceptId.bookcase: 1190, // قفسه کتاب
    VisualConceptId.furniture: 1191, // مبلمان
    VisualConceptId.facultyBuilding: 1192, // دانشکده
    VisualConceptId.exhibitionHall: 1193, // نمایشگاه
    VisualConceptId.companyOffice: 1194, // شرکت
    VisualConceptId.brimmedHat: 1195, // کلاه لبه‌دار
    VisualConceptId.trafficJam: 1196, // ترافیک
    VisualConceptId.wallClock: 1197, // ساعت دیواری
    VisualConceptId.cookedRice: 1198, // برنج پخته
    VisualConceptId.baguetteSandwich: 1199, // ساندویچ باگت
    VisualConceptId.framedLandscape: 1200, // تابلو نقاشی
    VisualConceptId.hostGreeting: 1201, // میزبان
    VisualConceptId.neighbors: 1202, // همسایه
    VisualConceptId.classmates: 1203, // همکلاسی
    VisualConceptId.grandparents: 1204, // پدربزرگ و مادربزرگ
    VisualConceptId.elderlyPerson: 1205, // سالمند
    VisualConceptId.siblings: 1206, // خواهر و برادرها
    VisualConceptId.civilServant: 1207, // کارمند دولت
    VisualConceptId.medicineShop: 1208, // داروخانه
    VisualConceptId.coffeeShop: 1209, // کافه
    VisualConceptId.waterGlass: 1210, // لیوان
    VisualConceptId.breakfastTray: 1211, // صبحانه
    VisualConceptId.mixedVegetables: 1212, // سبزیجات
    VisualConceptId.mixedDrinks: 1213, // نوشیدنی
    VisualConceptId.ceramicMug: 1214, // ماگ
    VisualConceptId.dessertCup: 1215, // دسر
    VisualConceptId.adultPerson: 1216, // بزرگسال
    VisualConceptId.youngPerson: 1217, // جوان
    VisualConceptId.humanBeing: 1218, // انسان
    VisualConceptId.animalGroup: 1219, // حیوان
    VisualConceptId.grandchild: 1220, // نوه
    VisualConceptId.youngCousins: 1221, // فرزندان فامیل
    VisualConceptId.siblingChild: 1222, // برادرزاده یا خواهرزاده
    VisualConceptId.buildingFloor: 1223, // طبقه ساختمان
    VisualConceptId.timetable: 1224, // برنامه حرکت
    VisualConceptId.visitorPerson: 1225, // بازدیدکننده
    VisualConceptId.platedMeal: 1226, // وعده غذایی
    VisualConceptId.barCounter: 1227, // بار و کافه
    VisualConceptId.footPath: 1228, // مسیر پیاده
    VisualConceptId.scenicView: 1229, // منظره
    VisualConceptId.thunderStorm: 1230, // طوفان همراه با رعدوبرق
    VisualConceptId.groundLayer: 1231, // سطح زمین
    VisualConceptId.transitPass: 1232, // کارت حمل‌ونقل شهری
    VisualConceptId.hairComb: 1233, // شانه مو
    VisualConceptId.potLid: 1234, // درپوش فلزی قابلمه
    VisualConceptId.glassJar: 1235, // شیشه درب‌دار
    VisualConceptId.stringMop: 1236, // تی نظافت
    VisualConceptId.powerCable: 1237, // سیم برق
    VisualConceptId.waterBucket: 1238, // سطل آب
    VisualConceptId.armchair: 1239, // مبل تک‌نفره دسته‌دار
    VisualConceptId.bedMattress: 1240, // تشک تخت
    VisualConceptId.countryCottage: 1241, // کلبه روستایی
    VisualConceptId.postBox: 1242, // صندوق پستی
    VisualConceptId.doorBell: 1243, // زنگ در
    VisualConceptId.bathTub: 1244, // وان حمام
    VisualConceptId.dresser: 1245, // کمد کشودار
    VisualConceptId.strawBroom: 1246, // جاروی دستی
    VisualConceptId.electricPlug: 1247, // دوشاخه برق
    VisualConceptId.atticRoom: 1248, // اتاق زیرشیروانی
    VisualConceptId.laundryBasket: 1249, // لباس‌های شستنی
    VisualConceptId.rolledOats: 1250, // جو دوسر
    VisualConceptId.applePie: 1251, // پای سیب
    VisualConceptId.breadLoaf: 1252, // قرص نان
    VisualConceptId.clearBroth: 1253, // آبگوشت ساده
    VisualConceptId.curryDish: 1254, // خوراک کاری
    VisualConceptId.redChili: 1255, // فلفل تند
    VisualConceptId.cornFlakes: 1256, // غلات صبحانه
    VisualConceptId.yellowMustard: 1257, // سس خردل
    VisualConceptId.spiceBowls: 1258, // ادویه
    VisualConceptId.lemonPitcher: 1259, // لیموناد
    VisualConceptId.cutlerySet: 1260, // قاشق و چنگال و کارد
    VisualConceptId.groceryList: 1261, // لیست خرید
    VisualConceptId.postageStamp: 1262, // تمبر پستی
    VisualConceptId.cashMachine: 1263, // دستگاه خودپرداز
    VisualConceptId.fittingRoom: 1264, // اتاق پرو
    VisualConceptId.cycleLane: 1265, // مسیر ویژه دوچرخه
    VisualConceptId.cargoPort: 1266, // بندرگاه
    VisualConceptId.stationPlatform: 1267, // سکوی مسافران قطار
    VisualConceptId.boxTruck: 1268, // کامیون باری
    VisualConceptId.passengerFerry: 1269, // کشتی مسافربری کوتاه‌مسیر
    VisualConceptId.freeway: 1270, // آزادراه
    VisualConceptId.hotelDesk: 1271, // پیشخوان پذیرش
    VisualConceptId.singleRoom: 1272, // اتاق یک‌تخته
    VisualConceptId.twinRoom: 1273, // اتاق دوتخته
    VisualConceptId.birdsNest: 1274, // لانه پرنده
    VisualConceptId.seaCliff: 1275, // صخره بلند
    VisualConceptId.rainPuddle: 1276, // چاله آب باران
    VisualConceptId.rainForest: 1277, // جنگل بارانی
    VisualConceptId.coastLine: 1278, // خط ساحلی
    VisualConceptId.seaCove: 1279, // خلیج کوچک
    VisualConceptId.playArea: 1280, // زمین بازی کودکان
    VisualConceptId.buildingSite: 1281, // کارگاه ساختمانی
    VisualConceptId.uniCampus: 1282, // محوطه دانشگاه
    VisualConceptId.diplomaScroll: 1283, // مدرک دانشگاهی
    VisualConceptId.awardCertificate: 1284, // گواهی پایان دوره
    VisualConceptId.encyclopediaSet: 1285, // دایرةالمعارف
    VisualConceptId.castleNovel: 1286, // رمان
    VisualConceptId.globeMap: 1287, // جغرافیا
    VisualConceptId.studyNote: 1288, // دفتر یادداشت
    VisualConceptId.chemLab: 1289, // شیمی
    VisualConceptId.refereeWhistle: 1290, // داور ورزشی
    VisualConceptId.sportsMedal: 1291, // مدال
    VisualConceptId.yogaTree: 1292, // یوگا
    VisualConceptId.ankleJoint: 1293, // مچ پا
    VisualConceptId.pressureCuff: 1294, // دستگاه فشار خون
    VisualConceptId.operatingRoom: 1295, // عمل جراحی
    VisualConceptId.musicBand: 1296, // گروه موسیقی
    VisualConceptId.theatreStage: 1297, // صحنه تئاتر
    VisualConceptId.officeStamp: 1298, // مهر اداری
    VisualConceptId.gothicCathedral: 1299, // کلیسای جامع
    VisualConceptId.musicInstruments: 1300, // ساز موسیقی
    VisualConceptId.briocheBun: 1301, // نان شیرین بریوش
    VisualConceptId.thinCrepe: 1302, // کرپ
    VisualConceptId.toastedBread: 1303, // نان تست
    VisualConceptId.raisinPastry: 1304, // شیرینی خمیری
    VisualConceptId.salmonFillet: 1305, // ماهی سالمون
    VisualConceptId.cannedTuna: 1306, // ماهی تن
    VisualConceptId.lambRack: 1307, // گوشت بره
    VisualConceptId.uncookedRice: 1308, // برنج خام
    VisualConceptId.greenTeaCup: 1309, // چای سبز
    VisualConceptId.blackTeaCup: 1310, // چای سیاه
    VisualConceptId.chamomileFlowers: 1311, // گل بابونه
    VisualConceptId.carSteeringWheel: 1312, // فرمان خودرو
    VisualConceptId.carTyre: 1313, // لاستیک خودرو
    VisualConceptId.carBattery: 1314, // باتری خودرو
    VisualConceptId.gearStick: 1315, // دنده خودرو
    VisualConceptId.firstAidBox: 1316, // جعبه کمک‌های اولیه
    VisualConceptId.wallpaperRolls: 1317, // کاغذ دیواری
    VisualConceptId.dirtyDishes: 1318, // ظرف‌های کثیف
    VisualConceptId.foodContainer: 1319, // ظرف درب‌دار
    VisualConceptId.redPaste: 1320, // رب گوجه‌فرنگی
    VisualConceptId.bakedRicePudding: 1321, // شیربرنج تنوری
    VisualConceptId.candleCake: 1322, // کیک تولد
    VisualConceptId.quarkCheese: 1323, // پنیر کوارک
    VisualConceptId.fishMarketShop: 1324, // ماهی‌فروشی
    VisualConceptId.pastryWindow: 1325, // قنادی
    VisualConceptId.clinicWaitingRoom: 1326, // اتاق انتظار مطب
    VisualConceptId.hospitalEmergency: 1327, // بخش اورژانس
    VisualConceptId.orangePumpkin: 1328, // کدو حلوایی
    VisualConceptId.freshZucchini: 1329, // کدو سبز
    VisualConceptId.sourCreamBowl: 1330, // خامه ترش
    VisualConceptId.seafoodPlatter: 1331, // غذاهای دریایی
    VisualConceptId.lightBulbGlass: 1332, // لامپ حبابی
    VisualConceptId.electricSwitch: 1333, // کلید برق
    VisualConceptId.stickyTape: 1334, // نوار چسب
    VisualConceptId.washingPowder: 1335, // پودر لباسشویی
    VisualConceptId.campSleepingBag: 1336, // کیسه خواب
    VisualConceptId.fieldBinoculars: 1337, // دوربین دوچشمی
    VisualConceptId.motorHelmet: 1338, // کلاه ایمنی موتور
    VisualConceptId.pencilPouch: 1339, // جامدادی
    VisualConceptId.chinaGreatWall: 1340, // دیوار بزرگ چین
    VisualConceptId.internetModem: 1341, // مودم اینترنت
    VisualConceptId.dripCoffeeMaker: 1342, // قهوه‌ساز
    VisualConceptId.puffyDuvet: 1343, // لحاف
    VisualConceptId.skinCreamJar: 1344, // کرم پوست
    VisualConceptId.eyeDropBottle: 1345, // قطره چشمی
    VisualConceptId.gauzeBandage: 1346, // باند پانسمان
    VisualConceptId.amberAmpoule: 1347, // آمپول شیشه‌ای
    VisualConceptId.alloyWheel: 1348, // چرخ خودرو
    VisualConceptId.carHeadlight: 1349, // چراغ جلوی خودرو
    VisualConceptId.railwayTrack: 1350, // راه‌آهن
    VisualConceptId.openCarTrunk: 1351, // صندوق عقب خودرو
    VisualConceptId.hairSalonInterior: 1352, // آرایشگاه
    VisualConceptId.movieAuditorium: 1353, // سالن سینما
    VisualConceptId.liveMusicShow: 1354, // کنسرت موسیقی
    VisualConceptId.shoeStorefront: 1355, // کفش‌فروشی
    VisualConceptId.flowerStorefront: 1356, // گلفروشی
    VisualConceptId.jewelStorefront: 1357, // جواهرفروشی
    VisualConceptId.stationeryStorefront: 1358, // لوازم‌التحریرفروشی
    VisualConceptId.hardwareStorefront: 1359, // ابزارفروشی
    VisualConceptId.gasFlameRing: 1360, // شعله گاز
    VisualConceptId.hipJointBone: 1361, // مفصل ران
    VisualConceptId.roundTablets: 1362, // قرص دارو
    VisualConceptId.mosquitoBiteSpot: 1363, // نیش پشه
    VisualConceptId.a2HerbalTea: 1364, // دمنوش گیاهی
    VisualConceptId.a2TinCan: 1365, // قوطی کنسرو
    VisualConceptId.a2WaterHeater: 1366, // آبگرمکن
    VisualConceptId.a2SwimShorts: 1367, // مایو مردانه
    VisualConceptId.a2BoardGame: 1368, // بازی رومیزی
    VisualConceptId.a2Shutters: 1369, // کرکره پنجره
    VisualConceptId.a2ReadingRoom: 1370, // سالن مطالعه
    VisualConceptId.a2BuiltInWardrobe: 1371, // کمد دیواری
    VisualConceptId.a2Villa: 1372, // ویلا
    VisualConceptId.a2TollBooth: 1373, // عوارضی جاده
    VisualConceptId.a2SportsCourt: 1374, // زمین ورزشی
    VisualConceptId.a2AmusementPark: 1375, // شهربازی
    VisualConceptId.a2Dhol: 1376, // دهل ارمنی
    VisualConceptId.a2Tonir: 1377, // تنور سنتی
    VisualConceptId.a2Campfire: 1378, // آتش اردوگاه
    VisualConceptId.a2TrainCompartment: 1379, // کوپه قطار
    VisualConceptId.a2Dacha: 1380, // ویلای ییلاقی
    VisualConceptId.a2RoadBend: 1381, // پیچ جاده
    VisualConceptId.a2Gps: 1382, // مسیریاب
    VisualConceptId.a2Knitting: 1383, // بافتنی
    VisualConceptId.a2OakTree: 1384, // درخت بلوط
    VisualConceptId.a2PlaneTree: 1385, // درخت چنار
    VisualConceptId.a2FireStation: 1386, // آتش‌نشانی
    VisualConceptId.a2PoliceStation: 1387, // کلانتری
    VisualConceptId.a2Monument: 1388, // بنای یادبود
    VisualConceptId.a2Pottery: 1389, // سفالگری
    VisualConceptId.a2IndoorArena: 1390, // سالن ورزشی
    VisualConceptId.a2TaxiRank: 1391, // ایستگاه تاکسی
    VisualConceptId.a2SpeedLimit: 1392, // محدودیت سرعت
    VisualConceptId.a2TrafficSign: 1393, // تابلوی راهنمایی
    VisualConceptId.a2CarHorn: 1394, // بوق خودرو
    VisualConceptId.a2PriceTag: 1395, // برچسب قیمت
    VisualConceptId.a2Ventilation: 1396, // تهویه هوا
    VisualConceptId.a2BloodTest: 1397, // آزمایش خون
    VisualConceptId.a2Frost: 1398, // شبنم یخ‌زده
    VisualConceptId.a2SideDish: 1399, // دورچین غذا
    VisualConceptId.a2Moustache: 1400, // سبیل
    VisualConceptId.a2MusicalNote: 1401, // نت موسیقی
    VisualConceptId.a2WastePaper: 1402, // کاغذ باطله
    VisualConceptId.a2GlassBottle: 1403, // بطری شیشه‌ای
    VisualConceptId.a2AirportShuttle: 1404, // شاتل فرودگاه
    VisualConceptId.a2TicketMachine: 1405, // دستگاه فروش بلیت
    VisualConceptId.a2Metal: 1406, // فلز
    VisualConceptId.a2Plastic: 1407, // پلاستیک
    VisualConceptId.artDoorIntercom: 1408, // آیفون درِ ساختمان
    VisualConceptId.artHousePaint: 1409, // رنگ ساختمانی
    VisualConceptId.artCleaningCloth: 1410, // دستمال نظافت
    VisualConceptId.artDishes: 1411, // ظروف آشپزخانه
    VisualConceptId.artUtensils: 1412, // وسایل آشپزخانه
    VisualConceptId.artAppliances: 1413, // لوازم برقی خانگی
    VisualConceptId.artDiningRoom: 1414, // اتاق غذاخوری
    VisualConceptId.artPantry: 1415, // انباری خانه
    VisualConceptId.artHotelKey: 1416, // کارت کلید اتاق هتل
    VisualConceptId.artTravelGuide: 1417, // کتاب راهنمای سفر
    VisualConceptId.artLuggageLockers: 1418, // امانات چمدان
    VisualConceptId.artStoreAisle: 1419, // راهروی فروشگاه
    VisualConceptId.artDepartmentStore: 1420, // فروشگاه بزرگ چندطبقه
    VisualConceptId.artStudioFlat: 1421, // آپارتمان استودیویی
    VisualConceptId.artLectureHall: 1422, // سالن آمفی‌تئاتر دانشگاه
    VisualConceptId.artCoveredBazaar: 1423, // بازار سرپوشیده
    VisualConceptId.artWindowSill: 1424, // طاقچه پنجره
    VisualConceptId.artApartmentBlock: 1425, // ساختمان مسکونی
    VisualConceptId.artBookFair: 1426, // نمایشگاه کتاب
    VisualConceptId.artHeadquarters: 1427, // دفتر مرکزی
    VisualConceptId.artCheque: 1428, // چک بانکی
    VisualConceptId.artInvoice: 1429, // صورتحساب خرید
    VisualConceptId.artPork: 1430, // گوشت خوک
    VisualConceptId.artGlassPane: 1431, // صفحه شیشه‌ای
    VisualConceptId.artSmartwatch: 1432, // ساعت هوشمند
    VisualConceptId.artChargingCable: 1433, // کابل شارژ
    VisualConceptId.artPrinter3d: 1434, // چاپگر سه‌بعدی
    VisualConceptId.artMicrochip: 1435, // تراشه الکترونیکی
    VisualConceptId.artOud: 1436, // ساز عود
    VisualConceptId.artQanun: 1437, // ساز قانون
    VisualConceptId.artSpaceStation: 1438, // ایستگاه فضایی
    VisualConceptId.artSpacecraft: 1439, // فضاپیما
    VisualConceptId.artElectricCar: 1440, // خودروی برقی
    VisualConceptId.artDam: 1441, // سد آبی
    VisualConceptId.artCoralReef: 1442, // صخره‌های مرجانی
    VisualConceptId.artVentilator: 1443, // دستگاه تنفس مصنوعی
    VisualConceptId.artOpticalFiber: 1444, // کابل فیبر نوری
    VisualConceptId.artIndustrialRobot: 1445, // ربات صنعتی
    VisualConceptId.artWindTurbine: 1446, // توربین بادی
    VisualConceptId.artSolarPlant: 1447, // نیروگاه خورشیدی
    VisualConceptId.artQuantumComputer: 1448, // رایانه کوانتومی
    VisualConceptId.artInfraredTelescope: 1449, // تلسکوپ فروسرخ فضایی
    VisualConceptId.artBaton: 1450, // چوب رهبری ارکستر
    VisualConceptId.artBellTower: 1451, // برج ناقوس کلیسا
    VisualConceptId.artDigestiveSystem: 1452, // دستگاه گوارش
    VisualConceptId.artRespiratorySystem: 1453, // دستگاه تنفسی
    VisualConceptId.artConcreteFrame: 1454, // اسکلت بتنی مسلح
    VisualConceptId.artRocketEngine: 1455, // موتور موشک سوخت مایع
    VisualConceptId.artSchoolCafeteria: 1456, // غذاخوری مدرسه
    VisualConceptId.artGovernmentOffice: 1457, // اداره دولتی
    VisualConceptId.artGroceries: 1458, // خواربار
    VisualConceptId.artIngredients: 1459, // مواد اولیه آشپزی
    VisualConceptId.artOneWay: 1460, // بلیت یک‌طرفه
    VisualConceptId.artRoundTrip: 1461, // بلیت رفت‌وبرگشت
    VisualConceptId.artPackaging: 1462, // بسته‌بندی
    VisualConceptId.artPhotocopy: 1463, // فتوکپی
    VisualConceptId.artCrossword: 1464, // جدول کلمات متقاطع
    VisualConceptId.artCookbook: 1465, // کتاب آشپزی
    VisualConceptId.artTaraz: 1466, // لباس سنتی ارمنی
    VisualConceptId.artRuralGuesthouse: 1467, // مهمان‌خانه روستایی
    VisualConceptId.artWrist: 1468, // مچ دست
    VisualConceptId.artFingernail: 1469, // ناخن
    VisualConceptId.artCarFerry: 1470, // کشتی خودروبر
    VisualConceptId.artTurnSignal: 1471, // چراغ راهنمای خودرو
    VisualConceptId.artInfoDesk: 1472, // میز راهنما
    VisualConceptId.artQueueTicket: 1473, // شماره نوبت
    VisualConceptId.artSchoolYard: 1474, // حیاط ورزش مدرسه
    VisualConceptId.artSchoolKiosk: 1475, // بوفه مدرسه
    VisualConceptId.artMerchandise: 1476, // کالاهای فروشگاهی
    VisualConceptId.artCashChange: 1477, // بقیه پول
    VisualConceptId.artWorkstation: 1478, // میز کار
    VisualConceptId.artGroundFloor: 1479, // طبقه همکف
    VisualConceptId.artObservatory: 1480, // رصدخانه
    VisualConceptId.artSecurityCamera: 1481, // دوربین مداربسته
    VisualConceptId.artScaffold: 1482, // داربست ساختمانی
    VisualConceptId.artSafetyEquipment: 1483, // تجهیزات ایمنی فردی
    VisualConceptId.artAutonomousCar: 1484, // خودروی خودران
    VisualConceptId.artEvBattery: 1485, // باتری خودروی برقی
    VisualConceptId.artHydropower: 1486, // نیروگاه برق‌آبی
    VisualConceptId.artWastewaterPlant: 1487, // تصفیه‌خانه فاضلاب
    VisualConceptId.artMountainPass: 1488, // گردنه کوهستانی
    VisualConceptId.artPlateau: 1489, // ییلاق کوهستانی
    VisualConceptId.artThermalSpring: 1490, // چشمه آب‌گرم درمانی
    VisualConceptId.artRiverCanyon: 1491, // تنگه رودخانه
    VisualConceptId.artPassengerPier: 1492, // اسکله مسافربری
    VisualConceptId.artRiverWalk: 1493, // ساحل‌راه
    VisualConceptId.artLookout: 1494, // سکوی تماشا
    VisualConceptId.artRiverbank: 1495, // کرانه رود
    VisualConceptId.artCabinBag: 1496, // بار دستی هواپیما
    VisualConceptId.artBoardingGate: 1497, // گیت پرواز
    VisualConceptId.artReservedSeat: 1498, // صندلی رزروشده
    VisualConceptId.artDetour: 1499, // مسیر انحرافی
    VisualConceptId.artOneWayStreet: 1500, // خیابان یک‌طرفه
    VisualConceptId.artServiceWindow: 1501, // باجه اداری
    VisualConceptId.artCasement: 1502, // لنگه پنجره
    VisualConceptId.artEntryHall: 1503, // هال ورودی
    VisualConceptId.artChristmasTree: 1504, // درخت کریسمس
    VisualConceptId.artPlayingCards: 1505, // دسته ورق بازی
    VisualConceptId.artHandicrafts: 1506, // صنایع دستی
    VisualConceptId.artPhotoAlbum: 1507, // آلبوم عکس
    VisualConceptId.artComic: 1508, // داستان مصور
    VisualConceptId.artDiary: 1509, // دفتر خاطرات روزانه
    VisualConceptId.artPlanner: 1510, // دفترچه برنامه‌ریزی
    VisualConceptId.artManual: 1511, // دفترچه راهنما
    VisualConceptId.artSketch: 1512, // نقاشی خطی
    VisualConceptId.artMiniature: 1513, // نگارگری
    VisualConceptId.artMarbling: 1514, // نقاشی ابروباد
    VisualConceptId.artInkBrush: 1515, // خوشنویسی چینی
    VisualConceptId.artCombiBoiler: 1516, // پکیج گرمایشی خانگی
    VisualConceptId.artRadiator: 1517, // سیستم گرمایش
    VisualConceptId.artPhoneBattery: 1518, // باتری شارژی گوشی
    VisualConceptId.artArtStudio: 1519, // کارگاه هنری
    VisualConceptId.artHarvest: 1520, // محصول کشاورزی
    VisualConceptId.artLitter: 1521, // زباله رهاشده
    VisualConceptId.artDust: 1522, // گردوغبار
    VisualConceptId.artFog: 1523, // مه غلیظ
    VisualConceptId.artHorizon: 1524, // افق
    VisualConceptId.artWindstorm: 1525, // طوفان باد
    VisualConceptId.artSnacks: 1526, // تنقلات
    VisualConceptId.artEssentials: 1527, // لوازم مصرفی روزانه
    VisualConceptId.artJoint: 1528, // مفصل
    VisualConceptId.artFracture: 1529, // شکستگی استخوان
    VisualConceptId.artXray: 1530, // عکس رادیولوژی
    VisualConceptId.artBruise: 1531, // کبودی
    VisualConceptId.artDocuments: 1532, // مدارک اداری
    VisualConceptId.artUtilityBill: 1533, // قبض آب و برق
    VisualConceptId.artSignature: 1534, // امضا
    VisualConceptId.artClassNotes: 1535, // جزوه
    VisualConceptId.artTravelAgency: 1536, // آژانس مسافرتی
    VisualConceptId.artPastryShop: 1537, // شیرینی‌فروشی
    VisualConceptId.artMarina: 1538, // اسکله تفریحی
    VisualConceptId.artLandmark: 1539, // بنای تاریخی
    VisualConceptId.artCostume: 1540, // لباس نمایش
    VisualConceptId.artPatterns: 1541, // طرح پارچه
    VisualConceptId.artMusicAlbum: 1542, // آلبوم موسیقی
    VisualConceptId.artPrint: 1543, // عکس چاپی
    VisualConceptId.artScreenplay: 1544, // فیلم‌نامه
    VisualConceptId.artReport: 1545, // گزارش کاری
    VisualConceptId.artWarranty: 1546, // ضمانت‌نامه
    VisualConceptId.artExamSheet: 1547, // برگه آزمون
    VisualConceptId.artQrTile: 1548, // رمزینه پاسخ سریع
    VisualConceptId.artTourismLeaflet: 1549, // بروشور گردشگری
    VisualConceptId.artClassified: 1550, // آگهی استخدام
    VisualConceptId.artWeeklyGrid: 1551, // برنامه هفتگی کلاس‌ها
    VisualConceptId.artBasil: 1552, // ریحان
    VisualConceptId.artCilantro: 1553, // گشنیز
    VisualConceptId.artTarragon: 1554, // ترخون
    VisualConceptId.artBlackberry: 1555, // تمشک سیاه
    VisualConceptId.artRaspberry: 1556, // تمشک سرخ
    VisualConceptId.artKingfisher: 1557, // ماهی‌خورک
    VisualConceptId.artKestrel: 1558, // دلیجه
    VisualConceptId.artAlpineMarmot: 1559, // مارموت آلپی
    VisualConceptId.artCicada: 1560, // زنجره
    VisualConceptId.artLimpet: 1561, // کلاه‌صدف
    VisualConceptId.artBromeliad: 1562, // بروملیاد
    VisualConceptId.artCichlid: 1563, // سیچلید
    VisualConceptId.artLichen: 1564, // گلسنگ روی شاخه
    VisualConceptId.artReptile: 1565, // جانور خزنده
    VisualConceptId.artPollinator: 1566, // حشره گرده‌افشان
    VisualConceptId.artPasserine: 1567, // گنجشک‌سان
    VisualConceptId.artCnidarian: 1568, // گزنده‌تبار
    VisualConceptId.artGastropod: 1569, // شکم‌پا
    VisualConceptId.artBivalve: 1570, // دوکفه‌ای
    VisualConceptId.artInvertebrate: 1571, // جانور بی‌مهره
    VisualConceptId.artAmphibian: 1572, // جانور دوزیست
    VisualConceptId.artAmericanAlligator: 1573, // الیگاتور آمریکایی
    VisualConceptId.artWoodpecker: 1574, // دارکوب
    VisualConceptId.artColeoptera: 1575, // سخت‌بالپوشان
    VisualConceptId.artCaliforniaKingsnake: 1576, // شاه‌مار کالیفرنیا
    VisualConceptId.artArthropod: 1577, // جانور بندپا
    VisualConceptId.artColander: 1578, // آبکش
    VisualConceptId.artGrater: 1579, // رنده آشپزخانه
    VisualConceptId.artElectricKettle: 1580, // کتری برقی
    VisualConceptId.artBlender: 1581, // مخلوط‌کن
    VisualConceptId.artOrientalPoppy: 1582, // گل شقایق
    VisualConceptId.artMossPlant: 1583, // گیاه خزه
    VisualConceptId.artMammalia: 1584, // جانور پستاندار
    VisualConceptId.artMigratingBird: 1585, // پرنده مهاجر
    VisualConceptId.artPinniped: 1586, // پستاندار باله‌پا
    VisualConceptId.artCanid: 1587, // جانور سگ‌سان
    VisualConceptId.artFelid: 1588, // جانور گربه‌سان
    VisualConceptId.artPrimate: 1589, // جانور نخستی
    VisualConceptId.artMarsupial: 1590, // پستاندار کیسه‌دار
    VisualConceptId.artPelagicBird: 1591, // پرنده اقیانوسی
    VisualConceptId.artNectarivore: 1592, // پرنده شهدخوار
    VisualConceptId.artIsopod: 1593, // سخت‌پوست جورپا
    VisualConceptId.artCephalopod: 1594, // نرم‌تن سرپا
    VisualConceptId.artEchinoderm: 1595, // جانور خارپوست
    VisualConceptId.artAnuran: 1596, // دوزیست بی‌دم
    VisualConceptId.artHexapod: 1597, // جانور شش‌پا
    VisualConceptId.artHymenoptera: 1598, // حشره پرده‌بال
    VisualConceptId.artHemiptera: 1599, // حشره نیم‌بال
    VisualConceptId.artLepidoptera: 1600, // حشره پولک‌بال
    VisualConceptId.artChelicerate: 1601, // بندپای گیره‌دار
    VisualConceptId.artChelonian: 1602, // خزنده لاک‌دار
    VisualConceptId.artLagomorph: 1603, // جانور خرگوش‌سان
    VisualConceptId.artCorvid: 1604, // پرنده کلاغ‌سان
    VisualConceptId.artBovid: 1605, // جانور گاوسان
    VisualConceptId.artRuminant: 1606, // پستاندار نشخوارکننده
    VisualConceptId.artUngulate: 1607, // پستاندار سم‌دار
    VisualConceptId.artBasidiomycete: 1608, // قارچ چتری بازیدیومی
    VisualConceptId.artAngiosperm: 1609, // گیاه نهان‌دانه
    VisualConceptId.artInflorescence: 1610, // گل‌آذین گیاه
    VisualConceptId.artGranivore: 1611, // پرنده دانه‌خوار
    VisualConceptId.artInsectivore: 1612, // جانور حشره‌خوار
    VisualConceptId.artTuber: 1613, // غده گیاهی
    VisualConceptId.artPlantBulb: 1614, // پیاز گیاه
    VisualConceptId.artTaproot: 1615, // ریشه راست گیاه
    VisualConceptId.artDrupe: 1616, // میوه شفت
    VisualConceptId.artHesperidium: 1617, // میوه سته مرکبات
    VisualConceptId.artFabaceae: 1618, // گیاه تیره باقلاییان
    VisualConceptId.artPoaceae: 1619, // گیاه تیره گندمیان
    VisualConceptId.artLamiaceae: 1620, // گیاه تیره نعناعیان
    VisualConceptId.artSolanaceae: 1621, // گیاه تیره بادنجانیان
    VisualConceptId.artCucurbitaceae: 1622, // گیاه تیره کدوییان
    VisualConceptId.artCrucifer: 1623, // گیاه تیره شب‌بویان
    VisualConceptId.artRosaceae: 1624, // گیاه تیره گل‌سرخیان
    VisualConceptId.artAsteraceae: 1625, // گیاه تیره کاسنیان
    VisualConceptId.picBoardroom: 1626, // اتاق جلسات هیئت مدیره
    VisualConceptId.picLedger: 1627, // دفتر کل حسابداری
    VisualConceptId.picCameraLens: 1628, // لنز دوربین عکاسی
    VisualConceptId.picRadarDish: 1629, // آنتن رادار
    VisualConceptId.picElectricMotor: 1630, // موتور برقی
    VisualConceptId.picServerRack: 1631, // سرور رایانه
    VisualConceptId.picWifiRouter: 1632, // مسیریاب بی‌سیم
    VisualConceptId.picDesktopPc: 1633, // رایانه رومیزی
    VisualConceptId.picCircuitBoard: 1634, // برد مدار الکتریکی
    VisualConceptId.picFlatbedScanner: 1635, // اسکنر اسناد
    VisualConceptId.picPowerAdapter: 1636, // آداپتور برق
    VisualConceptId.picTvAntenna: 1637, // آنتن تلویزیون
    VisualConceptId.picJudgeGavel: 1638, // چکش قاضی
    VisualConceptId.picOrigamiCrane: 1639, // اوریگامی کاغذی
    VisualConceptId.picStoneArch: 1640, // طاق سنگی
    VisualConceptId.picPottersClay: 1641, // خاک رس سفالگری
    VisualConceptId.picPotteryKiln: 1642, // کوره سفالگری
    VisualConceptId.picWeavingLoom: 1643, // دار بافندگی
    VisualConceptId.picTiledDome: 1644, // گنبد کاشی‌کاری
    VisualConceptId.picArtEasel: 1645, // سه‌پایه نقاشی
    VisualConceptId.picWoodChisel: 1646, // مغار چوب‌تراشی
    VisualConceptId.picStoneColumn: 1647, // ستون سنگی بنا
    VisualConceptId.picWallFresco: 1648, // نقاشی دیواری گچی
    VisualConceptId.picTileMosaic: 1649, // موزاییک هنری
    VisualConceptId.picWhiteMarble: 1650, // سنگ مرمر سفید
    VisualConceptId.picBlankCanvas: 1651, // بوم خالی نقاشی
    VisualConceptId.picPaintPalette: 1652, // پالت رنگ نقاشی
    VisualConceptId.picFloorBlueprint: 1653, // نقشه معماری ساختمان
    VisualConceptId.picInnerCourtyard: 1654, // حیاط مرکزی خانه
    VisualConceptId.picWallTapestry: 1655, // پرده نقش‌دار بافته
    VisualConceptId.picPostman: 1656, // نامه‌رسان پست
    VisualConceptId.picFlightAttendant: 1657, // مهماندار هواپیما
    VisualConceptId.picVeterinarian: 1658, // دامپزشک
    VisualConceptId.picEyeDoctor: 1659, // چشم‌پزشک
    VisualConceptId.picPhysiotherapist: 1660, // متخصص فیزیوتراپی
    VisualConceptId.picReceptionClerk: 1661, // مسئول پذیرش هتل
    VisualConceptId.picRepairTechnician: 1662, // تعمیرکار وسایل برقی
    VisualConceptId.picTrainConductor: 1663, // مأمور کنترل بلیت
    VisualConceptId.picTrackRunner: 1664, // دونده مسابقه
    VisualConceptId.picFilmActress: 1665, // بازیگر زن
    VisualConceptId.picSingingChoir: 1666, // گروه همسرایان
    VisualConceptId.picWaitingLine: 1667, // صف انتظار
    VisualConceptId.picPeopleCrowd: 1668, // جمعیت انبوه مردم
    VisualConceptId.picWeddingCouple: 1669, // عروس و داماد
    VisualConceptId.picTwinBrothers: 1670, // برادران دوقلو
    VisualConceptId.picCrutches: 1671, // عصای زیر بغل
    VisualConceptId.picSandDune: 1672, // تپه شنی کویری
    VisualConceptId.picDeepFjord: 1673, // آبدره یخچالی
    VisualConceptId.picRiverDelta: 1674, // دلتای رودخانه
    VisualConceptId.picVolcanicCrater: 1675, // دهانه آتشفشان
    VisualConceptId.picVeniceGondola: 1676, // قایق گوندولا
    VisualConceptId.picSailCatamaran: 1677, // قایق دوبدنه
    VisualConceptId.picIslandCluster: 1678, // مجمع‌الجزایر
    VisualConceptId.picStoneFortress: 1679, // قلعه نظامی
    VisualConceptId.picCoralAtoll: 1680, // آبسنگ حلقوی
    VisualConceptId.picObelisk: 1681, // ستون ابلیسک
    VisualConceptId.picMinaret: 1682, // مناره مسجد
    VisualConceptId.picPagoda: 1683, // پاگودا
    VisualConceptId.picChariot: 1684, // ارابه باستانی
    VisualConceptId.picGalleon: 1685, // کشتی بادبانی گالیون
    VisualConceptId.picAqueduct: 1686, // آب‌گذر طاق‌دار
    VisualConceptId.picAmphitheatre: 1687, // آمفی‌تئاتر باستانی
    VisualConceptId.picOakAcorn: 1688, // میوه بلوط
    VisualConceptId.picCypressTree: 1689, // درخت سرو ستونی
    VisualConceptId.picCedarTree: 1690, // درخت سدر
    VisualConceptId.picRosePetal: 1691, // گلبرگ گل
    VisualConceptId.picYoungTree: 1692, // نهال درخت
    VisualConceptId.picRiverPebble: 1693, // سنگریزه رودخانه
    VisualConceptId.picRockBoulder: 1694, // تخته سنگ بزرگ
    VisualConceptId.picPinkBlossom: 1695, // شکوفه درخت
    VisualConceptId.picReedMarsh: 1696, // تالاب نیزار
    VisualConceptId.picWasteLandfill: 1697, // محل دفن زباله
    VisualConceptId.picFruitOrchard: 1698, // باغ درختان میوه
    VisualConceptId.picLandslide: 1699, // رانش زمین
    VisualConceptId.picHotGeyser: 1700, // آبفشان گرم
    VisualConceptId.picSeaKelp: 1701, // جلبک قهوه‌ای دریایی
    VisualConceptId.picMangroveTree: 1702, // درخت حرا
    VisualConceptId.picWindGauge: 1703, // بادسنج فنجانی
    VisualConceptId.picKiwiBird: 1704, // پرنده کیوی
    VisualConceptId.picIbis: 1705, // پرنده اکراس
    VisualConceptId.picMacaw: 1706, // طوطی ماکائو
    VisualConceptId.picGrebe: 1707, // پرنده کشیم
    VisualConceptId.picGodwit: 1708, // پرنده گادویت
    VisualConceptId.picHoopoe: 1709, // پرنده هدهد
    VisualConceptId.picCondor: 1710, // کرکس کندور
    VisualConceptId.picCurlew: 1711, // پرنده گیلانشاه
    VisualConceptId.picJackdaw: 1712, // پرنده زاغچه
    VisualConceptId.picHoatzin: 1713, // پرنده هوآتزین
    VisualConceptId.picLapwing: 1714, // پرنده خروس‌کلی
    VisualConceptId.picJacana: 1715, // پرنده یاکانا
    VisualConceptId.picGoshawk: 1716, // پرنده طرلان
    VisualConceptId.picGrosbeak: 1717, // سهره منقارستبر
    VisualConceptId.picHornbill: 1718, // پرنده نوک‌شاخ
    VisualConceptId.picCassowary: 1719, // پرنده کاسواری
    VisualConceptId.picIbex: 1720, // بز کوهی آلپ
    VisualConceptId.picKudu: 1721, // آنتلوپ کودو
    VisualConceptId.picHyrax: 1722, // خرگوش کوهی هایرکس
    VisualConceptId.picIndri: 1723, // لمور ایندری
    VisualConceptId.picMarten: 1724, // سمور جنگلی
    VisualConceptId.picLangur: 1725, // میمون لانگور
    VisualConceptId.picJerboa: 1726, // موش دوپا
    VisualConceptId.picImpala: 1727, // آنتلوپ ایمپالا
    VisualConceptId.picColobus: 1728, // میمون کولوبوس
    VisualConceptId.picManatee: 1729, // گاو دریایی لامانتین
    VisualConceptId.picGuanaco: 1730, // گواناکو
    VisualConceptId.picKinkajou: 1731, // کینکاجو
    VisualConceptId.picCapybara: 1732, // کاپیبارا
    VisualConceptId.picMonotreme: 1733, // پستاندار تک‌سوراخی
    VisualConceptId.picHominoid: 1734, // نخستی انسان‌وار
    VisualConceptId.picAphid: 1735, // حشره شته
    VisualConceptId.picAxolotl: 1736, // سمندر آکسولوتل
    VisualConceptId.picIguana: 1737, // مارمولک ایگوانا
    VisualConceptId.picChrysalis: 1738, // شفیره پروانه
    VisualConceptId.picHoverfly: 1739, // مگس گل‌نشین
    VisualConceptId.picBarnacle: 1740, // سخت‌پوست کشتی‌چسب
    VisualConceptId.picMedusa: 1741, // مدوز دریایی
    VisualConceptId.picCuttlefish: 1742, // سپیداج دریایی
    VisualConceptId.picCoelacanth: 1743, // ماهی سیلاکانت
    VisualConceptId.picLungfish: 1744, // ماهی شش‌دار
    VisualConceptId.picLamprey: 1745, // ماهی دهان‌گرد لامپری
    VisualConceptId.picSeaCucumber: 1746, // خیار دریایی
    VisualConceptId.picAnnelid: 1747, // کرم حلقوی
    VisualConceptId.picSeaSponge: 1748, // اسفنج دریایی
    VisualConceptId.picMustelid: 1749, // پستاندار راسوسان
    VisualConceptId.picFruitingBody: 1750, // اندام بارده قارچ
    VisualConceptId.picCarapace: 1751, // لاک پشتی لاک‌پشت
    VisualConceptId.picWaterPlant: 1752, // گیاه آبزی برگ‌شناور
    VisualConceptId.picBronzeGong: 1753, // صفحه گونگ
    VisualConceptId.picOboe: 1754, // ساز ابوا
    VisualConceptId.picKoto: 1755, // ساز کوتو
    VisualConceptId.picRenaissanceLute: 1756, // ساز لوت
    VisualConceptId.picCornet: 1757, // ساز کورنت
    VisualConceptId.picBassoon: 1758, // ساز فاگوت
    VisualConceptId.picBodhran: 1759, // طبل بُدران
    VisualConceptId.picPanpipes: 1760, // ساز پن‌فلوت
    VisualConceptId.picHarpsichord: 1761, // ساز هارپسیکورد
    VisualConceptId.picMarimba: 1762, // ساز ماریمبا
    VisualConceptId.picCastanets: 1763, // ساز قاشقک
    VisualConceptId.picSantur: 1764, // ساز سنتور
    VisualConceptId.picOcarina: 1765, // ساز اوکارینا
    VisualConceptId.picEuphonium: 1766, // ساز یوفونیوم
    VisualConceptId.picMelodica: 1767, // ساز ملودیکا
    VisualConceptId.picDoubleBass: 1768, // ساز کنترباس
    VisualConceptId.picDefibrillator: 1769, // دستگاه شوک قلبی
    VisualConceptId.picFemur: 1770, // استخوان ران پا
    VisualConceptId.picNeuron: 1771, // سلول عصبی نورون
    VisualConceptId.picThyroid: 1772, // غده تیروئید
    VisualConceptId.picAsteroid: 1773, // سیارک سنگی
    VisualConceptId.picAtomizer: 1774, // افشانه مایع
    VisualConceptId.picAudioAmplifier: 1775, // تقویت‌کننده صوتی
    VisualConceptId.picMetalFoundry: 1776, // کارخانه ریخته‌گری
    VisualConceptId.picJewelerLoupe: 1777, // ذره‌بین جواهرسازی
    VisualConceptId.picKrater: 1778, // جام کراتر
    VisualConceptId.picBookLectern: 1779, // پایه کتاب‌خوانی
    VisualConceptId.picCrystalChandelier: 1780, // لوستر کریستالی
    VisualConceptId.picSmallChapel: 1781, // نمازخانه مسیحی
    VisualConceptId.picMacrame: 1782, // آویز مکرمه
    VisualConceptId.picGrotto: 1783, // غار مصنوعی
  };
  final VisualConceptId concept;
  final double size;

  const VectorObjectArt({
    super.key,
    required this.concept,
    this.size = 86,
  });

  static String assetFor(int index) => index < featuredCount
      ? 'assets/art/vocabulary.webp'
      : 'assets/art/words_${(index - featuredCount) ~/ pageSize}.webp';

  @override
  Widget build(BuildContext context) {
    final index = artwork[concept];
    if (index == null) return _fallback(context);
    return _CachedArtwork(
      key: ValueKey(concept),
      concept: concept,
      size: size,
      preview: _thumbnail(context, index),
    );
  }

  Widget _thumbnail(BuildContext context, int index) {
    final featured = index < featuredCount;
    final rows = featured ? featuredCount ~/ columns : pageSize ~/ columns;
    final cell = featured ? index : (index - featuredCount) % pageSize;
    final alignment = Alignment(
      2 * (cell % columns) / (columns - 1) - 1,
      2 * (cell ~/ columns) / (rows - 1) - 1,
    );
    return Semantics(
      image: true,
      label: concept.defaultLabelFa,
      child: SizedBox.square(
        dimension: size,
        child: ClipRect(
          child: OverflowBox(
            minWidth: size * columns,
            maxWidth: size * columns,
            minHeight: size * rows,
            maxHeight: size * rows,
            alignment: alignment,
            child: Image.asset(
              assetFor(index),
              fit: BoxFit.fill,
              excludeFromSemantics: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stack) => Align(
                alignment: alignment,
                child: ExcludeSemantics(child: _fallback(context)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if ((artwork[concept] ?? -1) >= 496 ||
        concept == VisualConceptId.engineer ||
        concept == VisualConceptId.nurse ||
        concept == VisualConceptId.bellPepper) {
      return SizedBox.square(
        dimension: size,
        child: FittedBox(child: Text(concept.defaultLabelFa)),
      );
    }
    final symbol = concept.symbol;
    if (symbol != null) {
      return Semantics(
        image: true,
        label: concept.defaultLabelFa,
        child: ExcludeSemantics(child: SizedBox.square(
          dimension: size,
          child: Center(child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(symbol, textScaler: TextScaler.noScaling,
                style: TextStyle(inherit: false, fontSize: size * .82, height: 1.1,
                    color: isDark ? Colors.white : Colors.black87,
                    fontFamilyFallback: const ['Noto Color Emoji', 'Apple Color Emoji', 'Segoe UI Emoji'])),
          )),
        )),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VectorObjectPainter(concept: concept, isDark: isDark),
      ),
    );
  }
}

class _VectorObjectPainter extends CustomPainter {
  final VisualConceptId concept;
  final bool isDark;

  const _VectorObjectPainter({required this.concept, required this.isDark});

  Paint _fill(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(Color c, double w, {StrokeCap cap = StrokeCap.round}) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = math.min(size.width, size.height) / 100.0;
    canvas.scale(scale, scale);

    switch (concept) {
      case VisualConceptId.milk:
        _drawMilk(canvas);
      case VisualConceptId.sugar:
        _drawSugar(canvas);
      case VisualConceptId.tea:
        _drawTea(canvas);
      case VisualConceptId.coffee:
        _drawCoffee(canvas);
      case VisualConceptId.water:
        _drawWater(canvas);
      case VisualConceptId.cookie:
        _drawCookie(canvas);
      case VisualConceptId.bread:
        _drawBread(canvas);
      case VisualConceptId.apple:
        _drawApple(canvas);
      case VisualConceptId.banana:
        _drawBanana(canvas);
      case VisualConceptId.orange:
        _drawOrange(canvas);
      case VisualConceptId.egg:
        _drawEgg(canvas);
      case VisualConceptId.cheese:
        _drawCheese(canvas);
      case VisualConceptId.soup:
        _drawSoup(canvas);
      case VisualConceptId.rice:
        _drawRice(canvas);
      case VisualConceptId.meat:
        _drawMeat(canvas);
      case VisualConceptId.fish:
        _drawFish(canvas);
      case VisualConceptId.cake:
        _drawCake(canvas);
      case VisualConceptId.juice:
        _drawJuice(canvas);
      case VisualConceptId.salt:
        _drawSalt(canvas);
      case VisualConceptId.iceCream:
        _drawIceCream(canvas);
      case VisualConceptId.pizza:
        _drawPizza(canvas);
      case VisualConceptId.salad:
        _drawSalad(canvas);
      case VisualConceptId.honey:
        _drawHoney(canvas);
      case VisualConceptId.butter:
        _drawButter(canvas);
      case VisualConceptId.cat:
        _drawCat(canvas);
      case VisualConceptId.dog:
        _drawDog(canvas);
      case VisualConceptId.bird:
        _drawBird(canvas);
      case VisualConceptId.horse:
        _drawHorse(canvas);
      case VisualConceptId.cow:
        _drawCow(canvas);
      case VisualConceptId.book:
        _drawBook(canvas);
      case VisualConceptId.pen:
        _drawPen(canvas);
      case VisualConceptId.key:
        _drawKey(canvas);
      case VisualConceptId.phone:
        _drawPhone(canvas);
      case VisualConceptId.bag:
        _drawBag(canvas);
      case VisualConceptId.cup:
        _drawCup(canvas);
      case VisualConceptId.chair:
        _drawChair(canvas);
      case VisualConceptId.table:
        _drawTable(canvas);
      case VisualConceptId.bed:
        _drawBed(canvas);
      case VisualConceptId.door:
        _drawDoor(canvas);
      case VisualConceptId.window:
        _drawWindow(canvas);
      case VisualConceptId.clock:
        _drawClock(canvas);
      case VisualConceptId.watch:
        _drawWatch(canvas);
      case VisualConceptId.camera:
        _drawCamera(canvas);
      case VisualConceptId.computer:
        _drawComputer(canvas);
      case VisualConceptId.letter:
        _drawLetter(canvas);
      case VisualConceptId.newspaper:
        _drawNewspaper(canvas);
      case VisualConceptId.money:
        _drawMoney(canvas);
      case VisualConceptId.ticket:
        _drawTicket(canvas);
      case VisualConceptId.passport:
        _drawPassport(canvas);
      case VisualConceptId.gift:
        _drawGift(canvas);
      case VisualConceptId.umbrella:
        _drawUmbrella(canvas);
      case VisualConceptId.glasses:
        _drawGlasses(canvas);
      case VisualConceptId.hat:
        _drawHat(canvas);
      case VisualConceptId.shirt:
        _drawShirt(canvas);
      case VisualConceptId.shoe:
        _drawShoe(canvas);
      case VisualConceptId.mirror:
        _drawMirror(canvas);
      case VisualConceptId.lamp:
        _drawLamp(canvas);
      case VisualConceptId.car:
        _drawCar(canvas);
      case VisualConceptId.bus:
        _drawBus(canvas);
      case VisualConceptId.train:
        _drawTrain(canvas);
      case VisualConceptId.airplane:
        _drawAirplane(canvas);
      case VisualConceptId.bicycle:
        _drawBicycle(canvas);
      case VisualConceptId.ship:
        _drawShip(canvas);
      case VisualConceptId.house:
        _drawHouse(canvas);
      case VisualConceptId.school:
        _drawSchool(canvas);
      case VisualConceptId.hospital:
        _drawHospital(canvas);
      case VisualConceptId.shop:
        _drawShop(canvas);
      case VisualConceptId.restaurant:
        _drawRestaurant(canvas);
      case VisualConceptId.hotel:
        _drawHotel(canvas);
      case VisualConceptId.park:
        _drawPark(canvas);
      case VisualConceptId.airport:
        _drawAirport(canvas);
      case VisualConceptId.sun:
        _drawSun(canvas);
      case VisualConceptId.moon:
        _drawMoon(canvas);
      case VisualConceptId.star:
        _drawStar(canvas);
      case VisualConceptId.rain:
        _drawRain(canvas);
      case VisualConceptId.snow:
        _drawSnow(canvas);
      case VisualConceptId.fire:
        _drawFire(canvas);
      case VisualConceptId.tree:
        _drawTree(canvas);
      case VisualConceptId.flower:
        _drawFlower(canvas);
      case VisualConceptId.mountain:
        _drawMountain(canvas);
      case VisualConceptId.sea:
        _drawSea(canvas);
      default:
        assert(concept.symbol != null);
    }
    canvas.restore();
  }

  void _shadowOval(Canvas c, double cx, double cy, double rx, double ry) {
    c.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      _fill(isDark ? const Color(0x33000000) : const Color(0x18000000)),
    );
  }

  // ── Drinks & Food ──
  void _drawMilk(Canvas c) {
    _shadowOval(c, 50, 88, 30, 5);
    // Carton body
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 32, 36, 54), const Radius.circular(6)), _fill(const Color(0xFFEDF6FC)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 44, 36, 30), const Radius.circular(2)), _fill(const Color(0xFF49AEEB)));
    // Carton roof
    final roof = Path()
      ..moveTo(20, 32)
      ..lineTo(30, 18)
      ..lineTo(48, 18)
      ..lineTo(56, 32)
      ..close();
    c.drawPath(roof, _fill(const Color(0xFFBAE2F9)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 12, 16, 7), const Radius.circular(3)), _fill(const Color(0xFF288CC9)));
    c.drawCircle(const Offset(38, 59), 7, _fill(Colors.white));
    // Glass of milk in front
    final glass = Path()
      ..moveTo(54, 48)
      ..lineTo(80, 48)
      ..lineTo(75, 86)
      ..lineTo(59, 86)
      ..close();
    c.drawPath(glass, _fill(const Color(0xFFC5E6F7)));
    final milkFill = Path()
      ..moveTo(56, 56)
      ..lineTo(78, 56)
      ..lineTo(74, 83)
      ..lineTo(60, 83)
      ..close();
    c.drawPath(milkFill, _fill(Colors.white));
    c.drawPath(glass, _stroke(const Color(0xFF91CEEE), 2));
  }

  void _drawSugar(Canvas c) {
    _shadowOval(c, 50, 88, 30, 5);
    // Blue sugar bag matching clean geometric packet
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 20, 52, 66), const Radius.circular(10)), _fill(const Color(0xFF1CB0F6)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(27, 13, 42, 11), const Radius.circular(5)), _fill(const Color(0xFF0E8AC9)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 29, 52, 6), const Radius.circular(2)), _fill(const Color(0xFF8BE0FF)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 74, 52, 6), const Radius.circular(2)), _fill(const Color(0xFF8BE0FF)));
    // White teacup emblem on packet
    final cup = Path()
      ..moveTo(35, 50)
      ..quadraticBezierTo(36, 65, 48, 65)
      ..quadraticBezierTo(60, 65, 61, 50)
      ..close();
    c.drawPath(cup, _fill(Colors.white));
    c.drawArc(const Rect.fromLTWH(57, 52, 9, 9), -math.pi / 2, math.pi, false, _stroke(Colors.white, 2.5));
    c.drawCircle(const Offset(45, 41), 2.2, _fill(Colors.white));
    c.drawCircle(const Offset(52, 43), 2.2, _fill(Colors.white));
    // Sugar cubes at bottom-right
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(64, 62, 16, 15), const Radius.circular(3)), _fill(const Color(0xFFF4F4F5)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(58, 72, 16, 15), const Radius.circular(3)), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(72, 73, 15, 14), const Radius.circular(3)), _fill(const Color(0xFFE4E4E7)));
  }

  void _drawTea(Canvas c) {
    _shadowOval(c, 50, 86, 28, 5);
    // Saucer
    c.drawOval(const Rect.fromLTWH(16, 72, 66, 14), _fill(const Color(0xFFF9C80E)));
    // Mug body
    final mug = Path()
      ..moveTo(23, 38)
      ..lineTo(71, 38)
      ..quadraticBezierTo(70, 77, 47, 77)
      ..quadraticBezierTo(24, 77, 23, 38)
      ..close();
    c.drawPath(mug, _fill(const Color(0xFF1CB0F6)));
    // Handle
    c.drawArc(const Rect.fromLTWH(67, 45, 16, 20), -math.pi / 2, math.pi, false, _stroke(const Color(0xFF1CB0F6), 5.5));
    // Tea liquid top
    c.drawOval(const Rect.fromLTWH(25, 34, 44, 10), _fill(const Color(0xFFD97706)));
    // Teabag string + tag
    c.drawLine(const Offset(52, 40), const Offset(59, 60), _stroke(const Color(0xFFE4E4E7), 1.8));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(53, 56, 11, 13), const Radius.circular(2)), _fill(const Color(0xFF58CC02)));
    // Steam
    c.drawArc(const Rect.fromLTWH(38, 16, 8, 14), -0.4, 2.2, false, _stroke(const Color(0xFFA1A1AA), 2.5));
    c.drawArc(const Rect.fromLTWH(50, 14, 8, 14), -0.4, 2.2, false, _stroke(const Color(0xFFA1A1AA), 2.5));
  }

  void _drawCoffee(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    // Glass coffee pot / carafe
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 36, 46, 48), const Radius.circular(18)), _fill(const Color(0xFF6B3E26)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 32, 46, 16), const Radius.circular(6)), _fill(const Color(0xFFD4ECFA)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 22, 50, 11), const Radius.circular(4)), _fill(const Color(0xFF3F2316)));
    // Handle
    c.drawArc(const Rect.fromLTWH(66, 36, 18, 28), -math.pi / 2, math.pi, false, _stroke(const Color(0xFF3F2316), 6));
    // Specular highlight
    c.drawLine(const Offset(34, 46), const Offset(34, 68), _stroke(const Color(0x55FFFFFF), 4));
  }

  void _drawWater(Canvas c) {
    _shadowOval(c, 50, 88, 26, 5);
    final drop = Path()
      ..moveTo(50, 14)
      ..cubicTo(74, 42, 78, 58, 78, 66)
      ..arcToPoint(const Offset(22, 66), radius: const Radius.circular(28))
      ..cubicTo(22, 58, 26, 42, 50, 14)
      ..close();
    c.drawPath(drop, _fill(const Color(0xFF1CB0F6)));
    c.drawArc(const Rect.fromLTWH(31, 46, 16, 26), 2.2, 1.3, false, _stroke(const Color(0xFFBAE6FD), 4.5));
  }

  void _drawCookie(Canvas c) {
    _shadowOval(c, 50, 86, 28, 5);
    // Back cookie
    c.drawCircle(const Offset(58, 46), 26, _fill(const Color(0xFFB4692D)));
    // Front cookie
    c.drawCircle(const Offset(43, 57), 27, _fill(const Color(0xFFDE8F47)));
    const chips = [
      Offset(35, 48), Offset(52, 45), Offset(40, 62), Offset(56, 63), Offset(32, 66), Offset(46, 54),
    ];
    for (final pt in chips) {
      c.drawCircle(pt, 3.6, _fill(const Color(0xFF4A2511)));
    }
  }

  void _drawBread(Canvas c) {
    _shadowOval(c, 50, 82, 34, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 34, 72, 42), const Radius.circular(21)), _fill(const Color(0xFFD98A3C)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 40, 60, 26), const Radius.circular(14)), _fill(const Color(0xFFF5C16C)));
    for (final dx in [33.0, 49.0, 65.0]) {
      c.drawLine(Offset(dx - 4, 41), Offset(dx + 4, 51), _stroke(const Color(0xFFB86B21), 4));
    }
  }

  void _drawApple(Canvas c) {
    _shadowOval(c, 50, 88, 24, 5);
    c.drawCircle(const Offset(40, 56), 23, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(60, 56), 23, _fill(const Color(0xFFDC2626)));
    c.drawOval(const Rect.fromLTWH(28, 38, 44, 44), _fill(const Color(0xFFEF4444)));
    c.drawLine(const Offset(50, 36), const Offset(54, 20), _stroke(const Color(0xFF78350F), 4.5));
    c.drawOval(const Rect.fromLTWH(53, 18, 16, 10), _fill(const Color(0xFF22C55E)));
    c.drawArc(const Rect.fromLTWH(31, 45, 14, 22), 2.5, 1.3, false, _stroke(const Color(0x66FFFFFF), 4));
  }

  void _drawBanana(Canvas c) {
    _shadowOval(c, 52, 85, 28, 5);
    final b = Path()
      ..moveTo(22, 66)
      ..quadraticBezierTo(52, 86, 82, 34)
      ..quadraticBezierTo(84, 22, 76, 20)
      ..quadraticBezierTo(60, 58, 22, 56)
      ..close();
    c.drawPath(b, _fill(const Color(0xFFFACC15)));
    c.drawPath(b, _stroke(const Color(0xFFEAB308), 2));
    c.drawRect(const Rect.fromLTWH(74, 17, 6, 6), _fill(const Color(0xFF78350F)));
  }

  void _drawOrange(Canvas c) {
    _shadowOval(c, 50, 88, 25, 5);
    c.drawCircle(const Offset(50, 56), 29, _fill(const Color(0xFFF97316)));
    c.drawCircle(const Offset(42, 46), 6, _fill(const Color(0xFFFB923C)));
    c.drawOval(const Rect.fromLTWH(49, 17, 16, 10), _fill(const Color(0xFF22C55E)));
  }

  void _drawEgg(Canvas c) {
    _shadowOval(c, 50, 88, 22, 5);
    final egg = Path()
      ..moveTo(50, 18)
      ..cubicTo(72, 18, 76, 56, 72, 72)
      ..arcToPoint(const Offset(28, 72), radius: const Radius.circular(24))
      ..cubicTo(24, 56, 28, 18, 50, 18)
      ..close();
    c.drawPath(egg, _fill(const Color(0xFFFEF3C7)));
    c.drawPath(egg, _stroke(const Color(0xFFF59E0B), 2));
  }

  void _drawCheese(Canvas c) {
    _shadowOval(c, 50, 84, 32, 5);
    final wedge = Path()
      ..moveTo(16, 52)
      ..lineTo(82, 30)
      ..lineTo(84, 72)
      ..lineTo(16, 76)
      ..close();
    c.drawPath(wedge, _fill(const Color(0xFFFACC15)));
    c.drawCircle(const Offset(40, 62), 6, _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(64, 56), 8, _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(56, 43), 4, _fill(const Color(0xFFD97706)));
  }

  void _drawSoup(Canvas c) {
    _shadowOval(c, 50, 84, 30, 5);
    c.drawArc(const Rect.fromLTWH(16, 36, 68, 52), 0, math.pi, true, _fill(const Color(0xFFEA580C)));
    c.drawOval(const Rect.fromLTWH(16, 48, 68, 18), _fill(const Color(0xFFFDE047)));
    c.drawCircle(const Offset(38, 56), 4, _fill(const Color(0xFF22C55E)));
    c.drawCircle(const Offset(58, 58), 4, _fill(const Color(0xFFEF4444)));
    c.drawLine(const Offset(40, 32), const Offset(40, 18), _stroke(const Color(0xFFA1A1AA), 3));
    c.drawLine(const Offset(58, 30), const Offset(58, 16), _stroke(const Color(0xFFA1A1AA), 3));
  }

  void _drawRice(Canvas c) {
    _shadowOval(c, 50, 85, 28, 5);
    c.drawArc(const Rect.fromLTWH(18, 22, 64, 52), math.pi, math.pi, true, _fill(Colors.white));
    c.drawArc(const Rect.fromLTWH(16, 26, 68, 60), 0, math.pi, true, _fill(const Color(0xFF38BDF8)));
    c.drawRect(const Rect.fromLTWH(34, 80, 32, 6), _fill(const Color(0xFF0284C7)));
    c.drawLine(const Offset(58, 38), const Offset(82, 16), _stroke(const Color(0xFF92400E), 3.5));
    c.drawLine(const Offset(64, 42), const Offset(88, 22), _stroke(const Color(0xFF92400E), 3.5));
  }

  void _drawMeat(Canvas c) {
    _shadowOval(c, 50, 82, 32, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 32, 68, 44), const Radius.circular(20)), _fill(const Color(0xFFB91C1C)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 38, 56, 30), const Radius.circular(14)), _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(36, 50), 6, _fill(const Color(0xFFFEE2E2)));
    c.drawLine(const Offset(50, 44), const Offset(66, 60), _stroke(const Color(0xFFFCA5A5), 4));
  }

  void _drawFish(Canvas c) {
    _shadowOval(c, 50, 84, 28, 5);
    final tail = Path()..moveTo(70, 50)..lineTo(88, 34)..lineTo(88, 66)..close();
    c.drawPath(tail, _fill(const Color(0xFF0284C7)));
    c.drawOval(const Rect.fromLTWH(16, 30, 58, 40), _fill(const Color(0xFF38BDF8)));
    c.drawCircle(const Offset(30, 46), 4, _fill(Colors.white));
    c.drawCircle(const Offset(29, 46), 2, _fill(const Color(0xFF0F172A)));
  }

  void _drawCake(Canvas c) {
    _shadowOval(c, 50, 86, 30, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 44, 60, 38), const Radius.circular(8)), _fill(const Color(0xFFFDE68A)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 58, 60, 8), const Radius.circular(2)), _fill(const Color(0xFFF472B6)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 38, 64, 14), const Radius.circular(7)), _fill(const Color(0xFFEC4899)));
    c.drawRect(const Rect.fromLTWH(47, 22, 6, 18), _fill(const Color(0xFF38BDF8)));
    c.drawOval(const Rect.fromLTWH(46, 12, 8, 12), _fill(const Color(0xFFFACC15)));
  }

  void _drawJuice(Canvas c) {
    _shadowOval(c, 50, 88, 22, 5);
    final cup = Path()..moveTo(30, 36)..lineTo(70, 36)..lineTo(64, 84)..lineTo(36, 84)..close();
    c.drawPath(cup, _fill(const Color(0xFFF97316)));
    c.drawLine(const Offset(55, 36), const Offset(68, 14), _stroke(const Color(0xFFEF4444), 4.5));
    c.drawCircle(const Offset(66, 38), 11, _fill(const Color(0xFFFACC15)));
  }

  void _drawSalt(Canvas c) {
    _shadowOval(c, 50, 86, 22, 5);
    final jar = Path()..moveTo(34, 34)..lineTo(66, 34)..lineTo(72, 82)..lineTo(28, 82)..close();
    c.drawPath(jar, _fill(const Color(0xFFE4E4E7)));
    c.drawArc(const Rect.fromLTWH(34, 20, 32, 26), math.pi, math.pi, true, _fill(const Color(0xFF94A3B8)));
    c.drawRect(const Rect.fromLTWH(37, 50, 26, 22), _fill(const Color(0xFF38BDF8)));
  }

  void _drawIceCream(Canvas c) {
    _shadowOval(c, 50, 90, 18, 4);
    final cone = Path()..moveTo(34, 48)..lineTo(66, 48)..lineTo(50, 88)..close();
    c.drawPath(cone, _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(42, 42), 16, _fill(const Color(0xFFF472B6)));
    c.drawCircle(const Offset(58, 42), 16, _fill(const Color(0xFFFDE68A)));
    c.drawCircle(const Offset(50, 28), 16, _fill(const Color(0xFF38BDF8)));
  }

  void _drawPizza(Canvas c) {
    _shadowOval(c, 50, 84, 26, 5);
    final slice = Path()..moveTo(50, 18)..lineTo(84, 74)..lineTo(16, 74)..close();
    c.drawPath(slice, _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(15, 68, 70, 12), const Radius.circular(6)), _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(50, 44), 6, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(40, 60), 5.5, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(62, 58), 5.5, _fill(const Color(0xFFEF4444)));
  }

  void _drawSalad(Canvas c) {
    _shadowOval(c, 50, 84, 28, 5);
    c.drawCircle(const Offset(36, 44), 14, _fill(const Color(0xFF22C55E)));
    c.drawCircle(const Offset(52, 38), 16, _fill(const Color(0xFF4ADE80)));
    c.drawCircle(const Offset(64, 44), 13, _fill(const Color(0xFF16A34A)));
    c.drawCircle(const Offset(46, 44), 5, _fill(const Color(0xFFEF4444)));
    c.drawArc(const Rect.fromLTWH(18, 22, 64, 60), 0, math.pi, true, _fill(const Color(0xFFF8FAFC)));
    c.drawArc(const Rect.fromLTWH(18, 22, 64, 60), 0, math.pi, true, _stroke(const Color(0xFFCBD5E1), 2.5));
  }

  void _drawHoney(Canvas c) {
    _shadowOval(c, 50, 88, 24, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 30, 48, 54), const Radius.circular(14)), _fill(const Color(0xFFF59E0B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 20, 36, 12), const Radius.circular(4)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 48, 32, 20), const Radius.circular(5)), _fill(const Color(0xFFFEF3C7)));
  }

  void _drawButter(Canvas c) {
    _shadowOval(c, 50, 82, 34, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 64, 72, 12), const Radius.circular(6)), _fill(const Color(0xFFE2E8F0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 38, 52, 28), const Radius.circular(6)), _fill(const Color(0xFFFDE047)));
  }

  // ── Animals ──
  void _drawCat(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    // Ears
    final e1 = Path()..moveTo(24, 42)..lineTo(28, 16)..lineTo(46, 32)..close();
    final e2 = Path()..moveTo(76, 42)..lineTo(72, 16)..lineTo(54, 32)..close();
    c.drawPath(e1, _fill(const Color(0xFFF97316)));
    c.drawPath(e2, _fill(const Color(0xFFF97316)));
    c.drawCircle(const Offset(50, 56), 28, _fill(const Color(0xFFFB923C)));
    c.drawCircle(const Offset(40, 52), 4, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(60, 52), 4, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(50, 60), 4, _fill(const Color(0xFFF472B6)));
  }

  void _drawDog(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 32, 18, 38), const Radius.circular(9)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(66, 32, 18, 38), const Radius.circular(9)), _fill(const Color(0xFF78350F)));
    c.drawCircle(const Offset(50, 54), 27, _fill(const Color(0xFFD97706)));
    c.drawOval(const Rect.fromLTWH(38, 54, 24, 18), _fill(const Color(0xFFFEF3C7)));
    c.drawCircle(const Offset(40, 46), 4, _fill(const Color(0xFF0F172A)));
    c.drawCircle(const Offset(60, 46), 4, _fill(const Color(0xFF0F172A)));
    c.drawCircle(const Offset(50, 57), 5, _fill(const Color(0xFF0F172A)));
  }

  void _drawBird(Canvas c) {
    _shadowOval(c, 50, 86, 22, 5);
    c.drawCircle(const Offset(50, 56), 24, _fill(const Color(0xFF38BDF8)));
    final beak = Path()..moveTo(70, 46)..lineTo(86, 52)..lineTo(70, 58)..close();
    c.drawPath(beak, _fill(const Color(0xFFF59E0B)));
    c.drawOval(const Rect.fromLTWH(28, 50, 26, 18), _fill(const Color(0xFF0284C7)));
    c.drawCircle(const Offset(60, 46), 4, _fill(const Color(0xFF0F172A)));
  }

  void _drawHorse(Canvas c) {
    _shadowOval(c, 50, 88, 24, 5);
    final neck = Path()..moveTo(32, 82)..lineTo(36, 30)..lineTo(58, 24)..lineTo(76, 48)..lineTo(66, 58)..lineTo(54, 52)..lineTo(56, 82)..close();
    c.drawPath(neck, _fill(const Color(0xFF92400E)));
    c.drawCircle(const Offset(56, 34), 3.5, _fill(Colors.white));
  }

  void _drawCow(Canvas c) {
    _shadowOval(c, 50, 88, 26, 5);
    c.drawCircle(const Offset(50, 54), 26, _fill(Colors.white));
    c.drawCircle(const Offset(36, 42), 9, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(60, 48), 4, _fill(const Color(0xFF1E293B)));
    c.drawOval(const Rect.fromLTWH(32, 56, 36, 22), _fill(const Color(0xFFFDA4AF)));
  }

  // ── Everyday Objects ──
  void _drawBook(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 54, 66), const Radius.circular(8)), _fill(const Color(0xFF2563EB)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 12, 66), const Radius.circular(4)), _fill(const Color(0xFF1D4ED8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 72, 50, 10), const Radius.circular(4)), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(42, 32, 26, 12), const Radius.circular(3)), _fill(const Color(0xFF93C5FD)));
  }

  void _drawPen(Canvas c) {
    _shadowOval(c, 50, 88, 24, 4);
    c.save();
    c.translate(50, 50);
    c.rotate(-0.65);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -8, 54, 16), const Radius.circular(6)), _fill(const Color(0xFF2563EB)));
    final tip = Path()..moveTo(20, -8)..lineTo(38, 0)..lineTo(20, 8)..close();
    c.drawPath(tip, _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-38, -8, 10, 16), const Radius.circular(4)), _fill(const Color(0xFFEF4444)));
    c.restore();
  }

  void _drawKey(Canvas c) {
    _shadowOval(c, 50, 86, 26, 4);
    c.drawCircle(const Offset(34, 50), 18, _fill(const Color(0xFFF59E0B)));
    c.drawCircle(const Offset(34, 50), 8, _fill(isDark ? const Color(0xFF18181B) : Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(48, 45, 38, 10), const Radius.circular(4)), _fill(const Color(0xFFF59E0B)));
    c.drawRect(const Rect.fromLTWH(68, 54, 6, 12), _fill(const Color(0xFFF59E0B)));
    c.drawRect(const Rect.fromLTWH(78, 54, 6, 9), _fill(const Color(0xFFF59E0B)));
  }

  void _drawPhone(Canvas c) {
    _shadowOval(c, 50, 90, 22, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 12, 40, 74), const Radius.circular(10)), _fill(const Color(0xFF18181B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 20, 32, 56), const Radius.circular(4)), _fill(const Color(0xFF38BDF8)));
    c.drawCircle(const Offset(50, 81), 3, _fill(const Color(0xFF71717A)));
  }

  void _drawBag(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawArc(const Rect.fromLTWH(38, 14, 24, 20), math.pi, math.pi, false, _stroke(const Color(0xFFB45309), 5));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 26, 52, 58), const Radius.circular(14)), _fill(const Color(0xFFD97706)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 50, 36, 22), const Radius.circular(6)), _fill(const Color(0xFFB45309)));
  }

  void _drawCup(Canvas c) {
    _drawTea(c);
  }

  void _drawChair(Canvas c) {
    _shadowOval(c, 50, 88, 24, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 16, 40, 34), const Radius.circular(6)), _fill(const Color(0xFFB45309)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 50, 48, 10), const Radius.circular(4)), _fill(const Color(0xFFD97706)));
    c.drawRect(const Rect.fromLTWH(30, 60, 7, 26), _fill(const Color(0xFF92400E)));
    c.drawRect(const Rect.fromLTWH(63, 60, 7, 26), _fill(const Color(0xFF92400E)));
  }

  void _drawTable(Canvas c) {
    _shadowOval(c, 50, 86, 36, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 34, 72, 12), const Radius.circular(5)), _fill(const Color(0xFFD97706)));
    c.drawRect(const Rect.fromLTWH(22, 46, 8, 38), _fill(const Color(0xFF92400E)));
    c.drawRect(const Rect.fromLTWH(70, 46, 8, 38), _fill(const Color(0xFF92400E)));
  }

  void _drawBed(Canvas c) {
    _shadowOval(c, 50, 84, 38, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 30, 10, 50), const Radius.circular(4)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(76, 48, 10, 32), const Radius.circular(4)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 52, 54, 20), const Radius.circular(4)), _fill(const Color(0xFF38BDF8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(25, 42, 18, 12), const Radius.circular(5)), _fill(Colors.white));
  }

  void _drawDoor(Canvas c) {
    _shadowOval(c, 50, 88, 24, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 14, 44, 72), const Radius.circular(4)), _fill(const Color(0xFFB45309)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(35, 22, 30, 22), const Radius.circular(3)), _fill(const Color(0xFF92400E)));
    c.drawCircle(const Offset(63, 52), 4, _fill(const Color(0xFFFACC15)));
  }

  void _drawWindow(Canvas c) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 18, 64, 64), const Radius.circular(6)), _fill(const Color(0xFF92400E)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 24, 52, 52), const Radius.circular(2)), _fill(const Color(0xFF7DD3FC)));
    c.drawLine(const Offset(50, 22), const Offset(50, 78), _stroke(const Color(0xFF92400E), 4));
    c.drawLine(const Offset(22, 50), const Offset(78, 50), _stroke(const Color(0xFF92400E), 4));
  }

  void _drawClock(Canvas c) {
    _shadowOval(c, 50, 88, 26, 4);
    c.drawCircle(const Offset(50, 50), 34, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(50, 50), 27, _fill(Colors.white));
    c.drawLine(const Offset(50, 50), const Offset(50, 32), _stroke(const Color(0xFF0F172A), 3.5));
    c.drawLine(const Offset(50, 50), const Offset(64, 54), _stroke(const Color(0xFF0F172A), 3.5));
  }

  void _drawWatch(Canvas c) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40, 10, 20, 80), const Radius.circular(6)), _fill(const Color(0xFF334155)));
    c.drawCircle(const Offset(50, 50), 22, _fill(const Color(0xFFF8FAFC)));
    c.drawCircle(const Offset(50, 50), 22, _stroke(const Color(0xFFF59E0B), 4));
    c.drawLine(const Offset(50, 50), const Offset(50, 38), _stroke(const Color(0xFF0F172A), 2.8));
    c.drawLine(const Offset(50, 50), const Offset(59, 52), _stroke(const Color(0xFF0F172A), 2.8));
  }

  void _drawCamera(Canvas c) {
    _shadowOval(c, 50, 84, 30, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 22, 24, 12), const Radius.circular(4)), _fill(const Color(0xFF334155)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 30, 68, 48), const Radius.circular(10)), _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(50, 54), 17, _fill(const Color(0xFF38BDF8)));
    c.drawCircle(const Offset(50, 54), 10, _fill(const Color(0xFF0F172A)));
    c.drawCircle(const Offset(70, 40), 4, _fill(const Color(0xFFFACC15)));
  }

  void _drawComputer(Canvas c) {
    _shadowOval(c, 50, 84, 36, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 22, 60, 42), const Radius.circular(6)), _fill(const Color(0xFF1E293B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(25, 27, 50, 32), const Radius.circular(3)), _fill(const Color(0xFF38BDF8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, 66, 76, 10), const Radius.circular(4)), _fill(const Color(0xFF94A3B8)));
  }

  void _drawLetter(Canvas c) {
    _shadowOval(c, 50, 80, 32, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 28, 68, 46), const Radius.circular(6)), _fill(const Color(0xFFF8FAFC)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 28, 68, 46), const Radius.circular(6)), _stroke(const Color(0xFFCBD5E1), 2.5));
    final flap = Path()..moveTo(18, 30)..lineTo(50, 56)..lineTo(82, 30);
    c.drawPath(flap, _stroke(const Color(0xFF38BDF8), 3));
  }

  void _drawNewspaper(Canvas c) {
    _shadowOval(c, 50, 86, 30, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 18, 60, 66), const Radius.circular(6)), _fill(const Color(0xFFE2E8F0)));
    c.drawRect(const Rect.fromLTWH(28, 26, 44, 12), _fill(const Color(0xFF334155)));
    c.drawRect(const Rect.fromLTWH(28, 44, 20, 22), _fill(const Color(0xFF38BDF8)));
    c.drawLine(const Offset(54, 48), const Offset(70, 48), _stroke(const Color(0xFF64748B), 3));
    c.drawLine(const Offset(54, 58), const Offset(70, 58), _stroke(const Color(0xFF64748B), 3));
  }

  void _drawMoney(Canvas c) {
    _shadowOval(c, 50, 80, 34, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 30, 72, 42), const Radius.circular(6)), _fill(const Color(0xFF22C55E)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 36, 60, 30), const Radius.circular(3)), _stroke(const Color(0xFF86EFAC), 2.5));
    c.drawCircle(const Offset(50, 51), 11, _fill(const Color(0xFF15803D)));
  }

  void _drawTicket(Canvas c) {
    _shadowOval(c, 50, 78, 32, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 32, 72, 38), const Radius.circular(8)), _fill(const Color(0xFFEC4899)));
    c.drawLine(const Offset(62, 34), const Offset(62, 68), _stroke(Colors.white, 2.5));
    c.drawRect(const Rect.fromLTWH(24, 44, 28, 6), _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(24, 55, 18, 5), _fill(const Color(0xFFFBCFE8)));
  }

  void _drawPassport(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 16, 48, 68), const Radius.circular(8)), _fill(const Color(0xFF1E3A8A)));
    c.drawCircle(const Offset(50, 48), 14, _stroke(const Color(0xFFFACC15), 2.5));
    c.drawRect(const Rect.fromLTWH(34, 70, 32, 5), _fill(const Color(0xFFFACC15)));
  }

  void _drawGift(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 38, 56, 46), const Radius.circular(6)), _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 28, 64, 14), const Radius.circular(5)), _fill(const Color(0xFFDC2626)));
    c.drawRect(const Rect.fromLTWH(45, 28, 10, 56), _fill(const Color(0xFFFACC15)));
    c.drawCircle(const Offset(42, 22), 8, _stroke(const Color(0xFFFACC15), 4));
    c.drawCircle(const Offset(58, 22), 8, _stroke(const Color(0xFFFACC15), 4));
  }

  void _drawUmbrella(Canvas c) {
    c.drawArc(const Rect.fromLTWH(14, 20, 72, 60), math.pi, math.pi, true, _fill(const Color(0xFF8B5CF6)));
    c.drawLine(const Offset(50, 20), const Offset(50, 80), _stroke(const Color(0xFF475569), 4));
    c.drawArc(const Rect.fromLTWH(38, 72, 12, 12), 0, math.pi, false, _stroke(const Color(0xFF475569), 4));
  }

  void _drawGlasses(Canvas c) {
    c.drawCircle(const Offset(32, 54), 16, _fill(const Color(0x3338BDF8)));
    c.drawCircle(const Offset(68, 54), 16, _fill(const Color(0x3338BDF8)));
    c.drawCircle(const Offset(32, 54), 16, _stroke(const Color(0xFF1E293B), 5));
    c.drawCircle(const Offset(68, 54), 16, _stroke(const Color(0xFF1E293B), 5));
    c.drawLine(const Offset(47, 52), const Offset(53, 52), _stroke(const Color(0xFF1E293B), 5));
  }

  void _drawHat(Canvas c) {
    _shadowOval(c, 50, 76, 36, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 26, 44, 34), const Radius.circular(14)), _fill(const Color(0xFF2563EB)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 48, 44, 8), const Radius.circular(2)), _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, 56, 76, 12), const Radius.circular(6)), _fill(const Color(0xFF1D4ED8)));
  }

  void _drawShirt(Canvas c) {
    _shadowOval(c, 50, 86, 26, 4);
    final sh = Path()
      ..moveTo(32, 20)
      ..lineTo(14, 36)
      ..lineTo(24, 48)
      ..lineTo(32, 42)
      ..lineTo(32, 82)
      ..lineTo(68, 82)
      ..lineTo(68, 42)
      ..lineTo(76, 48)
      ..lineTo(86, 36)
      ..lineTo(68, 20)
      ..close();
    c.drawPath(sh, _fill(const Color(0xFF10B981)));
    c.drawArc(const Rect.fromLTWH(40, 14, 20, 14), 0, math.pi, true, _fill(isDark ? const Color(0xFF18181B) : Colors.white));
  }

  void _drawShoe(Canvas c) {
    _shadowOval(c, 50, 82, 34, 4);
    final shoe = Path()
      ..moveTo(20, 44)
      ..lineTo(44, 40)
      ..lineTo(54, 56)
      ..lineTo(84, 62)
      ..lineTo(84, 76)
      ..lineTo(18, 76)
      ..close();
    c.drawPath(shoe, _fill(const Color(0xFF2563EB)));
    c.drawRect(const Rect.fromLTWH(18, 70, 66, 8), _fill(Colors.white));
  }

  void _drawMirror(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    c.drawOval(const Rect.fromLTWH(28, 16, 44, 64), _fill(const Color(0xFF7DD3FC)));
    c.drawOval(const Rect.fromLTWH(28, 16, 44, 64), _stroke(const Color(0xFFF59E0B), 5));
    c.drawLine(const Offset(40, 32), const Offset(56, 54), _stroke(Colors.white, 3.5));
  }

  void _drawLamp(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    final shade = Path()..moveTo(32, 20)..lineTo(68, 20)..lineTo(78, 48)..lineTo(22, 48)..close();
    c.drawPath(shade, _fill(const Color(0xFFFACC15)));
    c.drawRect(const Rect.fromLTWH(46, 48, 8, 30), _fill(const Color(0xFF64748B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 76, 36, 10), const Radius.circular(5)), _fill(const Color(0xFF475569)));
  }

  // ── Transport & Places ──
  void _drawCar(Canvas c) {
    _shadowOval(c, 50, 80, 36, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 28, 52, 28), const Radius.circular(12)), _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(10, 46, 80, 24), const Radius.circular(10)), _fill(const Color(0xFFDC2626)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 34, 40, 14), const Radius.circular(5)), _fill(const Color(0xFFBAE6FD)));
    c.drawCircle(const Offset(28, 70), 10, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(72, 70), 10, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(28, 70), 4, _fill(Colors.white));
    c.drawCircle(const Offset(72, 70), 4, _fill(Colors.white));
  }

  void _drawBus(Canvas c) {
    _shadowOval(c, 50, 82, 38, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 24, 72, 48), const Radius.circular(10)), _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 32, 60, 18), const Radius.circular(4)), _fill(const Color(0xFFBAE6FD)));
    c.drawCircle(const Offset(30, 72), 9, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(70, 72), 9, _fill(const Color(0xFF1E293B)));
  }

  void _drawTrain(Canvas c) {
    _shadowOval(c, 50, 86, 30, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 52, 58), const Radius.circular(14)), _fill(const Color(0xFF2563EB)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(31, 28, 38, 22), const Radius.circular(6)), _fill(const Color(0xFFBAE6FD)));
    c.drawCircle(const Offset(34, 62), 5, _fill(const Color(0xFFFACC15)));
    c.drawCircle(const Offset(66, 62), 5, _fill(const Color(0xFFFACC15)));
  }

  void _drawAirplane(Canvas c) {
    final wing = Path()..moveTo(36, 48)..lineTo(66, 16)..lineTo(74, 16)..lineTo(54, 48)..lineTo(74, 82)..lineTo(66, 82)..close();
    c.drawPath(wing, _fill(const Color(0xFF38BDF8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 42, 68, 16), const Radius.circular(8)), _fill(const Color(0xFFE2E8F0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 46, 12, 8), const Radius.circular(4)), _fill(const Color(0xFF0F172A)));
  }

  void _drawBicycle(Canvas c) {
    c.drawCircle(const Offset(26, 66), 16, _stroke(const Color(0xFF1E293B), 4.5));
    c.drawCircle(const Offset(74, 66), 16, _stroke(const Color(0xFF1E293B), 4.5));
    c.drawLine(const Offset(26, 66), const Offset(48, 66), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(48, 66), const Offset(62, 42), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(26, 66), const Offset(40, 44), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(62, 42), const Offset(74, 66), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(40, 44), const Offset(62, 42), _stroke(const Color(0xFFEF4444), 4));
  }

  void _drawShip(Canvas c) {
    final hull = Path()..moveTo(14, 58)..lineTo(86, 58)..lineTo(74, 78)..lineTo(26, 78)..close();
    c.drawPath(hull, _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 36, 40, 22), const Radius.circular(4)), _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(44, 22, 12, 16), _fill(const Color(0xFF1E293B)));
  }

  void _drawHouse(Canvas c) {
    _shadowOval(c, 50, 88, 34, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 44, 56, 40), const Radius.circular(4)), _fill(const Color(0xFFFEF3C7)));
    final roof = Path()..moveTo(14, 48)..lineTo(50, 16)..lineTo(86, 48)..close();
    c.drawPath(roof, _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(42, 58, 16, 26), const Radius.circular(3)), _fill(const Color(0xFF92400E)));
  }

  void _drawSchool(Canvas c) {
    _shadowOval(c, 50, 88, 36, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 40, 68, 44), const Radius.circular(4)), _fill(const Color(0xFFF59E0B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(36, 24, 28, 60), const Radius.circular(4)), _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(50, 38), 7, _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(42, 60, 16, 24), _fill(const Color(0xFF78350F)));
  }

  void _drawHospital(Canvas c) {
    _shadowOval(c, 50, 88, 32, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 22, 56, 62), const Radius.circular(6)), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 22, 56, 62), const Radius.circular(6)), _stroke(const Color(0xFFCBD5E1), 2.5));
    c.drawRect(const Rect.fromLTWH(45, 34, 10, 28), _fill(const Color(0xFFEF4444)));
    c.drawRect(const Rect.fromLTWH(36, 43, 28, 10), _fill(const Color(0xFFEF4444)));
  }

  void _drawShop(Canvas c) {
    _shadowOval(c, 50, 88, 34, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 42, 60, 42), const Radius.circular(4)), _fill(const Color(0xFFE2E8F0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 24, 68, 22), const Radius.circular(6)), _fill(const Color(0xFFEF4444)));
    c.drawRect(const Rect.fromLTWH(34, 24, 14, 22), _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(62, 24, 14, 22), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 52, 36, 20), const Radius.circular(4)), _fill(const Color(0xFF38BDF8)));
  }

  void _drawRestaurant(Canvas c) {
    _shadowOval(c, 50, 84, 30, 4);
    c.drawCircle(const Offset(50, 52), 26, _fill(Colors.white));
    c.drawCircle(const Offset(50, 52), 26, _stroke(const Color(0xFFCBD5E1), 3));
    c.drawCircle(const Offset(50, 52), 16, _fill(const Color(0xFFEF4444)));
  }

  void _drawHotel(Canvas c) {
    _shadowOval(c, 50, 88, 30, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 52, 66), const Radius.circular(6)), _fill(const Color(0xFF3B82F6)));
    for (final y in [28.0, 44.0]) {
      c.drawRect(Rect.fromLTWH(32, y, 10, 10), _fill(const Color(0xFFFDE047)));
      c.drawRect(Rect.fromLTWH(58, y, 10, 10), _fill(const Color(0xFFFDE047)));
    }
    c.drawRect(const Rect.fromLTWH(42, 62, 16, 22), _fill(const Color(0xFF1E3A8A)));
  }

  void _drawPark(Canvas c) {
    _drawTree(c);
  }

  void _drawAirport(Canvas c) {
    _drawAirplane(c);
  }

  // ── Nature ──
  void _drawSun(Canvas c) {
    c.drawCircle(const Offset(50, 50), 22, _fill(const Color(0xFFFACC15)));
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      c.drawLine(
        Offset(50 + math.cos(a) * 29, 50 + math.sin(a) * 29),
        Offset(50 + math.cos(a) * 38, 50 + math.sin(a) * 38),
        _stroke(const Color(0xFFFACC15), 5),
      );
    }
  }

  void _drawMoon(Canvas c) {
    c.drawCircle(const Offset(50, 50), 28, _fill(const Color(0xFFFACC15)));
    c.drawCircle(
      const Offset(60, 42),
      23,
      _fill(isDark ? const Color(0xFF18181B) : Colors.white),
    );
  }

  void _drawStar(Canvas c) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 34.0 : 15.0;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(50 + math.cos(a) * r, 52 + math.sin(a) * r);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    c.drawPath(p, _fill(const Color(0xFFFACC15)));
  }

  void _drawRain(Canvas c) {
    c.drawCircle(const Offset(36, 44), 16, _fill(const Color(0xFF94A3B8)));
    c.drawCircle(const Offset(54, 38), 20, _fill(const Color(0xFF94A3B8)));
    c.drawCircle(const Offset(68, 46), 14, _fill(const Color(0xFF94A3B8)));
    c.drawLine(const Offset(34, 66), const Offset(30, 80), _stroke(const Color(0xFF38BDF8), 4.5));
    c.drawLine(const Offset(50, 66), const Offset(46, 80), _stroke(const Color(0xFF38BDF8), 4.5));
    c.drawLine(const Offset(66, 66), const Offset(62, 80), _stroke(const Color(0xFF38BDF8), 4.5));
  }

  void _drawSnow(Canvas c) {
    for (var i = 0; i < 3; i++) {
      final a = i * math.pi / 3;
      c.drawLine(
        Offset(50 + math.cos(a) * 30, 50 + math.sin(a) * 30),
        Offset(50 - math.cos(a) * 30, 50 - math.sin(a) * 30),
        _stroke(const Color(0xFF38BDF8), 5),
      );
    }
    c.drawCircle(const Offset(50, 50), 7, _fill(const Color(0xFFBAE6FD)));
  }

  void _drawFire(Canvas c) {
    final outer = Path()
      ..moveTo(50, 16)
      ..cubicTo(82, 46, 76, 84, 50, 84)
      ..cubicTo(24, 84, 18, 46, 50, 16)
      ..close();
    c.drawPath(outer, _fill(const Color(0xFFF97316)));
    final inner = Path()
      ..moveTo(50, 42)
      ..cubicTo(68, 58, 64, 84, 50, 84)
      ..cubicTo(36, 84, 32, 58, 50, 42)
      ..close();
    c.drawPath(inner, _fill(const Color(0xFFFACC15)));
  }

  void _drawTree(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    c.drawRect(const Rect.fromLTWH(44, 56, 12, 30), _fill(const Color(0xFF92400E)));
    c.drawCircle(const Offset(50, 38), 22, _fill(const Color(0xFF22C55E)));
    c.drawCircle(const Offset(36, 46), 14, _fill(const Color(0xFF16A34A)));
    c.drawCircle(const Offset(64, 46), 14, _fill(const Color(0xFF16A34A)));
  }

  void _drawFlower(Canvas c) {
    _shadowOval(c, 50, 88, 18, 4);
    c.drawLine(const Offset(50, 44), const Offset(50, 84), _stroke(const Color(0xFF16A34A), 5));
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      c.drawCircle(Offset(50 + math.cos(a) * 14, 38 + math.sin(a) * 14), 10, _fill(const Color(0xFFEC4899)));
    }
    c.drawCircle(const Offset(50, 38), 9, _fill(const Color(0xFFFACC15)));
  }

  void _drawMountain(Canvas c) {
    final back = Path()..moveTo(12, 82)..lineTo(42, 32)..lineTo(72, 82)..close();
    c.drawPath(back, _fill(const Color(0xFF475569)));
    final front = Path()..moveTo(34, 82)..lineTo(66, 22)..lineTo(90, 82)..close();
    c.drawPath(front, _fill(const Color(0xFF64748B)));
    final snowCap = Path()..moveTo(54, 46)..lineTo(66, 22)..lineTo(76, 46)..lineTo(66, 40)..close();
    c.drawPath(snowCap, _fill(Colors.white));
  }

  void _drawSea(Canvas c) {
    final w1 = Path()
      ..moveTo(12, 54)
      ..quadraticBezierTo(30, 40, 50, 54)
      ..quadraticBezierTo(70, 68, 88, 54);
    c.drawPath(w1, _stroke(const Color(0xFF0284C7), 6));
    final w2 = Path()
      ..moveTo(12, 70)
      ..quadraticBezierTo(30, 56, 50, 70)
      ..quadraticBezierTo(70, 84, 88, 70);
    c.drawPath(w2, _stroke(const Color(0xFF38BDF8), 6));
    c.drawCircle(const Offset(50, 28), 12, _fill(const Color(0xFFFACC15)));
  }

  @override
  bool shouldRepaint(covariant _VectorObjectPainter oldDelegate) =>
      oldDelegate.concept != concept || oldDelegate.isDark != isDark;
}


class _CachedArtwork extends StatefulWidget {
  final VisualConceptId concept;
  final double size;
  final Widget preview;

  const _CachedArtwork({super.key, required this.concept, required this.size, required this.preview});

  @override
  State<_CachedArtwork> createState() => _CachedArtworkState();
}

class _CachedArtworkState extends State<_CachedArtwork> {
  final pack = LevelArtPack.shared;
  late Future<Uint8List?> data;

  @override
  void initState() {
    super.initState();
    data = pack.read(widget.concept);
    pack.revision.addListener(_reload);
  }

  void _reload() => setState(() { data = pack.read(widget.concept); });

  @override
  void dispose() {
    pack.revision.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: data,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes == null) return widget.preview;
      final pixels = (widget.size * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1, 720).toInt();
      return Image.memory(bytes, width: widget.size, height: widget.size,
          semanticLabel: widget.concept.defaultLabelFa, cacheWidth: pixels,
          frameBuilder: (context, child, frame, sync) => frame == null ? widget.preview : child,
          errorBuilder: (context, error, stack) => widget.preview);
    },
  );
}
