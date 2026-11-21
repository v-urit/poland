package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.LanguageCourse

/**
 * Complete CEFR German Curriculum (A1 -> C2 • Goethe A1..C2 GDS) for Persian learners.
 * 6 CEFR sections, 12 mastery units, 72 progressive 4-round lessons + 12 Timed Boss Challenges.
 */
object GermanCefrCurriculum {

    private const val LANG_FA = "آلمانی"

    fun buildCourse(): LanguageCourse = LanguageCourse(
        id = "de",
        nameFa = LANG_FA,
        nativeName = "Deutsch",
        flagEmoji = "🇩🇪",
        ttsLanguageTag = "de-DE",
        sections = listOf(
            buildSectionA1(),
            buildSectionA2(),
            buildSectionB1(),
            buildSectionB2(),
            buildSectionC1(),
            GermanCefrExpansion.buildSectionC2()
        )
    )

    private fun buildSectionA1(): CourseSection = CourseSection(
        id = "de_sec_a1",
        level = CourseLevel.BASIC,
        titleFa = "بخش ۱: آلمانی پایه (A1)",
        subtitleFa = "سلام، حروف تعریف der/die/das، کافه و جمله‌سازی",
        cefrStandardNameFa = "سطح مبتدی مطلق (CEFR A1 • Goethe A1)",
        startPointFa = "شروع از صفر با الفبا، تلفظ آلمانی و احوالپرسی",
        endGoalFa = "معرفی خود، سفارش در کافه و تشخیص حروف تعریف پایه",
        targetVocabFa = "۶۰۰ واژه ضروری Goethe-Zertifikat A1",
        examEquivalentFa = "Goethe-Zertifikat A1 / Start Deutsch 1",
        canDoSkillsFa = listOf(
            "معرفی خود، ملیت و شغل با افعال sein، heißen و kommen",
            "تشخیص سه جنس اسم در آلمانی (der / die / das)",
            "سفارش نوشیدنی و غذا در کافه با حالت مفعولی Akkusativ"
        ),
        units = listOf(
            A1StepBuilder.buildTrueZeroUnit1(
                TrueZeroUnit1Spec(
                    unitId = "de_a1_u0",
                    languageNameFa = LANG_FA,
                    titleFa = "شروع از صفر: اولین کلمات",
                    subtitleFa = "سلام، خداحافظ، بله، خیر و ادب پایه",
                    grammarGuideFa = "در آلمانی تلفظ حروف بسیار منظم و قانونمند است. در این یونیت اول، بدون هیچ گرامر سنگینی، فقط کلمات کلیدی برخورد اول و احوالپرسی روزمره را یاد می‌گیری.",
                    timedTitleFa = "چالش تایمی آلمانی A1 • یونیت ۱",
                    hello = TrueZeroTerm("Hallo", "سلام", "تلفظ: هالو — صمیمی و پرکاربردترین سلام آلمانی.", listOf("hallo")),
                    bye = TrueZeroTerm("Tschüss", "خداحافظ", "تلفظ: چوس — خداحافظی رایج و روزمره.", listOf("tschuss", "tschuess")),
                    yes = TrueZeroTerm("Ja", "بله", "حرف J در آلمانی همیشه مانند «ی» تلفظ می‌شود: یا.", listOf("ja")),
                    no = TrueZeroTerm("Nein", "خیر / نه", "ترکیب ei در آلمانی «آی» خوانده می‌شود: ناین.", listOf("nein")),
                    please = TrueZeroTerm("Bitte", "لطفاً / خواهش می‌کنم", "تلفظ: بیته — هم به معنی لطفاً و هم در پاسخ به Danke.", listOf("bitte")),
                    thankYou = TrueZeroTerm("Danke", "ممنون", "تلفظ: دانکه — حرف e در انتهای کلمات آلمانی تلفظ می‌شود.", listOf("danke")),
                    sorry = TrueZeroTerm("Tut mir leid", "متأسفم", "عبارت صمیمی برای ابراز تأسف.", listOf("tut mir leid")),
                    excuseMe = TrueZeroTerm("Entschuldigung", "ببخشید", "تلفظ: اِنت‌شول‌دی‌گونگ — رسمی‌ترین راه عذرخواهی یا جلب توجه.", listOf("entschuldigung")),
                    yesPleaseTokens = listOf("Ja,", "bitte"),
                    yesPleaseFa = "بله، لطفاً",
                    yesPleaseTipFa = "پاسخ کوتاه و مؤدبانه وقتی چیزی به تو تعارف می‌کنند.",
                    noThankYouTokens = listOf("Nein,", "danke"),
                    noThankYouFa = "نه، ممنون",
                    noThankYouTipFa = "راهی مؤدبانه برای رد کردن پیشنهاد.",
                    goodMorning = TrueZeroTerm("Guten Morgen", "صبح بخیر", "تلفظ: گوتن مورگن — تا حدود ساعت ۱۱ صبح.", listOf("guten morgen")),
                    goodEvening = TrueZeroTerm("Guten Abend", "عصر بخیر", "تلفظ: گوتن آبِند — از حدود ساعت ۶ عصر.", listOf("guten abend")),
                    goodNight = TrueZeroTerm("Gute Nacht", "شب بخیر", "تلفظ: گوته ناخت — هنگام خداحافظی شبانه.", listOf("gute nacht")),
                    welcome = TrueZeroTerm("Willkommen", "خوش آمدید", "تلفظ: ویل‌کومِن (حرف W در آلمانی صدای «و» می‌دهد).", listOf("willkommen")),
                    howAreYou = TrueZeroTerm("Wie geht's?", "حالت چطوره؟", "تلفظ: وی گِیتس؟ — کوتاه و صمیمی.", listOf("wie gehts", "wie geht es dir")),
                    imFine = TrueZeroTerm("Mir geht es gut", "من خوبم", "پاسخ استاندارد و طبیعی به «Wie geht's?».", listOf("mir geht es gut", "gut")),
                    andYou = TrueZeroTerm("Und dir?", "و تو؟", "برای پرسیدن حال طرف مقابل در ادامه گفتگو.", listOf("und dir")),
                    fineThanksTokens = listOf("Gut,", "danke"),
                    fineThanksFa = "خوبم، ممنون",
                    fineThanksTipFa = "کوتاه‌ترین و رایج‌ترین پاسخ روزمره در آلمان.",
                    blankSentenceL5 = "Guten ___, wie geht's?",
                    blankTranslationL5Fa = "صبح بخیر، حالت چطوره؟",
                    blankCorrectL5 = "Morgen",
                    blankDistractorsL5 = listOf("Danke", "Tschüss", "Nein"),
                    blankTipL5Fa = "Guten Morgen یعنی صبح بخیر (اسم Morgen با حرف بزرگ است).",
                    comboTokensL5 = listOf("Hallo,", "wie", "geht's?"),
                    comboFaL5 = "سلام، حالت چطوره؟",
                    comboTipL5Fa = "اولین مکالمه کوتاه به زبان آلمانی!",
                    blankSentenceL6 = "Gut, ___! Und dir?",
                    blankTranslationL6Fa = "خوبم، ممنون! و تو؟",
                    blankCorrectL6 = "danke",
                    blankDistractorsL6 = listOf("nein", "nacht", "tschüss"),
                    blankTipL6Fa = "پاسخ گرم و کامل در برخورد روزمره.",
                    finalSpeakTarget = "Guten Morgen, gut, danke",
                    finalSpeakMeaningFa = "صبح بخیر، خوبم، ممنون",
                    finalSpeakTipFa = "آفرین! آماده ورود به یونیت ۲ و معرفی خود هستی."
                )
            ),
            CefrUnitBlueprint(
                id = "de_a1_u1",
                number = 2,
                titleFa = "معرفی خود و افعال sein / heißen",
                subtitleFa = "نام، ملیت، دوستان و ساختار جایگاه دوم فعل",
                grammarGuideFa = "در آلمانی تمام اسم‌ها با حرف بزرگ نوشته می‌شوند (مثل Name، Kaffee). در جملات خبری، فعل صرف‌شده همیشه در جایگاه دوم قرار می‌گیرد (Ich komme aus dem Iran).",
                timedTitleFa = "چالش تایمی آلمانی A1 • یونیت ۲",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "سلام و تشکر" to "Hallo & Danke",
                    "معرفی خود" to "sein و heißen",
                    "شنیداری دیدار اول" to "احوالپرسی",
                    "کار و زندگی" to "واژگان پایه و نوشتار",
                    "یادآوری فعال" to "فارسی به آلمانی",
                    "استادی یونیت ۲" to "تسلط کامل آشنایی"
                ),
                vocabSetA = listOf(
                    "Hallo" to "سلام",
                    "Danke" to "ممنون",
                    "Bitte" to "لطفاً / خواهش می‌کنم",
                    "Tschüss" to "خداحافظ"
                ),
                vocabSetB = listOf(
                    "Freund" to "دوست",
                    "Name" to "نام",
                    "Familie" to "خانواده",
                    "Student" to "دانشجو"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Ich ___ Reza.", "اسم من رضا است.", "heiße", listOf("heißt", "heißen", "bin"), "با ضمیر ich شناسه فعل -e است: ich heiße."),
                    GrammarDrill("Ich ___ aus dem Iran.", "من اهل ایران هستم.", "komme", listOf("kommst", "kommt", "kommen"), "فعل kommen با ich به صورت komme صرف می‌شود."),
                    GrammarDrill("Wie ___ es dir?", "حالت چطور است؟", "geht", listOf("gehe", "gehst", "gehen"), "در عبارت Wie geht es dir? فاعل es است پس فعل geht می‌آید."),
                    GrammarDrill("Wir ___ Freunde.", "ما دوست هستیم.", "sind", listOf("bin", "bist", "ist"), "صرف فعل sein برای wir (ما) برابر با sind است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اسم من سارا است", listOf("Ich", "heiße", "Sara"), listOf("bin", "du", "ist"), "فعل heißen برای معرفی نام استفاده می‌شود."),
                    SentenceBuild("من در برلین زندگی می‌کنم", listOf("Ich", "wohne", "in", "Berlin"), listOf("komme", "aus"), "فعل wohnen به معنی سکونت داشتن است."),
                    SentenceBuild("خیلی ممنون از شما", listOf("Vielen", "Dank"), listOf("Bitte", "Hallo"), "Vielen Dank حالت گرم و رایج تشکر در آلمانی است."),
                    SentenceBuild("من دانشجو هستم", listOf("Ich", "bin", "Student"), listOf("habe", "bist"), "در آلمانی قبل از شغل مفرد حرف تعریف نمی‌آوریم.")
                ),
                audioChoices = listOf(
                    AudioChoice("Guten Morgen! Wie geht es Ihnen?", "صبح بخیر! حال شما چطور است؟", listOf("شب بخیر! کجا می‌روید؟", "خداحافظ دوست من!", "اسم شما چیست؟"), "Ihnen حالت رسمی «شما» برای احترام است."),
                    AudioChoice("Es freut mich, dich kennenzulernen.", "از آشنایی با تو خوشبختم.", listOf("من اهل آلمان هستم.", "فردا همدیگر را می‌بینیم.", "من کمی آلمانی بلدم."), "عبارت استاندارد و شیک برای اولین ملاقات."),
                    AudioChoice("Ich lerne jeden Tag Deutsch.", "من هر روز آلمانی یاد می‌گیرم.", listOf("من امروز کار دارم.", "او در مونیخ زندگی می‌کند.", "این کتاب خیلی خوب است."), "jeden Tag یعنی هر روز.")
                ),
                writingDrills = listOf(
                    WritingDrill("صبح بخیر، خیلی ممنون", "Guten Morgen, vielen Dank", listOf("Guten Morgen, vielen Dank", "Guten Morgen vielen Dank"), "Guten Morgen...", "اسم‌ها (Morgen و Dank) با حرف بزرگ نوشته می‌شوند."),
                    WritingDrill("من اهل ایران هستم", "Ich komme aus dem Iran", listOf("Ich komme aus dem Iran", "Ich komme aus Iran"), "Ich komme aus...", "در آلمانی کشور Iran حرف تعریف مذکر (dem Iran) می‌گیرد.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Hallo, ich heiße Ali", "سلام، اسم من علی است", "حرف ß مانند «س» تیز تلفظ می‌شود: هایسه."),
                    SpeakDrill("Guten Tag, wie geht es Ihnen?", "روز بخیر، حال شما چطور است؟", "حرف h در Ihnen کشش صدا می‌دهد و تلفظ نمی‌شود.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "de_a1_u2",
                number = 3,
                titleFa = "کافه و حروف تعریف der/die/das",
                subtitleFa = "جنسیت اسم‌ها، سفارش مودبانه و Akkusativ",
                grammarGuideFa = "در آلمانی هر اسم یکی از سه حرف تعریف مذکر (der)، مؤنث (die) یا خنثی (das) را دارد. در حالت مفعولی (Akkusativ) فقط مذکر تغییر می‌کند: der → den و ein → einen.",
                timedTitleFa = "چالش تایمی آلمانی A1 • یونیت ۳",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "خوراکی و نوشیدنی" to "کافه برلین",
                    "der / die / das" to "حروف تعریف و مفعول",
                    "سفارش در کافه" to "شنیداری و گفتار",
                    "پرداخت و حساب" to "واژگان و نوشتار",
                    "یادآوری معکوس" to "فارسی به آلمانی",
                    "استادی یونیت ۳" to "تسلط کامل کافه"
                ),
                vocabSetA = listOf(
                    "Kaffee" to "قهوه",
                    "Wasser" to "آب",
                    "Brot" to "نان",
                    "Tee" to "چای"
                ),
                vocabSetB = listOf(
                    "Rechnung" to "صورت‌حساب",
                    "Zucker" to "شکر",
                    "Milch" to "شیر",
                    "Lecker" to "خوشمزه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("___ Wasser ist kalt.", "آب سرد است.", "Das", listOf("Der", "Die", "Den"), "اسم Wasser خنثی است و حرف تعریف das می‌گیرد."),
                    GrammarDrill("Ich möchte ___ Kaffee, bitte.", "لطفاً یک قهوه می‌خواهم.", "einen", listOf("ein", "eine", "der"), "چون Kaffee مذکر و مفعول جمله (Akkusativ) است، einen می‌گیرد."),
                    GrammarDrill("___ Rechnung, bitte!", "صورت‌حساب، لطفاً!", "Die", listOf("Der", "Das", "Den"), "تمام اسم‌های مختوم به -ung (مثل Rechnung) مؤنث هستند (die)."),
                    GrammarDrill("Ich trinke gern Tee ___ Milch.", "دوست دارم چای با شیر بنوشم.", "mit", listOf("aus", "von", "zu"), "حرف اضافه mit به معنی «با» است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("من یک قهوه می‌خواهم", listOf("Ich", "möchte", "einen", "Kaffee"), listOf("ein", "Wasser"), "Ich möchte مودبانه‌ترین راه سفارش دادن است."),
                    SentenceBuild("آب خیلی سرد است", listOf("Das", "Wasser", "ist", "sehr", "kalt"), listOf("Der", "warm"), "sehr به معنی «خیلی» است."),
                    SentenceBuild("این نان خوشمزه است", listOf("Dieses", "Brot", "ist", "lecker"), listOf("kalt", "Tee"), "lecker صفت پرکاربرد برای طعم خوشمزه است."),
                    SentenceBuild("لطفاً صورت‌حساب را بیاورید", listOf("Die", "Rechnung", "bitte"), listOf("Der", "Danke"), "کوتاه، طبیعی و کاربردی در همه رستوران‌های آلمان.")
                ),
                audioChoices = listOf(
                    AudioChoice("Entschuldigung, ich möchte bitte zahlen.", "ببخشید، لطفاً می‌خواهم حساب کنم.", listOf("ببخشید، منو کجاست؟", "یک چای داغ می‌خواهم.", "این میز رزرو است."), "zahlen به معنی پرداخت کردن است."),
                    AudioChoice("Der Kaffee mit Milch schmeckt wunderbar.", "قهوه با شیر طعم فوق‌العاده‌ای دارد.", listOf("قهوه خیلی سرد شده است.", "من اصلاً قهوه نمی‌نوشم.", "شیر تمام شده است."), "schmecken به معنی مزه دادن است."),
                    AudioChoice("Haben Sie auch grünen Tee?", "چای سبز هم دارید؟", listOf("قیمت چای چقدر است؟", "کافه ساعت چند بسته می‌شود؟", "یک لیوان آب لطفاً."), "در سوالات بله/خیر فعل (Haben) در جایگاه اول می‌آید.")
                ),
                writingDrills = listOf(
                    WritingDrill("لطفاً یک قهوه", "Einen Kaffee bitte", listOf("Einen Kaffee bitte", "Einen Kaffee, bitte"), "Einen Kaffee...", "حالت مفعولی مذکر: einen Kaffee."),
                    WritingDrill("ببخشید، صورت‌حساب لطفاً", "Entschuldigung, die Rechnung bitte", listOf("Entschuldigung, die Rechnung bitte", "Entschuldigung die Rechnung bitte"), "Entschuldigung...", "ترکیبی کاملاً محترمانه در کافه‌های آلمانی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Ich möchte einen Kaffee mit Milch, bitte", "لطفاً یک قهوه با شیر می‌خواهم", "حرف e در پایان bitte و möchte تلفظ می‌شود."),
                    SpeakDrill("Entschuldigung, die Rechnung bitte", "ببخشید، صورت‌حساب لطفاً", "بخش sch مانند «ش» فارسی تلفظ می‌شود.")
                )
            ).build(),
            GermanCefrExpansion.a1Unit4()
        )
    )

    private fun buildSectionA2(): CourseSection = CourseSection(
        id = "de_sec_a2",
        level = CourseLevel.ELEMENTARY,
        titleFa = "بخش ۲: سفر و گذشته Perfekt (A2)",
        subtitleFa = "قطار، هتل و ساختار دو قسمتی زمان گذشته",
        cefrStandardNameFa = "سطح مقدماتی (CEFR A2 • Goethe A2)",
        startPointFa = "مکالمه ساده زمان حال و حروف تعریف",
        endGoalFa = "سفر با قطار در آلمان و روایت خاطرات با زمان گذشته Perfekt",
        targetVocabFa = "۱٬۳۰۰ واژه آزمون Goethe A2",
        examEquivalentFa = "Goethe-Zertifikat A2",
        canDoSkillsFa = listOf(
            "ساخت جملات گذشته محاوره‌ای Perfekt با haben/sein + Partizip II",
            "مدیریت سفر با قطار (Deutsche Bahn)، تاخیرها و رزرو هتل"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "de_a2_u1",
                number = 1,
                titleFa = "سفر با قطار و گذشته Perfekt",
                subtitleFa = "فعل کمکی در جایگاه دوم و اسم مفعول در انتها",
                grammarGuideFa = "در زمان گذشته Perfekt، فعل کمکی haben یا sein در جایگاه دوم و اسم مفعول (Partizip II، اغلب با پیشوند ge-) در انتهای جمله می‌آید: Ich habe Deutsch gelernt.",
                timedTitleFa = "چالش تایمی آلمانی A2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "ایستگاه قطار و سفر" to "Zug & Bahnhof",
                    "گذشته Perfekt" to "haben و sein",
                    "شنیداری در ایستگاه" to "اعلان‌های سفر",
                    "رزرو و اقامت" to "واژگان و نوشتار",
                    "تمرین معکوس" to "فارسی به آلمانی",
                    "استادی A2" to "تسلط کامل سفر"
                ),
                vocabSetA = listOf(
                    "Zug" to "قطار",
                    "Bahnhof" to "ایستگاه قطار",
                    "Fahrkarte" to "بلیط سفر",
                    "Verspätung" to "تاخیر"
                ),
                vocabSetB = listOf(
                    "Koffer" to "چمدان",
                    "Zimmer" to "اتاق",
                    "Gestern" to "دیروز",
                    "Reise" to "سفر"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Ich ___ gestern Deutsch gelernt.", "دیروز آلمانی یاد گرفتم.", "habe", listOf("bin", "hat", "war"), "فعل lernen با فعل کمکی haben در گذشته صرف می‌شود."),
                    GrammarDrill("Wir ___ mit dem Zug nach München gefahren.", "با قطار به مونیخ رفتیم.", "sind", listOf("haben", "seid", "ist"), "افعال حرکتی با تغییر مکان (fahren، gehen) با sein می‌آیند."),
                    GrammarDrill("Der Zug hat zehn Minuten ___.", "قطار ده دقیقه تاخیر دارد.", "Verspätung", listOf("Bahnhof", "Koffer", "Reise"), "عبارت Verspätung haben یعنی تاخیر داشتن."),
                    GrammarDrill("Wann ___ der nächste Zug ab?", "قطار بعدی کی حرکت می‌کند؟", "fährt", listOf("fahre", "fahren", "gefahren"), "فعل جداشدنی abfahren: fährt در جایگاه دوم و ab در انتها.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("دیروز یک بلیط خریدم", listOf("Gestern", "habe", "ich", "eine", "Fahrkarte", "gekauft"), listOf("bin", "kaufen"), "وقتی قید زمان در ابتدا بیاید، فعل در جایگاه دوم می‌ماند."),
                    SentenceBuild("قطار تاخیر دارد", listOf("Der", "Zug", "hat", "Verspätung"), listOf("ist", "Die"), "یکی از پرکاربردترین جملات سفر در آلمان!"),
                    SentenceBuild("یک اتاق برای دو شب رزرو کردم", listOf("Ich", "habe", "ein", "Zimmer", "reserviert"), listOf("bin", "eine"), "افعال مختوم به -ieren در Partizip II پیشوند ge- نمی‌گیرند."),
                    SentenceBuild("به برلین سفر کردیم", listOf("Wir", "sind", "nach", "Berlin", "gereist"), listOf("haben", "in"), "فعل حرکتی reisen با sein صرف می‌شود.")
                ),
                audioChoices = listOf(
                    AudioChoice("Der Zug nach Hamburg fährt von Gleis vier ab.", "قطار به مقصد هامبورگ از سکوی چهار حرکت می‌کند.", listOf("قطار هامبورگ لغو شد.", "ایستگاه ساعت چهار بسته می‌شود.", "بلیط هامبورگ تمام شده است."), "Gleis به معنی سکوی قطار است."),
                    AudioChoice("Ich habe meinen Koffer im Hotel gelassen.", "چمدانم را در هتل گذاشته‌ام.", listOf("چمدانم را در قطار گم کردم.", "هتل خیلی دور از ایستگاه است.", "اتاقم هنوز آماده نیست."), "gelassen شکل گذشته فعل lassen است."),
                    AudioChoice("Unsere Reise durch Deutschland war unvergesslich.", "سفر ما در سراسر آلمان فراموش‌نشدنی بود.", listOf("سفر ما خیلی کوتاه بود.", "هوا در آلمان بارانی بود.", "فردا به آلمان سفر می‌کنیم."), "unvergesslich = فراموش‌نشدنی.")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز آلمانی یاد گرفتم", "Ich habe gestern Deutsch gelernt", listOf("Ich habe gestern Deutsch gelernt", "Gestern habe ich Deutsch gelernt"), "Ich habe gestern...", "قالب طلایی Perfekt با اسم مفعول در انتهای جمله."),
                    WritingDrill("قطار تاخیر دارد", "Der Zug hat Verspätung", listOf("Der Zug hat Verspätung", "Der Zug hat Verspatung"), "Der Zug hat...", "Zug مذکر (Der) است.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Entschuldigung, wo ist Gleis vier?", "ببخشید، سکوی چهار کجاست؟", "ترکیب ei مانند «آی» تلفظ می‌شود: گلایس."),
                    SpeakDrill("Ich habe gestern viel Deutsch gelernt", "دیروز خیلی آلمانی یاد گرفتم", "آهنگ جمله روی فعل پایانی gelernt آرام فرود می‌آید.")
                )
            ).build(),
            GermanCefrExpansion.a2Unit2()
        )
    )

    private fun buildSectionB1(): CourseSection = CourseSection(
        id = "de_sec_b1",
        level = CourseLevel.INTERMEDIATE,
        titleFa = "بخش ۳: جملات پیرو و کار (B1)",
        subtitleFa = "حروف ربط weil / dass / obwohl و مکالمه شغلی",
        cefrStandardNameFa = "سطح متوسط (CEFR B1 • Goethe B1)",
        startPointFa = "بیان خاطرات و امور روزمره A2",
        endGoalFa = "استدلال روان با جملات مرکب (Nebensatz) در کار و زندگی",
        targetVocabFa = "۲٬۵۰۰ واژه استاندارد Goethe B1",
        examEquivalentFa = "Goethe-Zertifikat B1 / telc B1",
        canDoSkillsFa = listOf(
            "ساخت دقیق جملات پیرو (Nebensatz) که فعل را به انتهای جمله می‌برند",
            "بیان دلیل، هدف و دیدگاه در محیط کار و مصاحبه‌های آلمانی"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "de_b1_u1",
                number = 1,
                titleFa = "دلیل‌آوری، کار و جملات پیرو",
                subtitleFa = "قاعده طلایی weil، dass و obwohl",
                grammarGuideFa = "در جملات پیرو (Nebensatz) که با weil (چون)، dass (که) یا obwohl (اگرچه) شروع می‌شوند، فعل صرف‌شده حتماً به آخرین جایگاه جمله می‌رود: ...weil ich in Berlin arbeiten möchte.",
                timedTitleFa = "چالش تایمی آلمانی B1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "محیط کار آلمانی" to "شغل و همکاری",
                    "جملات پیرو (Nebensatz)" to "weil و dass",
                    "شنیداری مصاحبه" to "گفتگوی حرفه‌ای",
                    "برنامه و هدف" to "واژگان و نوشتار",
                    "کاربرد واقعی B1" to "یادآوری معکوس",
                    "استادی B1" to "تسلط کامل متوسط"
                ),
                vocabSetA = listOf(
                    "Arbeit" to "کار",
                    "Erfahrung" to "تجربه",
                    "Beruf" to "شغل / حرفه",
                    "Entscheidung" to "تصمیم"
                ),
                vocabSetB = listOf(
                    "Deshalb" to "به همین دلیل",
                    "Obwohl" to "اگرچه",
                    "Erfolg" to "موفقیت",
                    "Zukunft" to "آینده"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Ich lerne Deutsch, ___ ich in Berlin arbeiten möchte.", "آلمانی می‌خوانم چون می‌خواهم در برلین کار کنم.", "weil", listOf("und", "aber", "oder"), "بعد از weil فعل صرف‌شده (möchte) به انتهای جمله می‌رود."),
                    GrammarDrill("Ich glaube, ___ diese Idee sehr gut ist.", "معتقدم که این ایده خیلی خوب است.", "dass", listOf("weil", "als", "aber"), "dass به معنی «که» است و فعل ist را به پایان جمله می‌فرستد."),
                    GrammarDrill("___ es regnet, gehen wir spazieren.", "اگرچه باران می‌آید، به پیاده‌روی می‌رویم.", "Obwohl", listOf("Weil", "Deshalb", "Denn"), "Obwohl برای بیان تضاد به کار می‌رود."),
                    GrammarDrill("Ich habe viel geübt, ___ spreche ich jetzt besser.", "زیاد تمرین کرده‌ام، به همین دلیل الان بهتر صحبت می‌کنم.", "deshalb", listOf("weil", "dass", "obwohl"), "بعد از deshalb فعل بلافاصله در جایگاه دوم می‌آید (spreche ich).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("آلمانی می‌خوانم چون شغلم را دوست دارم", listOf("Ich", "lerne", "Deutsch,", "weil", "ich", "meinen", "Beruf", "liebe"), listOf("aber", "lieben"), "دقت کن که liebe به انتهای جمله پیرو رفته است!"),
                    SentenceBuild("معتقدم که تمرین مهم است", listOf("Ich", "glaube,", "dass", "Übung", "wichtig", "ist"), listOf("weil", "sind"), "در جمله با dass فعل ist در انتها قرار می‌گیرد."),
                    SentenceBuild("تجربه زیادی در این زمینه دارم", listOf("Ich", "habe", "viel", "Erfahrung"), listOf("bin", "wenig"), "Erfahrung اسم کلیدی در مصاحبه‌های کاری آلمان است."),
                    SentenceBuild("برای آینده‌ام برنامه دارم", listOf("Ich", "habe", "Pläne", "für", "die", "Zukunft"), listOf("gestern", "der"), "Zukunft مؤنث است (die Zukunft).")
                ),
                audioChoices = listOf(
                    AudioChoice("Obwohl die Arbeit anspruchsvoll ist, macht sie mir großen Spaß.", "اگرچه کار چالش‌برانگیز است، برایم بسیار لذت‌بخش است.", listOf("کارم را دوست ندارم.", "این کار خیلی ساده است.", "دیروز استعفا دادم."), "Spaß machen یعنی لذت‌بخش بودن."),
                    AudioChoice("Ich freue mich auf die Zusammenarbeit mit Ihrem Team.", "از همکاری با تیم شما بسیار خوشحالم.", listOf("جلسه ما لغو شده است.", "من به تنهایی کار می‌کنم.", "هفته آینده تعطیل هستیم."), "Zusammenarbeit = همکاری تیمی."),
                    AudioChoice("Es ist wichtig, klare Ziele für die Zukunft zu setzen.", "مهم است که اهداف روشنی برای آینده تعیین کنیم.", listOf("آینده قابل پیش‌بینی نیست.", "من هیچ هدفی ندارم.", "دیروز برنامه‌ام عوض شد."), "ساختار مصدر با zu (zu setzen) در سطح B1.")
                ),
                writingDrills = listOf(
                    WritingDrill("آلمانی می‌خوانم چون مهم است", "Ich lerne Deutsch, weil es wichtig ist", listOf("Ich lerne Deutsch, weil es wichtig ist", "Ich lerne Deutsch weil es wichtig ist"), "Ich lerne Deutsch, weil...", "جایگاه فعل ist در انتهای جمله با weil را فراموش نکن!"),
                    WritingDrill("فکر می‌کنم که این خوب است", "Ich glaube, dass das gut ist", listOf("Ich glaube, dass das gut ist", "Ich glaube dass das gut ist"), "Ich glaube, dass...", "کامای قبل از dass در نگارش آلمانی استاندارد است.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Ich lerne Deutsch, weil ich neue Chancen suche", "آلمانی یاد می‌گیرم چون به دنبال فرصت‌های جدید هستم", "مکث خیلی کوتاه در کاما قبل از weil طبیعی‌ترین ریتم را می‌دهد."),
                    SpeakDrill("Ich freue mich sehr auf unsere Zusammenarbeit", "از همکاری‌مان بسیار خوشحالم", "عبارتی طلایی برای پایان ایمیل و مصاحبه کاری.")
                )
            ).build(),
            GermanCefrExpansion.b1Unit2()
        )
    )

    private fun buildSectionB2(): CourseSection = CourseSection(
        id = "de_sec_b2",
        level = CourseLevel.UPPER_INTERMEDIATE,
        titleFa = "بخش ۴: وجوه التزامی و مناظره (B2)",
        subtitleFa = "Konjunktiv II، جملات مجهول و بیان مودبانه حرفه‌ای",
        cefrStandardNameFa = "سطح فرامتوسط (CEFR B2 • Goethe B2 / TestDaF)",
        startPointFa = "ساخت جملات پیرو و مکالمه مستقل B1",
        endGoalFa = "بیان دیدگاه تحلیلی، درخواست‌های حرفه‌ای و درک اخبار",
        targetVocabFa = "۴٬۰۰۰ واژه آزمون Goethe B2",
        examEquivalentFa = "Goethe-Zertifikat B2 / TestDaF 4",
        canDoSkillsFa = listOf(
            "کاربرد مسلط Konjunktiv II (hätte، wäre، würde، könnte) در مذاکره",
            "ساخت جملات مجهول (Passiv) با werden + Partizip II"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "de_b2_u1",
                number = 1,
                titleFa = "مذاکره و Konjunktiv II",
                subtitleFa = "فرضیات، توصیه‌ها و بیان محترمانه B2",
                grammarGuideFa = "برای بیان شرایط فرضی و درخواست‌های بسیار محترمانه از Konjunktiv II استفاده می‌کنیم: wäre (می‌بود)، hätte (می‌داشت)، könnte (می‌توانست) و würde + مصدر.",
                timedTitleFa = "چالش تایمی آلمانی B2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "بیان دیدگاه B2" to "استدلال و نقد",
                    "Konjunktiv II" to "hätte / wäre / würde",
                    "شنیداری جلسه" to "درخواست حرفه‌ای",
                    "جامعه و فناوری" to "واژگان تحلیلی",
                    "تمرین فعال B2" to "یادآوری معکوس",
                    "استادی B2" to "تسلط فرامتوسط"
                ),
                vocabSetA = listOf(
                    "Meinung" to "نظر / دیدگاه",
                    "Vorteil" to "مزیت",
                    "Nachteil" to "عیب / نقطه‌ضعف",
                    "Lösung" to "راه‌حل"
                ),
                vocabSetB = listOf(
                    "Forschung" to "پژوهش",
                    "Gesellschaft" to "جامعه",
                    "Verantwortung" to "مسئولیت",
                    "Entwicklung" to "توسعه / پیشرفت"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Wenn ich mehr Zeit ___, würde ich sofort kommen.", "اگر وقت بیشتری داشتم، فوراً می‌آمدم.", "hätte", listOf("habe", "hatte", "bin"), "hätte شکل Konjunktiv II فعل haben است."),
                    GrammarDrill("___ Sie mir bitte kurz helfen?", "ممکن است لطفاً لحظه‌ای به من کمک کنید؟", "Könnten", listOf("Können", "Konnten", "Kann"), "Könnten درخواست را در سطح بسیار محترمانه B2 قرار می‌دهد."),
                    GrammarDrill("An deiner Stelle ___ ich dieses Angebot annehmen.", "به جای تو بودم این پیشنهاد را قبول می‌کردم.", "würde", listOf("werde", "war", "bin"), "An deiner Stelle würde ich... ساختار طلایی توصیه در آلمانی است."),
                    GrammarDrill("Der Bericht ___ bis Freitag fertiggestellt.", "گزارش تا روز جمعه آماده خواهد شد (مجهول).", "wird", listOf("ist", "hat", "war"), "مجهول زمان حال/آینده با werden (wird) + Partizip II ساخته می‌شود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("به نظر من این راه‌حل بهتر است", listOf("Meiner", "Meinung", "nach", "ist", "diese", "Lösung", "besser"), listOf("sind", "schlecht"), "Meiner Meinung nach بهترین شروع برای بیان نظر در آزمون B2 است."),
                    SentenceBuild("اگر جای تو بودم بیشتر صبر می‌کردم", listOf("Wenn", "ich", "du", "wäre,", "würde", "ich", "warten"), listOf("bin", "war"), "wäre شکل فرضی فعل sein است."),
                    SentenceBuild("این طرح هم مزایا و هم معایبی دارد", listOf("Dieser", "Plan", "hat", "Vor-", "und", "Nachteile"), listOf("nur", "keine"), "Vor- und Nachteile ترکیبی بسیار اصیل در آلمانی است."),
                    SentenceBuild("همه ما مسئولیت مشترک داریم", listOf("Wir", "alle", "tragen", "gemeinsame", "Verantwortung"), listOf("machen", "kein"), "فعل دقیق همراه با Verantwortung فعل tragen است.")
                ),
                audioChoices = listOf(
                    AudioChoice("Meiner Meinung nach bringt digitale Bildung viele Vorteile mit sich.", "به نظر من آموزش دیجیتال مزایای زیادی به همراه دارد.", listOf("آموزش دیجیتال هیچ فایده‌ای ندارد.", "مدارس دیگر نیازی به معلم ندارند.", "فناوری خیلی گران است."), "mit sich bringen = به همراه داشتن."),
                    AudioChoice("Wäre es möglich, unseren Termin auf Donnerstag zu verschieben?", "آیا ممکن است قرارمان را به پنج‌شنبه موکول کنیم؟", listOf("قرار ما لغو شده است.", "پنج‌شنبه روز تعطیل است.", "من همین الان در جلسه هستم."), "verschieben به معنی به تعویق انداختن قرار است."),
                    AudioChoice("In der modernen Gesellschaft spielt lebenslanges Lernen eine Schlüsselrolle.", "در جامعه مدرن یادگیری مادام‌العمر نقشی کلیدی دارد.", listOf("یادگیری فقط برای دوران مدرسه است.", "جامعه نیازی به پژوهش ندارد.", "آموزش بسیار ساده شده است."), "eine Schlüsselrolle spielen = نقش کلیدی ایفا کردن.")
                ),
                writingDrills = listOf(
                    WritingDrill("به نظر من این مزیت بزرگی است", "Meiner Meinung nach ist das ein großer Vorteil", listOf("Meiner Meinung nach ist das ein großer Vorteil", "Meiner Meinung nach ist das ein grosser Vorteil"), "Meiner Meinung nach...", "دقت کن فعل ist بلافاصله بعد از Meiner Meinung nach می‌آید."),
                    WritingDrill("اگر وقت داشتم می‌آمدم", "Wenn ich Zeit hätte, würde ich kommen", listOf("Wenn ich Zeit hätte, würde ich kommen", "Wenn ich Zeit hatte wurde ich kommen"), "Wenn ich Zeit hätte...", "ترکیب کلاسیک Konjunktiv II.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Meiner Meinung nach brauchen wir eine nachhaltige Lösung", "به نظر من به یک راه‌حل پایدار نیاز داریم", "nachhaltig یکی از کلیدواژه‌های طلایی B2 و C1 است."),
                    SpeakDrill("Könnten Sie das bitte noch einmal erläutern?", "ممکن است لطفاً آن را یک بار دیگر توضیح دهید؟", "erläutern معادل رسمی‌تر erklären است.")
                )
            ).build()
        )
    )

    private fun buildSectionC1(): CourseSection = CourseSection(
        id = "de_sec_c1",
        level = CourseLevel.ADVANCED,
        titleFa = "بخش ۵: آلمانی آکادمیک و پیشرفته (C1)",
        subtitleFa = "اسمی‌سازی (Nominalisierung)، سبک علمی و اصطلاحات نیتیو",
        cefrStandardNameFa = "سطح پیشرفته (CEFR C1 • Goethe C1 / DSH)",
        startPointFa = "تسلط فرامتوسط بر مناظره و Konjunktiv II",
        endGoalFa = "نگارش و سخنرانی دانشگاهی و درک کامل متون تخصصی آلمانی",
        targetVocabFa = "۶٬۰۰۰+ واژه آکادمیک و ساختارهای رسمی",
        examEquivalentFa = "Goethe-Zertifikat C1 / DSH-2",
        canDoSkillsFa = listOf(
            "به‌کارگیری حروف اضافه مضاف‌الیهی (Genitiv) مانند trotz، aufgrund و während",
            "تبدیل عبارات به سبک فاخر اسمی (Nominalstil) در متون تخصصی"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "de_c1_u1",
                number = 1,
                titleFa = "سبک علمی، Genitiv و بلاغت C1",
                subtitleFa = "حروف اضافه Genitiv و ربط‌دهنده‌های دقیق",
                grammarGuideFa = "در سبک آکادمیک و خبری آلمانی C1، حروف اضافه Genitiv مانند trotz (با وجود)، aufgrund (به دلیل) و während (در طول) به همراه حالت مضاف‌الیه (des/der) جایگزین جملات طولانی می‌شوند.",
                timedTitleFa = "چالش تایمی آلمانی C1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان آکادمیک C1" to "متون تخصصی",
                    "حروف اضافه Genitiv" to "trotz و aufgrund",
                    "شنیداری کنفرانس" to "ارائه علمی",
                    "ترکیبات اسمی" to "Nominalstil و نوشتار",
                    "کاربرد دقیق C1" to "یادآوری فعال",
                    "استادی C1 آلمانی" to "تسلط کامل"
                ),
                vocabSetA = listOf(
                    "Trotzdem" to "با وجود این",
                    "Aufgrund" to "به دلیلِ",
                    "Zusammenhang" to "ارتباط / زمینه",
                    "Ergebnis" to "نتیجه / دستاورد"
                ),
                vocabSetB = listOf(
                    "Nachhaltigkeit" to "پایداری",
                    "Voraussetzung" to "پیش‌نیاز",
                    "Perspektive" to "چشم‌انداز",
                    "Bedeutung" to "اهمیت / معنا"
                ),
                grammarDrills = listOf(
                    GrammarDrill("___ des schlechten Wetters fand die Veranstaltung statt.", "با وجود هوای بد، رویداد برگزار شد.", "Trotz", listOf("Weil", "Obwohl", "Aber"), "Trotz حرف اضافه Genitiv است (des schlechten Wetters)."),
                    GrammarDrill("___ der neuen Studie müssen wir die Strategie anpassen.", "بر اساس پژوهش جدید باید راهبرد را اصلاح کنیم.", "Aufgrund", listOf("Denn", "Dass", "Wenn"), "Aufgrund با Genitiv (der neuen Studie) دلیل رسمی را بیان می‌کند."),
                    GrammarDrill("Diese Erkenntnis ist von großer ___ für die Wissenschaft.", "این یافته از اهمیت بالایی برای علم برخوردار است.", "Bedeutung", listOf("Meinung", "Reise", "Zug"), "von großer Bedeutung sein = از اهمیت بالایی برخوردار بودن."),
                    GrammarDrill("Je mehr man liest, ___ reicher wird der Wortschatz.", "هرچه بیشتر مطالعه کنی، دایره واژگان غنی‌تر می‌شود.", "desto", listOf("weil", "dass", "trotz"), "ساختار همبسته «je ... desto ...» از جواهرات گرامر C1 است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("با وجود چالش‌ها به نتیجه رسیدیم", listOf("Trotz", "der", "Herausforderungen", "erzielten", "wir", "Ergebnisse"), listOf("weil", "dem"), "Ergebnisse erzielen = به نتایج دست یافتن."),
                    SentenceBuild("آموزش پیش‌نیاز پیشرفت پایدار است", listOf("Bildung", "ist", "die", "Voraussetzung", "für", "Nachhaltigkeit"), listOf("aber", "kein"), "Voraussetzung یعنی پیش‌نیاز اساسی."),
                    SentenceBuild("در این زمینه باید دقیق‌تر تحلیل کنیم", listOf("In", "diesem", "Zusammenhang", "müssen", "wir", "genauer", "analysieren"), listOf("ohne", "gestern"), "In diesem Zusammenhang = در این راستا/زمینه."),
                    SentenceBuild("هرچه بیشتر تمرین کنی، روان‌تر حرف می‌زنی", listOf("Je", "mehr", "du", "übst,", "desto", "flüssiger", "sprichst", "du"), listOf("weil", "aber"), "پس از je فعل آخر می‌آید و پس از desto صفت و سپس فعل.")
                ),
                audioChoices = listOf(
                    AudioChoice("Aufgrund der aktuellen Entwicklungen gewinnen Fremdsprachen zunehmend an Bedeutung.", "به دلیل تحولات کنونی، زبان‌های خارجی پیوسته اهمیت بیشتری می‌یابند.", listOf("یادگیری زبان دیگر مهم نیست.", "تحولات اخیر باعث کاهش نیاز به زبان شده است.", "این پژوهش هنوز شروع نشده است."), "an Bedeutung gewinnen = اهمیت فزاینده یافتن."),
                    AudioChoice("Zusammenfassend lässt sich festhalten, dass Kooperation der Schlüssel zum Erfolg ist.", "در جمع‌بندی می‌توان گفت که همکاری کلید موفقیت است.", listOf("در پایان هیچ نتیجه‌ای گرفته نشد.", "همکاری باعث کند شدن کار می‌شود.", "پروژه متوقف خواهد شد."), "Zusammenfassend lässt sich festhalten = در جمع‌بندی می‌توان نتیجه گرفت."),
                    AudioChoice("Trotz intensiver Diskussionen konnte ein tragfähiger Kompromiss erzielt werden.", "با وجود بحث‌های فشرده، توافقی پایدار حاصل شد.", listOf("هیچ توافقی حاصل نشد.", "بحث‌ها بسیار کوتاه بودند.", "همه بدون گفتگو موافقت کردند."), "ساختار مجهول با فعل وجهی (konnte ... erzielt werden).")
                ),
                writingDrills = listOf(
                    WritingDrill("با وجود هوای بد آمدیم", "Trotz des schlechten Wetters kamen wir", listOf("Trotz des schlechten Wetters kamen wir", "Trotz des schlechten Wetters sind wir gekommen"), "Trotz des...", "استفاده درست از Genitiv با Trotz."),
                    WritingDrill("هرچه بیشتر بخوانیم، بیشتر می‌فهمیم", "Je mehr wir lesen, desto mehr verstehen wir", listOf("Je mehr wir lesen, desto mehr verstehen wir", "Je mehr wir lesen desto mehr verstehen wir"), "Je mehr...", "ساختار دقیق و نیتیو در سطح C1.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Zusammenfassend lässt sich sagen, dass Kontinuität entscheidend ist", "در جمع‌بندی می‌توان گفت که استمرار تعیین‌کننده است", "جمله‌ای بی‌نقص برای جمع‌بندی ارائه در دانشگاه یا آزمون C1."),
                    SpeakDrill("In diesem Zusammenhang spielt Innovation eine entscheidende Rolle", "در این زمینه نوآوری نقشی تعیین‌کننده دارد", "بیان رسمی و مطمئن در سطح پیشرفته.")
                )
            ).build()
        )
    )
}
