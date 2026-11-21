package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.LanguageCourse

/**
 * Complete CEFR Spanish Curriculum (A1 -> C2 • DELE A1..C2) for Persian learners.
 * 6 CEFR sections, 12 mastery units, 72 progressive 4-round lessons + 12 Timed Boss Challenges.
 */
object SpanishCefrCurriculum {

    private const val LANG_FA = "اسپانیایی"

    fun buildCourse(): LanguageCourse = LanguageCourse(
        id = "es",
        nameFa = LANG_FA,
        nativeName = "Español",
        flagEmoji = "🇪🇸",
        ttsLanguageTag = "es-ES",
        sections = listOf(
            buildSectionA1(),
            buildSectionA2(),
            buildSectionB1(),
            buildSectionB2(),
            buildSectionC1(),
            SpanishCefrExpansion.buildSectionC2()
        )
    )

    private fun buildSectionA1(): CourseSection = CourseSection(
        id = "es_sec_a1",
        level = CourseLevel.BASIC,
        titleFa = "بخش ۱: اسپانیایی پایه (A1)",
        subtitleFa = "سلام، معرفی خود، تفاوت Ser و Estar و کافه",
        cefrStandardNameFa = "سطح مبتدی مطلق (CEFR A1 • DELE A1)",
        startPointFa = "آشنایی از صفر با الفبا، تلفظ شفاف و عبارات روزمره",
        endGoalFa = "معرفی خود، سفارش در رستوران و مکالمه ساده روزانه",
        targetVocabFa = "۵۰۰ تا ۷۰۰ واژه کلیدی روزمره",
        examEquivalentFa = "DELE A1 / SIELE S1",
        canDoSkillsFa = listOf(
            "سلام، احوالپرسی و معرفی نام، شغل و ملیت به اسپانیایی",
            "تشخیص دقیق کاربرد افعال Ser (دائمی) و Estar (موقتی/مکان)",
            "سفارش نوشیدنی و غذا و پرسیدن قیمت در کافه و بازار"
        ),
        units = listOf(
            A1StepBuilder.buildTrueZeroUnit1(
                TrueZeroUnit1Spec(
                    unitId = "es_a1_u0",
                    languageNameFa = LANG_FA,
                    titleFa = "شروع از صفر: اولین کلمات",
                    subtitleFa = "سلام، خداحافظ، بله، خیر و ادب پایه",
                    grammarGuideFa = "در اسپانیایی هر حرف تقریباً همیشه صدای ثابت دارد و حرف h در ابتدای کلمه (Hola) تلفظ نمی‌شود. این یونیت فقط روی کلمات ضروری روزمره و احوالپرسی بدون هیچ گرامر سنگینی تمرکز دارد.",
                    timedTitleFa = "چالش تایمی اسپانیایی A1 • یونیت ۱",
                    hello = TrueZeroTerm("Hola", "سلام", "حرف h در اسپانیایی بی‌صداست و «اولا» تلفظ می‌شود.", listOf("hola")),
                    bye = TrueZeroTerm("Adiós", "خداحافظ", "تلفظ: آدیوس (تاکید روی بخش آخر).", listOf("adios")),
                    yes = TrueZeroTerm("Sí", "بله", "تلفظ: سی (علامت تشدید روی í آن را از si یعنی «اگر» متمایز می‌کند).", listOf("si")),
                    no = TrueZeroTerm("No", "خیر / نه", "تلفظ: نو (دقیقاً کوتاه و شفاف).", listOf("no")),
                    please = TrueZeroTerm("Por favor", "لطفاً", "تلفظ: پور فاوور — کلید ادب در اسپانیایی.", listOf("por favor")),
                    thankYou = TrueZeroTerm("Gracias", "ممنون", "تلفظ: گراسیاس.", listOf("gracias")),
                    sorry = TrueZeroTerm("Lo siento", "متأسفم", "برای عذرخواهی صمیمی و محترمانه به کار می‌رود.", listOf("lo siento")),
                    excuseMe = TrueZeroTerm("Perdón", "ببخشید", "برای جلب توجه یا عذرخواهی کوتاه در خیابان.", listOf("perdon")),
                    yesPleaseTokens = listOf("Sí,", "por", "favor"),
                    yesPleaseFa = "بله، لطفاً",
                    yesPleaseTipFa = "ترکیب مستقیم دو واژه‌ای که همین الان یاد گرفتی!",
                    noThankYouTokens = listOf("No,", "gracias"),
                    noThankYouFa = "نه، ممنون",
                    noThankYouTipFa = "مؤدبانه‌ترین راه رد کردن پیشنهاد در اسپانیایی.",
                    goodMorning = TrueZeroTerm("Buenos días", "صبح بخیر", "تلفظ: بوئنوس دیاس — از صبح تا ظهر استفاده می‌شود.", listOf("buenos dias")),
                    goodEvening = TrueZeroTerm("Buenas tardes", "عصر بخیر", "از بعدازظهر تا غروب به کار می‌رود.", listOf("buenas tardes")),
                    goodNight = TrueZeroTerm("Buenas noches", "شب بخیر", "هنگام شب یا خداحافظی شبانه.", listOf("buenas noches")),
                    welcome = TrueZeroTerm("Bienvenido", "خوش آمدید", "تلفظ: بیِن‌وِنیدو (برای خانم‌ها: Bienvenida).", listOf("bienvenido")),
                    howAreYou = TrueZeroTerm("¿Cómo estás?", "حالت چطور است؟", "تلفظ: کومو اِستاس؟ (در اسپانیایی علامت سوال وارونه در ابتدا هم می‌آید).", listOf("como estas")),
                    imFine = TrueZeroTerm("Estoy bien", "من خوبم", "تلفظ: اِستوی بیِن — پاسخ استاندارد به حالت چطور است؟", listOf("estoy bien")),
                    andYou = TrueZeroTerm("¿Y tú?", "و تو؟", "تلفظ: ای تو؟ برای برگرداندن سوال به طرف مقابل.", listOf("y tu")),
                    fineThanksTokens = listOf("Estoy", "bien,", "gracias"),
                    fineThanksFa = "خوبم، ممنون",
                    fineThanksTipFa = "پاسخ طبیعی و کامل به «¿Cómo estás?».",
                    blankSentenceL5 = "Hola, ¿cómo ___?",
                    blankTranslationL5Fa = "سلام، حالت چطور است؟",
                    blankCorrectL5 = "estás",
                    blankDistractorsL5 = listOf("gracias", "adiós", "noches"),
                    blankTipL5Fa = "برای پرسیدن حال طرف مقابل از ¿Cómo estás? استفاده می‌کنیم.",
                    comboTokensL5 = listOf("Hola,", "¿cómo", "estás?"),
                    comboFaL5 = "سلام، حالت چطور است؟",
                    comboTipL5Fa = "اولین مکالمه کوتاه واقعی به زبان اسپانیایی!",
                    blankSentenceL6 = "Estoy bien, ___.",
                    blankTranslationL6Fa = "من خوبم، ممنون.",
                    blankCorrectL6 = "gracias",
                    blankDistractorsL6 = listOf("adiós", "perdón", "no"),
                    blankTipL6Fa = "بعد از Estoy bien معمولاً با gracias تشکر می‌کنیم.",
                    finalSpeakTarget = "Buenos días, estoy bien, gracias",
                    finalSpeakMeaningFa = "صبح بخیر، من خوبم، ممنون",
                    finalSpeakTipFa = "آفرین! تمام کلمات این جمله را گام‌به‌گام در یونیت ۱ یاد گرفتی."
                )
            ),
            CefrUnitBlueprint(
                id = "es_a1_u1",
                number = 2,
                titleFa = "معرفی خود و فعل Ser",
                subtitleFa = "نام، ملیت، دوستان و صرف فعل بودن",
                grammarGuideFa = "برای ملیت، شغل و هویت دائمی از فعل ser (yo soy، tú eres، él/ella es) استفاده می‌کنیم. برای معرفی نام «Me llamo ...» رایج‌ترین ساختار است.",
                timedTitleFa = "چالش تایمی اسپانیایی A1 • یونیت ۲",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "سلام و ادب" to "Hola و تشکر",
                    "فعل بودن (Ser)" to "معرفی نام و ملیت",
                    "شنیداری دیدار اول" to "مکالمه کوتاه",
                    "خانواده و دوستان" to "واژگان پایه و نوشتار",
                    "یادآوری فعال" to "فارسی به اسپانیایی",
                    "استادی یونیت ۲" to "تسلط کامل آشنایی"
                ),
                vocabSetA = listOf(
                    "Hola" to "سلام",
                    "Gracias" to "ممنون",
                    "Por favor" to "لطفاً",
                    "Adiós" to "خداحافظ"
                ),
                vocabSetB = listOf(
                    "Amigo" to "دوست",
                    "Familia" to "خانواده",
                    "Nombre" to "نام",
                    "Estudiante" to "دانشجو"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Yo ___ de Irán.", "من اهل ایران هستم.", "soy", listOf("eres", "es", "somos"), "با ضمیر Yo (من) فعل ser به صورت soy صرف می‌شود."),
                    GrammarDrill("Ella ___ estudiante.", "او دانشجو است.", "es", listOf("soy", "eres", "son"), "برای سوم شخص مفرد (él/ella) از es استفاده می‌کنیم."),
                    GrammarDrill("¿Cómo te ___?", "اسم تو چیست؟", "llamas", listOf("llamo", "llama", "llaman"), "برای پرسیدن نام از «¿Cómo te llamas?» استفاده می‌شود."),
                    GrammarDrill("Nosotros ___ amigos.", "ما دوست هستیم.", "somos", listOf("soy", "es", "están"), "صرف فعل ser برای Nosotros (ما) برابر با somos است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("من اهل ایران هستم", listOf("Yo", "soy", "de", "Irán"), listOf("estoy", "en", "eres"), "برای بیان اصالت از soy de استفاده می‌کنیم."),
                    SentenceBuild("اسم من سارا است", listOf("Me", "llamo", "Sara"), listOf("soy", "tu", "es"), "Me llamo رایج‌ترین روش معرفی نام در اسپانیایی است."),
                    SentenceBuild("صبح بخیر دوست من", listOf("Buenos", "días", "mi", "amigo"), listOf("noches", "agua"), "Buenos días برای صبح بخیر به کار می‌رود."),
                    SentenceBuild("خیلی ممنون از شما", listOf("Muchas", "gracias", "a", "usted"), listOf("por", "adiós"), "Muchas gracias یعنی بسیار سپاسگزارم.")
                ),
                audioChoices = listOf(
                    AudioChoice("¡Buenos días! ¿Cómo estás?", "صبح بخیر! حالت چطور است؟", listOf("شب بخیر! کجا می‌روی؟", "خداحافظ دوست من!", "قیمت این چقدر است؟"), "علامت تعجب و سوال وارونه در ابتدای جملات اسپانیایی می‌آید."),
                    AudioChoice("Mucho gusto en conocerte.", "از آشنایی با تو خوشبختم.", listOf("اسم من علی است.", "من گرسنه هستم.", "فردا می‌بینمت."), "Mucho gusto عبارتی گرم برای دیدار اول است."),
                    AudioChoice("Mi familia vive en Teherán.", "خانواده من در تهران زندگی می‌کنند.", listOf("دوست من در مادرید کار می‌کند.", "من قهوه دوست دارم.", "این کتاب من است."), "فعل vivir به معنی زندگی کردن است.")
                ),
                writingDrills = listOf(
                    WritingDrill("سلام، خیلی ممنون", "Hola, muchas gracias", listOf("Hola, muchas gracias", "Hola muchas gracias"), "Hola, muchas...", "برای تشکر صمیمی از muchas gracias استفاده می‌کنیم."),
                    WritingDrill("من دانشجو هستم", "Yo soy estudiante", listOf("Yo soy estudiante", "Soy estudiante"), "Yo soy...", "در اسپانیایی قبل از شغل/نقش مفرد معمولاً حرف تعریف نمی‌آوریم.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Hola, mucho gusto", "سلام، خوشبختم", "حرف h در Hola تلفظ نمی‌شود: اولا، موچو گوستو."),
                    SpeakDrill("Me llamo Ali y soy de Irán", "اسم من علی است و اهل ایران هستم", "حرف ll مانند «ی» نرم تلفظ می‌شود: مِ یامو.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "es_a1_u2",
                number = 3,
                titleFa = "کافه، خوراکی و فعل Estar",
                subtitleFa = "سفارش در کافه، موقعیت مکانی و اعداد",
                grammarGuideFa = "برخلاف ser که برای ویژگی‌های دائمی است، فعل estar برای موقعیت مکانی (El café está aquí) و احساسات موقتی (Estoy feliz) به کار می‌رود.",
                timedTitleFa = "چالش تایمی اسپانیایی A1 • یونیت ۳",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "نوشیدنی و غذا" to "کافه و رستوران",
                    "تفاوت Ser و Estar" to "مکان و حالت",
                    "سفارش شنیداری" to "گفتگو با گارسون",
                    "خرید و قیمت" to "واژگان و نوشتار",
                    "کاربرد واقعی" to "ترجمه معکوس",
                    "استادی یونیت ۳" to "تسلط بر کافه و مکان"
                ),
                vocabSetA = listOf(
                    "Café" to "قهوه",
                    "Agua" to "آب",
                    "Pan" to "نان",
                    "Leche" to "شیر"
                ),
                vocabSetB = listOf(
                    "Cuenta" to "صورت‌حساب",
                    "Mesa" to "میز",
                    "Cerca" to "نزدیک",
                    "Rico" to "خوشمزه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("El hotel ___ cerca de la plaza.", "هتل نزدیک میدان است.", "está", listOf("es", "soy", "son"), "برای مکان همیشه از فعل estar (está) استفاده می‌کنیم."),
                    GrammarDrill("Yo ___ muy feliz hoy.", "من امروز خیلی خوشحالم.", "estoy", listOf("soy", "eres", "está"), "حالت روحی موقتی با estar بیان می‌شود: estoy feliz."),
                    GrammarDrill("¿Cuánto ___ este café?", "قیمت این قهوه چقدر است؟", "cuesta", listOf("cuestan", "es", "está"), "برای پرسیدن قیمت یک چیز مفرد از ¿Cuánto cuesta? استفاده می‌کنیم."),
                    GrammarDrill("Quisiera ___ agua fría, por favor.", "لطفاً کمی آب سرد می‌خواهم.", "un", listOf("una", "los", "las"), "برای سفارش مودبانه از Quisiera استفاده می‌شود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("یک قهوه با شیر لطفاً", listOf("Un", "café", "con", "leche", "por", "favor"), listOf("sin", "agua"), "con به معنی «با» و sin به معنی «بدون» است."),
                    SentenceBuild("صورت‌حساب لطفاً", listOf("La", "cuenta", "por", "favor"), listOf("El", "mesa"), "اسم cuenta مؤنث است و حرف تعریف la می‌گیرد."),
                    SentenceBuild("این نان خیلی خوشمزه است", listOf("Este", "pan", "está", "muy", "rico"), listOf("es", "agua"), "برای مزه غذا در لحظه خوردن از está rico استفاده می‌کنیم."),
                    SentenceBuild("میز نزدیک پنجره است", listOf("La", "mesa", "está", "cerca"), listOf("soy", "café"), "مکان اشیا همیشه با está بیان می‌شود.")
                ),
                audioChoices = listOf(
                    AudioChoice("¿Dónde está la estación de metro?", "ایستگاه مترو کجاست؟", listOf("ساعت چند است؟", "این میز خالی است؟", "من چای می‌خواهم."), "¿Dónde está? کلیدی‌ترین سوال برای آدرس پرسیدن است."),
                    AudioChoice("Un té con azúcar, por favor.", "لطفاً یک چای با شکر.", listOf("یک قهوه بدون شیر لطفاً.", "صورت‌حساب لطفاً.", "آب گرم می‌خواهم."), "azúcar به معنی شکر است."),
                    AudioChoice("La comida está deliciosa hoy.", "غذا امروز بی‌نهایت خوشمزه است.", listOf("رستوران امروز بسته است.", "قیمت غذا خیلی بالاست.", "من گرسنه نیستم."), "deliciosa شکل مؤنث صفت برای comida است.")
                ),
                writingDrills = listOf(
                    WritingDrill("یک آب لطفاً", "Un agua por favor", listOf("Un agua por favor", "Un agua, por favor", "Agua por favor"), "Un agua...", "عبارتی کوتاه و ضروری در هر سفر."),
                    WritingDrill("قیمتش چقدر است؟", "¿Cuánto cuesta?", listOf("¿Cuánto cuesta?", "Cuanto cuesta?", "Cuanto cuesta"), "Cuánto...", "برای خرید در مغازه‌ها بسیار کاربردی است.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Un café con leche, por favor", "لطفاً یک قهوه با شیر", "صدای e در leche کاملاً شفاف تلفظ می‌شود."),
                    SpeakDrill("La cuenta, por favor", "صورت‌حساب لطفاً", "در اسپانیایی حروف صدادار همیشه صدای ثابت دارند.")
                )
            ).build(),
            SpanishCefrExpansion.a1Unit4()
        )
    )

    private fun buildSectionA2(): CourseSection = CourseSection(
        id = "es_sec_a2",
        level = CourseLevel.ELEMENTARY,
        titleFa = "بخش ۲: سفر و گذشته ساده (A2)",
        subtitleFa = "فرودگاه، رزرو هتل و زمان گذشته Pretérito",
        cefrStandardNameFa = "سطح مقدماتی (CEFR A2 • DELE A2)",
        startPointFa = "ساخت جملات روزمره حال ساده",
        endGoalFa = "بیان خاطرات سفر، خرید بلیط و رزرو هتل",
        targetVocabFa = "۱٬۲۰۰ واژه کاربردی سفر و زندگی",
        examEquivalentFa = "DELE A2",
        canDoSkillsFa = listOf(
            "روایت کارهای انجام‌شده در دیروز با Pretérito Indefinido",
            "مدیریت مکالمات فرودگاه، قطار و هتل در کشورهای اسپانیایی‌زبان"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "es_a2_u1",
                number = 1,
                titleFa = "سفر به بارسلونا و گذشته ساده",
                subtitleFa = "فعل‌های گذشته -ar / -er / -ir و واژگان سفر",
                grammarGuideFa = "در گذشته ساده اسپانیایی (Pretérito Indefinido)، افعال باقاعده مختوم به -ar برای من با -é تمام می‌شوند (مثل hablé، viajé) و افعال -er/-ir با -í (مثل comí).",
                timedTitleFa = "چالش تایمی اسپانیایی A2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان سفر و فرودگاه" to "بلیط و چمدان",
                    "گذشته Pretérito" to "صرف افعال گذشته",
                    "مکالمه در هتل" to "شنیداری و گفتار",
                    "گشت‌وگذار در شهر" to "واژگان تکمیلی",
                    "کاربرد واقعی سفر" to "یادآوری معکوس",
                    "استادی A2" to "تسلط کامل سفر"
                ),
                vocabSetA = listOf(
                    "Viaje" to "سفر",
                    "Billete" to "بلیط",
                    "Maleta" to "چمدان",
                    "Pasaporte" to "پاسپورت"
                ),
                vocabSetB = listOf(
                    "Reserva" to "رزرو",
                    "Playa" to "ساحل",
                    "Ayer" to "دیروز",
                    "Museo" to "موزه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Ayer ___ español con mis amigos.", "دیروز با دوستانم اسپانیایی صحبت کردم.", "hablé", listOf("hablo", "hablar", "hablas"), "آکسان روی é نشانه اول شخص گذشته ساده است."),
                    GrammarDrill("El año pasado ___ a Barcelona.", "پارسال به بارسلونا سفر کردم.", "viajé", listOf("viajo", "viajas", "viajar"), "گذشته viajar برای yo برابر با viajé است."),
                    GrammarDrill("Nosotros ___ paella en el restaurante.", "ما در رستوران پائیا خوردیم.", "comimos", listOf("comemos", "como", "comió"), "گذشته comer برای nosotros برابر با comimos است."),
                    GrammarDrill("¿Dónde ___ mi pasaporte?", "پاسپورت من کجاست؟", "está", listOf("es", "fui", "están"), "برای مکان اشیا همیشه از estar استفاده می‌شود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("دیروز از یک موزه بازدید کردم", listOf("Ayer", "visité", "un", "museo"), listOf("visito", "una"), "visité گذشته فعل visitar برای من است."),
                    SentenceBuild("من برای دو شب رزرو دارم", listOf("Tengo", "una", "reserva", "para", "dos", "noches"), listOf("soy", "días"), "فعل tener به معنی داشتن است."),
                    SentenceBuild("ساحل خیلی زیبا بود", listOf("La", "playa", "fue", "muy", "bonita"), listOf("es", "cerca"), "fue گذشته فعل ser است."),
                    SentenceBuild("چمدان من سنگین است", listOf("Mi", "maleta", "es", "pesada"), listOf("tus", "pasaporte"), "maleta مؤنث است پس صفت pesada می‌گیرد.")
                ),
                audioChoices = listOf(
                    AudioChoice("Mi vuelo sale a las ocho de la mañana.", "پرواز من ساعت هشت صبح حرکت می‌کند.", listOf("پرواز من لغو شده است.", "چمدان من گم شده است.", "هتل نزدیک فرودگاه است."), "vuelo یعنی پرواز و salir یعنی حرکت کردن."),
                    AudioChoice("Anoche llegamos tarde al hotel.", "دیشب دیر به هتل رسیدیم.", listOf("امشب به ساحل می‌رویم.", "دیروز بلیط خریدیم.", "صبح زود بیدار شدیم."), "Anoche به معنی دیشب است."),
                    AudioChoice("¿A qué hora abre el museo?", "موزه ساعت چند باز می‌شود؟", listOf("بلیط موزه چقدر است؟", "موزه کجا قرار دارد؟", "موزه امروز بسته است؟"), "¿A qué hora...? برای پرسیدن ساعت دقیق رویدادهاست.")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز اسپانیایی صحبت کردم", "Ayer hablé español", listOf("Ayer hablé español", "Ayer hable espanol"), "Ayer hablé...", "فعل hablar در گذشته برای من: hablé."),
                    WritingDrill("من یک رزرو دارم", "Tengo una reserva", listOf("Tengo una reserva", "Yo tengo una reserva"), "Tengo una...", "در مکالمات پذیرش هتل بسیار کلیدی است.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Tengo una reserva para dos noches", "برای دو شب رزرو دارم", "تاکید روی بخش ser در reserva است."),
                    SpeakDrill("Ayer visité un museo increíble", "دیروز از یک موزه شگفت‌انگیز دیدن کردم", "تلفظ واضح حروف صدادار اسپانیایی را حفظ کن.")
                )
            ).build(),
            SpanishCefrExpansion.a2Unit2()
        )
    )

    private fun buildSectionB1(): CourseSection = CourseSection(
        id = "es_sec_b1",
        level = CourseLevel.INTERMEDIATE,
        titleFa = "بخش ۳: مکالمه مستقل و آینده (B1)",
        subtitleFa = "کار، برنامه‌ریزی آینده و گذشته استمراری Imperfecto",
        cefrStandardNameFa = "سطح متوسط (CEFR B1 • DELE B1)",
        startPointFa = "مکالمه روزمره و سفر",
        endGoalFa = "بیان برنامه‌ها، عادت‌های گذشته و دیدگاه شخصی",
        targetVocabFa = "۲٬۵۰۰ واژه کاربردی کار و جامعه",
        examEquivalentFa = "DELE B1",
        canDoSkillsFa = listOf(
            "مقایسه گذشته ساده (Pretérito) و گذشته عادتی (Imperfecto)",
            "توضیح برنامه‌های شغلی و اهداف آینده با Futuro Simple"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "es_b1_u1",
                number = 1,
                titleFa = "کار، هدف‌ها و برنامه‌های آینده",
                subtitleFa = "زمان آینده ساده و بیان تجربه شغلی",
                grammarGuideFa = "در آینده ساده اسپانیایی (Futuro Simple)، پسوندهای -é، -ás، -á، -emos، -án مستقیماً به مصدر کامل فعل اضافه می‌شوند (مثل estudiaré = مطالعه خواهم کرد).",
                timedTitleFa = "چالش تایمی اسپانیایی B1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان کار و پروژه" to "محیط حرفه‌ای",
                    "زمان آینده ساده" to "برنامه‌ریزی",
                    "مصاحبه و جلسه" to "شنیداری کاری",
                    "توسعه مهارت‌ها" to "واژگان و نوشتار",
                    "مکالمه مستقل" to "یادآوری فعال",
                    "استادی B1" to "تسلط کامل متوسط"
                ),
                vocabSetA = listOf(
                    "Trabajo" to "کار",
                    "Proyecto" to "پروژه",
                    "Reunión" to "جلسه",
                    "Experiencia" to "تجربه"
                ),
                vocabSetB = listOf(
                    "Futuro" to "آینده",
                    "Objetivo" to "هدف",
                    "Equipo" to "تیم",
                    "Éxito" to "موفقیت"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Mañana ___ el proyecto con el equipo.", "فردا پروژه را با تیم تمام خواهم کرد.", "terminaré", listOf("terminé", "termino", "terminar"), "مصدر terminar + é = terminaré (آینده برای من)."),
                    GrammarDrill("Cuando era niño, ___ fútbol cada día.", "وقتی بچه بودم هر روز فوتبال بازی می‌کردم.", "jugaba", listOf("jugué", "juego", "jugaré"), "برای عادت‌های تکرارشونده گذشته از Imperfecto (jugaba) استفاده می‌کنیم."),
                    GrammarDrill("Creo que el nuevo plan ___ muy útil.", "فکر می‌کنم برنامه جدید خیلی مفید خواهد بود.", "será", listOf("fue", "era", "soy"), "آینده فعل ser برای سوم شخص برابر با será است."),
                    GrammarDrill("Necesitamos ___ una decisión hoy.", "باید امروز یک تصمیم بگیریم.", "tomar", listOf("tomo", "tomé", "tomando"), "در اسپانیایی «تصمیم گرفتن» برابر با tomar una decisión است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("سال آینده به اسپانیا سفر خواهم کرد", listOf("El", "próximo", "año", "viajaré", "a", "España"), listOf("viajé", "en"), "viajaré زمان آینده ساده است."),
                    SentenceBuild("تیم ما خیلی خوب کار می‌کند", listOf("Nuestro", "equipo", "trabaja", "muy", "bien"), listOf("mal", "trabajé"), "equipo مفرد است پس فعل trabaja می‌آید."),
                    SentenceBuild("تجربه زیادی در این کار دارم", listOf("Tengo", "mucha", "experiencia", "en", "este", "trabajo"), listOf("mucho", "proyecto"), "experiencia مؤنث است بنابراین mucha می‌گیرد."),
                    SentenceBuild("جلسه ساعت ده شروع می‌شود", listOf("La", "reunión", "empieza", "a", "las", "diez"), listOf("termina", "el"), "برای ساعت جمع از a las استفاده می‌کنیم.")
                ),
                audioChoices = listOf(
                    AudioChoice("Estoy buscando nuevas oportunidades profesionales.", "به دنبال فرصت‌های شغلی جدید هستم.", listOf("دیروز کارم را تمام کردم.", "تیم ما تعطیل است.", "این جلسه خیلی کوتاه بود."), "estar + gerundio برای کار در حال انجام است."),
                    AudioChoice("Si estudias todos los días, mejorarás rápido.", "اگر هر روز مطالعه کنی، سریع پیشرفت خواهی کرد.", listOf("دیروز خیلی مطالعه کردم.", "اسپانیایی زبان سختی نیست.", "من وقت مطالعه ندارم."), "mejorar یعنی پیشرفت کردن و بهتر شدن."),
                    AudioChoice("Trabajar en equipo nos ayuda a lograr el éxito.", "کار تیمی به ما کمک می‌کند به موفقیت برسیم.", listOf("کار انفرادی همیشه سریع‌تر است.", "جلسه فردا لغو شد.", "این پروژه هزینه زیادی دارد."), "lograr یعنی دست یافتن به هدف.")
                ),
                writingDrills = listOf(
                    WritingDrill("فردا پروژه را تمام خواهم کرد", "Mañana terminaré el proyecto", listOf("Mañana terminaré el proyecto", "Manana terminare el proyecto"), "Mañana terminaré...", "ساختار تمیز آینده ساده."),
                    WritingDrill("ما در یک تیم کار می‌کنیم", "Trabajamos en un equipo", listOf("Trabajamos en un equipo", "Nosotros trabajamos en un equipo"), "Trabajamos en...", "شناسه -amos نشان‌دهنده فاعل «ما» است.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Tengo mucha experiencia trabajando en equipo", "تجربه زیادی در کار تیمی دارم", "جمله‌ای طلایی برای مصاحبه‌های شغلی اسپانیایی."),
                    SpeakDrill("El próximo año hablaré español con fluidez", "سال آینده روان اسپانیایی صحبت خواهم کرد", "con fluidez یعنی با روانی و تسلط.")
                )
            ).build(),
            SpanishCefrExpansion.b1Unit2()
        )
    )

    private fun buildSectionB2(): CourseSection = CourseSection(
        id = "es_sec_b2",
        level = CourseLevel.UPPER_INTERMEDIATE,
        titleFa = "بخش ۴: وجه التزامی و مناظره (B2)",
        subtitleFa = "Subjuntivo، بیان آرزو، تردید و استدلال روان",
        cefrStandardNameFa = "سطح فرامتوسط (CEFR B2 • DELE B2)",
        startPointFa = "مکالمه روان در موضوعات روزمره و کاری",
        endGoalFa = "استفاده طبیعی از Subjuntivo و بیان دیدگاه‌های تحلیلی",
        targetVocabFa = "۴٬۰۰۰ واژه تحلیلی و ربط‌دهنده‌ها",
        examEquivalentFa = "DELE B2",
        canDoSkillsFa = listOf(
            "کاربرد دقیق وجه التزامی (Subjuntivo) پس از Espero que و Es importante que",
            "استفاده از ربط‌دهنده‌های رسمی مانند Sin embargo و Aunque"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "es_b2_u1",
                number = 1,
                titleFa = "آرزو، توصیه و Subjuntivo",
                subtitleFa = "ساختارهای پیشرفته بیان نظر و تردید",
                grammarGuideFa = "وقتی درباره آرزو، توصیه یا تردید نسبت به فرد دیگری صحبت می‌کنیم (مثل Espero que...، Recomiendo que...)، فعل دوم در وجه Subjuntivo صرف می‌شود (tener → tengas، ser → sea).",
                timedTitleFa = "چالش تایمی اسپانیایی B2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "ربط‌دهنده‌های B2" to "استدلال و تحلیل",
                    "وجه Subjuntivo" to "امید و توصیه",
                    "شنیداری گفتگو" to "نقد و دیدگاه",
                    "فرهنگ و جامعه" to "واژگان پیشرفته",
                    "بیان دقیق" to "یادآوری فعال",
                    "استادی B2" to "تسلط فرامتوسط"
                ),
                vocabSetA = listOf(
                    "Sin embargo" to "با این حال",
                    "Aunque" to "اگرچه",
                    "Opinión" to "دیدگاه",
                    "Ventaja" to "مزیت"
                ),
                vocabSetB = listOf(
                    "Desarrollo" to "توسعه",
                    "Sociedad" to "جامعه",
                    "Desafío" to "چالش",
                    "Solución" to "راه‌حل"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Espero que ___ un excelente día.", "امیدوارم روز فوق‌العاده‌ای داشته باشی.", "tengas", listOf("tienes", "tendrás", "tuviste"), "پس از Espero que فعل tener در Subjuntivo می‌شود tengas."),
                    GrammarDrill("Es fundamental que todos ___ en el debate.", "حیاتی است که همه در گفتگو شرکت کنند.", "participen", listOf("participan", "participaron", "participar"), "فعل -ar در Subjuntivo مصوت e می‌گیرد: participen."),
                    GrammarDrill("No creo que eso ___ la mejor solución.", "فکر نمی‌کنم این بهترین راه‌حل باشد.", "sea", listOf("es", "fue", "será"), "با جملات منفی «No creo que» از Subjuntivo (sea) استفاده می‌کنیم."),
                    GrammarDrill("___ llueva mañana, iremos al concierto.", "اگرچه ممکن است فردا باران ببارد، به کنسرت می‌رویم.", "Aunque", listOf("Porque", "Pero", "Cuando"), "Aunque برای بیان تضاد و شرط احتمالی به کار می‌رود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("امیدوارم به زودی دوباره هم را ببینیم", listOf("Espero", "que", "nos", "veamos", "pronto"), listOf("vemos", "ayer"), "veamos شکل التزامی فعل ver برای ما است."),
                    SentenceBuild("به نظر من این یک مزیت بزرگ است", listOf("En", "mi", "opinión", "es", "una", "gran", "ventaja"), listOf("desafío", "un"), "En mi opinión کلید شروع دیدگاه شخصی است."),
                    SentenceBuild("با این حال، باید راه‌حلی پیدا کنیم", listOf("Sin", "embargo", "debemos", "encontrar", "una", "solución"), listOf("porque", "problema"), "Sin embargo معادل رسمی However است."),
                    SentenceBuild("مهم است که هر روز تمرین کنی", listOf("Es", "importante", "que", "practiques", "cada", "día"), listOf("practicas", "nunca"), "پس از Es importante que فعل در Subjuntivo می‌آید.")
                ),
                audioChoices = listOf(
                    AudioChoice("Dudo que puedan terminar el informe antes del viernes.", "شک دارم بتوانند گزارش را قبل از جمعه تمام کنند.", listOf("مطمئنم گزارش امروز آماده است.", "گزارش جمعه گذشته ارسال شد.", "من گزارش را خودم می‌نویسم."), "Dudar que (شک داشتن) همواره Subjuntivo می‌طلبد."),
                    AudioChoice("La tecnología ofrece grandes ventajas, sin embargo plantea nuevos desafíos.", "فناوری مزایای بزرگی دارد، با این حال چالش‌های جدیدی ایجاد می‌کند.", listOf("فناوری هیچ چالشی ندارد.", "ما به فناوری نیازی نداریم.", "چالش‌ها از دیروز حل شده‌اند."), "plantear un desafío یعنی چالشی مطرح کردن."),
                    AudioChoice("Te recomiendo que leas artículos en español todos los días.", "توصیه می‌کنم هر روز مقاله به اسپانیایی بخوانی.", listOf("من هر روز روزنامه نمی‌خوانم.", "خواندن مقاله خیلی سخت است.", "مقاله را دیروز خواندم."), "Recomendar que نیز وجه التزامی (leas) می‌گیرد.")
                ),
                writingDrills = listOf(
                    WritingDrill("امیدوارم روز خوبی داشته باشی", "Espero que tengas un buen día", listOf("Espero que tengas un buen día", "Espero que tengas un buen dia"), "Espero que tengas...", "از کاربردی‌ترین جملات Subjuntivo در زندگی روزمره."),
                    WritingDrill("به نظر من این راه‌حل بهتر است", "En mi opinión esta solución es mejor", listOf("En mi opinión esta solución es mejor", "En mi opinion esta solucion es mejor"), "En mi opinión...", "بیان شفاف و حرفه‌ای نظر شخصی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Espero que tengas mucho éxito en tu nuevo proyecto", "امیدوارم در پروژه جدیدت بسیار موفق باشی", "تلفظ روان Subjuntivo نشانه تسلط واقعی B2 است."),
                    SpeakDrill("Sin embargo, debemos analizar todas las perspectivas", "با این حال باید همه دیدگاه‌ها را تحلیل کنیم", "سبک رسمی مناسب ارائه و مصاحبه.")
                )
            ).build()
        )
    )

    private fun buildSectionC1(): CourseSection = CourseSection(
        id = "es_sec_c1",
        level = CourseLevel.ADVANCED,
        titleFa = "بخش ۵: تسلط پیشرفته و بلاغت (C1)",
        subtitleFa = "شرطی‌های مرکب، اصطلاحات اصیل و نگارش دانشگاهی",
        cefrStandardNameFa = "سطح پیشرفته (CEFR C1 • DELE C1)",
        startPointFa = "تسلط فرامتوسط بر Subjuntivo و گفتگو",
        endGoalFa = "بیان ظریف، مذاکره حرفه‌ای و درک کامل متون ادبی و خبری",
        targetVocabFa = "۶٬۰۰۰+ واژه پیشرفته و اصطلاحات نیتیو",
        examEquivalentFa = "DELE C1",
        canDoSkillsFa = listOf(
            "به‌کارگیری Imperfecto de Subjuntivo در شرطی‌های فرضی",
            "استفاده دقیق از اصطلاحات بومی و ساختارهای رسمی C1"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "es_c1_u1",
                number = 1,
                titleFa = "استدلال فرضی و بلاغت C1",
                subtitleFa = "Si + Imperfecto de Subjuntivo و اصطلاحات اصیل",
                grammarGuideFa = "در شرطی‌های فرضی پیشرفته از ساختار «Si + Imperfecto de Subjuntivo, Condicional» استفاده می‌کنیم؛ مانند: Si tuviera más tiempo, aprendería otro idioma.",
                timedTitleFa = "چالش تایمی اسپانیایی C1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان آکادمیک" to "سخنرانی و نقد",
                    "شرطی‌های فرضی" to "Imperfecto de Subjuntivo",
                    "شنیداری تحلیلی" to "مذاکره پیشرفته",
                    "اصطلاحات بومی" to "ظرافت‌های گفتار",
                    "تولید متن C1" to "یادآوری معکوس",
                    "استادی C1 اسپانیایی" to "تسلط کامل"
                ),
                vocabSetA = listOf(
                    "No obstante" to "با وجود این",
                    "Imprescindible" to "ضروری و حیاتی",
                    "Perspectiva" to "چشم‌انداز",
                    "Matiz" to "ظرافت معنایی"
                ),
                vocabSetB = listOf(
                    "Sostenible" to "پایدار",
                    "Consenso" to "اجماع",
                    "Estrategia" to "راهبرد",
                    "Relevante" to "مرتبط و مهم"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Si ___ más tiempo, estudiaría literatura hispana.", "اگر وقت بیشتری داشتم، ادبیات اسپانیایی می‌خواندم.", "tuviera", listOf("tengo", "tendré", "tenga"), "در بخش شرطی غیرواقعی همیشه از Imperfecto de Subjuntivo (tuviera) استفاده می‌شود."),
                    GrammarDrill("Es imprescindible ___ un consenso duradero.", "دستیابی به یک اجماع پایدار حیاتی است.", "alcanzar", listOf("alcanza", "alcanzó", "alcanzando"), "بعد از صفت بدون que مصدر فعل می‌آید."),
                    GrammarDrill("___ los obstáculos, el equipo cumplió su estrategia.", "با وجود موانع، تیم راهبرد خود را اجرا کرد.", "A pesar de", listOf("Porque", "Mientras", "Según"), "A pesar de یعنی «با وجودِ / علی‌رغمِ»."),
                    GrammarDrill("Si hubiéramos salido antes, no ___ perdido el tren.", "اگر زودتر حرکت کرده بودیم، قطار را از دست نمی‌دادیم.", "habríamos", listOf("hemos", "había", "hayamos"), "شرطی نوع سوم با Condicional Compuesto (habríamos + participio).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اگر جای تو بودم پیشنهاد را می‌پذیرفتم", listOf("Si", "yo", "fuera", "tú", "aceptaría", "la", "oferta"), listOf("soy", "acepto"), "Si yo fuera tú اصطلاحی کلاسیک و دقیق در C1 است."),
                    SentenceBuild("با وجود این، استدلال او قانع‌کننده است", listOf("No", "obstante", "su", "argumento", "es", "convincente"), listOf("porque", "fácil"), "No obstante معادل بسیار ادبی و رسمی Sin embargo است."),
                    SentenceBuild("برای رشد پایدار به راهبرد نیاز داریم", listOf("Necesitamos", "una", "estrategia", "para", "un", "crecimiento", "sostenible"), listOf("rápido", "ayer"), "crecimiento sostenible = رشد پایدار."),
                    SentenceBuild("هر زبان ظرافت‌های فرهنگی خود را دارد", listOf("Cada", "idioma", "tiene", "sus", "propios", "matices"), listOf("problema", "poco"), "matices جمع matiz به معنی ظرافت‌های معنایی است.")
                ),
                audioChoices = listOf(
                    AudioChoice("Cabe destacar que la educación transforma la sociedad.", "شایان ذکر است که آموزش جامعه را دگرگون می‌کند.", listOf("آموزش تأثیری بر جامعه ندارد.", "جامعه نیازی به تغییر ندارد.", "این موضوع اهمیت خاصی ندارد."), "Cabe destacar que از درخشان‌ترین ساختارهای رسمی C1 است."),
                    AudioChoice("Alcanzar un consenso requiere escuchar cada perspectiva con respeto.", "رسیدن به اجماع نیازمند شنیدن هر دیدگاه با احترام است.", listOf("اجماع بدون گفتگو به دست می‌آید.", "هیچ‌کس نظر دیگران را نشنید.", "گفتگو بی‌نتیجه پایان یافت."), "requerir به معنی مستلزم بودن است."),
                    AudioChoice("Si hubiera sabido la noticia antes, te habría llamado enseguida.", "اگر خبر را زودتر می‌دانستم، فوراً با تو تماس می‌گرفتم.", listOf("خبر را دیروز به تو گفتم.", "فردا با تو تماس می‌گیرم.", "هنوز خبر جدیدی نرسیده است."), "ساختار دقیق شرطی نوع سوم در اسپانیایی.")
                ),
                writingDrills = listOf(
                    WritingDrill("اگر وقت بیشتری داشتم بیشتر می‌خواندم", "Si tuviera más tiempo leería más", listOf("Si tuviera más tiempo leería más", "Si tuviera mas tiempo leeria mas", "Si tuviera más tiempo, leería más"), "Si tuviera más...", "ترکیب دقیق Imperfecto de Subjuntivo و Condicional."),
                    WritingDrill("با وجود این، به اجماع رسیدیم", "No obstante llegamos a un consenso", listOf("No obstante llegamos a un consenso", "No obstante, llegamos a un consenso"), "No obstante...", "نگارش فاخر و دقیق در سطح C1.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Cabe destacar que aprender idiomas amplía nuestra perspectiva", "شایان ذکر است یادگیری زبان‌ها چشم‌انداز ما را گسترده‌تر می‌کند", "ساختاری بی‌نقص برای سخنرانی و آزمون DELE C1."),
                    SpeakDrill("A pesar de los desafíos, logramos una solución sostenible", "علی‌رغم چالش‌ها به راه‌حلی پایدار دست یافتیم", "روانی و تلفظ مطمئن در سطح پیشرفته.")
                )
            ).build()
        )
    )
}
