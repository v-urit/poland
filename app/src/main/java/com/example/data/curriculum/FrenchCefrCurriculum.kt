package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.LanguageCourse

/**
 * Complete CEFR French Curriculum (A1 -> C2 • DELF/DALF A1..C2) for Persian learners.
 * 6 CEFR sections, 12 mastery units, 72 progressive 4-round lessons + 12 Timed Boss Challenges.
 */
object FrenchCefrCurriculum {

    private const val LANG_FA = "فرانسوی"

    fun buildCourse(): LanguageCourse = LanguageCourse(
        id = "fr",
        nameFa = LANG_FA,
        nativeName = "Français",
        flagEmoji = "🇫🇷",
        ttsLanguageTag = "fr-FR",
        sections = listOf(
            buildSectionA1(),
            buildSectionA2(),
            buildSectionB1(),
            buildSectionB2(),
            buildSectionC1(),
            FrenchCefrExpansion.buildSectionC2()
        )
    )

    private fun buildSectionA1(): CourseSection = CourseSection(
        id = "fr_sec_a1",
        level = CourseLevel.BASIC,
        titleFa = "بخش ۱: فرانسوی پایه (A1 • DELF A1)",
        subtitleFa = "شروع از صفر، سلام، معرفی خود و کافه‌های پاریس",
        cefrStandardNameFa = "سطح مبتدی مطلق (CEFR A1 • DELF A1)",
        startPointFa = "شروع از صفر با تلفظ شیرین فرانسوی، حروف بی‌صدای پایانی و ادب پایه",
        endGoalFa = "معرفی خود، احوالپرسی، سفارش در کافه و تشخیص حروف تعریف le/la",
        targetVocabFa = "۶۰۰ واژه ضروری DELF A1",
        examEquivalentFa = "DELF A1 / TCF A1",
        canDoSkillsFa = listOf(
            "سلام، تشکر و احوالپرسی با رعایت ادب فرانسوی (Bonjour / Merci / S'il vous plaît)",
            "معرفی نام، ملیت و شغل با افعال s'appeler و être",
            "سفارش مؤدبانه نوشیدنی و غذا در کافه‌ها و نانوایی‌های فرانسه با Je voudrais"
        ),
        units = listOf(
            A1StepBuilder.buildTrueZeroUnit1(
                TrueZeroUnit1Spec(
                    unitId = "fr_a1_u0",
                    languageNameFa = LANG_FA,
                    titleFa = "شروع از صفر: اولین کلمات",
                    subtitleFa = "Bonjour، Au revoir، Oui، Non و ادب پایه",
                    grammarGuideFa = "در فرانسوی بسیاری از حروف هم‌خوان در انتهای کلمات (مثل s و t) تلفظ نمی‌شوند. در این یونیت اول فقط کلمات کلیدی برخورد اول و احوالپرسی روزمره را بدون هیچ گرامر سنگینی می‌آموزی.",
                    timedTitleFa = "چالش تایمی فرانسوی A1 • یونیت ۱",
                    hello = TrueZeroTerm("Bonjour", "سلام / روز بخیر", "تلفظ: بُنژور — گفتن Bonjour هنگام ورود به هر مغازه نشانه ادب است.", listOf("bonjour")),
                    bye = TrueZeroTerm("Au revoir", "خداحافظ", "تلفظ: اُ قووُار — خداحافظی استاندارد در فرانسوی.", listOf("au revoir")),
                    yes = TrueZeroTerm("Oui", "بله", "تلفظ: وی (کوتاه و شفاف).", listOf("oui")),
                    no = TrueZeroTerm("Non", "خیر / نه", "تلفظ: نُن (با صدای تودماغی نرم).", listOf("non")),
                    please = TrueZeroTerm("S'il vous plaît", "لطفاً", "تلفظ: سیل وو پله — کلید ادب در تمام مکالمات فرانسوی.", listOf("s'il vous plait", "sil vous plait")),
                    thankYou = TrueZeroTerm("Merci", "ممنون", "تلفظ: مِرسی — دقیقاً هم‌ریشه با «مرسی» در فارسی!", listOf("merci")),
                    sorry = TrueZeroTerm("Désolé", "متأسفم", "تلفظ: دِزوله (برای خانم‌ها: Désolée).", listOf("desole", "desolee")),
                    excuseMe = TrueZeroTerm("Excusez-moi", "ببخشید", "تلفظ: اِکسکوزه موا — برای جلب توجه یا عذرخواهی مؤدبانه.", listOf("excusez-moi", "excusez moi")),
                    yesPleaseTokens = listOf("Oui,", "s'il", "vous", "plaît"),
                    yesPleaseFa = "بله، لطفاً",
                    yesPleaseTipFa = "پاسخ بسیار مؤدبانه در کافه یا هنگام تعارف.",
                    noThankYouTokens = listOf("Non,", "merci"),
                    noThankYouFa = "نه، ممنون",
                    noThankYouTipFa = "مؤدبانه‌ترین راه رد کردن پیشنهاد در فرانسوی.",
                    goodMorning = TrueZeroTerm("Bon matin", "صبح بخیر", "در فرانسه اغلب Bonjour می‌گویند و در کبک Bon matin هم رایج است.", listOf("bon matin")),
                    goodEvening = TrueZeroTerm("Bonsoir", "عصر بخیر", "تلفظ: بُنسوار — از حدود ساعت ۶ عصر به بعد.", listOf("bonsoir")),
                    goodNight = TrueZeroTerm("Bonne nuit", "شب بخیر", "تلفظ: بُن نویی — هنگام رفتن به خواب.", listOf("bonne nuit")),
                    welcome = TrueZeroTerm("Bienvenue", "خوش آمدید", "تلفظ: بیِن‌وُنو.", listOf("bienvenue")),
                    howAreYou = TrueZeroTerm("Comment ça va ?", "حالت چطور است؟", "تلفظ: کُمان سا وا؟ — رایج‌ترین احوالپرسی روزمره.", listOf("comment ca va")),
                    imFine = TrueZeroTerm("Ça va bien", "من خوبم", "تلفظ: سا وا بیَن.", listOf("ca va bien")),
                    andYou = TrueZeroTerm("Et vous ?", "و شما؟", "حالت محترمانه برای برگرداندن سوال به طرف مقابل.", listOf("et vous", "et toi")),
                    fineThanksTokens = listOf("Ça", "va", "bien,", "merci"),
                    fineThanksFa = "خوبم، ممنون",
                    fineThanksTipFa = "پاسخ طبیعی و کامل به Comment ça va ?.",
                    blankSentenceL5 = "Bonjour, comment ___ va ?",
                    blankTranslationL5Fa = "سلام، حالت چطور است؟",
                    blankCorrectL5 = "ça",
                    blankDistractorsL5 = listOf("merci", "non", "nuit"),
                    blankTipL5Fa = "عبارت ثابت احوالپرسی: Comment ça va ?.",
                    comboTokensL5 = listOf("Bonjour,", "comment", "ça", "va ?"),
                    comboFaL5 = "سلام، حالت چطور است؟",
                    comboTipL5Fa = "اولین مکالمه کوتاه واقعی به زبان فرانسوی!",
                    blankSentenceL6 = "Ça va bien, ___ !",
                    blankTranslationL6Fa = "من خوبم، ممنون!",
                    blankCorrectL6 = "merci",
                    blankDistractorsL6 = listOf("non", "bonsoir", "désolé"),
                    blankTipL6Fa = "پاسخ گرم و کلاسیک در برخورد روزمره.",
                    finalSpeakTarget = "Bonjour, ça va bien, merci",
                    finalSpeakMeaningFa = "سلام، من خوبم، ممنون",
                    finalSpeakTipFa = "آفرین! تمام کلمات این جمله را گام‌به‌گام در یونیت ۱ یاد گرفتی."
                )
            ),
            CefrUnitBlueprint(
                id = "fr_a1_u1",
                number = 2,
                titleFa = "معرفی خود و فعل être",
                subtitleFa = "نام، ملیت، دوستان و صرف فعل بودن",
                grammarGuideFa = "فعل être (بودن) مهم‌ترین فعل فرانسوی است: Je suis (من هستم)، Tu es (تو هستی)، Il/Elle est (او هست). برای معرفی نام از فعل انعکاسی «Je m'appelle...» استفاده می‌کنیم.",
                timedTitleFa = "چالش تایمی فرانسوی A1 • یونیت ۲",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "دوستان و خانواده" to "واژگان پایه آشنایی",
                    "فعل بودن (être)" to "Je suis / Tu es / Il est",
                    "شنیداری دیدار اول" to "گفتگو در پاریس",
                    "ملیت و شغل" to "واژگان و نوشتار",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی یونیت ۲" to "تسلط کامل آشنایی"
                ),
                vocabSetA = listOf(
                    "Ami" to "دوست",
                    "Famille" to "خانواده",
                    "Nom" to "نام",
                    "Étudiant" to "دانشجو"
                ),
                vocabSetB = listOf(
                    "Pays" to "کشور",
                    "Ville" to "شهر",
                    "Langue" to "زبان",
                    "Enchanté" to "خوشبختم"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Je ___ étudiant.", "من دانشجو هستم.", "suis", listOf("es", "est", "sommes"), "صرف فعل être با Je به صورت Je suis است."),
                    GrammarDrill("Je ___ Mina.", "اسم من مینا است.", "m'appelle", listOf("suis", "t'appelles", "ai"), "برای معرفی نام از «Je m'appelle» استفاده می‌کنیم."),
                    GrammarDrill("Elle ___ mon amie.", "او دوست من است.", "est", listOf("suis", "es", "sont"), "برای سوم شخص مفرد (il/elle) فعل être می‌شود est."),
                    GrammarDrill("Nous ___ d'Iran.", "ما اهل ایران هستیم.", "sommes", listOf("suis", "êtes", "sont"), "صرف فعل être برای Nous (ما) برابر با sommes است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اسم من سارا است", listOf("Je", "m'appelle", "Sara"), listOf("suis", "tu", "es"), "تلفظ: ژو مَپِل سارا."),
                    SentenceBuild("من دانشجو هستم", listOf("Je", "suis", "étudiant"), listOf("ai", "est"), "قبل از شغل یا نقش مفرد در فرانسوی حرف تعریف نمی‌آید."),
                    SentenceBuild("من در تهران زندگی می‌کنم", listOf("J'habite", "à", "Téhéran"), listOf("suis", "de"), "قبل از نام شهرها از حرف اضافه à استفاده می‌کنیم."),
                    SentenceBuild("خیلی خوشبختم دوست من", listOf("Enchanté,", "mon", "ami"), listOf("merci", "ville"), "mon ami یعنی دوست من.")
                ),
                audioChoices = listOf(
                    AudioChoice("Bonjour, je m'appelle Ali et je suis d'Iran.", "سلام، اسم من علی است و اهل ایران هستم.", listOf("خداحافظ، فردا می‌بینمت.", "من در پاریس کار می‌کنم.", "قیمت این چقدر است؟"), "جمله کامل و طبیعی برای معرفی خود در DELF A1."),
                    AudioChoice("Enchanté de faire votre connaissance.", "از آشنایی با شما بسیار خوشبختم.", listOf("حالتان چطور است؟", "اهل کجا هستید؟", "من کمی فرانسوی بلدم."), "عبارتی بسیار شیک و محترمانه در دیدار اول."),
                    AudioChoice("J'apprends le français chaque jour.", "من هر روز فرانسوی یاد می‌گیرم.", listOf("من امروز کار دارم.", "این کتاب خیلی زیباست.", "خانواده‌ام در تهران‌اند."), "chaque jour یعنی هر روز.")
                ),
                writingDrills = listOf(
                    WritingDrill("من دانشجو هستم", "Je suis étudiant", listOf("Je suis étudiant", "Je suis etudiant", "Je suis étudiante"), "Je suis...", "صرف Je suis بسیار پرکاربرد است."),
                    WritingDrill("اسم من رضا است", "Je m'appelle Reza", listOf("Je m'appelle Reza", "Je mappelle Reza"), "Je m'appelle...", "حرف e در انتهای m'appelle تلفظ نمی‌شود.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Bonjour, je m'appelle Ali", "سلام، اسم من علی است", "تلفظ نرم و پیوسته: بُنژور، ژو مَپِل آلی."),
                    SpeakDrill("Je suis étudiant et j'habite à Téhéran", "من دانشجو هستم و در تهران زندگی می‌کنم", "حرف h در habite بی‌صداست و با Je ادغام می‌شود: J'habite.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "fr_a1_u2",
                number = 3,
                titleFa = "کافه، نانوایی و Je voudrais",
                subtitleFa = "سفارش مودبانه، حروف تعریف un/une و قیمت",
                grammarGuideFa = "در فرانسوی اسم‌ها مذکر (le / un) یا مؤنث (la / une) هستند. برای سفارش در کافه و نانوایی به جای «می‌خواهم» مستقیم، همیشه از شکل مؤدبانه «Je voudrais...» استفاده می‌کنند.",
                timedTitleFa = "چالش تایمی فرانسوی A1 • یونیت ۳",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "نوشیدنی و نانوایی" to "قهوه، کروسان و آب",
                    "سفارش مودبانه" to "Je voudrais و un/une",
                    "شنیداری در کافه" to "گفتگو با گارسون",
                    "حساب و قیمت" to "واژگان و نوشتار",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی یونیت ۳" to "تسلط کامل کافه"
                ),
                vocabSetA = listOf(
                    "Café" to "قهوه",
                    "Eau" to "آب",
                    "Pain" to "نان",
                    "Croissant" to "کروسان"
                ),
                vocabSetB = listOf(
                    "Addition" to "صورت‌حساب",
                    "Thé" to "چای",
                    "Délicieux" to "خوشمزه",
                    "Combien" to "چقدر / چند؟"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Je ___ un croissant, s'il vous plaît.", "لطفاً یک کروسان می‌خواهم.", "voudrais", listOf("suis", "vais", "parle"), "Je voudrais مؤدبانه‌ترین شکل سفارش در فرانسوی است."),
                    GrammarDrill("___ addition, s'il vous plaît.", "صورت‌حساب لطفاً.", "L'", listOf("Le", "La", "Un"), "قبل از اسم‌هایی که با حرف صدادار شروع می‌شوند، le/la به L' تبدیل می‌شود."),
                    GrammarDrill("C'est ___ ce café ?", "قیمت این قهوه چقدر است؟", "combien", listOf("où", "qui", "quand"), "C'est combien ? کوتاه‌ترین راه پرسیدن قیمت در فرانسه است."),
                    GrammarDrill("Ce pain est très ___.", "این نان خیلی خوشمزه است.", "délicieux", listOf("eau", "combien", "merci"), "très به معنی «خیلی» است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("لطفاً یک قهوه می‌خواهم", listOf("Je", "voudrais", "un", "café"), listOf("une", "suis"), "café مذکر است بنابراین un café می‌گوییم."),
                    SentenceBuild("صورت‌حساب لطفاً", listOf("L'addition,", "s'il", "vous", "plaît"), listOf("Le", "merci"), "در تمام رستوران‌های فرانسه بسیار کاربردی است."),
                    SentenceBuild("این کروسان خیلی خوشمزه است", listOf("Ce", "croissant", "est", "délicieux"), listOf("eau", "voudrais"), "تلفظ: سو کُرواسان اِ دِلیسیو."),
                    SentenceBuild("یک چای با شیر لطفاً", listOf("Un", "thé", "au", "lait"), listOf("sans", "pain"), "au lait یعنی با شیر.")
                ),
                audioChoices = listOf(
                    AudioChoice("Je voudrais un café et un croissant, s'il vous plaît.", "لطفاً یک قهوه و یک کروسان می‌خواهم.", listOf("صورت‌حساب لطفاً.", "این میز خالی است؟", "کافه ساعت چند بسته می‌شود؟"), "جمله کلاسیک صبحانه در پاریس!"),
                    AudioChoice("Excusez-moi, c'est combien cette baguette ?", "ببخشید، قیمت این نان باگت چقدر است؟", listOf("آیا نان تازه دارید؟", "نانوایی کجاست؟", "خیلی خوشمزه بود."), "cette برای اسم مؤنث baguette به کار می‌رود."),
                    AudioChoice("C'était délicieux, merci beaucoup !", "بسیار خوشمزه بود، خیلی ممنونم!", listOf("غذا خیلی سرد بود.", "من گرسنه نیستم.", "لطفاً آب بیاورید."), "C'était = بود (در گذشته).")
                ),
                writingDrills = listOf(
                    WritingDrill("یک قهوه لطفاً", "Un café, s'il vous plaît", listOf("Un café, s'il vous plaît", "Un cafe sil vous plait", "Un café s'il vous plaît"), "Un café...", "عبارت طلایی کافه‌های فرانسه."),
                    WritingDrill("صورت‌حساب لطفاً", "L'addition, s'il vous plaît", listOf("L'addition, s'il vous plaît", "L'addition s'il vous plait", "Laddition sil vous plait"), "L'addition...", "برای درخواست فاکتور در پایان غذا.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Un café, s'il vous plaît", "لطفاً یک قهوه", "تلفظ روان: اَن کافه، سیل وو پله."),
                    SpeakDrill("C'est délicieux, merci beaucoup", "خیلی خوشمزه است، بسیار ممنون", "حرف p در beaucoup تلفظ نمی‌شود: بوکو.")
                )
            ).build(),
            FrenchCefrExpansion.a1Unit4()
        )
    )

    private fun buildSectionA2(): CourseSection = CourseSection(
        id = "fr_sec_a2",
        level = CourseLevel.ELEMENTARY,
        titleFa = "بخش ۲: سفر و گذشته Passé Composé (A2)",
        subtitleFa = "فرودگاه، قطار، هتل و بیان خاطرات گذشته",
        cefrStandardNameFa = "سطح مقدماتی (CEFR A2 • DELF A2)",
        startPointFa = "مکالمه ساده روزمره و سفارش در کافه (A1)",
        endGoalFa = "سفر مستقل در فرانسه و روایت دقیق رویدادهای گذشته با Passé Composé",
        targetVocabFa = "۱٬۲۰۰ واژه کاربردی DELF A2",
        examEquivalentFa = "DELF A2",
        canDoSkillsFa = listOf(
            "ساخت گذشته نقلی Passé Composé با افعال کمکی avoir و être",
            "مدیریت سفر با قطار TGV، فرودگاه و رزرو اتاق در هتل"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "fr_a2_u1",
                number = 1,
                titleFa = "سفر و زمان گذشته Passé Composé",
                subtitleFa = "فرودگاه، بلیط و خاطرات دیروز",
                grammarGuideFa = "گذشته نقلی در فرانسوی با فعل کمکی avoir (برای اکثر افعال مثل J'ai visité) یا être (برای افعال حرکتی مثل Je suis allé) + اسم مفعول ساخته می‌شود.",
                timedTitleFa = "چالش تایمی فرانسوی A2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "فرودگاه و قطار" to "واژگان سفر",
                    "گذشته Passé Composé" to "avoir و être",
                    "شنیداری در سفر" to "ایستگاه و هتل",
                    "رزرو اتاق" to "واژگان و نوشتار",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی A2" to "تسلط کامل سفر"
                ),
                vocabSetA = listOf(
                    "Billet" to "بلیط",
                    "Gare" to "ایستگاه قطار",
                    "Passeport" to "گذرنامه",
                    "Valise" to "چمدان"
                ),
                vocabSetB = listOf(
                    "Hôtel" to "هتل",
                    "Chambre" to "اتاق",
                    "Hier" to "دیروز",
                    "Musée" to "موزه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("J'___ visité le musée du Louvre.", "از موزه لوور بازدید کردم.", "ai", listOf("suis", "as", "est"), "فعل visiter با فعل کمکی avoir (J'ai) صرف می‌شود."),
                    GrammarDrill("Hier, je ___ allé à Lyon en train.", "دیروز با قطار به لیون رفتم.", "suis", listOf("ai", "es", "a"), "فعل حرکتی aller در گذشته با کمکی être (je suis allé) می‌آید."),
                    GrammarDrill("Nous avons ___ une chambre calme.", "یک اتاق آرام رزرو کردیم.", "réservé", listOf("réserver", "réservons", "réserve"), "اسم مفعول افعال باقاعده -er به -é ختم می‌شود."),
                    GrammarDrill("Le train ___ à huit heures.", "قطار ساعت هشت حرکت می‌کند.", "part", listOf("pars", "partons", "partent"), "فعل partir (حرکت کردن) برای سوم شخص مفرد می‌شود part.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("دیروز از موزه بازدید کردم", listOf("Hier,", "j'ai", "visité", "le", "musée"), listOf("suis", "demain"), "Passé Composé با avoir + visité."),
                    SentenceBuild("ایستگاه قطار کجاست؟", listOf("Où", "est", "la", "gare ?"), listOf("Qui", "le"), "Où est ... کلیدی‌ترین پرسش مکان‌یابی در سفر است."),
                    SentenceBuild("من یک اتاق رزرو کرده‌ام", listOf("J'ai", "réservé", "une", "chambre"), listOf("un", "suis"), "chambre مؤنث است بنابراین une chambre می‌گیرد."),
                    SentenceBuild("بلیط و گذرنامه‌ام اینجاست", listOf("Voici", "mon", "billet", "et", "mon", "passeport"), listOf("ma", "gare"), "Voici یعنی «بفرمایید / اینجاست».")
                ),
                audioChoices = listOf(
                    AudioChoice("Excusez-moi, à quelle heure part le train pour Paris ?", "ببخشید، قطار پاریس ساعت چند حرکت می‌کند؟", listOf("قیمت بلیط چقدر است؟", "چمدانم گم شده است.", "هتل خیلی نزدیک است."), "à quelle heure = چه ساعتی."),
                    AudioChoice("Hier soir, nous avons dîné dans un petit restaurant.", "دیشب در یک رستوران کوچک شام خوردیم.", listOf("فردا صبح به فرودگاه می‌رویم.", "غذا خیلی گران بود.", "اتاق ما طبقه سوم است."), "nous avons dîné = شام خوردیم."),
                    AudioChoice("J'ai une réservation au nom de Sara.", "یک رزرو به نام سارا دارم.", listOf("می‌خواهم رزرو را لغو کنم.", "صبحانه ساعت چند است؟", "کلید اتاق کجاست؟"), "au nom de = به نامِ.")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز از موزه بازدید کردم", "Hier, j'ai visité le musée", listOf("Hier, j'ai visité le musée", "Hier jai visite le musee", "J'ai visité le musée hier"), "Hier, j'ai...", "Passé Composé در مکالمه روزمره بسیار کلیدی است."),
                    WritingDrill("ایستگاه قطار کجاست؟", "Où est la gare ?", listOf("Où est la gare ?", "Ou est la gare?", "Ou est la gare"), "Où est...", "سوالی کوتاه و حیاتی در سفر.")
                ),
                speakDrills = listOf(
                    SpeakDrill("J'ai réservé une chambre pour deux nuits", "یک اتاق برای دو شب رزرو کرده‌ام", "تلفظ: ژِ قِزِقوه اون شامبر پور دو نویی."),
                    SpeakDrill("Hier, j'ai visité le musée du Louvre", "دیروز از موزه لوور بازدید کردم", "تلفظ روان J'ai visité با تاکید ملایم روی بخش پایانی.")
                )
            ).build(),
            FrenchCefrExpansion.a2Unit2()
        )
    )

    private fun buildSectionB1(): CourseSection = CourseSection(
        id = "fr_sec_b1",
        level = CourseLevel.INTERMEDIATE,
        titleFa = "بخش ۳: کار، آینده و ارتباطات (B1 • DELF B1)",
        subtitleFa = "زمان آینده Futur Simple، کار تیمی و ربط‌دهنده‌ها",
        cefrStandardNameFa = "سطح متوسط مستقل (CEFR B1 • DELF B1)",
        startPointFa = "توانایی مدیریت سفر و بیان گذشته",
        endGoalFa = "گفتگوی مستقل در محیط کار، برنامه‌ریزی آینده و توضیح دلیل‌ها",
        targetVocabFa = "۲٬۲۰۰ واژه کاربردی DELF B1",
        examEquivalentFa = "DELF B1 / TCF B1",
        canDoSkillsFa = listOf(
            "بیان برنامه‌های آینده با Futur Simple و Futur Proche",
            "استدلال و پیوند جملات با parce que، donc و cependant"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "fr_b1_u1",
                number = 1,
                titleFa = "محیط کار و زمان آینده (Futur)",
                subtitleFa = "پروژه‌ها، جلسات و برنامه‌ریزی حرفه‌ای",
                grammarGuideFa = "در فرانسوی برای آینده نزدیک از aller + مصدر (Je vais finir) و برای آینده رسمی‌تر از Futur Simple (Je finirai / Nous présenterons) استفاده می‌کنیم.",
                timedTitleFa = "چالش تایمی فرانسوی B1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان محیط کار" to "جلسه و پروژه",
                    "آینده و ربط‌دهنده‌ها" to "Futur Simple و parce que",
                    "شنیداری جلسه کاری" to "گفتگوی تیمی",
                    "برنامه‌ریزی و اهداف" to "واژگان و نوشتار",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی B1" to "تسلط کامل مکالمه کاری"
                ),
                vocabSetA = listOf(
                    "Réunion" to "جلسه",
                    "Projet" to "پروژه",
                    "Équipe" to "تیم",
                    "Collègue" to "همکار"
                ),
                vocabSetB = listOf(
                    "Expérience" to "تجربه",
                    "Objectif" to "هدف",
                    "Décision" to "تصمیم",
                    "Responsabilité" to "مسئولیت"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Demain, nous ___ le nouveau projet.", "فردا پروژه جدید را ارائه خواهیم داد.", "présenterons", listOf("présentons", "présenté", "présenter"), "در Futur Simple با nous شناسه -ons به مصدر اضافه می‌شود."),
                    GrammarDrill("Je travaille tard ___ le délai est court.", "دیر وقت کار می‌کنم زیرا مهلت کوتاه است.", "parce que", listOf("mais", "donc", "ou"), "parce que برای بیان علت (زیرا) به کار می‌رود."),
                    GrammarDrill("Si tu ___, nous réussirons ensemble.", "اگر کمک کنی، با هم موفق خواهیم شد.", "aides", listOf("aideras", "aidé", "aider"), "در جمله شرطی نوع ۱ بعد از Si زمان حال ساده و در جواب شرط آینده می‌آید."),
                    GrammarDrill("Elle va ___ son rapport ce soir.", "او امشب گزارشش را تمام خواهد کرد.", "terminer", listOf("terminé", "termine", "terminons"), "در Futur Proche بعد از فعل aller، فعل اصلی به صورت مصدر می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("فردا یک جلسه مهم داریم", listOf("Demain,", "nous", "aurons", "une", "réunion", "importante"), listOf("hier", "un"), "aurons آینده فعل avoir برای nous است."),
                    SentenceBuild("تیم ما به هدفش خواهد رسید", listOf("Notre", "équipe", "atteindra", "son", "objectif"), listOf("hier", "projet"), "atteindre به معنی دست یافتن به هدف است."),
                    SentenceBuild("زیرا این تصمیم ضروری است", listOf("Parce", "que", "cette", "décision", "est", "essentielle"), listOf("ce", "donc"), "décision مؤنث است و صفت essentielle می‌گیرد."),
                    SentenceBuild("تجربه زیادی در این زمینه دارم", listOf("J'ai", "beaucoup", "d'expérience", "dans", "ce", "domaine"), listOf("suis", "peu"), "بعد از beaucoup همیشه de/d' بدون حرف تعریف می‌آید.")
                ),
                audioChoices = listOf(
                    AudioChoice("Nous présenterons les résultats du projet lundi matin.", "دوشنبه صبح نتایج پروژه را ارائه خواهیم کرد.", listOf("جلسه دیروز لغو شد.", "پروژه هنوز شروع نشده است.", "من امروز مرخصی هستم."), "lundi matin = دوشنبه صبح."),
                    AudioChoice("Grâce à l'effort de toute l'équipe, nous avons réussi.", "به لطف تلاش کل تیم، موفق شدیم.", listOf("تیم ما به همکار جدید نیاز دارد.", "این کار خیلی سخت بود.", "تصمیم نهایی هنوز گرفته نشده است."), "Grâce à برای بیان دلیل مثبت (به لطفِ) استفاده می‌شود."),
                    AudioChoice("Je vais envoyer le rapport avant midi.", "گزارش را پیش از ظهر ارسال خواهم کرد.", listOf("گزارش را دیروز خواندم.", "ظهر جلسه داریم.", "ایمیل شما نرسیده است."), "avant midi = پیش از ظهر.")
                ),
                writingDrills = listOf(
                    WritingDrill("فردا جلسه مهمی داریم", "Demain, nous avons une réunion importante", listOf("Demain, nous avons une réunion importante", "Demain nous aurons une reunion importante", "Demain, nous aurons une réunion importante"), "Demain, nous...", "کاربردی در برنامه‌ریزی روزانه."),
                    WritingDrill("زیرا این پروژه مهم است", "Parce que ce projet est important", listOf("Parce que ce projet est important"), "Parce que...", "ساختار شفاف برای بیان دلیل.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Demain, nous présenterons notre nouveau projet", "فردا پروژه جدیدمان را ارائه خواهیم داد", "تلفظ نرم بخش پایانی -ons به صورت تودماغی."),
                    SpeakDrill("Grâce à notre équipe, nous avons atteint l'objectif", "به لطف تیم‌مان به هدف رسیدیم", "تلفظ واضح پیوند صوتی (Liaison) در nous_avons.")
                )
            ).build(),
            FrenchCefrExpansion.b1Unit2()
        )
    )

    private fun buildSectionB2(): CourseSection = CourseSection(
        id = "fr_sec_b2",
        level = CourseLevel.UPPER_INTERMEDIATE,
        titleFa = "بخش ۴: استدلال و Subjonctif (B2 • DELF B2)",
        subtitleFa = "بیان دیدگاه، وجه التزامی Subjonctif و بحث اجتماعی",
        cefrStandardNameFa = "سطح فرامتوسط (CEFR B2 • DELF B2)",
        startPointFa = "مکالمه روان در موضوعات روزمره و کاری (B1)",
        endGoalFa = "دفاع مستدل از دیدگاه، استفاده دقیق از Subjonctif و Conditionnel",
        targetVocabFa = "۳٬۵۰۰ تا ۴٬۰۰۰ واژه سطح DELF B2",
        examEquivalentFa = "DELF B2 / TCF B2",
        canDoSkillsFa = listOf(
            "کاربرد طبیعی وجه التزامی Subjonctif پس از Il faut que و Bien que",
            "بیان فرضیه‌ها و نقد مودبانه با Conditionnel Présent"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "fr_b2_u1",
                number = 1,
                titleFa = "بیان دیدگاه و وجه Subjonctif",
                subtitleFa = "ساختارهای Il faut que، Bien que و نقد مستدل",
                grammarGuideFa = "پس از عبارات الزام، احساس یا تردید مانند «Il faut que» (لازم است که) و «Bien que» (اگرچه)، فعل در وجه Subjonctif صرف می‌شود: que nous agissions، qu'il soit، qu'elle fasse.",
                timedTitleFa = "چالش تایمی فرانسوی B2",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان استدلال" to "دیدگاه و محیط زیست",
                    "وجه Subjonctif" to "Il faut que / Bien que",
                    "شنیداری مناظره" to "بحث‌های اجتماعی",
                    "پیشنهاد و شرطی" to "Conditionnel و نوشتار",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی B2" to "تسلط بر مناظره فرانسوی"
                ),
                vocabSetA = listOf(
                    "Débat" to "مناظره / بحث",
                    "Point de vue" to "دیدگاه",
                    "Environnement" to "محیط زیست",
                    "Solution" to "راه‌حل"
                ),
                vocabSetB = listOf(
                    "Durable" to "پایدار",
                    "Conséquence" to "پیامد",
                    "Convaincre" to "متقاعد کردن",
                    "Nuance" to "ظرافت معنایی"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Il faut que nous ___ une solution durable.", "لازم است که ما راه‌حلی پایدار بیابیم.", "trouvions", listOf("trouvons", "trouver", "trouverons"), "بعد از Il faut que فعل به وجه Subjonctif می‌رود: trouvions."),
                    GrammarDrill("Bien qu'il ___ tard, il continue à travailler.", "اگرچه دیر وقت است، او به کارش ادامه می‌دهد.", "soit", listOf("est", "était", "sera"), "حرف ربط Bien que همیشه وجه Subjonctif (soit) می‌طلبد."),
                    GrammarDrill("À mon avis, cette mesure ___ très efficace.", "به نظر من، این اقدام می‌تواند بسیار مؤثر باشد.", "serait", listOf("est", "soit", "fût"), "Conditionnel (serait) برای بیان نظر با احتیاط و ظرافت به کار می‌رود."),
                    GrammarDrill("Je doute qu'ils ___ prêts demain.", "تردید دارم که آن‌ها فردا آماده باشند.", "soient", listOf("sont", "seront", "étaient"), "فعل douter que (تردید داشتن) وجه Subjonctif می‌طلبد.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("لازم است که از محیط زیست محافظت کنیم", listOf("Il", "faut", "que", "nous", "protégions", "l'environnement"), listOf("protégeons", "mais"), "Subjonctif فعل protéger برای nous برابر با protégions است."),
                    SentenceBuild("اگرچه این موضوع پیچیده است", listOf("Bien", "que", "ce", "sujet", "soit", "complexe"), listOf("est", "sera"), "عبارت طلایی برای شروع استدلال متوازن در آزمون DELF B2."),
                    SentenceBuild("به نظر من این راه‌حل پایدار است", listOf("À", "mon", "avis,", "cette", "solution", "est", "durable"), listOf("ce", "soit"), "À mon avis = به نظر من."),
                    SentenceBuild("باید پیامدهای بلندمدت را بسنجیم", listOf("Nous", "devons", "évaluer", "les", "conséquences", "à", "long", "terme"), listOf("hier", "petit"), "à long terme = در بلندمدت.")
                ),
                audioChoices = listOf(
                    AudioChoice("Bien que la technologie facilite la vie, elle pose aussi des défis éthiques.", "اگرچه فناوری زندگی را آسان می‌کند، چالش‌های اخلاقی نیز مطرح می‌سازد.", listOf("فناوری هیچ مشکلی ایجاد نمی‌کند.", "زندگی بدون فناوری غیرممکن است.", "این پژوهش هنوز کامل نشده است."), "الگوی دقیق استدلال دوطرفه در سطح B2."),
                    AudioChoice("Il est essentiel que chaque citoyen participe à ce débat.", "ضروری است که هر شهروندی در این بحث مشارکت کند.", listOf("این بحث فقط مربوط به کارشناسان است.", "مردم علاقه‌ای به محیط زیست ندارند.", "جلسه هفته آینده برگزار می‌شود."), "Il est essentiel que + Subjonctif."),
                    AudioChoice("J'aimerais souligner une nuance importante dans votre argument.", "مایلم به یک ظرافت مهم در استدلال شما اشاره کنم.", listOf("من اصلاً با شما موافق نیستم.", "سخنرانی شما تمام شد.", "این موضوع تکراری است."), "شیوه‌ای بسیار مؤدبانه و آکادمیک برای نقد در فرانسوی.")
                ),
                writingDrills = listOf(
                    WritingDrill("لازم است که راه‌حلی پیدا کنیم", "Il faut que nous trouvions une solution", listOf("Il faut que nous trouvions une solution"), "Il faut que...", "کاربرد دقیق Subjonctif در جمله الزامی."),
                    WritingDrill("به نظر من این بحث مهم است", "À mon avis, ce débat est important", listOf("À mon avis, ce débat est important", "A mon avis ce debat est important"), "À mon avis...", "شروع استاندارد بیان دیدگاه در B2.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Il faut que nous trouvions une solution durable", "لازم است که راه‌حلی پایدار بیابیم", "با لحن متقاعدکننده و مکث کوتاه پس از Il faut que بخوان."),
                    SpeakDrill("Bien que le sujet soit complexe, nous devons agir", "اگرچه موضوع پیچیده است، باید اقدام کنیم", "تلفظ شفاف soit (سوآ) در وجه Subjonctif.")
                )
            ).build()
        )
    )

    private fun buildSectionC1(): CourseSection = CourseSection(
        id = "fr_sec_c1",
        level = CourseLevel.ADVANCED,
        titleFa = "بخش ۵: بلاغت و سبک آکادمیک (C1 • DALF C1)",
        subtitleFa = "گفتمان فصیح، پیوندهای منطقی سطح بالا و ظرافت‌های زبانی",
        cefrStandardNameFa = "سطح پیشرفته (CEFR C1 • DALF C1)",
        startPointFa = "توانایی استدلال و مکالمه روان (B2)",
        endGoalFa = "سخنرانی، نگارش آکادمیک و درک متون ادبی و رسانه‌ای فرانسوی",
        targetVocabFa = "۶٬۰۰۰+ واژه و اصطلاح سطح DALF C1",
        examEquivalentFa = "DALF C1 / TCF C1",
        canDoSkillsFa = listOf(
            "به‌کارگیری ربط‌دهنده‌های منطقی پیشرفته (Néanmoins، En revanche، Force est de constater)",
            "تحلیل انتقادی متون پیچیده و تولید گفتار دقیق با واژگان سطح بالا"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "fr_c1_u1",
                number = 1,
                titleFa = "بلاغت، سنتز و سبک DALF C1",
                subtitleFa = "پیوندهای منطقی فاخر و بیان دقیق مفاهیم پیچیده",
                grammarGuideFa = "در سطح C1 فرانسوی، به جای mais و donc ساده از پیوندهای دقیق‌تر مانند «Néanmoins» (با این حال)، «En revanche» (در مقابل) و ساختار «Force est de constater que» (ناگزیر باید اذعان کرد که) استفاده می‌شود.",
                timedTitleFa = "چالش تایمی فرانسوی C1",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان گفتمان C1" to "بلاغت و تحلیل",
                    "پیوندهای فاخر" to "Néanmoins و En revanche",
                    "شنیداری کنفرانس" to "تحلیل رسانه‌ای",
                    "نگارش سنتز" to "واژگان و نوشتار C1",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی DALF C1" to "اوج فصاحت فرانسوی"
                ),
                vocabSetA = listOf(
                    "Néanmoins" to "با این حال",
                    "Enjeu" to "مسئله حیاتی / چالش کلیدی",
                    "Pertinent" to "مرتبط و بجا",
                    "Synthèse" to "جمع‌بندی تحلیلی"
                ),
                vocabSetB = listOf(
                    "Incontournable" to "اجتناب‌ناپذیر / بسیار کلیدی",
                    "Approche" to "رویکرد",
                    "Équilibre" to "توازن",
                    "Perspicacité" to "تیزبینی"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Les progrès sont réels ; ___, des inégalités persistent.", "پیشرفت‌ها واقعی‌اند؛ با این حال، نابرابری‌ها همچنان باقی‌اند.", "néanmoins", listOf("parce que", "donc", "puisque"), "néanmoins معادل فاخر و دقیق «با این حال» در متون C1 است."),
                    GrammarDrill("Force est de ___ que cette réforme porte ses fruits.", "ناگزیر باید اذعان کرد که این اصلاحات به ثمر نشسته است.", "constater", listOf("manger", "dormir", "aller"), "Force est de constater que عبارتی کلاسیک و بسیار پرکاربرد در DALF C1 است."),
                    GrammarDrill("L'éducation demeure un enjeu ___ pour l'avenir.", "آموزش همچنان مسئله‌ای حیاتی و اجتناب‌ناپذیر برای آینده باقی می‌ماند.", "incontournable", listOf("petit", "froid", "lent"), "incontournable یکی از محبوب‌ترین صفت‌های رسانه‌های فرانسوی است."),
                    GrammarDrill("Votre remarque est particulièrement ___ dans ce contexte.", "نکته شما در این بافت به‌ویژه بجا و دقیق است.", "pertinente", listOf("pertinent", "chaude", "courte"), "چون remarque مؤنث است، صفت به صورت pertinente مطابقت می‌یابد.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("این رویکرد توازنی دقیق ایجاد می‌کند", listOf("Cette", "approche", "crée", "un", "équilibre", "précis"), listOf("ce", "une"), "approches و équilibre در مقالات تحلیلی بسیار کلیدی‌اند."),
                    SentenceBuild("با این حال چالش‌های جدی باقی مانده‌اند", listOf("Néanmoins,", "des", "enjeux", "majeurs", "subsistent"), listOf("Donc", "petit"), "subsister به معنی پا بر جا ماندن و ادامه یافتن است."),
                    SentenceBuild("ناگزیر باید به این تحول اذعان کرد", listOf("Force", "est", "de", "constater", "cette", "évolution"), listOf("ce", "hier"), "ساختاری درخشان برای مقدمه یا نتیجه‌گیری در DALF C1."),
                    SentenceBuild("جمع‌بندی شما بسیار روشن و بجا بود", listOf("Votre", "synthèse", "était", "claire", "et", "pertinente"), listOf("pertinent", "demain"), "توصیف حرفه‌ای از یک گزارش یا ارائه علمی.")
                ),
                audioChoices = listOf(
                    AudioChoice("Force est de constater que la transition écologique est devenue incontournable.", "ناگزیر باید اذعان کرد که گذار بوم‌شناختی به امری اجتناب‌ناپذیر بدل شده است.", listOf("مسائل زیست‌محیطی دیگر اهمیتی ندارند.", "این طرح به دلیل کمبود بودجه متوقف شد.", "همه کشورها به توافق کامل رسیدند."), "سبک دقیق تحلیلی رادیو و مطبوعات فرانسوی (Le Monde / France Culture)."),
                    AudioChoice("En revanche, une approche trop rigide risquerait de freiner l'innovation.", "در مقابل، یک رویکرد بیش از حد سخت‌گیرانه می‌تواند نوآوری را کند سازد.", listOf("سخت‌گیری بیشتر همیشه نتیجه بهتر می‌دهد.", "نوآوری نیازی به قانون ندارد.", "این سیاست کاملاً بی‌تأثیر بوده است."), "En revanche تقابل منطقی ظریف ایجاد می‌کند."),
                    AudioChoice("La perspicacité de son analyse a immédiatement convaincu l'auditoire.", "تیزبینی تحلیل او بلافاصله حضار را متقاعد کرد.", listOf("سخنران نتوانست به سوالات پاسخ دهد.", "حضار با تحلیل او مخالف بودند.", "جلسه زودتر از موعد پایان یافت."), "l'auditoire = مخاطبان / حضار سخنرانی.")
                ),
                writingDrills = listOf(
                    WritingDrill("با این حال این چالش اجتناب‌ناپذیر است", "Néanmoins, cet enjeu est incontournable", listOf("Néanmoins, cet enjeu est incontournable", "Neanmoins cet enjeu est incontournable"), "Néanmoins, cet...", "قبل از اسم مذکر با حرف صدادار (enjeu) از cet استفاده می‌کنیم."),
                    WritingDrill("نکته شما بسیار بجا است", "Votre remarque est très pertinente", listOf("Votre remarque est très pertinente", "Votre remarque est tres pertinente"), "Votre remarque...", "پاسخی حرفه‌ای در جلسات و دفاع علمی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Force est de constater que cet enjeu est incontournable", "ناگزیر باید اذعان کرد که این چالش اجتناب‌ناپذیر است", "با ریتم آرام و شمرده مانند یک سخنران DALF C1 بخوان."),
                    SpeakDrill("Néanmoins, nous devons préserver un équilibre durable", "با این حال باید توازنی پایدار را حفظ کنیم", "تاکید واضح روی néanmoins برای نمایش چرخش استدلال.")
                )
            ).build()
        )
    )
}
