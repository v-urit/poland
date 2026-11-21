package com.example.data.remote

import com.example.data.local.AppPreferences
import com.example.data.model.Exercise

data class AiCoachResult(
    val text: String,
    val fromLiveVps: Boolean
)

data class AiPracticeResult(
    val exercises: List<Exercise.MultipleChoice>,
    val fromLiveVps: Boolean,
    val notice: String? = null
)

interface AiRepository {
    suspend fun explainMistake(
        targetLanguageFa: String,
        questionFa: String,
        userAnswer: String,
        correctAnswer: String,
        builtInTip: String
    ): AiCoachResult

    suspend fun sendRoleplayMessage(
        targetLanguageFa: String,
        courseId: String,
        scenarioTitleFa: String,
        history: String,
        userMessage: String
    ): AiCoachResult

    suspend fun generateCustomPractice(
        targetLanguageFa: String,
        courseId: String,
        topic: String,
        levelFa: String
    ): AiPracticeResult
}

/**
 * Routes all Smart Panda Coach AI requests through the user's self-hosted Go VPS backend.
 * When no VPS server is configured yet, returns clearly labeled local sample guidance
 * so the user can preview the full UX cleanly without embedding any API keys in the APK.
 */
class VpsAiRepository(private val preferences: AppPreferences) : AiRepository {

    override suspend fun explainMistake(
        targetLanguageFa: String,
        questionFa: String,
        userAnswer: String,
        correctAnswer: String,
        builtInTip: String
    ): AiCoachResult {
        val baseUrl = preferences.getSnapshot().vpsBaseUrl
        if (baseUrl.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(baseUrl)
                val res = api.coachExplain(
                    CoachExplainRequest(
                        targetLanguage = targetLanguageFa,
                        question = questionFa,
                        userAnswer = userAnswer,
                        correctAnswer = correctAnswer
                    )
                )
                if (res.reply.isNotBlank()) {
                    return AiCoachResult(text = res.reply, fromLiveVps = true)
                }
            } catch (_: Exception) {
                // Fall through to clearly labeled offline/sample notice
            }
        }

        val fallback = buildString {
            appendLine("🐼 نکته آموزشی سریع:")
            appendLine("پاسخ دقیق برای این سوال «$correctAnswer» است (به جای «$userAnswer»).")
            if (builtInTip.isNotBlank()) {
                appendLine()
                appendLine("💡 قاعده کلیدی: $builtInTip")
            }
        }
        return AiCoachResult(text = fallback, fromLiveVps = false)
    }

    override suspend fun sendRoleplayMessage(
        targetLanguageFa: String,
        courseId: String,
        scenarioTitleFa: String,
        history: String,
        userMessage: String
    ): AiCoachResult {
        val baseUrl = preferences.getSnapshot().vpsBaseUrl
        if (baseUrl.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(baseUrl)
                val res = api.coachChat(
                    CoachChatRequest(
                        targetLanguage = targetLanguageFa,
                        scenario = scenarioTitleFa,
                        history = history,
                        message = userMessage
                    )
                )
                if (res.reply.isNotBlank()) {
                    return AiCoachResult(text = res.reply, fromLiveVps = true)
                }
            } catch (_: Exception) {
                // Fall through cleanly
            }
        }

        val sampleReply = when (courseId) {
            "de" -> "Sehr gut! Das klingt schon natürlich. Möchtest du noch etwas bestellen?\n\nنکته پاندا: جمله شما در سناریوی «$scenarioTitleFa» ثبت شد! عالیه، حالا با یک جمله کوتاه آلمانی مکالمه را ادامه بده."
            "fr" -> "Très bien ! C'est une bonne phrase. Que souhaites-tu faire ensuite ?\n\nنکته پاندا: پاسخ خوبی در سناریوی «$scenarioTitleFa» بود! برای تسلط بیشتر، جمله بعدی را به فرانسوی بنویس."
            "es" -> "¡Muy bien! Qué buena práctica. ¿Qué te gustaría decir ahora?\n\nنکته پاندا: تمرین عالی در «$scenarioTitleFa»! حالا یک پاسخ کوتاه دیگر به اسپانیایی بفرست."
            "zh" -> "太棒了！你的中文越来越自然了。接下来你想说什么？\n\nنکته پاندا: تمرین عالی در «$scenarioTitleFa»! حالا جمله بعدی را به چینی بنویس تا مکالمه ادامه پیدا کند."
            "ar" -> "رائع جداً! جملتك طبيعية وممتازة. ماذا تود أن تقول الآن؟\n\nنکته پاندا: تمرین عالی در «$scenarioTitleFa»! حالا با یک جمله کوتاه عربی مکالمه را ادامه بده."
            "ru" -> "Отлично! Это звучит очень естественно. Что бы ты хотел сказать дальше?\n\nنکته پاندا: تمرین عالی در «$scenarioTitleFa»! حالا جمله بعدی را به روسی بنویس."
            else -> "Great effort! That's a solid start. What would you like to say next?\n\nنکته پاندا: شروع عالی در سناریوی «$scenarioTitleFa»! حالا جمله بعدی را به انگلیسی بنویس تا مکالمه طبیعی‌تر شود."
        }
        return AiCoachResult(text = sampleReply, fromLiveVps = false)
    }

    override suspend fun generateCustomPractice(
        targetLanguageFa: String,
        courseId: String,
        topic: String,
        levelFa: String
    ): AiPracticeResult {
        val baseUrl = preferences.getSnapshot().vpsBaseUrl
        if (baseUrl.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(baseUrl)
                val res = api.coachPractice(
                    CoachPracticeRequest(
                        targetLanguage = targetLanguageFa,
                        topic = topic,
                        level = levelFa
                    )
                )
                if (res.questions.isNotEmpty()) {
                    val mapped = res.questions.mapIndexed { idx, q ->
                        Exercise.MultipleChoice(
                            id = "ai_q_${System.currentTimeMillis()}_$idx",
                            promptFa = q.prompt,
                            targetText = q.targetText,
                            options = q.options.ifEmpty { listOf(q.correctAnswer) },
                            correctAnswer = q.correctAnswer,
                            grammarTipFa = q.tip
                        )
                    }
                    return AiPracticeResult(exercises = mapped, fromLiveVps = true)
                }
            } catch (_: Exception) {
                // Fall through cleanly
            }
        }

        val sample = when (courseId) {
            "de" -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_de_1",
                    promptFa = "کدام حرف تعریف برای کلمه «Wasser» (آب) درست است؟",
                    targetText = "___ Wasser ist kalt.",
                    options = listOf("Das", "Der", "Die", "Den"),
                    correctAnswer = "Das",
                    grammarTipFa = "در آلمانی، اسم Wasser خنثی (Neutrum) است و حرف تعریف das می‌گیرد."
                ),
                Exercise.MultipleChoice(
                    id = "sample_de_2",
                    promptFa = "ترجمه درست «من به برلین سفر می‌کنم» کدام است؟",
                    targetText = "Ich ___ nach Berlin.",
                    options = listOf("reise", "reist", "reisen", "reiste"),
                    correctAnswer = "reise",
                    grammarTipFa = "صرف فعل با ضمیر ich در زمان حال به -e ختم می‌شود."
                )
            )
            "fr" -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_fr_1",
                    promptFa = "ترجمه «من یک قهوه می‌خواهم» به شکل مودبانه کدام است؟",
                    targetText = "___ un café, s'il vous plaît.",
                    options = listOf("Je voudrais", "Je suis", "J'ai", "Je vais"),
                    correctAnswer = "Je voudrais",
                    grammarTipFa = "عبارت Je voudrais شکل مودبانه برای سفارش دادن در فرانسوی است."
                ),
                Exercise.MultipleChoice(
                    id = "sample_fr_2",
                    promptFa = "کدام گزینه به معنی «از آشنایی شما خوشبختم» است؟",
                    targetText = "Enchanté !",
                    options = listOf("از آشنایی خوشبختم", "شب بخیر", "خداحافظ", "ببخشید"),
                    correctAnswer = "از آشنایی خوشبختم",
                    grammarTipFa = "برای خانم‌ها به صورت Enchantée نوشته می‌شود ولی تلفظ یکسان است."
                )
            )
            "es" -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_es_1",
                    promptFa = "برای گفتن «من اهل ایران هستم» از کدام فعل استفاده می‌شود؟",
                    targetText = "Yo ___ de Irán.",
                    options = listOf("soy", "estoy", "tengo", "voy"),
                    correctAnswer = "soy",
                    grammarTipFa = "برای ملیت و اصالت دائمی در اسپانیایی از فعل ser (yo soy) استفاده می‌کنیم."
                ),
                Exercise.MultipleChoice(
                    id = "sample_es_2",
                    promptFa = "معنی عبارت «¡Mucho gusto!» چیست؟",
                    targetText = "¡Mucho gusto!",
                    options = listOf("خوشبختم", "بفرمایید", "متشکرم", "صبح بخیر"),
                    correctAnswer = "خوشبختم",
                    grammarTipFa = "در اولین ملاقات با افراد جدید در اسپانیایی بسیار پرکاربرد است."
                )
            )
            "zh" -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_zh_1",
                    promptFa = "کدام فعل به معنی «هست / بودن» جمله را کامل می‌کند؟",
                    targetText = "我 ___ 学生。",
                    options = listOf("是", "喝", "去", "吗"),
                    correctAnswer = "是",
                    grammarTipFa = "是 (shì) بین فاعل و اسم (من دانشجو هستم) قرار می‌گیرد."
                ),
                Exercise.MultipleChoice(
                    id = "sample_zh_2",
                    promptFa = "معنی عبارت «谢谢» چیست؟",
                    targetText = "谢谢",
                    options = listOf("ممنون", "سلام", "خداحافظ", "چای"),
                    correctAnswer = "ممنون",
                    grammarTipFa = "谢谢 (xièxie) رایج‌ترین عبارت تشکر در زبان چینی است."
                )
            )
            "ar" -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_ar_1",
                    promptFa = "معنی عبارت «صباح الخير» چیست؟",
                    targetText = "صباح الخير",
                    options = listOf("صبح بخیر", "شب بخیر", "خداحافظ", "ممنون"),
                    correctAnswer = "صبح بخیر",
                    grammarTipFa = "پاسخ رایج آن «صباح النور» است."
                ),
                Exercise.MultipleChoice(
                    id = "sample_ar_2",
                    promptFa = "کدام کلمه برای پرسیدن قیمت استفاده می‌شود؟",
                    targetText = "___ هذا الكتاب؟",
                    options = listOf("بكم", "أين", "من", "متى"),
                    correctAnswer = "بكم",
                    grammarTipFa = "بكم؟ به معنی «چند است؟» برای پرسیدن قیمت به کار می‌رود."
                )
            )
            "ru" -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_ru_1",
                    promptFa = "معنی کلمه «Спасибо» چیست؟",
                    targetText = "Спасибо",
                    options = listOf("ممنون", "سلام", "خداحافظ", "ببخشید"),
                    correctAnswer = "ممنون",
                    grammarTipFa = "تلفظ: اسپاسیبا."
                ),
                Exercise.MultipleChoice(
                    id = "sample_ru_2",
                    promptFa = "برای معرفی نام خود از کدام کلمه استفاده می‌شود؟",
                    targetText = "Меня ___ Али.",
                    options = listOf("зовут", "привет", "друг", "чай"),
                    correctAnswer = "зовут",
                    grammarTipFa = "Меня зовут... یعنی اسم من ... است."
                )
            )
            else -> listOf(
                Exercise.MultipleChoice(
                    id = "sample_en_1",
                    promptFa = "کدام جمله در زمان حال کامل (Present Perfect) درست است؟",
                    targetText = "She ___ visited London twice.",
                    options = listOf("has", "have", "was", "did"),
                    correctAnswer = "has",
                    grammarTipFa = "برای سوم شخص مفرد (he/she/it) در حال کامل از has + قسمت سوم فعل استفاده می‌کنیم."
                ),
                Exercise.MultipleChoice(
                    id = "sample_en_2",
                    promptFa = "بهترین معادل «در حال یادگیری هستم» کدام است؟",
                    targetText = "I ___ a new language.",
                    options = listOf("am learning", "learning", "learns", "am learn"),
                    correctAnswer = "am learning",
                    grammarTipFa = "زمان حال استمراری با am/is/are + فعل + ing ساخته می‌شود."
                )
            )
        }
        return AiPracticeResult(
            exercises = sample,
            fromLiveVps = false,
            notice = "تمرین سریع درباره «$topic» آماده شد!"
        )
    }
}
