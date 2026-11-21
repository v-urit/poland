package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.LanguageCourse

/**
 * Complete CEFR / HSK Mandarin Chinese Curriculum (A1/HSK1 -> C2/HSK6-9) for Persian learners.
 * 6 CEFR sections, 12 mastery units, 72 progressive 4-round lessons + 12 Timed Boss Challenges.
 * Uses authentic Simplified Chinese (Hanzi) with Pinyin pronunciation guides in tips
 * and accepts BOTH Hanzi and Pinyin in typing drills for frustration-free learning!
 */
object ChineseCefrCurriculum {

    private const val LANG_FA = "چینی"

    fun buildCourse(): LanguageCourse = LanguageCourse(
        id = "zh",
        nameFa = LANG_FA,
        nativeName = "中文 (汉语)",
        flagEmoji = "🇨🇳",
        ttsLanguageTag = "zh-CN",
        sections = listOf(
            buildSectionA1(),
            buildSectionA2(),
            buildSectionB1(),
            buildSectionB2(),
            buildSectionC1(),
            ChineseCefrExpansion.buildSectionC2()
        )
    )

    private fun buildSectionA1(): CourseSection = CourseSection(
        id = "zh_sec_a1",
        level = CourseLevel.BASIC,
        titleFa = "بخش ۱: چینی پایه (A1 • HSK 1)",
        subtitleFa = "سلام، چهار لحن آوایی، فعل 是 (بودن) و کافه",
        cefrStandardNameFa = "سطح مبتدی مطلق (CEFR A1 • HSK 1)",
        startPointFa = "شروع از صفر با نویسه‌های پرکاربرد (هانزی) و تلفظ پین‌یین",
        endGoalFa = "سلام و معرفی خود، اعداد، چای و قهوه و سوالات ساده با 吗",
        targetVocabFa = "۱۵۰ تا ۳۰۰ نویسه و واژه کلیدی HSK 1",
        examEquivalentFa = "HSK 1 (آزمون رسمی زبان چینی)",
        canDoSkillsFa = listOf(
            "سلام، تشکر و معرفی نام و ملیت با 叫 و 是",
            "ساخت سریع جملات پرسشی فقط با افزودن 吗 (ma) در پایان جمله",
            "سفارش چای، آب و غذا در کافه و رستوران‌های چین"
        ),
        units = listOf(
            A1StepBuilder.buildTrueZeroUnit1(
                TrueZeroUnit1Spec(
                    unitId = "zh_a1_u0",
                    languageNameFa = LANG_FA,
                    titleFa = "شروع از صفر: اولین نویسه‌ها",
                    subtitleFa = "你好، 再见، 谢谢 و ادب پایه HSK 1",
                    grammarGuideFa = "در چینی افعال هرگز صرف نمی‌شوند! در این یونیت اول فقط پایه‌ترین نویسه‌ها و کلمات روزمره را همراه با تلفظ پین‌یین (Pinyin) یاد می‌گیری و در تایپ هم هانزی و هم پین‌یین پذیرفته می‌شود.",
                    timedTitleFa = "چالش تایمی چینی HSK 1 • یونیت ۱",
                    hello = TrueZeroTerm("你好", "سلام", "پین‌یین: nǐ hǎo (نی هائو) — 你 (تو) + 好 (خوب).", listOf("ni hao", "nihao", "nǐ hǎo")),
                    bye = TrueZeroTerm("再见", "خداحافظ", "پین‌یین: zàijiàn (زای جیِن) — به معنی «دوباره می‌بینمت».", listOf("zaijian", "zai jian", "zàijiàn")),
                    yes = TrueZeroTerm("是", "بله / هست", "پین‌یین: shì (شی) — هم برای تأیید و هم فعل «بودن».", listOf("shi", "shì")),
                    no = TrueZeroTerm("不是", "خیر / نیست", "پین‌یین: búshì (بو شی) — 不 (نه) + 是 (هست).", listOf("bushi", "bu shi", "búshì")),
                    please = TrueZeroTerm("请", "لطفاً", "پین‌یین: qǐng (چینگ) — در ابتدای درخواست‌های مؤدبانه.", listOf("qing", "qǐng")),
                    thankYou = TrueZeroTerm("谢谢", "ممنون", "پین‌یین: xièxie (شیه شیه) — پرکاربردترین واژه تشکر.", listOf("xiexie", "xie xie", "xièxie")),
                    sorry = TrueZeroTerm("对不起", "متأسفم", "پین‌یین: duìbuqǐ (دوئی بو چی) — عذرخواهی محترمانه.", listOf("duibuqi", "dui bu qi")),
                    excuseMe = TrueZeroTerm("请问", "ببخشید (برای پرسش)", "پین‌یین: qǐngwèn (چینگ وِن) — «لطفاً بپرسم...».", listOf("qingwen", "qing wen")),
                    yesPleaseTokens = listOf("好，", "请"),
                    yesPleaseFa = "باشه، لطفاً",
                    yesPleaseTipFa = "好 (hǎo) یعنی خوب/باشه و 请 (qǐng) یعنی لطفاً.",
                    noThankYouTokens = listOf("不用，", "谢谢"),
                    noThankYouFa = "لازم نیست، ممنون",
                    noThankYouTipFa = "تلفظ: búyòng, xièxie — رد محترمانه در چین.",
                    goodMorning = TrueZeroTerm("早上好", "صبح بخیر", "پین‌یین: zǎoshang hǎo (زائو شانگ هائو).", listOf("zaoshang hao", "zaoshanghao")),
                    goodEvening = TrueZeroTerm("晚上好", "عصر و شب بخیر", "پین‌یین: wǎnshang hǎo (وان شانگ هائو).", listOf("wanshang hao", "wanshanghao")),
                    goodNight = TrueZeroTerm("晚安", "شب بخیر (موقع خواب)", "پین‌یین: wǎn'ān (وان آن).", listOf("wanan", "wan an")),
                    welcome = TrueZeroTerm("欢迎", "خوش آمدید", "پین‌یین: huānyíng (هوان یینگ).", listOf("huanying", "huan ying")),
                    howAreYou = TrueZeroTerm("你好吗？", "حالت چطور است؟", "پین‌یین: nǐ hǎo ma? — 吗 جمله را سوالی می‌کند.", listOf("ni hao ma", "nihaoma")),
                    imFine = TrueZeroTerm("我很好", "من خیلی خوبم", "پین‌یین: wǒ hěn hǎo (وو هِن هائو).", listOf("wo hen hao", "wohenhao")),
                    andYou = TrueZeroTerm("你呢？", "و تو چطور؟", "پین‌یین: nǐ ne? — 呢 سوال را به مخاطب برمی‌گرداند.", listOf("ni ne", "nine")),
                    fineThanksTokens = listOf("我很好，", "谢谢"),
                    fineThanksFa = "خیلی خوبم، ممنون",
                    fineThanksTipFa = "پین‌یین: wǒ hěn hǎo, xièxie.",
                    blankSentenceL5 = "你好___？",
                    blankTranslationL5Fa = "حالت چطور است؟",
                    blankCorrectL5 = "吗",
                    blankDistractorsL5 = listOf("请", "再见", "晚安"),
                    blankTipL5Fa = "اضافه کردن 吗 (ma) به پایان «你好» آن را به سوال «حالت خوب است؟» تبدیل می‌کند.",
                    comboTokensL5 = listOf("你好，", "你好吗？"),
                    comboFaL5 = "سلام، حالت چطور است؟",
                    comboTipL5Fa = "اولین مکالمه واقعی تو به زبان چینی ماندارین!",
                    blankSentenceL6 = "我很好，___！",
                    blankTranslationL6Fa = "من خیلی خوبم، ممنون!",
                    blankCorrectL6 = "谢谢",
                    blankDistractorsL6 = listOf("再见", "晚安", "不是"),
                    blankTipL6Fa = "بعد از 我很好 (خوبم) با 谢谢 (ممنون) تشکر می‌کنیم.",
                    finalSpeakTarget = "早上好，我很好，谢谢",
                    finalSpeakMeaningFa = "صبح بخیر، من خیلی خوبم، ممنون",
                    finalSpeakTipFa = "تلفظ: Zǎoshang hǎo, wǒ hěn hǎo, xièxie."
                )
            ),
            CefrUnitBlueprint(
                id = "zh_a1_u1",
                number = 2,
                titleFa = "معرفی خود و افعال 是 / 叫",
                subtitleFa = "نام، ملیت، دانشجو و سوالات ساده با 吗",
                grammarGuideFa = "در چینی افعال هرگز بر اساس شخص یا زمان صرف نمی‌شوند! فقط ترتیب کلمات مهم است: فاعل + فعل + مفعول. فعل 是 (بودن) بین دو اسم و فعل 叫 برای معرفی نام می‌آید.",
                timedTitleFa = "چالش تایمی چینی A1 • یونیت ۲",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "سلام و ادب" to "你好 و 谢谢",
                    "معرفی خود" to "فعل 是 و 叫",
                    "شنیداری دیدار اول" to "آشنایی با لحن‌ها",
                    "دوستان و ملیت" to "واژگان پایه و نوشتار",
                    "یادآوری فعال" to "فارسی به چینی",
                    "استادی یونیت ۲" to "تسلط کامل آشنایی"
                ),
                vocabSetA = listOf(
                    "你好" to "سلام",
                    "谢谢" to "ممنون",
                    "请" to "لطفاً",
                    "再见" to "خداحافظ"
                ),
                vocabSetB = listOf(
                    "朋友" to "دوست",
                    "名字" to "نام",
                    "学生" to "دانشجو",
                    "伊朗" to "ایران"
                ),
                grammarDrills = listOf(
                    GrammarDrill("我 ___ 学生。", "من دانشجو هستم.", "是", listOf("叫", "好", "吗"), "是 (shì) به معنی «هست / بودن» بین دو اسم می‌آید."),
                    GrammarDrill("你 ___ 什么名字？", "اسم تو چیست؟", "叫", listOf("是", "去", "喝"), "فعل 叫 (jiào) به معنی «نامیده شدن» است."),
                    GrammarDrill("你好 ___？", "حالت خوب است؟", "吗", listOf("是", "的", "不"), "اضافه کردن 吗 (ma) به پایان جمله آن را پرسشی می‌کند."),
                    GrammarDrill("我 ___ 伊朗人。", "من ایرانی هستم.", "是", listOf("有", "在", "很"), "برای بیان ملیت نام کشور + 人 (rén = شخص) می‌آید: 伊朗人.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("من دانشجو هستم", listOf("我", "是", "学生"), listOf("你", "吗"), "تلفظ: Wǒ shì xuéshēng (وو شی شوئه‌شنگ)."),
                    SentenceBuild("اسم من علی است", listOf("我", "叫", "阿里"), listOf("是", "朋友"), "تلفظ: Wǒ jiào Ālǐ (وو جیائو آلی)."),
                    SentenceBuild("خیلی ممنون دوست من", listOf("谢谢", "我的", "朋友"), listOf("再见", "学生"), "我的 (wǒ de) یعنی «مالِ من»."),
                    SentenceBuild("من ایرانی هستم", listOf("我", "是", "伊朗人"), listOf("叫", "中国"), "تلفظ: Wǒ shì Yīlǎngrén.")
                ),
                audioChoices = listOf(
                    AudioChoice("你好，很高兴认识你！", "سلام، از آشنایی با تو خیلی خوشحالم!", listOf("خداحافظ، فردا می‌بینمت!", "اسم تو چیست؟", "من چای می‌نوشم."), "تلفظ: Nǐ hǎo, hěn gāoxìng rènshi nǐ!"),
                    AudioChoice("请问，你叫什么名字？", "ببخشید، اسم شما چیست؟", listOf("شما اهل کجایید؟", "قیمت این چقدر است؟", "حالتان چطور است؟"), "请问 (qǐngwèn) شروع بسیار مودبانه برای پرسیدن سوال است."),
                    AudioChoice("不客气，再见！", "خواهش می‌کنم، خداحافظ!", listOf("صبح بخیر دوست من!", "لطفاً بنشینید!", "من دانشجو هستم."), "不客气 (bú kèqi) پاسخ مودبانه به 谢谢 است.")
                ),
                writingDrills = listOf(
                    WritingDrill("سلام (هانزی یا پین‌یین)", "你好", listOf("你好", "ni hao", "nihao", "nǐ hǎo"), "你好 یا ni hao", "پین‌یین: nǐ hǎo (نی هائو)."),
                    WritingDrill("من دانشجو هستم", "我是学生", listOf("我是学生", "wo shi xuesheng", "wǒ shì xuéshēng"), "我是学生 یا wo shi xuesheng", "ساختار ساده بدون صرف فعل: 我 + 是 + 学生.")
                ),
                speakDrills = listOf(
                    SpeakDrill("你好，谢谢", "سلام، ممنون", "تلفظ: Nǐ hǎo, xièxie (نی هائو، شیه شیه)."),
                    SpeakDrill("很高兴认识你", "از آشنایی با تو خوشحالم", "تلفظ: Hěn gāoxìng rènshi nǐ.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "zh_a1_u2",
                number = 3,
                titleFa = "چای، غذا و فعل 想 (خواستن)",
                subtitleFa = "سفارش در کافه، 喝 (نوشیدن)، 吃 (خوردن) و اعداد",
                grammarGuideFa = "در چینی بین عدد و اسم همیشه یک «واحد شمارش» (مثل 个 یا 杯 برای فنجان) قرار می‌گیرد؛ مثلاً 一杯茶 (yì bēi chá) یعنی «یک فنجان چای».",
                timedTitleFa = "چالش تایمی چینی A1 • یونیت ۳",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "نوشیدنی و چای" to "茶 و 咖啡",
                    "واحدهای شمارش" to "一杯 و 想",
                    "سفارش شنیداری" to "در چایخانه",
                    "غذا و خرید" to "واژگان و نوشتار",
                    "یادآوری فعال" to "فارسی به چینی",
                    "استادی یونیت ۳" to "تسلط کامل کافه"
                ),
                vocabSetA = listOf(
                    "茶" to "چای",
                    "水" to "آب",
                    "咖啡" to "قهوه",
                    "米饭" to "برنج"
                ),
                vocabSetB = listOf(
                    "好吃" to "خوشمزه",
                    "多少钱" to "چقدر می‌شود؟",
                    "热" to "داغ",
                    "面包" to "نان"
                ),
                grammarDrills = listOf(
                    GrammarDrill("我想 ___ 一杯茶。", "می‌خواهم یک فنجان چای بنوشم.", "喝", listOf("吃", "看", "去"), "فعل 喝 (hē) برای نوشیدن و 吃 (chī) برای خوردن است."),
                    GrammarDrill("这个面包很 ___。", "این نان خیلی خوشمزه است.", "好吃", listOf("喝", "水", "去"), "好吃 (hǎochī) یعنی خوشمزه برای غذا."),
                    GrammarDrill("请问，这个 ___？", "ببخشید، قیمت این چقدر است؟", "多少钱", listOf("什么", "谁", "哪儿"), "多少钱 (duōshao qián) یعنی چقدر پول / چند است؟"),
                    GrammarDrill("我要一 ___ 咖啡。", "یک فنجان قهوه می‌خواهم.", "杯", listOf("人", "本", "天"), "杯 (bēi) واحد شمارش فنجان و لیوان است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("می‌خواهم چای بنوشم", listOf("我", "想", "喝", "茶"), listOf("吃", "水"), "تلفظ: Wǒ xiǎng hē chá."),
                    SentenceBuild("یک فنجان قهوه لطفاً", listOf("请", "给我", "一杯", "咖啡"), listOf("米饭", "吃"), "给我 (gěi wǒ) یعنی «به من بدهید»."),
                    SentenceBuild("این غذا خیلی خوشمزه است", listOf("这个", "菜", "很", "好吃"), listOf("喝", "冷"), "در چینی قبل از صفت معمولاً 很 (hěn) می‌آید."),
                    SentenceBuild("آب داغ می‌خواهم", listOf("我", "要", "热", "水"), listOf("茶", "吃"), "热水 (rè shuǐ) یعنی آب داغ؛ در چین بسیار محبوب است!")
                ),
                audioChoices = listOf(
                    AudioChoice("我想喝一杯热茶，谢谢。", "می‌خواهم یک فنجان چای داغ بنوشم، ممنون.", listOf("یک قهوه سرد می‌خواهم.", "این غذا خیلی تند است.", "صورت‌حساب لطفاً."), "تلفظ: Wǒ xiǎng hē yì bēi rè chá, xièxie."),
                    AudioChoice("请问，这个咖啡多少钱？", "ببخشید، این قهوه چقدر است؟", listOf("این قهوه مال کیست؟", "قهوه کجا هست؟", "قهوه داغ است؟"), "تلفظ: Qǐngwèn, zhège kāfēi duōshao qián?"),
                    AudioChoice("中国菜非常好吃！", "غذای چینی فوق‌العاده خوشمزه است!", listOf("من غذای چینی نخورده‌ام.", "رستوران خیلی شلوغ است.", "برنج تمام شده است."), "非常 (fēicháng) یعنی فوق‌العاده / بسیار.")
                ),
                writingDrills = listOf(
                    WritingDrill("چای (هانزی یا پین‌یین)", "茶", listOf("茶", "cha", "chá"), "茶 یا cha", "کلمه فارسی «چای» هم‌ریشه با 茶 (chá) چینی است!"),
                    WritingDrill("می‌خواهم آب بنوشم", "我想喝水", listOf("我想喝水", "wo xiang he shui", "wǒ xiǎng hē shuǐ"), "我想喝水 یا wo xiang he shui", "想 (خواستن) + 喝 (نوشیدن) + 水 (آب).")
                ),
                speakDrills = listOf(
                    SpeakDrill("我想喝一杯茶", "می‌خواهم یک فنجان چای بنوشم", "تلفظ: Wǒ xiǎng hē yì bēi chá."),
                    SpeakDrill("这个很好吃", "این خیلی خوشمزه است", "تلفظ: Zhège hěn hǎochī.")
                )
            ).build(),
            ChineseCefrExpansion.a1Unit4()
        )
    )

    private fun buildSectionA2(): CourseSection = CourseSection(
        id = "zh_sec_a2",
        level = CourseLevel.ELEMENTARY,
        titleFa = "بخش ۲: سفر و گذشته با 了 (A2 • HSK 2)",
        subtitleFa = "فرودگاه، قطار سریع‌السیر و نشانه گذشته 了 (le)",
        cefrStandardNameFa = "سطح مقدماتی (CEFR A2 • HSK 2)",
        startPointFa = "جملات ساده روزمره HSK 1",
        endGoalFa = "سفر در چین، رزرو هتل و بیان کارهای انجام‌شده با 了",
        targetVocabFa = "۶۰۰ واژه کاربردی HSK 2",
        examEquivalentFa = "HSK 2",
        canDoSkillsFa = listOf(
            "بیان کارهای تکمیل‌شده در گذشته با حرف نشانه 了 (le)",
            "پرسیدن مسیر، بلیط قطار و رزرو اتاق در سفر"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "zh_a2_u1",
                number = 1,
                titleFa = "سفر به شانگهای و نشانه 了",
                subtitleFa = "فعل رفتن 去، زمان گذشته و حمل‌ونقل",
                grammarGuideFa = "در چینی برای نشان دادن انجام شدن یک کار در گذشته، شکل فعل تغییر نمی‌کند؛ بلکه نشانه 了 (le) بعد از فعل یا در انتهای جمله قرار می‌گیرد: 我去了上海 (به شانگهای رفتم).",
                timedTitleFa = "چالش تایمی چینی A2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "سفر و حمل‌ونقل" to "هواپیما و قطار",
                    "گذشته با 了" to "بیان خاطرات",
                    "شنیداری فرودگاه" to "مسیر و بلیط",
                    "هتل و گشت‌وگذار" to "واژگان و نوشتار",
                    "یادآوری فعال" to "فارسی به چینی",
                    "استادی A2" to "تسلط کامل سفر"
                ),
                vocabSetA = listOf(
                    "旅行" to "سفر",
                    "飞机" to "هواپیما",
                    "火车" to "قطار",
                    "护照" to "پاسپورت"
                ),
                vocabSetB = listOf(
                    "酒店" to "هتل",
                    "昨天" to "دیروز",
                    "票" to "بلیط",
                    "机场" to "فرودگاه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("昨天我买 ___ 一张火车票。", "دیروز یک بلیط قطار خریدم.", "了", listOf("吗", "很", "的"), "了 (le) بعد از فعل 买 (خریدن) انجام کامل کار را نشان می‌دهد."),
                    GrammarDrill("我坐 ___ 去上海。", "با قطار به شانگهای می‌روم.", "火车", listOf("酒店", "护照", "昨天"), "برای سوار شدن وسایل نقلیه از فعل 坐 (zuò) استفاده می‌کنیم."),
                    GrammarDrill("请问，___ 在哪儿？", "ببخشید، فرودگاه کجاست؟", "机场", listOf("昨天", "买", "很"), "在哪儿 (zài nǎr) یعنی «کجاست؟»."),
                    GrammarDrill("我们昨天住在这个 ___。", "دیروز در این هتل اقامت داشتیم.", "酒店", listOf("飞机", "票", "去"), "住 (zhù) به معنی اقامت داشتن و زندگی کردن است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("دیروز به شانگهای رفتم", listOf("昨天", "我", "去了", "上海"), listOf("明天", "吃"), "تلفظ: Zuótiān wǒ qù le Shànghǎi."),
                    SentenceBuild("پاسپورت من اینجاست", listOf("我的", "护照", "在", "这里"), listOf("那里", "票"), "这里 (zhèlǐ) یعنی «اینجا»."),
                    SentenceBuild("با هواپیما به پکن می‌روم", listOf("我", "坐", "飞机", "去", "北京"), listOf("火车", "住"), "ابزار حرکت در چینی قبل از فعل اصلی می‌آید."),
                    SentenceBuild("این هتل خیلی نزدیک است", listOf("这个", "酒店", "很", "近"), listOf("远", "飞机"), "近 (jìn) یعنی نزدیک و 远 (yuǎn) یعنی دور.")
                ),
                audioChoices = listOf(
                    AudioChoice("我买了一张去北京的火车票。", "یک بلیط قطار به مقصد پکن خریدم.", listOf("بلیط هواپیما گم شد.", "قطار پکن تاخیر دارد.", "هتل پکن خیلی بزرگ است."), "一张票 (yì zhāng piào) یعنی یک عدد بلیط."),
                    AudioChoice("请问，去机场怎么走？", "ببخشید، چطور به فرودگاه بروم؟", listOf("فرودگاه ساعت چند باز است؟", "پرواز کی می‌رسد؟", "تاکسی چقدر می‌شود؟"), "怎么走 (zěnme zǒu) برای آدرس پرسیدن فوق‌العاده است."),
                    AudioChoice("昨天我们在上海玩得很开心。", "دیروز در شانگهای خیلی به ما خوش گذشت.", listOf("فردا به شانگهای می‌رویم.", "هوای شانگهای سرد بود.", "هتل شانگهای گران است."), "开心 (kāixīn) یعنی شاد و خوشحال.")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز به پکن رفتم", "昨天我去了北京", listOf("昨天我去了北京", "zuotian wo qu le beijing", "zuótiān wǒ qù le běijīng"), "昨天我去了北京 یا zuotian wo qu le beijing", "قید زمان (昨天) قبل از فعل می‌آید."),
                    WritingDrill("پاسپورت", "护照", listOf("护照", "huzhao", "hùzhào"), "护照 یا huzhao", "تلفظ: hùzhào (هو جائو).")
                ),
                speakDrills = listOf(
                    SpeakDrill("请问，去机场怎么走？", "ببخشید، راه فرودگاه چطور است؟", "تلفظ: Qǐngwèn, qù jīchǎng zěnme zǒu?"),
                    SpeakDrill("昨天我去了上海", "دیروز به شانگهای رفتم", "تلفظ: Zuótiān wǒ qù le Shànghǎi.")
                )
            ).build(),
            ChineseCefrExpansion.a2Unit2()
        )
    )

    private fun buildSectionB1(): CourseSection = CourseSection(
        id = "zh_sec_b1",
        level = CourseLevel.INTERMEDIATE,
        titleFa = "بخش ۳: کار، دلیل و مقایسه (B1 • HSK 3)",
        subtitleFa = "جفت‌ربط‌های 因为...所以 و 虽然...但是 و مکالمه کاری",
        cefrStandardNameFa = "سطح متوسط (CEFR B1 • HSK 3)",
        startPointFa = "مکالمات سفر و زندگی روزمره HSK 2",
        endGoalFa = "بیان علت و معلول، مقایسه و گفتگوی روان کاری",
        targetVocabFa = "۱٬۲۰۰ واژه استاندارد HSK 3",
        examEquivalentFa = "HSK 3",
        canDoSkillsFa = listOf(
            "کاربرد ساختارهای جفتی 因为...所以 (چون...بنابراین) و 虽然...但是 (اگرچه...اما)",
            "مقایسه دو چیز با ساختار 比 (bǐ)"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "zh_b1_u1",
                number = 1,
                titleFa = "کار، هدف و جملات مرکب",
                subtitleFa = "ساختارهای 因为...所以 و 比",
                grammarGuideFa = "در چینی حروف ربط به‌صورت جفتی می‌آیند: «因为 (چون) ... 所以 (بنابراین) ...» و «虽然 (اگرچه) ... 但是 (اما) ...». همچنین برای مقایسه از «A 比 B + صفت» استفاده می‌کنیم.",
                timedTitleFa = "چالش تایمی چینی B1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "محیط کار و پروژه" to "工作 و 计划",
                    "جفت‌ربط‌های چینی" to "因为...所以",
                    "شنیداری کاری" to "جلسه و همکاری",
                    "مقایسه و انتخاب" to "ساختار 比 و نوشتار",
                    "یادآوری فعال" to "فارسی به چینی",
                    "استادی B1" to "تسلط کامل متوسط"
                ),
                vocabSetA = listOf(
                    "工作" to "کار / شغل",
                    "计划" to "برنامه",
                    "经验" to "تجربه",
                    "机会" to "فرصت"
                ),
                vocabSetB = listOf(
                    "因为" to "زیرا / چون",
                    "所以" to "بنابراین",
                    "努力" to "پرتلاش / کوشش",
                    "成功" to "موفقیت"
                ),
                grammarDrills = listOf(
                    GrammarDrill("___ 我喜欢中国文化，所以我学习中文。", "چون فرهنگ چین را دوست دارم، چینی یاد می‌گیرم.", "因为", listOf("虽然", "但是", "如果"), "جفتِ 所以 (بنابراین) همیشه 因为 (چون) است."),
                    GrammarDrill("今天 ___ 昨天暖和得多。", "امروز خیلی گرم‌تر از دیروز است.", "比", listOf("和", "在", "了"), "ساختار مقایسه: A 比 (bǐ) B + صفت."),
                    GrammarDrill("虽然中文有挑战，___ 非常有趣。", "اگرچه چینی چالش دارد، اما بسیار جالب است.", "但是", listOf("所以", "因为", "或者"), "جفتِ 虽然 (اگرچه) برابر با 但是 (اما) است."),
                    GrammarDrill("只要努力，就一定能 ___。", "اگر تلاش کنی، حتماً موفق می‌شوی.", "成功", listOf("昨天", "机会", "计划"), "只要...就... ساختار شرطی فوق‌العاده پرکاربرد در چینی است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("چون تمرین کردم، پیشرفت داشتم", listOf("因为", "我", "练习了，", "所以", "进步了"), listOf("但是", "昨天"), "进步 (jìnbù) به معنی پیشرفت کردن است."),
                    SentenceBuild("تجربه کاری خیلی مهم است", listOf("工作", "经验", "很", "重要"), listOf("容易", "昨天"), "重要 (zhòngyào) یعنی مهم."),
                    SentenceBuild("امروز از دیروز بهتر است", listOf("今天", "比", "昨天", "更好"), listOf("但是", "和"), "ساختار دقیق مقایسه با 比."),
                    SentenceBuild("ما یک برنامه جدید داریم", listOf("我们", "有", "一个", "新", "计划"), listOf("旧", "去"), "تلفظ: Wǒmen yǒu yí gè xīn jìhuà.")
                ),
                audioChoices = listOf(
                    AudioChoice("因为我每天练习，所以我的中文进步很快。", "چون هر روز تمرین می‌کنم، چینی من خیلی سریع پیشرفت می‌کند.", listOf("چینی خیلی سخت است و وقت ندارم.", "دیروز تمرین نکردم.", "من فقط انگلیسی می‌خوانم."), "每天 (měitiān) یعنی هر روز."),
                    AudioChoice("这个新项目给我们带来了很多机会。", "این پروژه جدید فرصت‌های زیادی برای ما آورده است.", listOf("پروژه جدید لغو شد.", "کار امروز خیلی خسته‌کننده بود.", "ما تیم بزرگی نداریم."), "带来 (dàilái) یعنی به ارمغان آوردن."),
                    AudioChoice("虽然工作很忙，但是我依然坚持学习。", "اگرچه کارم خیلی شلوغ است، اما همچنان به یادگیری ادامه می‌دهم.", listOf("به خاطر کارم یادگیری را رها کردم.", "امروز اصلاً کار ندارم.", "فردا تعطیل هستیم."), "坚持 (jiānchí) یعنی استمرار و پایداری.")
                ),
                writingDrills = listOf(
                    WritingDrill("کار و تجربه", "工作经验", listOf("工作经验", "gongzuo jingyan", "gōngzuò jīngyàn"), "工作经验 یا gongzuo jingyan", "عبارتی بسیار رایج در رزومه‌های چینی."),
                    WritingDrill("امروز بهتر از دیروز است", "今天比昨天好", listOf("今天比昨天好", "jintian bi zuotian hao", "jīntiān bǐ zuótiān hǎo"), "今天比昨天好 یا jintian bi zuotian hao", "قالب طلایی مقایسه با 比.")
                ),
                speakDrills = listOf(
                    SpeakDrill("因为我努力学习，所以我进步很快", "چون با تلاش یاد می‌گیرم، سریع پیشرفت می‌کنم", "تلفظ: Yīnwèi wǒ nǔlì xuéxí, suǒyǐ wǒ jìnbù hěn kuài."),
                    SpeakDrill("工作经验非常重要", "تجربه کاری بسیار مهم است", "تلفظ: Gōngzuò jīngyàn fēicháng zhòngyào.")
                )
            ).build(),
            ChineseCefrExpansion.b1Unit2()
        )
    )

    private fun buildSectionB2(): CourseSection = CourseSection(
        id = "zh_sec_b2",
        level = CourseLevel.UPPER_INTERMEDIATE,
        titleFa = "بخش ۴: ساختار 把 و گفتگوهای تحلیلی (B2 • HSK 4)",
        subtitleFa = "جملات با 把 (bǎ)، بیان نظر و فرهنگ مدرن چین",
        cefrStandardNameFa = "سطح فرامتوسط (CEFR B2 • HSK 4)",
        startPointFa = "مکالمه روان روزمره و کاری HSK 3",
        endGoalFa = "بیان دیدگاه‌های اجتماعی و استفاده دقیق از ساختارهای 把 و 被",
        targetVocabFa = "۲٬۵۰۰ واژه آزمون HSK 4",
        examEquivalentFa = "HSK 4",
        canDoSkillsFa = listOf(
            "کاربرد مسلط ساختار 把 (bǎ) برای تاکید بر تغییر وضعیت مفعول",
            "بیان دیدگاه و تحلیل مزایا و چالش‌های فناوری و جامعه"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "zh_b2_u1",
                number = 1,
                titleFa = "ساختار 把 و تحلیل دیدگاه‌ها",
                subtitleFa = "تسلط بر جمله‌سازی نیتیو HSK 4",
                grammarGuideFa = "ساختار 把 (bǎ) مفعول را قبل از فعل می‌آورد تا نشان دهد چه نتیجه‌ای روی آن رخ داده است: فاعل + 把 + مفعول + فعل + نتیجه (مثل 我把报告写完了 = گزارش را تمام کردم).",
                timedTitleFa = "چالش تایمی چینی B2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان جامعه و علم" to "دیدگاه و تحلیل",
                    "ساختار 把 و 被" to "گرامر کلیدی B2",
                    "شنیداری مناظره" to "تکنولوژی و زندگی",
                    "مذاکره و حل مسئله" to "واژگان و نوشتار",
                    "یادآوری فعال B2" to "فارسی به چینی",
                    "استادی B2" to "تسلط فرامتوسط"
                ),
                vocabSetA = listOf(
                    "观点" to "دیدگاه / نظر",
                    "优点" to "مزیت",
                    "问题" to "مسئله / مشکل",
                    "解决" to "حل کردن"
                ),
                vocabSetB = listOf(
                    "科技" to "فناوری",
                    "社会" to "جامعه",
                    "影响" to "تأثیر",
                    "发展" to "توسعه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("我已经 ___ 报告写完了。", "گزارش را از قبل تمام کرده‌ام.", "把", listOf("比", "在", "和"), "ساختار 把 (bǎ) برای بیان اتمام عمل روی یک مفعول مشخص."),
                    GrammarDrill("随着科技的发展，生活变得 ___ 方便。", "با پیشرفت فناوری، زندگی روزبه‌روز راحت‌تر می‌شود.", "越来越", listOf("因为", "虽然", "刚才"), "越来越 (yuè lái yuè) یعنی «روزبه‌روز بیشتر...»."),
                    GrammarDrill("这个方案不仅高效，___ 非常环保。", "این طرح نه‌تنها کارآمد است، بلکه بسیار سازگار با محیط‌زیست است.", "而且", listOf("但是", "因为", "或者"), "不仅...而且... یعنی «نه‌تنها... بلکه...»."),
                    GrammarDrill("我们必须认真 ___ 这个问题。", "باید این مسئله را با جدیت حل کنیم.", "解决", listOf("观点", "社会", "优点"), "解决问题 (jiějué wèntí) = حل کردن مشکل.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("گزارش را تمام کردم", listOf("我", "把", "报告", "写完了"), listOf("比", "明天"), "写完 (xiěwán) یعنی نوشتن را تمام کردن."),
                    SentenceBuild("فناوری تأثیر بزرگی بر جامعه دارد", listOf("科技", "对", "社会", "有", "很大", "影响"), listOf("把", "小"), "对...有影响 = بر ... تأثیر داشتن."),
                    SentenceBuild("به نظر من این روش بهتر است", listOf("在", "我", "看来，", "这个", "方法", "更好"), listOf("因为", "差"), "在我看来 (zài wǒ kànlái) = به نظر من."),
                    SentenceBuild("زبان چینی من روزبه‌روز بهتر می‌شود", listOf("我的", "中文", "越来越", "好"), listOf("非常", "昨天"), "ساختار طبیعی 越来越 برای بیان رشد تدریجی.")
                ),
                audioChoices = listOf(
                    AudioChoice("在我看来，多学一门语言能开阔我们的视野。", "به نظر من یادگیری یک زبان دیگر افق دید ما را باز می‌کند.", listOf("یادگیری زبان جدید بی‌فایده است.", "من فقط یک زبان بلدم.", "این کتاب خیلی طولانی است."), "开阔视野 (kāikuò shìyě) اصطلاحی زیبا به معنی گشودن افق دید."),
                    AudioChoice("我们不仅要看到优点，也要思考如何解决挑战。", "نه‌تنها باید مزایا را ببینیم، بلکه باید به حل چالش‌ها هم فکر کنیم.", listOf("این طرح هیچ چالشی ندارد.", "ما فقط درباره مزایا حرف زدیم.", "جلسه فردا برگزار می‌شود."), "ترکیب دقیق 不仅...也... در سطح B2."),
                    AudioChoice("请把你的想法清楚地表达出来。", "لطفاً ایده‌ات را به روشنی بیان کن.", listOf("هیچ ایده‌ای ندارم.", "این کار فردا انجام می‌شود.", "لطفاً متن را نخوان."), "ساختار 把 همراه با 表达出来 (بیان کردن).")
                ),
                writingDrills = listOf(
                    WritingDrill("به نظر من این عالی است", "在我看来这很好", listOf("在我看来这很好", "zai wo kanlai zhe hen hao", "zài wǒ kànlái zhè hěn hǎo"), "在我看来... یا zai wo kanlai...", "شروع حرفه‌ای برای بیان دیدگاه در چینی."),
                    WritingDrill("حل کردن مسئله", "解决问题", listOf("解决问题", "jiejue wenti", "jiějué wèntí"), "解决问题 یا jiejue wenti", "تلفظ: jiějué wèntí.")
                ),
                speakDrills = listOf(
                    SpeakDrill("在我看来，这个问题可以很快解决", "به نظر من این مسئله خیلی سریع قابل حل است", "تلفظ: Zài wǒ kànlái, zhège wèntí kěyǐ hěn kuài jiějué."),
                    SpeakDrill("科技的发展改变了我们的生活", "پیشرفت فناوری زندگی ما را تغییر داده است", "جمله‌ای روان و رسمی در سطح HSK 4.")
                )
            ).build()
        )
    )

    private fun buildSectionC1(): CourseSection = CourseSection(
        id = "zh_sec_c1",
        level = CourseLevel.ADVANCED,
        titleFa = "بخش ۵: ضرب‌المثل‌ها و چینی پیشرفته (C1 • HSK 5)",
        subtitleFa = "چنگ‌یو (اصطلاحات چهارنویسه‌ای)، سبک رسمی و بلاغت",
        cefrStandardNameFa = "سطح پیشرفته (CEFR C1 • HSK 5)",
        startPointFa = "مکالمه تحلیلی و تسلط HSK 4",
        endGoalFa = "درک اخبار، متون رسمی و استفاده از اصطلاحات اصیل چهارنویسه‌ای (Chengyu)",
        targetVocabFa = "۴٬۰۰۰+ واژه و اصطلاحات Chengyu",
        examEquivalentFa = "HSK 5",
        canDoSkillsFa = listOf(
            "کاربرد اصطلاحات اصیل چهارنویسه‌ای (成语) در سخنرانی و نوشتار",
            "ساختارهای رسمی شرطی و استدلالی 无论...都 و 既...又"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "zh_c1_u1",
                number = 1,
                titleFa = "بلاغت، Chengyu و مذاکره C1",
                subtitleFa = "اصطلاحات چهارنویسه‌ای و استدلال پیشرفته",
                grammarGuideFa = "در سطح C1 چینی، اصطلاحات چهارنویسه‌ای (成语 Chéngyǔ) مانند 持之以恒 (پشتکار مداوم) و 循序渐进 (گام‌به‌گام و اصولی) کلام شما را کاملاً نیتیو و فاخر می‌کنند.",
                timedTitleFa = "چالش تایمی چینی C1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "اصطلاحات چهارنویسه‌ای" to "成语 (Chengyu)",
                    "ساختارهای رسمی C1" to "无论...都 و 既...又",
                    "شنیداری سخنرانی" to "تحلیل عمیق",
                    "راهبرد و پایداری" to "واژگان و نوشتار",
                    "یادآوری فعال C1" to "فارسی به چینی",
                    "استادی C1 چینی" to "تسلط کامل"
                ),
                vocabSetA = listOf(
                    "持之以恒" to "پشتکار مداوم",
                    "循序渐进" to "پیشرفت گام‌به‌گام",
                    "共识" to "اجماع",
                    "战略" to "راهبرد / استراتژی"
                ),
                vocabSetB = listOf(
                    "可持续" to "پایدار",
                    "创新" to "نوآوری",
                    "趋势" to "روند / گرایش",
                    "核心" to "هسته / محوری"
                ),
                grammarDrills = listOf(
                    GrammarDrill("___ 遇到什么困难，我们都不会放弃。", "هر مشکلی که پیش بیاید، هرگز تسلیم نخواهیم شد.", "无论", listOf("因为", "虽然", "但是"), "无论...都... (wúlùn... dōu...) یعنی «فارغ از هرچه...»."),
                    GrammarDrill("学习语言需要 ___，不能急于求成。", "یادگیری زبان نیازمند پیشرفت گام‌به‌گام است و نباید عجله کرد.", "循序渐进", listOf("昨天", "咖啡", "护照"), "循序渐进 (xúnxù jiànjìn) = حرکت مرحله‌به‌مرحله و اصولی."),
                    GrammarDrill("这个方案 ___ 具有创新性，又非常实用。", "این طرح هم نوآورانه است و هم بسیار کاربردی.", "既", listOf("把", "比", "被"), "ساختار «既...又...» دو ویژگی مثبت را هم‌زمان بیان می‌کند."),
                    GrammarDrill("双方经过深入交流，最终达成了 ___。", "دو طرف پس از گفتگوی عمیق سرانجام به اجماع رسیدند.", "共识", listOf("趋势", "火车", "朋友"), "达成共识 (dáchéng gòngshí) = دست یافتن به اجماع.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("موفقیت نیازمند پشتکار مداوم است", listOf("成功", "需要", "持之以恒"), listOf("放弃", "昨天"), "持之以恒 (chízhī yǐhéng) از زیباترین اصطلاحات چینی است."),
                    SentenceBuild("نوآوری هسته توسعه پایدار است", listOf("创新", "是", "可持续", "发展的", "核心"), listOf("问题", "小"), "عبارتی کاملاً استاندارد در مقالات و کنفرانس‌های C1."),
                    SentenceBuild("هر چقدر هم سخت باشد ادامه می‌دهیم", listOf("无论", "多难，", "我们", "都会", "坚持"), listOf("因为", "停止"), "ساختار 无论...都... قاطعیت بالایی دارد."),
                    SentenceBuild("این طرح هم نوآورانه و هم کاربردی است", listOf("这个", "方案", "既", "创新", "又", "实用"), listOf("但是", "贵"), "实用 (shíyòng) یعنی کاربردی و عملی.")
                ),
                audioChoices = listOf(
                    AudioChoice("只要持之以恒、循序渐进，任何人都能掌握一门新语言。", "اگر پشتکار مداوم و پیشرفت گام‌به‌گام داشته باشی، هر کسی می‌تواند بر زبان جدیدی مسلط شود.", listOf("یادگیری زبان جدید غیرممکن است.", "فقط کودکان می‌توانند زبان یاد بگیرند.", "عجله کردن بهترین روش یادگیری است."), "ترکیب دو Chengyu اصیل در یک جمله الهام‌بخش!"),
                    AudioChoice("可持续发展已成为全球经济的核心趋势。", "توسعه پایدار به روند محوری اقتصاد جهانی تبدیل شده است.", listOf("اقتصاد جهانی تغییری نکرده است.", "توسعه پایدار دیگر مطرح نیست.", "این گزارش درباره گردشگری است."), "全球 (quánqiú) = جهانی."),
                    AudioChoice("通过坦诚沟通，团队迅速达成了共识并制定了新战略。", "از طریق گفتگوی صادقانه، تیم به‌سرعت به اجماع رسید و راهبرد جدیدی تدوین کرد.", listOf("تیم نتوانست به توافق برسد.", "جلسه به هفته بعد موکول شد.", "هیچ راهبردی تعریف نشد."), "制定战略 = تدوین راهبرد.")
                ),
                writingDrills = listOf(
                    WritingDrill("پشتکار مداوم (Chengyu)", "持之以恒", listOf("持之以恒", "chizhi yiheng", "chi zhi yi heng", "chízhī yǐhéng"), "持之以恒 یا chizhi yiheng", "یکی از ارزشمندترین اصطلاحات HSK 5."),
                    WritingDrill("نوآوری و توسعه", "创新与发展", listOf("创新与发展", "创新和发展", "chuangxin yu fazhan", "chuangxin he fazhan"), "创新与发展 یا chuangxin he fazhan", "عبارتی رسمی و پرکاربرد در متون پیشرفته.")
                ),
                speakDrills = listOf(
                    SpeakDrill("学习语言需要持之以恒和循序渐进", "یادگیری زبان نیازمند پشتکار مداوم و گام‌به‌گام است", "تلفظ روان اصطلاحات چهارنویسه‌ای نشانه تسلط C1 است."),
                    SpeakDrill("创新是可持续发展的核心动力", "نوآوری نیروی محرکه اصلی توسعه پایدار است", "جمله‌ای در سطح کنفرانس و آزمون HSK 5.")
                )
            ).build()
        )
    )
}
