package com.example.data.model

import androidx.annotation.DrawableRes
import com.example.R

enum class ThemeMode(val labelFa: String) {
    SYSTEM("مطابق سیستم"),
    LIGHT("روشن (بامبو)"),
    DARK("تاریک (شب بامبو)")
}

enum class PandaIconStage(
    val stageNumber: Int,
    val aliasSuffix: String,
    val dayLabelFa: String,
    val titleFa: String,
    val descriptionFa: String,
    @DrawableRes val previewRes: Int?
) {
    DAY_1_SLEEP(
        stageNumber = 1,
        aliasSuffix = ".LauncherDay1Sleep",
        dayLabelFa = "روز اول (فعال)",
        titleFa = "پاندای خوابیده و بی‌خیال",
        descriptionFa = "خیالش راحته! با انجام هر درس، آیکون برنامه فوراً به این حالت برمی‌گرده.",
        previewRes = R.drawable.img_panda_day1_sleep
    ),
    DAY_2_PEEK(
        stageNumber = 2,
        aliasSuffix = ".LauncherDay2Peek",
        dayLabelFa = "روز دوم غیبت",
        titleFa = "نگاه با یک چشم بیدار",
        descriptionFa = "یه چشمش رو باز کرده ببینه چرا امروز نیومدی تمرین کنی!",
        previewRes = R.drawable.img_panda_day2_peek
    ),
    DAY_3_SUSPICIOUS(
        stageNumber = 3,
        aliasSuffix = ".LauncherDay3Suspicious",
        dayLabelFa = "روز سوم غیبت",
        titleFa = "نگاه شکاک پاندا",
        descriptionFa = "با شک و تردید نگاهت می‌کنه... نکنه زبان یادگیری رو ول کردی؟",
        previewRes = R.drawable.img_panda_day3_suspicious
    ),
    DAY_4_SURPRISED(
        stageNumber = 4,
        aliasSuffix = ".LauncherDay4Surprised",
        dayLabelFa = "روز چهارم غیبت",
        titleFa = "تعجب با چشمان باز",
        descriptionFa = "چشماش گرد شده و باورش نمی‌شه هنوز سر نزدی!",
        previewRes = R.drawable.img_panda_day4_surprised
    ),
    DAY_5_SIT_UP(
        stageNumber = 5,
        aliasSuffix = ".LauncherDay5SitUp",
        dayLabelFa = "روز پنجم و ششم",
        titleFa = "بلند شده و خیره نشسته",
        descriptionFa = "دیگه نخوابیده! صاف نشسته و جدی منتظره برگردی درس بخونی.",
        previewRes = R.drawable.img_panda_day5_situp
    ),
    DAY_7_EMPTY_GRAY(
        stageNumber = 6,
        aliasSuffix = ".LauncherDay7EmptyGray",
        dayLabelFa = "روز هفتم به بعد",
        titleFa = "بدون پاندا و خاکستری",
        descriptionFa = "پاندا قهر کرده و رفته! با انجام فقط یک درس دوباره برمی‌گرده و رنگی می‌شه.",
        previewRes = null
    );

    companion object {
        fun fromInactiveDays(daysInactive: Long): PandaIconStage = when {
            daysInactive <= 1L -> DAY_1_SLEEP
            daysInactive == 2L -> DAY_2_PEEK
            daysInactive == 3L -> DAY_3_SUSPICIOUS
            daysInactive == 4L -> DAY_4_SURPRISED
            daysInactive in 5L..6L -> DAY_5_SIT_UP
            else -> DAY_7_EMPTY_GRAY
        }

        fun fromStageNumber(num: Int): PandaIconStage =
            entries.firstOrNull { it.stageNumber == num } ?: DAY_1_SLEEP
    }
}

enum class LeagueTier(
    val order: Int,
    val titleFa: String,
    val minWeeklyXp: Int,
    val accentHex: Long,
    val highlightHex: Long,
    val shadowHex: Long,
    val gemHex: Long
) {
    BRONZE(1, "لیگ برنز", 0, 0xFFCD7F32, 0xFFF2B679, 0xFF8C4E18, 0xFFFFE0B2),
    SILVER(2, "لیگ نقره", 120, 0xFFA4B1BC, 0xFFE6EEF5, 0xFF647380, 0xFFFFFFFF),
    GOLD(3, "لیگ طلا", 260, 0xFFFFC800, 0xFFFFEB85, 0xFFC28700, 0xFFFFF8D6),
    SAPPHIRE(4, "لیگ سافایر", 420, 0xFF1CB0F6, 0xFF8BE0FF, 0xFF0E6FA3, 0xFFE0F7FF),
    RUBY(5, "لیگ روبی", 620, 0xFFFF4B4B, 0xFFFF9696, 0xFFB01E28, 0xFFFFD6D9),
    EMERALD(6, "لیگ زمرد", 860, 0xFF58CC02, 0xFFA5F26B, 0xFF348200, 0xFFE4FFCC),
    AMETHYST(7, "لیگ آمیتیست", 1150, 0xFFCE82FF, 0xFFEAC2FF, 0xFF7B3CB0, 0xFFF6E6FF),
    PEARL(8, "لیگ مروارید", 1500, 0xFFFF86D0, 0xFFFFD1EE, 0xFFB8458B, 0xFFFFF0F9),
    OBSIDIAN(9, "لیگ ابسیدین", 1950, 0xFF3B4252, 0xFF78849E, 0xFF1A1E26, 0xFFFFC800),
    DIAMOND(10, "لیگ الماس", 2500, 0xFF00D8FF, 0xFFB8F7FF, 0xFF0086B3, 0xFFFFFFFF);

    fun nextTier(): LeagueTier? = entries.getOrNull(ordinal + 1)

    companion object {
        fun fromWeeklyXp(xp: Int): LeagueTier =
            entries.lastOrNull { xp >= it.minWeeklyXp } ?: BRONZE

        fun fromNameSafe(raw: String): LeagueTier =
            entries.firstOrNull { it.name.equals(raw, ignoreCase = true) } ?: BRONZE
    }
}

enum class CourseLevel(val titleFa: String, val badge: String) {
    BASIC("مبتدی مطلق", "A1"),
    ELEMENTARY("مقدماتی", "A2"),
    INTERMEDIATE("متوسط", "B1"),
    UPPER_INTERMEDIATE("فرامتوسط", "B2"),
    ADVANCED("پیشرفته", "C1"),
    MASTERY("تسلط کامل", "C2")
}

data class LanguageCourse(
    val id: String,          // "en", "de", "fr", "es"
    val nameFa: String,
    val nativeName: String,
    val flagEmoji: String,
    val ttsLanguageTag: String,
    val sections: List<CourseSection>
)

data class CourseSection(
    val id: String,
    val level: CourseLevel,
    val titleFa: String,
    val subtitleFa: String,
    val units: List<UnitItem>,
    val cefrStandardNameFa: String = "",
    val startPointFa: String = "",
    val endGoalFa: String = "",
    val targetVocabFa: String = "",
    val examEquivalentFa: String = "",
    val canDoSkillsFa: List<String> = emptyList()
)

data class UnitItem(
    val id: String,
    val number: Int,
    val titleFa: String,
    val subtitleFa: String,
    val grammarGuideFa: String,
    val lessons: List<LessonItem>,
    val timedChallengeTitleFa: String,
    val timedChallengeSeconds: Int = 90,
    val timedExercises: List<Exercise>
)

data class LessonItem(
    val id: String,
    val unitId: String,
    val orderIndex: Int,
    val titleFa: String,
    val topicFa: String,
    val iconType: LessonIconType,
    val exercises: List<Exercise>
)

enum class LessonIconType {
    STAR, BOOK, CHAT, HEADPHONES, TROPHY, GRAMMAR
}

sealed interface Exercise {
    val id: String
    val promptFa: String
    val targetText: String
    val correctAnswer: String
    val grammarTipFa: String

    data class VocabIntro(
        override val id: String,
        override val promptFa: String,
        override val targetText: String,
        val meaningFa: String,
        override val grammarTipFa: String,
        val indexLabelFa: String = ""
    ) : Exercise {
        override val correctAnswer: String get() = meaningFa
    }

    data class MultipleChoice(
        override val id: String,
        override val promptFa: String,
        override val targetText: String,
        val options: List<String>,
        override val correctAnswer: String,
        override val grammarTipFa: String,
        val speakTarget: Boolean = true,
        val isReverseFaToEn: Boolean = false
    ) : Exercise

    data class WordBank(
        override val id: String,
        override val promptFa: String,
        override val targetText: String,
        val orderedTokens: List<String>,
        val distractors: List<String>,
        override val grammarTipFa: String
    ) : Exercise {
        override val correctAnswer: String get() = orderedTokens.joinToString(" ")
    }

    data class MatchingPairs(
        override val id: String,
        override val promptFa: String,
        val pairs: List<Pair<String, String>>, // Target -> Persian
        override val grammarTipFa: String
    ) : Exercise {
        override val targetText: String get() = pairs.firstOrNull()?.first.orEmpty()
        override val correctAnswer: String get() = pairs.joinToString(" | ") { "${it.first}=${it.second}" }
    }

    data class Listening(
        override val id: String,
        override val promptFa: String,
        override val targetText: String,
        val options: List<String>,
        override val correctAnswer: String,
        override val grammarTipFa: String
    ) : Exercise

    data class FillBlank(
        override val id: String,
        override val promptFa: String,
        val sentenceWithBlank: String,
        val translationFa: String,
        val options: List<String>,
        override val correctAnswer: String,
        override val grammarTipFa: String
    ) : Exercise {
        override val targetText: String get() = sentenceWithBlank.replace("___", correctAnswer)
    }

    data class TypeTranslation(
        override val id: String,
        override val promptFa: String,
        override val targetText: String,
        val acceptedAnswers: List<String>,
        val hintFa: String,
        override val grammarTipFa: String
    ) : Exercise {
        override val correctAnswer: String get() = acceptedAnswers.first()
    }

    data class Speaking(
        override val id: String,
        override val promptFa: String,
        override val targetText: String,
        val meaningFa: String,
        override val grammarTipFa: String
    ) : Exercise {
        override val correctAnswer: String get() = targetText
    }
}

data class CoachScenario(
    val id: String,
    val titleFa: String,
    val subtitleFa: String,
    val emoji: String,
    val starterByCourse: Map<String, String>
)

data class CoachMessage(
    val id: String,
    val fromUser: Boolean,
    val text: String,
    val isSampleNotice: Boolean = false
)

data class ShopOffer(
    val id: String,
    val titleFa: String,
    val descriptionFa: String,
    val costGems: Int,
    val emoji: String
)
