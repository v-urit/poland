package com.example.data.curriculum

import com.example.data.model.Exercise
import com.example.data.model.LessonItem
import com.example.data.model.UnitItem

/**
 * Universal Duolingo+ 4-Round Progressive Mastery Engine (All 7 Languages, A1 -> C2).
 *
 * Every single lesson across all 7 languages follows this exact scientifically proven 4-stage ladder
 * before turning Golden (طلایی):
 *
 * - Round 1 (مرحله آموزش): Teach FIRST via interactive VocabIntro flashcards (audio + Persian meaning + tip),
 *   micro-interleaved with immediate gentle 4-option recognition checks & matching pairs (ZERO unintroduced quizzes!).
 * - Round 2 (مرحله آزمون معنی): Active meaning quiz in BOTH directions (Target -> FA & Reverse FA -> Target)
 *   plus Audio-Only Listening comprehension & consolidation.
 * - Round 3 (مرحله املا و نوشتار): Focused Spelling / Typing (TypeTranslation x2) + Grammar/Sentence building
 *   (FillBlank / WordBank) + Speaking aloud.
 * - Round 4 (مرحله آزمون طلایی 🏆): Comprehensive Golden Mastery Exam combining Recognition (Target -> FA),
 *   Reverse Recall (FA -> Target), Pure Listening, Grammar/Sentence Context, Double Spelling (TypeTranslation x2),
 *   and Capstone Speaking!
 */
object LessonRoundEngine {

    data class RoundMetadata(
        val roundNumber: Int,
        val stageTitleFa: String,
        val stageSubtitleFa: String
    )

    internal data class RichLessonItem(
        val target: String,
        val meaningFa: String,
        val tipFa: String,
        val acceptedAnswers: List<String>
    )

    fun metadataFor(round: Int, languageNameFa: String = "انگلیسی"): RoundMetadata = when (round.coerceIn(1, 4)) {
        1 -> RoundMetadata(
            1,
            "مرحله آموزش و تست فوری",
            "ابتدا معنی و تلفظ هر واژه $languageNameFa را یاد بگیر و بلافاصله کوتاه تست بده"
        )
        2 -> RoundMetadata(
            2,
            "مرحله آزمون معنی و شنیداری",
            "آزمون معنی واژگان در هر دو جهت و درک شنیداری با صدای گوینده بومی"
        )
        3 -> RoundMetadata(
            3,
            "مرحله املا و نوشتار",
            "تمرین املای دقیق واژگان، جمله‌سازی و تلفظ با صدای بلند"
        )
        else -> RoundMetadata(
            4,
            "مرحله آزمون طلایی 🏆",
            "آزمون جامع معنی، شنیداری، املا، ساختار و گفتار برای طلایی شدن درس"
        )
    }

    fun buildExercisesForRound(
        lesson: LessonItem,
        round: Int,
        unit: UnitItem?,
        languageNameFa: String = "انگلیسی"
    ): List<Exercise> {
        val safeRound = round.coerceIn(1, 4)
        val lessonItems = extractRichLessonItems(lesson)
        val lessonPairs = lessonItems.map { it.target to it.meaningFa }

        // Strict Duolingo i+1 anti-leak: ONLY pull extra distractors from lessons at or before
        // this lesson's orderIndex, falling back to later lessons in the same unit only if < 4 items exist.
        val taughtUnitPairs = unit?.lessons
            ?.filter { it.orderIndex <= lesson.orderIndex }
            ?.flatMap { extractVerifiedPairs(it) }
            .orEmpty()
        val fallbackUnitPairs = unit?.lessons
            ?.filter { it.orderIndex > lesson.orderIndex }
            ?.flatMap { extractVerifiedPairs(it) }
            .orEmpty()

        val taughtEn = (lessonPairs + taughtUnitPairs).map { it.first }.distinctBy { it.lowercase() }
        val taughtFa = (lessonPairs + taughtUnitPairs).map { it.second }.distinct()
        val allEnPool = if (taughtEn.size >= 4) {
            taughtEn
        } else {
            (taughtEn + fallbackUnitPairs.map { it.first }).distinctBy { it.lowercase() }
        }
        val allFaPool = if (taughtFa.size >= 4) {
            taughtFa
        } else {
            (taughtFa + fallbackUnitPairs.map { it.second }).distinct()
        }

        return when (safeRound) {
            1 -> buildRound1TeachAndCheck(lesson, lessonItems, allFaPool, languageNameFa)
            2 -> buildRound2MeaningAndListeningQuiz(lesson, lessonItems, allEnPool, allFaPool, languageNameFa)
            3 -> buildRound3SpellingAndProduction(lesson, lessonItems, allEnPool, allFaPool, languageNameFa)
            else -> buildRound4GoldenMastery(lesson, lessonItems, allEnPool, allFaPool, languageNameFa)
        }.ifEmpty { lesson.exercises }
    }

    // -------------------------------------------------------------------------
    // ROUND 1: Teach First (VocabIntro) -> Immediate Micro-Quiz -> Gentle Wrap
    // -------------------------------------------------------------------------
    private fun buildRound1TeachAndCheck(
        lesson: LessonItem,
        items: List<RichLessonItem>,
        faPool: List<String>,
        languageNameFa: String
    ): List<Exercise> {
        val teachItems = items.take(4)
        if (teachItems.isEmpty()) {
            val gentle = lesson.exercises.filter { it !is Exercise.TypeTranslation }
            return if (gentle.isNotEmpty()) gentle else lesson.exercises
        }

        val result = mutableListOf<Exercise>()
        val totalTeach = teachItems.size

        fun addIntro(idx: Int, item: RichLessonItem) {
            result.add(
                Exercise.VocabIntro(
                    id = "${lesson.id}_r1_intro_${idx + 1}",
                    promptFa = "واژه جدید $languageNameFa را یاد بگیر",
                    targetText = item.target,
                    meaningFa = item.meaningFa,
                    grammarTipFa = item.tipFa.ifBlank { "به تلفظ گوینده گوش بده و با دکمه 🐢 آهسته هم تمرین کن." },
                    indexLabelFa = "واژه ${idx + 1} از $totalTeach"
                )
            )
        }

        fun addQuickCheck(idx: Int, item: RichLessonItem) {
            makeForwardChoice(
                id = "${lesson.id}_r1_chk_${idx + 1}",
                item = item,
                faPool = faPool,
                promptFa = "آزمون فوری: معنی «${item.target}» چیست؟"
            )?.let { result.add(it) }
        }

        // Batch 1: Teach items 0 & 1 -> immediately quiz items 0 & 1
        addIntro(0, teachItems[0])
        if (teachItems.size >= 2) {
            addIntro(1, teachItems[1])
        }
        addQuickCheck(0, teachItems[0])
        if (teachItems.size >= 2) {
            addQuickCheck(1, teachItems[1])
        }

        // Batch 2: Teach items 2 & 3 -> immediately quiz item 2 (and item 3 if present)
        if (teachItems.size >= 3) {
            addIntro(2, teachItems[2])
            if (teachItems.size >= 4) {
                addIntro(3, teachItems[3])
            }
            addQuickCheck(2, teachItems[2])
            if (teachItems.size >= 4) {
                addQuickCheck(3, teachItems[3])
            }
        }

        // Gentle Consolidation Finale (MatchingPairs on the EXACT words just taught!)
        val distinctPairs = teachItems.map { it.target to it.meaningFa }.distinctBy { it.first.lowercase() }
        if (distinctPairs.size >= 3) {
            result.add(
                Exercise.MatchingPairs(
                    id = "${lesson.id}_r1_match",
                    promptFa = "جمع‌بندی آموزش: کلماتی که الان یاد گرفتی را جفت کن",
                    pairs = distinctPairs.take(4),
                    grammarTipFa = "آفرین! هر ${distinctPairs.take(4).size} واژه این درس را با موفقیت یاد گرفتی."
                )
            )
        } else {
            val gentleExtra = lesson.exercises.firstOrNull {
                it is Exercise.WordBank || it is Exercise.FillBlank || it is Exercise.Listening
            }
            if (gentleExtra != null) {
                result.add(
                    when (gentleExtra) {
                        is Exercise.WordBank -> gentleExtra.copy(id = "${lesson.id}_r1_wb_wrap")
                        is Exercise.FillBlank -> gentleExtra.copy(id = "${lesson.id}_r1_fb_wrap")
                        is Exercise.Listening -> gentleExtra.copy(id = "${lesson.id}_r1_lis_wrap")
                        else -> gentleExtra
                    }
                )
            }
        }

        return result.distinctBy { it.id }
    }

    // -------------------------------------------------------------------------
    // ROUND 2: Active Meaning Quiz (Target->FA + FA->Target + Listening + Match)
    // -------------------------------------------------------------------------
    private fun buildRound2MeaningAndListeningQuiz(
        lesson: LessonItem,
        items: List<RichLessonItem>,
        enPool: List<String>,
        faPool: List<String>,
        languageNameFa: String
    ): List<Exercise> {
        val result = mutableListOf<Exercise>()
        val usedTargets = mutableSetOf<String>()

        // 1. Direct Meaning Check (Target -> FA) on item 0
        items.firstOrNull()?.let { item ->
            makeForwardChoice(
                id = "${lesson.id}_r2_fwd1",
                item = item,
                faPool = faPool,
                promptFa = "معنی دقیق این عبارت چیست؟"
            )?.let {
                result.add(it)
                usedTargets.add(item.target.lowercase())
            }
        }

        // 2. Reverse Recall (FA -> Target) on item 1 (or 0)
        val revItem1 = items.firstOrNull { it.target.lowercase() !in usedTargets } ?: items.firstOrNull()
        revItem1?.let { item ->
            makeReverseChoice("${lesson.id}_r2_rev1", item.target, item.meaningFa, enPool, languageNameFa)?.let {
                result.add(it)
                usedTargets.add(item.target.lowercase())
            }
        }

        // 3. Audio-Only Listening Comprehension on item 2 (or fresh item)
        val lisItem = items.firstOrNull { it.target.lowercase() !in usedTargets } ?: items.firstOrNull()
        lisItem?.let { item ->
            makeListening("${lesson.id}_r2_lis1", item.target, item.meaningFa, faPool)?.let {
                result.add(it)
                usedTargets.add(item.target.lowercase())
            }
        }

        // 4. Reverse Recall #2 (FA -> Target) on item 3 (or 0)
        val revItem2 = items.firstOrNull { it.target.lowercase() !in usedTargets }
            ?: items.getOrNull(2)
            ?: items.firstOrNull()
        revItem2?.let { item ->
            makeReverseChoice("${lesson.id}_r2_rev2", item.target, item.meaningFa, enPool, languageNameFa)?.let {
                result.add(it)
                usedTargets.add(item.target.lowercase())
            }
        }

        // 5. Fast MatchingPairs OR WordBank / FillBlank consolidation
        val distinctPairs = items.map { it.target to it.meaningFa }.distinctBy { it.first.lowercase() }
        if (distinctPairs.size >= 3) {
            result.add(
                Exercise.MatchingPairs(
                    id = "${lesson.id}_r2_match",
                    promptFa = "آزمون سرعت: تمام واژگان این درس را به معنی فارسی وصل کن",
                    pairs = distinctPairs.take(4),
                    grammarTipFa = "عالی! الان معنی کلمات را در هر دو جهت مسلط شدی و آماده مرحله «املا» هستی."
                )
            )
        } else {
            val wb = lesson.exercises.filterIsInstance<Exercise.WordBank>().firstOrNull()
            if (wb != null) {
                result.add(wb.copy(id = "${lesson.id}_r2_wb1"))
            } else {
                lesson.exercises.filterIsInstance<Exercise.FillBlank>().firstOrNull()?.let { fb ->
                    result.add(fb.copy(id = "${lesson.id}_r2_fb1"))
                }
            }
        }

        return result.distinctBy { it.id }.take(5)
    }

    // -------------------------------------------------------------------------
    // ROUND 3: Spelling / Dictation (املا) + Sentence Construction + Speaking
    // -------------------------------------------------------------------------
    private fun buildRound3SpellingAndProduction(
        lesson: LessonItem,
        items: List<RichLessonItem>,
        enPool: List<String>,
        faPool: List<String>,
        languageNameFa: String
    ): List<Exercise> {
        val result = mutableListOf<Exercise>()
        val usedSpelling = mutableSetOf<String>()

        // 1. Spelling #1 (املا #۱): Prefer concise 1..5 word item or lesson's own TypeTranslation
        val existingType1 = lesson.exercises.filterIsInstance<Exercise.TypeTranslation>().firstOrNull()
        if (existingType1 != null) {
            result.add(existingType1.copy(id = "${lesson.id}_r3_spell1"))
            usedSpelling.add(existingType1.targetText.lowercase())
        } else {
            val spell1 = items.firstOrNull { it.target.split(" ").size in 1..4 } ?: items.firstOrNull()
            if (spell1 != null) {
                result.add(makeTypeTranslation("${lesson.id}_r3_spell1", spell1, languageNameFa))
                usedSpelling.add(spell1.target.lowercase())
            }
        }

        // 2. Grammar / Context Drill (FillBlank or WordBank)
        val existingFill = lesson.exercises.filterIsInstance<Exercise.FillBlank>().firstOrNull()
        if (existingFill != null) {
            result.add(existingFill.copy(id = "${lesson.id}_r3_fb1"))
        } else {
            val phraseItem = items.firstOrNull { it.target.split(" ").size in 2..14 }
            val generatedFb = phraseItem?.let {
                makeGeneratedFillBlank("${lesson.id}_r3_fb_gen", it.target, it.meaningFa, enPool)
            }
            if (generatedFb != null) {
                result.add(generatedFb)
            } else {
                items.firstOrNull { it.target.lowercase() !in usedSpelling }?.let { item ->
                    makeListening("${lesson.id}_r3_lis1", item.target, item.meaningFa, faPool)?.let { result.add(it) }
                }
            }
        }

        // 3. Spelling #2 (املا #۲): Second distinct taught item from this lesson!
        val spell2 = items.firstOrNull {
            it.target.lowercase() !in usedSpelling && it.target.split(" ").size in 1..6
        } ?: items.firstOrNull { it.target.lowercase() !in usedSpelling }
        if (spell2 != null) {
            result.add(makeTypeTranslation("${lesson.id}_r3_spell2", spell2, languageNameFa))
            usedSpelling.add(spell2.target.lowercase())
        }

        // 4. Sentence Construction (WordBank)
        val existingWb = lesson.exercises.filterIsInstance<Exercise.WordBank>().firstOrNull()
        if (existingWb != null) {
            result.add(existingWb.copy(id = "${lesson.id}_r3_wb1"))
        } else {
            val multiItem = items.lastOrNull { it.target.split(" ").size in 2..11 }
                ?: items.firstOrNull { it.target.split(" ").size >= 2 }
            if (multiItem != null) {
                result.add(makeWordBank("${lesson.id}_r3_wb_gen", multiItem.target, multiItem.meaningFa, enPool))
            } else {
                items.getOrNull(2)?.let { item ->
                    makeForwardChoice("${lesson.id}_r3_fwd_alt", item, faPool, "معنی «${item.target}» چیست؟")?.let {
                        result.add(it)
                    }
                }
            }
        }

        // 5. Active Speaking (Connect spelling to native pronunciation!)
        val existingSpeak = lesson.exercises.filterIsInstance<Exercise.Speaking>().firstOrNull()
        if (existingSpeak != null) {
            result.add(existingSpeak.copy(id = "${lesson.id}_r3_spk1"))
        } else {
            val speakItem = items.lastOrNull { it.target.split(" ").size in 2..8 } ?: items.firstOrNull()
            if (speakItem != null) {
                result.add(
                    Exercise.Speaking(
                        id = "${lesson.id}_r3_spk_gen",
                        promptFa = "با صدای بلند و واضح تلفظ کن",
                        targetText = speakItem.target,
                        meaningFa = speakItem.meaningFa,
                        grammarTipFa = "بلند خواندن همراه با تمرین املا، کلمه را برای همیشه در حافظه تثبیت می‌کند."
                    )
                )
            }
        }

        return result.distinctBy { it.id }.take(5)
    }

    // -------------------------------------------------------------------------
    // ROUND 4: Golden Mastery Exam 🏆
    // Combines: Meaning (Target->FA + FA->Target) + Pure Listening + Context
    //           + Double Spelling (املا x2) + Capstone Speaking!
    // -------------------------------------------------------------------------
    private fun buildRound4GoldenMastery(
        lesson: LessonItem,
        items: List<RichLessonItem>,
        enPool: List<String>,
        faPool: List<String>,
        languageNameFa: String
    ): List<Exercise> {
        val result = mutableListOf<Exercise>()
        val usedTyping = mutableSetOf<String>()

        // 1. Direct Meaning Check (این کلمه چی میشه؟ — Target -> FA)
        items.firstOrNull()?.let { item ->
            makeForwardChoice(
                id = "${lesson.id}_r4_fwd1",
                item = item,
                faPool = faPool,
                promptFa = "آزمون طلایی: معنی «${item.target}» چیست؟"
            )?.let { result.add(it) }
        }

        // 2. Audio-Only Listening Check (درک شنیداری بدون متن)
        val listenItem = items.getOrNull(1) ?: items.lastOrNull()
        listenItem?.let { item ->
            makeListening("${lesson.id}_r4_lis1", item.target, item.meaningFa, faPool)?.let { result.add(it) }
        }

        // 3. Spelling #1 (املای اول — TypeTranslation)
        val existingType = lesson.exercises.filterIsInstance<Exercise.TypeTranslation>().firstOrNull()
        if (existingType != null) {
            result.add(existingType.copy(id = "${lesson.id}_r4_spell1"))
            usedTyping.add(existingType.targetText.lowercase())
        } else {
            val shortSpell1 = items.firstOrNull { it.target.split(" ").size in 1..5 } ?: items.firstOrNull()
            if (shortSpell1 != null) {
                result.add(makeTypeTranslation("${lesson.id}_r4_spell1", shortSpell1, languageNameFa))
                usedTyping.add(shortSpell1.target.lowercase())
            }
        }

        // 4. Reverse Recall (فارسی به زبان مقصد — FA -> Target)
        val revItem = items.firstOrNull { it.target.lowercase() !in usedTyping } ?: items.lastOrNull()
        revItem?.let { item ->
            makeReverseChoice("${lesson.id}_r4_rev1", item.target, item.meaningFa, enPool, languageNameFa)?.let {
                result.add(it)
            }
        }

        // 5. Context Mastery (FillBlank or WordBank — کاربرد واقعی در جمله)
        val contextFill = lesson.exercises.filterIsInstance<Exercise.FillBlank>().firstOrNull()
        val contextWb = lesson.exercises.filterIsInstance<Exercise.WordBank>().firstOrNull()
        when {
            contextWb != null -> result.add(contextWb.copy(id = "${lesson.id}_r4_ctx_wb"))
            contextFill != null -> result.add(contextFill.copy(id = "${lesson.id}_r4_ctx_fb"))
            else -> {
                val multi = items.firstOrNull { it.target.split(" ").size in 2..10 }
                if (multi != null) {
                    result.add(makeWordBank("${lesson.id}_r4_ctx_wb_gen", multi.target, multi.meaningFa, enPool))
                }
            }
        }

        // 6. Spelling #2 (املای دوم — TypeTranslation on another taught item)
        val spell2 = items.firstOrNull {
            it.target.lowercase() !in usedTyping && it.target.split(" ").size in 1..6
        } ?: items.firstOrNull { it.target.lowercase() !in usedTyping }
        if (spell2 != null) {
            result.add(makeTypeTranslation("${lesson.id}_r4_spell2", spell2, languageNameFa))
            usedTyping.add(spell2.target.lowercase())
        }

        // 7. Capstone Speaking Finale (تلفظ طلایی نهایی 🏆)
        val existingSpeak = lesson.exercises.filterIsInstance<Exercise.Speaking>().firstOrNull()
        if (existingSpeak != null) {
            result.add(
                existingSpeak.copy(
                    id = "${lesson.id}_r4_spk1",
                    promptFa = "چالش نهایی طلایی: با اعتمادبه‌نفس و لحن طبیعی بخوان 🏆"
                )
            )
        } else {
            val speakItem = items.firstOrNull { it.target.split(" ").size in 2..14 } ?: items.firstOrNull()
            if (speakItem != null) {
                result.add(
                    Exercise.Speaking(
                        id = "${lesson.id}_r4_spk_gen",
                        promptFa = "چالش نهایی طلایی: با اعتمادبه‌نفس و لحن طبیعی بخوان 🏆",
                        targetText = speakItem.target,
                        meaningFa = speakItem.meaningFa,
                        grammarTipFa = "آفرین! با این چالش تاج طلایی این درس را فتح می‌کنی 🏆"
                    )
                )
            }
        }

        return result.distinctBy { it.id }.take(7)
    }

    // -------------------------------------------------------------------------
    // Verified Pair & Rich Item Extraction (Zero invented translations!)
    // -------------------------------------------------------------------------

    internal fun extractVerifiedPairs(lesson: LessonItem): List<Pair<String, String>> =
        extractRichLessonItems(lesson).map { it.target to it.meaningFa }

    internal fun extractRichLessonItems(lesson: LessonItem): List<RichLessonItem> {
        val seen = linkedMapOf<String, RichLessonItem>()
        fun add(
            enRaw: String,
            faRaw: String,
            tipRaw: String = "",
            acceptedRaw: List<String> = emptyList()
        ) {
            val en = enRaw.trim()
            val fa = faRaw.trim()
            if (en.isBlank() || fa.isBlank()) return
            val key = en.lowercase()
            val existing = seen[key]
            val mergedAccepted = ((existing?.acceptedAnswers.orEmpty()) + acceptedRaw + listOf(en, en.lowercase()))
                .map { it.trim() }
                .filter { it.isNotBlank() }
                .distinctBy { it.lowercase() }
            val bestTip = when {
                existing != null && existing.tipFa.length >= tipRaw.trim().length -> existing.tipFa
                tipRaw.isNotBlank() -> tipRaw.trim()
                else -> existing?.tipFa.orEmpty()
            }
            if (existing == null) {
                seen[key] = RichLessonItem(
                    target = en,
                    meaningFa = fa,
                    tipFa = bestTip,
                    acceptedAnswers = mergedAccepted
                )
            } else {
                seen[key] = existing.copy(
                    tipFa = bestTip,
                    acceptedAnswers = mergedAccepted
                )
            }
        }

        lesson.exercises.forEach { ex ->
            when (ex) {
                is Exercise.VocabIntro -> add(ex.targetText, ex.meaningFa, ex.grammarTipFa)
                is Exercise.MatchingPairs -> ex.pairs.forEach { (en, fa) -> add(en, fa, ex.grammarTipFa) }
                is Exercise.MultipleChoice -> if (!ex.isReverseFaToEn) {
                    add(ex.targetText, ex.correctAnswer, ex.grammarTipFa)
                } else {
                    add(ex.correctAnswer, ex.targetText, ex.grammarTipFa)
                }
                is Exercise.Listening -> add(ex.targetText, ex.correctAnswer, ex.grammarTipFa)
                is Exercise.WordBank -> add(ex.correctAnswer, extractQuotedPersian(ex.promptFa), ex.grammarTipFa)
                is Exercise.TypeTranslation -> add(
                    ex.targetText,
                    extractQuotedPersian(ex.promptFa),
                    ex.grammarTipFa,
                    ex.acceptedAnswers
                )
                is Exercise.Speaking -> add(ex.targetText, ex.meaningFa, ex.grammarTipFa)
                is Exercise.FillBlank -> add(ex.targetText, ex.translationFa, ex.grammarTipFa)
            }
        }
        return seen.values.toList()
    }

    private fun extractQuotedPersian(promptFa: String): String {
        val start = promptFa.indexOf('«')
        val end = promptFa.lastIndexOf('»')
        return if (start >= 0 && end > start + 1) {
            promptFa.substring(start + 1, end).trim()
        } else {
            ""
        }
    }

    private fun makeForwardChoice(
        id: String,
        item: RichLessonItem,
        faPool: List<String>,
        promptFa: String
    ): Exercise.MultipleChoice? {
        val distractors = faPool
            .filter { it.trim() != item.meaningFa.trim() }
            .distinct()
            .take(3)
        if (distractors.isEmpty()) return null

        return Exercise.MultipleChoice(
            id = id,
            promptFa = promptFa,
            targetText = item.target,
            options = (listOf(item.meaningFa) + distractors).distinct(),
            correctAnswer = item.meaningFa,
            grammarTipFa = item.tipFa.ifBlank { "«${item.target}» به معنی «${item.meaningFa}» است." },
            speakTarget = true,
            isReverseFaToEn = false
        )
    }

    private fun makeReverseChoice(
        id: String,
        correctEn: String,
        promptFaMeaning: String,
        enPool: List<String>,
        languageNameFa: String
    ): Exercise.MultipleChoice? {
        val targetWordCount = correctEn.split(" ").size
        val distractors = enPool
            .filter { !it.equals(correctEn, ignoreCase = true) }
            .sortedBy { kotlin.math.abs(it.split(" ").size - targetWordCount) }
            .distinctBy { it.lowercase() }
            .take(3)
        if (distractors.isEmpty()) return null

        return Exercise.MultipleChoice(
            id = id,
            promptFa = "معادل $languageNameFa این عبارت کدام است؟",
            targetText = promptFaMeaning,
            options = (listOf(correctEn) + distractors).distinct(),
            correctAnswer = correctEn,
            grammarTipFa = "«$promptFaMeaning» به $languageNameFa می‌شود «$correctEn».",
            speakTarget = false,
            isReverseFaToEn = true
        )
    }

    private fun makeListening(
        id: String,
        targetEn: String,
        correctFa: String,
        faPool: List<String>
    ): Exercise.Listening? {
        val distractors = faPool
            .filter { it != correctFa }
            .distinct()
            .take(3)
        if (distractors.isEmpty()) return null

        return Exercise.Listening(
            id = id,
            promptFa = "گوش دهید و معنی دقیق را انتخاب کنید",
            targetText = targetEn,
            options = (listOf(correctFa) + distractors).distinct(),
            correctAnswer = correctFa,
            grammarTipFa = "عبارت پخش‌شده: «$targetEn» = $correctFa."
        )
    }

    private fun makeWordBank(
        id: String,
        targetEn: String,
        persianMeaning: String,
        enPool: List<String>
    ): Exercise.WordBank {
        val tokens = targetEn.split(" ").filter { it.isNotBlank() }
        val tokenSetLower = tokens.map { it.lowercase() }.toSet()
        val distractors = enPool
            .flatMap { it.split(" ") }
            .map { it.trim(',', '.', '!', '?') }
            .filter { it.isNotBlank() && it.lowercase() !in tokenSetLower }
            .distinctBy { it.lowercase() }
            .take(2)
        return Exercise.WordBank(
            id = id,
            promptFa = "بسازید: «$persianMeaning»",
            targetText = targetEn,
            orderedTokens = tokens,
            distractors = distractors,
            grammarTipFa = "ساختار صحیح: $targetEn."
        )
    }

    private fun makeGeneratedFillBlank(
        id: String,
        targetEn: String,
        persianMeaning: String,
        enPool: List<String>
    ): Exercise.FillBlank? {
        val words = targetEn.split(" ").filter { it.isNotBlank() }
        if (words.size < 2) return null
        val blankIdx = words.indices.maxByOrNull { words[it].length } ?: return null
        val rawWord = words[blankIdx]
        val cleanCorrect = rawWord.trim(',', '.', '!', '?')
        if (cleanCorrect.length < 2) return null
        val suffixPunct = rawWord.removePrefix(cleanCorrect)
        val sentenceWithBlank = words.mapIndexed { idx, w ->
            if (idx == blankIdx) "___$suffixPunct" else w
        }.joinToString(" ")

        val distractors = enPool
            .flatMap { it.split(" ") }
            .map { it.trim(',', '.', '!', '?') }
            .filter { it.length >= 2 && !it.equals(cleanCorrect, ignoreCase = true) }
            .distinctBy { it.lowercase() }
            .take(3)
        if (distractors.size < 2) return null

        return Exercise.FillBlank(
            id = id,
            promptFa = "کلمه جاافتاده را کامل کنید",
            sentenceWithBlank = sentenceWithBlank,
            translationFa = persianMeaning,
            options = (listOf(cleanCorrect) + distractors).distinct(),
            correctAnswer = cleanCorrect,
            grammarTipFa = "جمله کامل: $targetEn ($persianMeaning)."
        )
    }

    private fun makeTypeTranslation(
        id: String,
        item: RichLessonItem,
        languageNameFa: String
    ): Exercise.TypeTranslation {
        val targetEn = item.target
        val persianMeaning = item.meaningFa
        val firstWord = targetEn.split(" ").firstOrNull().orEmpty()
        val firstChar = firstWord.firstOrNull()?.toString().orEmpty()
        val wordCount = targetEn.split(" ").filter { it.isNotBlank() }.size
        val hint = if (wordCount <= 1) {
            "املای دقیق ($firstChar...)"
        } else {
            "$wordCount بخش (شروع با «$firstChar...»)"
        }
        return Exercise.TypeTranslation(
            id = id,
            promptFa = "املا به $languageNameFa بنویسید: «$persianMeaning»",
            targetText = targetEn,
            acceptedAnswers = item.acceptedAnswers.ifEmpty { listOf(targetEn, targetEn.lowercase()) },
            hintFa = hint,
            grammarTipFa = item.tipFa.ifBlank { "املای صحیح: $targetEn." }
        )
    }
}
