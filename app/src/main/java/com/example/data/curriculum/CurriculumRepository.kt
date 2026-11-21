package com.example.data.curriculum

import com.example.data.model.CoachScenario
import com.example.data.model.LanguageCourse
import com.example.data.model.LessonItem
import com.example.data.model.ShopOffer
import com.example.data.model.UnitItem

object CurriculumRepository {

    val allCourses: List<LanguageCourse> by lazy {
        listOf(
            buildCompleteEnglishCefrCourse(),
            SpanishCefrCurriculum.buildCourse(),
            GermanCefrCurriculum.buildCourse(),
            ChineseCefrCurriculum.buildCourse(),
            ArabicCefrCurriculum.buildCourse(),
            RussianCefrCurriculum.buildCourse(),
            FrenchCefrCurriculum.buildCourse()
        )
    }

    private fun buildCompleteEnglishCefrCourse(): LanguageCourse = LanguageCourse(
        id = "en",
        nameFa = "انگلیسی",
        nativeName = "English",
        flagEmoji = "🇬🇧",
        ttsLanguageTag = "en-US",
        sections = listOf(
            EnglishCefrA1Curriculum.buildSectionA1(),
            EnglishCefrA2Curriculum.buildSectionA2(),
            EnglishCefrB1Curriculum.buildSectionB1(),
            EnglishCefrB2Curriculum.buildSectionB2(),
            EnglishCefrC1Curriculum.buildSectionC1(),
            EnglishCefrC2Curriculum.buildSectionC2()
        )
    )

    fun getCourse(courseId: String): LanguageCourse =
        allCourses.firstOrNull { it.id == courseId } ?: allCourses.first()

    fun findLesson(lessonId: String): Pair<LanguageCourse, LessonItem>? {
        for (course in allCourses) {
            for (sec in course.sections) {
                for (unit in sec.units) {
                    val found = unit.lessons.firstOrNull { it.id == lessonId }
                    if (found != null) return course to found
                }
            }
        }
        return null
    }

    fun findUnit(unitId: String): Pair<LanguageCourse, UnitItem>? {
        for (course in allCourses) {
            for (sec in course.sections) {
                val found = sec.units.firstOrNull { it.id == unitId }
                if (found != null) return course to found
            }
        }
        return null
    }

    /**
     * Collects every unique foreign-language word, phrase, and sentence across all sections (A1..C2)
     * in progressive order so the single studio narrator can pre-record the entire language cleanly.
     */
    fun extractAllSpeakablePhrases(courseId: String): List<String> {
        val course = getCourse(courseId)
        val isArabicTarget = course.id == "ar"
        val ordered = LinkedHashSet<String>()
        fun addIfTargetSpeech(raw: String) {
            val clean = raw.trim()
            if (clean.isBlank() || clean.length > 180) return
            if (isArabicTarget) {
                // Target language itself uses Arabic script; exclude Persian-only letters (پ چ ژ گ)
                val hasPersianOnlyLetter = clean.any { it == 'پ' || it == 'چ' || it == 'ژ' || it == 'گ' }
                if (!hasPersianOnlyLetter) {
                    ordered.add(clean)
                }
            } else {
                // Skip Persian/Arabic script prompts — only foreign target-language speech
                val hasPersian = clean.any { it in '\u0600'..'\u06FF' }
                if (!hasPersian) {
                    ordered.add(clean)
                }
            }
        }

        for (section in course.sections) {
            for (unit in section.units) {
                for (lesson in unit.lessons) {
                    for (ex in lesson.exercises) {
                        when (ex) {
                            is com.example.data.model.Exercise.VocabIntro -> {
                                addIfTargetSpeech(ex.targetText)
                            }
                            is com.example.data.model.Exercise.MultipleChoice -> {
                                if (!ex.isReverseFaToEn) {
                                    addIfTargetSpeech(ex.targetText)
                                } else {
                                    ex.options.forEach { addIfTargetSpeech(it) }
                                }
                            }
                            is com.example.data.model.Exercise.Listening -> {
                                addIfTargetSpeech(ex.targetText)
                            }
                            is com.example.data.model.Exercise.FillBlank -> {
                                addIfTargetSpeech(ex.sentenceWithBlank.replace("___", ex.correctAnswer))
                                ex.options.forEach { addIfTargetSpeech(it) }
                            }
                            is com.example.data.model.Exercise.WordBank -> {
                                addIfTargetSpeech(ex.correctAnswer)
                                ex.orderedTokens.forEach { addIfTargetSpeech(it) }
                            }
                            is com.example.data.model.Exercise.MatchingPairs -> {
                                ex.pairs.forEach { (foreign, _) -> addIfTargetSpeech(foreign) }
                            }
                            is com.example.data.model.Exercise.Speaking -> {
                                addIfTargetSpeech(ex.targetText)
                            }
                            is com.example.data.model.Exercise.TypeTranslation -> {
                                addIfTargetSpeech(ex.correctAnswer)
                            }
                        }
                    }
                }
            }
        }
        return ordered.toList()
    }

    val coachScenarios: List<CoachScenario> = listOf(
        CoachScenario(
            id = "cafe",
            titleFa = "سفارش در کافه",
            subtitleFa = "قهوه، کیک و صورت‌حساب",
            emoji = "☕",
            starterByCourse = mapOf(
                "en" to "Hi! Welcome to Bamboo Café 🐼 What would you like to drink today?",
                "es" to "¡Hola! Bienvenido al Café Bambú 🐼 ¿Qué te gustaría tomar hoy?",
                "de" to "Hallo! Willkommen im Bambus Café 🐼 Was möchtest du heute trinken?",
                "zh" to "你好！欢迎来到竹子咖啡馆 🐼 你今天想喝点什么？",
                "ar" to "مرحباً! أهلاً بك في مقهى البامبو 🐼 ماذا تود أن تشرب اليوم؟",
                "ru" to "Привет! Добро пожаловать в кафе «Бамбук» 🐼 Что ты хочешь выпить сегодня?",
                "fr" to "Bonjour ! Bienvenue au Café Bambou 🐼 Que voudrais-tu commander aujourd'hui ?"
            )
        ),
        CoachScenario(
            id = "airport",
            titleFa = "فرودگاه و سفر",
            subtitleFa = "پاسپورت، گیت و چمدان",
            emoji = "✈️",
            starterByCourse = mapOf(
                "en" to "Good morning! May I see your passport and boarding pass, please?",
                "es" to "¡Buenos días! ¿Puedo ver su pasaporte y su tarjeta de embarque, por favor?",
                "de" to "Guten Morgen! Darf ich bitte Ihren Reisepass und Ihre Bordkarte sehen?",
                "zh" to "早上好！请出示您的护照和登机牌，谢谢。",
                "ar" to "صباح الخير! هل يمكنني رؤية جواز سفرك وبطاقة الصعود من فضلك؟",
                "ru" to "Доброе утро! Покажите, пожалуйста, ваш паспорт и посадочный талон.",
                "fr" to "Bonjour ! Puis-je voir votre passeport et votre carte d'embarquement ?"
            )
        ),
        CoachScenario(
            id = "interview",
            titleFa = "مصاحبه کاری",
            subtitleFa = "معرفی مهارت‌ها و تجربه",
            emoji = "💼",
            starterByCourse = mapOf(
                "en" to "Nice to meet you! Could you tell me a little about yourself and your skills?",
                "es" to "¡Mucho gusto! ¿Puedes contarme un poco sobre ti y tu experiencia?",
                "de" to "Schön, Sie kennenzulernen! Erzählen Sie mir bitte kurz etwas über sich.",
                "zh" to "很高兴认识你！你能简单介绍一下自己和你的工作经验吗？",
                "ar" to "تشرفت بمعرفتك! هل يمكنك أن تحدثني قليلاً عن نفسك وخبرتك المهنية؟",
                "ru" to "Очень приятно познакомиться! Расскажите, пожалуйста, немного о себе и вашем опыте.",
                "fr" to "Enchanté ! Pouvez-vous vous présenter et parler de votre expérience ?"
            )
        ),
        CoachScenario(
            id = "free",
            titleFa = "گپ آزاد با پاندا",
            subtitleFa = "هر موضوعی که دوست داری",
            emoji = "🐼",
            starterByCourse = mapOf(
                "en" to "Hey friend! I'm Poland Panda 🐼 How was your day? Let's chat!",
                "es" to "¡Hola amigo! Soy el Panda Poland 🐼 ¿Cómo estuvo tu día hoy?",
                "de" to "Hey Freund! Ich bin der Poland-Panda 🐼 Wie war dein Tag heute?",
                "zh" to "嗨朋友！我是波兰熊猫 🐼 你今天过得怎么样？我们聊聊吧！",
                "ar" to "أهلاً يا صديقي! أنا باندا بولند 🐼 كيف كان يومك؟ لنتحدث معاً!",
                "ru" to "Привет, друг! Я панда Поланд 🐼 Как прошёл твой день? Давай пообщаемся!",
                "fr" to "Salut l'ami ! Je suis le Panda Poland 🐼 Comment s'est passée ta journée ?"
            )
        )
    )

    val shopOffers: List<ShopOffer> = listOf(
        ShopOffer(
            id = "streak_freeze",
            titleFa = "یخ‌شکن استریک (Streak Freeze)",
            descriptionFa = "اگر یک روز نتوانستی درس بخوانی، زنجیره روزهای متوالی‌ات حفظ می‌شود.",
            costGems = 120,
            emoji = "❄️"
        ),
        ShopOffer(
            id = "heart_refill",
            titleFa = "پر کردن کامل قلب‌ها",
            descriptionFa = "هر ۵ قلب تو فوراً پر می‌شود تا بدون توقف به یادگیری ادامه دهی.",
            costGems = 80,
            emoji = "❤️"
        ),
        ShopOffer(
            id = "double_xp",
            titleFa = "بوست ۲ برابر امتیاز (۱۵ دقیقه)",
            descriptionFa = "در ۱۵ دقیقه آینده از تمام درس‌ها و چالش‌های تایمی ۲ برابر XP بگیر!",
            costGems = 100,
            emoji = "⚡"
        )
    )
}
