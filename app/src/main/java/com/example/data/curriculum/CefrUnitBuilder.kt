package com.example.data.curriculum

import com.example.data.model.Exercise
import com.example.data.model.LessonIconType
import com.example.data.model.LessonItem
import com.example.data.model.UnitItem

/**
 * Compact, type-safe pedagogical data blueprints for CEFR units (A2–C2).
 * Each blueprint builds 5 gently-scaffolded Duolingo-style lessons:
 * - Lesson 1 (STAR): Introduces core single words FIRST ("واژه جدید") -> Matching -> First WordBank
 * - Lesson 2 (GRAMMAR): Grammar fill-blanks -> Grammar WordBank -> Context check
 * - Lesson 3 (HEADPHONES): Listening comprehension -> Dialogue fill-blank -> Speaking
 * - Lesson 4 (BOOK): Introduces second vocab set FIRST ("واژه جدید") -> Matching -> Active Writing
 * - Lesson 5 (TROPHY): Unit mastery synthesis across vocab, listening, sentence building & speaking
 * Plus a 5-question Timed Unit Boss Challenge.
 */
internal data class GrammarDrill(
    val sentenceWithBlank: String,
    val translationFa: String,
    val correct: String,
    val distractors: List<String>,
    val tipFa: String
)

internal data class SentenceBuild(
    val promptFa: String,
    val tokens: List<String>,
    val distractors: List<String>,
    val tipFa: String
)

internal data class AudioChoice(
    val targetEn: String,
    val correctFa: String,
    val wrongFa: List<String>,
    val tipFa: String
)

internal data class WritingDrill(
    val promptFa: String,
    val targetEn: String,
    val accepted: List<String>,
    val hintFa: String,
    val tipFa: String
)

internal data class SpeakDrill(
    val targetEn: String,
    val meaningFa: String,
    val tipFa: String
)

internal data class CefrUnitBlueprint(
    val id: String,
    val number: Int,
    val titleFa: String,
    val subtitleFa: String,
    val grammarGuideFa: String,
    val timedTitleFa: String,
    val timedSeconds: Int = 90,
    val lessonTitles: List<Pair<String, String>>, // 5 pairs of (titleFa, topicFa)
    val vocabSetA: List<Pair<String, String>>,    // 4 EN -> FA pairs (Lesson 1)
    val vocabSetB: List<Pair<String, String>>,    // 4 EN -> FA pairs (Lesson 4)
    val grammarDrills: List<GrammarDrill>,        // 4 distinct grammar fill-blanks
    val sentenceBuilds: List<SentenceBuild>,      // 4 distinct word-bank sentences
    val audioChoices: List<AudioChoice>,          // 3 distinct listening/context MCQs
    val writingDrills: List<WritingDrill>,        // 2 distinct typing translations
    val speakDrills: List<SpeakDrill>,            // 2 distinct speaking practices
    val languageNameFa: String = "انگلیسی"
) {
    private fun vocabDistractorsFor(
        correctFa: String,
        primaryPool: List<Pair<String, String>>,
        fallbackPool: List<Pair<String, String>>
    ): List<String> =
        (primaryPool + fallbackPool)
            .map { it.second }
            .filter { it != correctFa }
            .distinct()
            .take(3)

    private fun safeDistractors(tokens: List<String>, distractors: List<String>): List<String> {
        val tokenLowers = tokens.map { it.lowercase() }.toSet()
        return distractors.filter { it.lowercase() !in tokenLowers }.distinctBy { it.lowercase() }
    }

    fun build(): UnitItem {
        val t1 = lessonTitles.getOrElse(0) { "واژگان پایه" to "آشنایی و درک مفاهیم" }
        val t2 = lessonTitles.getOrElse(1) { "قواعد و ساختار" to "گرامر کلیدی یونیت" }
        val t3 = lessonTitles.getOrElse(2) { "شنیداری و مکالمه" to "درک گفتار واقعی" }
        val t4 = lessonTitles.getOrElse(3) { "واژگان تکمیلی و نوشتار" to "تولید فعال جمله" }
        val t5 = lessonTitles.getOrElse(4) { "کاربرد واقعی و یادآوری فعال" to "ترجمه معکوس و مکالمه زنده" }
        val t6 = lessonTitles.getOrElse(5) { "آزمون استادی یونیت $number" to "تسلط جامع بر واژگان، گرامر و گفتار" }

        val g0 = grammarDrills[0]
        val g1 = grammarDrills[1]
        val g2 = grammarDrills[2]
        val g3 = grammarDrills[3]

        val s0 = sentenceBuilds[0]
        val s1 = sentenceBuilds[1]
        val s2 = sentenceBuilds[2]
        val s3 = sentenceBuilds[3]

        val a0 = audioChoices[0]
        val a1 = audioChoices[1]
        val a2 = audioChoices[2]

        val w0 = writingDrills[0]
        val w1 = writingDrills[1]

        val sp0 = speakDrills[0]
        val sp1 = speakDrills[1]

        val vA0 = vocabSetA[0]
        val vA1 = vocabSetA[1]
        val vA2 = vocabSetA.getOrElse(2) { vA0 }
        val vA3 = vocabSetA.getOrElse(3) { vA1 }
        val vB0 = vocabSetB[0]
        val vB1 = vocabSetB[1]
        val vB2 = vocabSetB.getOrElse(2) { vB0 }
        val vB3 = vocabSetB.getOrElse(3) { vB1 }

        val allEnVocab = (vocabSetA + vocabSetB).map { it.first }.distinct()

        fun reverseEnDistractors(correctEn: String): List<String> =
            allEnVocab.filter { !it.equals(correctEn, ignoreCase = true) }.distinct().take(3)

        // Lesson 1: Gentle Core Vocabulary Introduction (Single Words -> Match -> First Short Build)
        val lesson1 = LessonItem(
            id = "${id}_l1",
            unitId = id,
            orderIndex = 0,
            titleFa = t1.first,
            topicFa = t1.second,
            iconType = LessonIconType.STAR,
            exercises = listOf(
                Exercise.MultipleChoice(
                    id = "${id}_l1_q1",
                    promptFa = "واژه جدید: معنی این کلمه چیست؟",
                    targetText = vA0.first,
                    options = (listOf(vA0.second) + vocabDistractorsFor(vA0.second, vocabSetA, vocabSetB)).distinct().take(4),
                    correctAnswer = vA0.second,
                    grammarTipFa = "«${vA0.first}» یکی از واژگان کلیدی این یونیت به معنی «${vA0.second}» است."
                ),
                Exercise.MultipleChoice(
                    id = "${id}_l1_q2",
                    promptFa = "واژه جدید: معادل فارسی این کلمه کدام است؟",
                    targetText = vA1.first,
                    options = (listOf(vA1.second) + vocabDistractorsFor(vA1.second, vocabSetA, vocabSetB)).distinct().take(4),
                    correctAnswer = vA1.second,
                    grammarTipFa = "«${vA1.first}» یعنی «${vA1.second}»."
                ),
                Exercise.MatchingPairs(
                    id = "${id}_l1_q3",
                    promptFa = "واژگان پایه این درس را به معادل فارسی وصل کنید",
                    pairs = vocabSetA,
                    grammarTipFa = "مرور جفت‌واژه‌ها کلمات جدید را در حافظه بلندمدت تثبیت می‌کند."
                ),
                Exercise.WordBank(
                    id = "${id}_l1_q4",
                    promptFa = "جمله را به $languageNameFa بسازید: «${s0.promptFa}»",
                    targetText = s0.tokens.joinToString(" "),
                    orderedTokens = s0.tokens,
                    distractors = safeDistractors(s0.tokens, s0.distractors),
                    grammarTipFa = s0.tipFa
                )
            )
        )

        // Lesson 2: CEFR Grammar Focus (GRAMMAR)
        val lesson2 = LessonItem(
            id = "${id}_l2",
            unitId = id,
            orderIndex = 1,
            titleFa = t2.first,
            topicFa = t2.second,
            iconType = LessonIconType.GRAMMAR,
            exercises = listOf(
                Exercise.FillBlank(
                    id = "${id}_l2_q1",
                    promptFa = "جای خالی را با شکل صحیح کامل کنید",
                    sentenceWithBlank = g0.sentenceWithBlank,
                    translationFa = g0.translationFa,
                    options = (listOf(g0.correct) + g0.distractors).distinct().take(4),
                    correctAnswer = g0.correct,
                    grammarTipFa = g0.tipFa
                ),
                Exercise.FillBlank(
                    id = "${id}_l2_q2",
                    promptFa = "گزینه درست گرامری را انتخاب کنید",
                    sentenceWithBlank = g1.sentenceWithBlank,
                    translationFa = g1.translationFa,
                    options = (listOf(g1.correct) + g1.distractors).distinct().take(4),
                    correctAnswer = g1.correct,
                    grammarTipFa = g1.tipFa
                ),
                Exercise.WordBank(
                    id = "${id}_l2_q3",
                    promptFa = "با رعایت گرامر بسازید: «${s1.promptFa}»",
                    targetText = s1.tokens.joinToString(" "),
                    orderedTokens = s1.tokens,
                    distractors = safeDistractors(s1.tokens, s1.distractors),
                    grammarTipFa = s1.tipFa
                ),
                Exercise.MultipleChoice(
                    id = "${id}_l2_q4",
                    promptFa = "معنی دقیق این جمله چیست؟",
                    targetText = a0.targetEn,
                    options = (listOf(a0.correctFa) + a0.wrongFa).distinct().take(4),
                    correctAnswer = a0.correctFa,
                    grammarTipFa = a0.tipFa
                )
            )
        )

        // Lesson 3: Listening & Real Dialogue Speaking (HEADPHONES)
        val lesson3 = LessonItem(
            id = "${id}_l3",
            unitId = id,
            orderIndex = 2,
            titleFa = t3.first,
            topicFa = t3.second,
            iconType = LessonIconType.HEADPHONES,
            exercises = listOf(
                Exercise.Listening(
                    id = "${id}_l3_q1",
                    promptFa = "گوش دهید و معنی دقیق را انتخاب کنید",
                    targetText = a1.targetEn,
                    options = (listOf(a1.correctFa) + a1.wrongFa).distinct().take(4),
                    correctAnswer = a1.correctFa,
                    grammarTipFa = a1.tipFa
                ),
                Exercise.FillBlank(
                    id = "${id}_l3_q2",
                    promptFa = "مکالمه زیر را کامل کنید",
                    sentenceWithBlank = g2.sentenceWithBlank,
                    translationFa = g2.translationFa,
                    options = (listOf(g2.correct) + g2.distractors).distinct().take(4),
                    correctAnswer = g2.correct,
                    grammarTipFa = g2.tipFa
                ),
                Exercise.WordBank(
                    id = "${id}_l3_q3",
                    promptFa = "جمله مکالمه را بسازید: «${s2.promptFa}»",
                    targetText = s2.tokens.joinToString(" "),
                    orderedTokens = s2.tokens,
                    distractors = safeDistractors(s2.tokens, s2.distractors),
                    grammarTipFa = s2.tipFa
                ),
                Exercise.Speaking(
                    id = "${id}_l3_q4",
                    promptFa = "با صدای بلند و تلفظ طبیعی بخوانید",
                    targetText = sp0.targetEn,
                    meaningFa = sp0.meaningFa,
                    grammarTipFa = sp0.tipFa
                )
            )
        )

        // Lesson 4: Expanded Vocabulary & Active Writing (BOOK)
        val lesson4 = LessonItem(
            id = "${id}_l4",
            unitId = id,
            orderIndex = 3,
            titleFa = t4.first,
            topicFa = t4.second,
            iconType = LessonIconType.BOOK,
            exercises = listOf(
                Exercise.MultipleChoice(
                    id = "${id}_l4_q1",
                    promptFa = "واژه جدید: معنی این واژه چیست؟",
                    targetText = vB0.first,
                    options = (listOf(vB0.second) + vocabDistractorsFor(vB0.second, vocabSetB, vocabSetA)).distinct().take(4),
                    correctAnswer = vB0.second,
                    grammarTipFa = "«${vB0.first}» یعنی «${vB0.second}»."
                ),
                Exercise.MatchingPairs(
                    id = "${id}_l4_q2",
                    promptFa = "واژگان تکمیلی این یونیت را جفت کنید",
                    pairs = vocabSetB,
                    grammarTipFa = "تثبیت دایره لغت باعث درک سریع‌تر متون و مکالمات واقعی می‌شود."
                ),
                Exercise.FillBlank(
                    id = "${id}_l4_q3",
                    promptFa = "جای خالی را با دقت پر کنید",
                    sentenceWithBlank = g3.sentenceWithBlank,
                    translationFa = g3.translationFa,
                    options = (listOf(g3.correct) + g3.distractors).distinct().take(4),
                    correctAnswer = g3.correct,
                    grammarTipFa = g3.tipFa
                ),
                Exercise.TypeTranslation(
                    id = "${id}_l4_q4",
                    promptFa = "به $languageNameFa بنویسید: «${w0.promptFa}»",
                    targetText = w0.targetEn,
                    acceptedAnswers = w0.accepted,
                    hintFa = w0.hintFa,
                    grammarTipFa = w0.tipFa
                )
            )
        )

        // Lesson 5: Real-World Application & Active Reverse Recall (CHAT)
        val lesson5 = LessonItem(
            id = "${id}_l5",
            unitId = id,
            orderIndex = 4,
            titleFa = t5.first,
            topicFa = t5.second,
            iconType = LessonIconType.CHAT,
            exercises = listOf(
                Exercise.MultipleChoice(
                    id = "${id}_l5_q1",
                    promptFa = "واژه جدید: معنی دقیق این واژه کدام است؟",
                    targetText = vA2.first,
                    options = (listOf(vA2.second) + vocabDistractorsFor(vA2.second, vocabSetA, vocabSetB)).distinct().take(4),
                    correctAnswer = vA2.second,
                    grammarTipFa = "«${vA2.first}» در مکالمه و متن به معنی «${vA2.second}» است."
                ),
                Exercise.MultipleChoice(
                    id = "${id}_l5_q2",
                    promptFa = "معادل $languageNameFa این عبارت کدام است؟",
                    targetText = vB2.second,
                    options = (listOf(vB2.first) + reverseEnDistractors(vB2.first)).distinct().take(4),
                    correctAnswer = vB2.first,
                    grammarTipFa = "«${vB2.second}» به $languageNameFa می‌شود «${vB2.first}».",
                    speakTarget = false,
                    isReverseFaToEn = true
                ),
                Exercise.Listening(
                    id = "${id}_l5_q3",
                    promptFa = "درک شنیداری کاربردی: جمله را بشنوید و معنی را انتخاب کنید",
                    targetText = a0.targetEn,
                    options = (listOf(a0.correctFa) + a0.wrongFa).distinct().take(4),
                    correctAnswer = a0.correctFa,
                    grammarTipFa = a0.tipFa
                ),
                Exercise.MultipleChoice(
                    id = "${id}_l5_q4",
                    promptFa = "معادل $languageNameFa این مفهوم چیست؟",
                    targetText = vA3.second,
                    options = (listOf(vA3.first) + reverseEnDistractors(vA3.first)).distinct().take(4),
                    correctAnswer = vA3.first,
                    grammarTipFa = "«${vA3.second}» = «${vA3.first}».",
                    speakTarget = false,
                    isReverseFaToEn = true
                ),
                Exercise.Speaking(
                    id = "${id}_l5_q5",
                    promptFa = "با لحن طبیعی و روان در مکالمه بگویید",
                    targetText = sp0.targetEn,
                    meaningFa = sp0.meaningFa,
                    grammarTipFa = sp0.tipFa
                )
            )
        )

        // Lesson 6: Unit Mastery Capstone (TROPHY)
        val lesson6 = LessonItem(
            id = "${id}_l6",
            unitId = id,
            orderIndex = 5,
            titleFa = t6.first,
            topicFa = t6.second,
            iconType = LessonIconType.TROPHY,
            exercises = listOf(
                Exercise.MultipleChoice(
                    id = "${id}_l6_q1",
                    promptFa = "معادل دقیق این واژه کدام است؟",
                    targetText = vB3.first,
                    options = (listOf(vB3.second) + vocabDistractorsFor(vB3.second, vocabSetB, vocabSetA)).distinct().take(4),
                    correctAnswer = vB3.second,
                    grammarTipFa = "عالی! «${vB3.first}» یعنی «${vB3.second}»."
                ),
                Exercise.Listening(
                    id = "${id}_l6_q2",
                    promptFa = "درک شنیداری نهایی یونیت:",
                    targetText = a2.targetEn,
                    options = (listOf(a2.correctFa) + a2.wrongFa).distinct().take(4),
                    correctAnswer = a2.correctFa,
                    grammarTipFa = a2.tipFa
                ),
                Exercise.WordBank(
                    id = "${id}_l6_q3",
                    promptFa = "این جمله را بسازید: «${s3.promptFa}»",
                    targetText = s3.tokens.joinToString(" "),
                    orderedTokens = s3.tokens,
                    distractors = safeDistractors(s3.tokens, s3.distractors),
                    grammarTipFa = s3.tipFa
                ),
                Exercise.TypeTranslation(
                    id = "${id}_l6_q4",
                    promptFa = "به $languageNameFa بنویسید: «${w1.promptFa}»",
                    targetText = w1.targetEn,
                    acceptedAnswers = w1.accepted,
                    hintFa = w1.hintFa,
                    grammarTipFa = w1.tipFa
                ),
                Exercise.Speaking(
                    id = "${id}_l6_q5",
                    promptFa = "جمله پایانی یونیت را با اعتمادبه‌نفس بخوانید",
                    targetText = sp1.targetEn,
                    meaningFa = sp1.meaningFa,
                    grammarTipFa = sp1.tipFa
                )
            )
        )

        // End-of-Unit Timed Boss Challenge (5 fast mixed drills)
        val timedExercises = listOf(
            Exercise.FillBlank(
                id = "${id}_t1",
                promptFa = "سرعت گرامر:",
                sentenceWithBlank = g1.sentenceWithBlank,
                translationFa = g1.translationFa,
                options = (listOf(g1.correct) + g1.distractors).distinct().take(4),
                correctAnswer = g1.correct,
                grammarTipFa = g1.tipFa
            ),
            Exercise.MultipleChoice(
                id = "${id}_t2",
                promptFa = "معنی سریع:",
                targetText = a2.targetEn,
                options = (listOf(a2.correctFa) + a2.wrongFa).distinct().take(4),
                correctAnswer = a2.correctFa,
                grammarTipFa = a2.tipFa
            ),
            Exercise.FillBlank(
                id = "${id}_t3",
                promptFa = "جای خالی سریع:",
                sentenceWithBlank = g2.sentenceWithBlank,
                translationFa = g2.translationFa,
                options = (listOf(g2.correct) + g2.distractors).distinct().take(4),
                correctAnswer = g2.correct,
                grammarTipFa = g2.tipFa
            ),
            Exercise.WordBank(
                id = "${id}_t4",
                promptFa = "سریع بسازید: «${s1.promptFa}»",
                targetText = s1.tokens.joinToString(" "),
                orderedTokens = s1.tokens,
                distractors = safeDistractors(s1.tokens, s1.distractors),
                grammarTipFa = s1.tipFa
            ),
            Exercise.FillBlank(
                id = "${id}_t5",
                promptFa = "ضربه نهایی چالش:",
                sentenceWithBlank = g3.sentenceWithBlank,
                translationFa = g3.translationFa,
                options = (listOf(g3.correct) + g3.distractors).distinct().take(4),
                correctAnswer = g3.correct,
                grammarTipFa = g3.tipFa
            )
        )

        return UnitItem(
            id = id,
            number = number,
            titleFa = titleFa,
            subtitleFa = subtitleFa,
            grammarGuideFa = grammarGuideFa,
            lessons = listOf(lesson1, lesson2, lesson3, lesson4, lesson5, lesson6),
            timedChallengeTitleFa = timedTitleFa,
            timedChallengeSeconds = timedSeconds,
            timedExercises = timedExercises
        )
    }
}
