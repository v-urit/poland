package com.example.data.curriculum

import com.example.data.model.Exercise
import com.example.data.model.LessonIconType
import com.example.data.model.LessonItem
import com.example.data.model.UnitItem

/**
 * Clean, lightweight exercise builders for True-Zero A1 paths across ALL languages.
 * Ensures every single beginner lesson follows genuine Duolingo i+1 scaffolding:
 * Single New Word -> Word Matching -> Audio Recognition -> Tiny Phrase Build -> Controlled Grammar/Speaking.
 * ZERO untaught words or above-level sentences ever leak into Unit 1.
 */
internal data class TrueZeroTerm(
    val target: String,
    val meaningFa: String,
    val tipFa: String,
    val acceptedTyping: List<String> = emptyList()
)

internal data class TrueZeroUnit1Spec(
    val unitId: String,
    val languageNameFa: String,
    val titleFa: String,
    val subtitleFa: String,
    val grammarGuideFa: String,
    val timedTitleFa: String,
    // Lesson 1: 4 fundamental single words (Hello, Bye, Yes, No)
    val hello: TrueZeroTerm,
    val bye: TrueZeroTerm,
    val yes: TrueZeroTerm,
    val no: TrueZeroTerm,
    // Lesson 2: 4 politeness essentials (Please, Thank you, Sorry, Excuse me)
    val please: TrueZeroTerm,
    val thankYou: TrueZeroTerm,
    val sorry: TrueZeroTerm,
    val excuseMe: TrueZeroTerm,
    val yesPleaseTokens: List<String>,
    val yesPleaseFa: String,
    val yesPleaseTipFa: String,
    val noThankYouTokens: List<String>,
    val noThankYouFa: String,
    val noThankYouTipFa: String,
    // Lesson 3: 4 time greetings (Good morning, Good evening, Good night, Welcome)
    val goodMorning: TrueZeroTerm,
    val goodEvening: TrueZeroTerm,
    val goodNight: TrueZeroTerm,
    val welcome: TrueZeroTerm,
    // Lesson 4: 3 simple check-in phrases (How are you?, I am fine, And you?)
    val howAreYou: TrueZeroTerm,
    val imFine: TrueZeroTerm,
    val andYou: TrueZeroTerm,
    val fineThanksTokens: List<String>,
    val fineThanksFa: String,
    val fineThanksTipFa: String,
    // Lesson 5 & 6: Controlled mini-dialogue using ONLY L1..L4 words
    val blankSentenceL5: String,
    val blankTranslationL5Fa: String,
    val blankCorrectL5: String,
    val blankDistractorsL5: List<String>,
    val blankTipL5Fa: String,
    val comboTokensL5: List<String>,
    val comboFaL5: String,
    val comboTipL5Fa: String,
    val blankSentenceL6: String,
    val blankTranslationL6Fa: String,
    val blankCorrectL6: String,
    val blankDistractorsL6: List<String>,
    val blankTipL6Fa: String,
    val finalSpeakTarget: String,
    val finalSpeakMeaningFa: String,
    val finalSpeakTipFa: String
)

internal object A1StepBuilder {

    fun newWord(
        id: String,
        en: String,
        fa: String,
        wrongFa: List<String>,
        tipFa: String
    ): Exercise.MultipleChoice = Exercise.MultipleChoice(
        id = id,
        promptFa = "واژه جدید: معنی این کلمه چیست؟",
        targetText = en,
        options = (listOf(fa) + wrongFa).distinct().take(4),
        correctAnswer = fa,
        grammarTipFa = tipFa
    )

    fun chooseMeaning(
        id: String,
        en: String,
        fa: String,
        wrongFa: List<String>,
        tipFa: String
    ): Exercise.MultipleChoice = Exercise.MultipleChoice(
        id = id,
        promptFa = "معنی صحیح این عبارت کدام است؟",
        targetText = en,
        options = (listOf(fa) + wrongFa).distinct().take(4),
        correctAnswer = fa,
        grammarTipFa = tipFa
    )

    fun reverseEn(
        id: String,
        fa: String,
        en: String,
        wrongEn: List<String>,
        tipFa: String,
        languageNameFa: String = "انگلیسی"
    ): Exercise.MultipleChoice = Exercise.MultipleChoice(
        id = id,
        promptFa = "معادل $languageNameFa این عبارت کدام است؟",
        targetText = fa,
        options = (listOf(en) + wrongEn).distinct().take(4),
        correctAnswer = en,
        grammarTipFa = tipFa,
        speakTarget = false,
        isReverseFaToEn = true
    )

    fun match(
        id: String,
        pairs: List<Pair<String, String>>,
        tipFa: String = "جفت کردن کلمات جدید آن‌ها را سریع در حافظه‌ات تثبیت می‌کند.",
        languageNameFa: String = "انگلیسی"
    ): Exercise.MatchingPairs = Exercise.MatchingPairs(
        id = id,
        promptFa = "هر کلمه $languageNameFa را به معادل فارسی وصل کنید",
        pairs = pairs,
        grammarTipFa = tipFa
    )

    fun listen(
        id: String,
        en: String,
        fa: String,
        wrongFa: List<String>,
        tipFa: String
    ): Exercise.Listening = Exercise.Listening(
        id = id,
        promptFa = "گوش دهید و معنی درست را انتخاب کنید",
        targetText = en,
        options = (listOf(fa) + wrongFa).distinct().take(4),
        correctAnswer = fa,
        grammarTipFa = tipFa
    )

    fun build(
        id: String,
        persianPrompt: String,
        tokens: List<String>,
        distractors: List<String>,
        tipFa: String
    ): Exercise.WordBank = Exercise.WordBank(
        id = id,
        promptFa = "بسازید: «$persianPrompt»",
        targetText = tokens.joinToString(" "),
        orderedTokens = tokens,
        distractors = distractors.filter { d -> tokens.none { it.equals(d, ignoreCase = true) } }.distinct(),
        grammarTipFa = tipFa
    )

    fun blank(
        id: String,
        sentenceWithBlank: String,
        translationFa: String,
        correct: String,
        distractors: List<String>,
        tipFa: String
    ): Exercise.FillBlank = Exercise.FillBlank(
        id = id,
        promptFa = "جای خالی را کامل کنید",
        sentenceWithBlank = sentenceWithBlank,
        translationFa = translationFa,
        options = (listOf(correct) + distractors).distinct().take(4),
        correctAnswer = correct,
        grammarTipFa = tipFa
    )

    fun type(
        id: String,
        persianPrompt: String,
        targetEn: String,
        accepted: List<String>,
        hintFa: String,
        tipFa: String
    ): Exercise.TypeTranslation = Exercise.TypeTranslation(
        id = id,
        promptFa = "بنویسید: «$persianPrompt»",
        targetText = targetEn,
        acceptedAnswers = (listOf(targetEn) + accepted).distinct(),
        hintFa = hintFa,
        grammarTipFa = tipFa
    )

    fun speak(
        id: String,
        targetEn: String,
        meaningFa: String,
        tipFa: String
    ): Exercise.Speaking = Exercise.Speaking(
        id = id,
        promptFa = "با صدای بلند بخوانید",
        targetText = targetEn,
        meaningFa = meaningFa,
        grammarTipFa = tipFa
    )

    /**
     * Builds a strict Duolingo True-Zero A1 Unit 1 (6 scaffolded lessons + Timed Boss).
     * Every lesson ONLY tests vocabulary introduced in that lesson or earlier lessons of Unit 1.
     */
    fun buildTrueZeroUnit1(spec: TrueZeroUnit1Spec): UnitItem {
        val uid = spec.unitId
        val lang = spec.languageNameFa

        val l1Terms = listOf(spec.hello, spec.bye, spec.yes, spec.no)
        val l2Terms = listOf(spec.please, spec.thankYou, spec.sorry, spec.excuseMe)
        val l3Terms = listOf(spec.goodMorning, spec.goodEvening, spec.goodNight, spec.welcome)
        val l4Terms = listOf(spec.howAreYou, spec.imFine, spec.andYou)

        fun wrongMeanings(correct: TrueZeroTerm, pool: List<TrueZeroTerm>): List<String> =
            pool.map { it.meaningFa }.filter { it != correct.meaningFa }.distinct().take(3)

        fun wrongTargets(correct: TrueZeroTerm, pool: List<TrueZeroTerm>): List<String> =
            pool.map { it.target }.filter { !it.equals(correct.target, ignoreCase = true) }.distinct().take(3)

        // Lesson 1: First 4 single words (Hello, Bye, Yes, No) — ZERO grammar, ZERO long sentences!
        val lesson1 = LessonItem(
            id = "${uid}_l1",
            unitId = uid,
            orderIndex = 0,
            titleFa = "اولین کلمات: سلام و بله",
            topicFa = "${spec.hello.target}, ${spec.bye.target}, ${spec.yes.target}, ${spec.no.target}",
            iconType = LessonIconType.STAR,
            exercises = listOf(
                newWord("${uid}_l1_q1", spec.hello.target, spec.hello.meaningFa, wrongMeanings(spec.hello, l1Terms), spec.hello.tipFa),
                newWord("${uid}_l1_q2", spec.bye.target, spec.bye.meaningFa, wrongMeanings(spec.bye, l1Terms), spec.bye.tipFa),
                newWord("${uid}_l1_q3", spec.yes.target, spec.yes.meaningFa, wrongMeanings(spec.yes, l1Terms), spec.yes.tipFa),
                newWord("${uid}_l1_q4", spec.no.target, spec.no.meaningFa, wrongMeanings(spec.no, l1Terms), spec.no.tipFa),
                match(
                    id = "${uid}_l1_q5",
                    pairs = l1Terms.map { it.target to it.meaningFa },
                    tipFa = "عالی! این ۴ واژه پایه‌ترین کلمات روزمره در زبان $lang هستند.",
                    languageNameFa = lang
                ),
                listen("${uid}_l1_q6", spec.hello.target, spec.hello.meaningFa, wrongMeanings(spec.hello, l1Terms), spec.hello.tipFa),
                listen("${uid}_l1_q7", spec.bye.target, spec.bye.meaningFa, wrongMeanings(spec.bye, l1Terms), spec.bye.tipFa)
            )
        )

        // Lesson 2: Politeness (Please, Thank you, Sorry, Excuse me) + tiny 2-word combos from L1+L2
        val l1l2 = l2Terms + l1Terms
        val lesson2 = LessonItem(
            id = "${uid}_l2",
            unitId = uid,
            orderIndex = 1,
            titleFa = "ادب و تشکر",
            topicFa = "${spec.please.target}, ${spec.thankYou.target}, ${spec.sorry.target}",
            iconType = LessonIconType.CHAT,
            exercises = listOf(
                newWord("${uid}_l2_q1", spec.please.target, spec.please.meaningFa, wrongMeanings(spec.please, l1l2), spec.please.tipFa),
                newWord("${uid}_l2_q2", spec.thankYou.target, spec.thankYou.meaningFa, wrongMeanings(spec.thankYou, l1l2), spec.thankYou.tipFa),
                newWord("${uid}_l2_q3", spec.sorry.target, spec.sorry.meaningFa, wrongMeanings(spec.sorry, l1l2), spec.sorry.tipFa),
                newWord("${uid}_l2_q4", spec.excuseMe.target, spec.excuseMe.meaningFa, wrongMeanings(spec.excuseMe, l1l2), spec.excuseMe.tipFa),
                match(
                    id = "${uid}_l2_q5",
                    pairs = l2Terms.map { it.target to it.meaningFa },
                    tipFa = "کلمات مؤدبانه همیشه مکالمه را گرم و محترمانه می‌کنند.",
                    languageNameFa = lang
                ),
                build(
                    id = "${uid}_l2_q6",
                    persianPrompt = spec.yesPleaseFa,
                    tokens = spec.yesPleaseTokens,
                    distractors = listOf(spec.no.target, spec.bye.target),
                    tipFa = spec.yesPleaseTipFa
                ),
                build(
                    id = "${uid}_l2_q7",
                    persianPrompt = spec.noThankYouFa,
                    tokens = spec.noThankYouTokens,
                    distractors = listOf(spec.yes.target, spec.hello.target),
                    tipFa = spec.noThankYouTipFa
                )
            )
        )

        // Lesson 3: Time Greetings (Good morning, Good evening, Good night, Welcome)
        val l1to3 = l3Terms + l1Terms
        val lesson3 = LessonItem(
            id = "${uid}_l3",
            unitId = uid,
            orderIndex = 2,
            titleFa = "سلام‌های روز و شب",
            topicFa = "${spec.goodMorning.target}, ${spec.goodNight.target}",
            iconType = LessonIconType.HEADPHONES,
            exercises = listOf(
                newWord("${uid}_l3_q1", spec.goodMorning.target, spec.goodMorning.meaningFa, wrongMeanings(spec.goodMorning, l1to3), spec.goodMorning.tipFa),
                newWord("${uid}_l3_q2", spec.goodEvening.target, spec.goodEvening.meaningFa, wrongMeanings(spec.goodEvening, l1to3), spec.goodEvening.tipFa),
                newWord("${uid}_l3_q3", spec.goodNight.target, spec.goodNight.meaningFa, wrongMeanings(spec.goodNight, l1to3), spec.goodNight.tipFa),
                newWord("${uid}_l3_q4", spec.welcome.target, spec.welcome.meaningFa, wrongMeanings(spec.welcome, l1to3), spec.welcome.tipFa),
                match(
                    id = "${uid}_l3_q5",
                    pairs = l3Terms.map { it.target to it.meaningFa },
                    tipFa = "با سلام‌های متناسب با زمان روز، از همان روز اول طبیعی صحبت کن.",
                    languageNameFa = lang
                ),
                listen("${uid}_l3_q6", spec.goodMorning.target, spec.goodMorning.meaningFa, wrongMeanings(spec.goodMorning, l1to3), spec.goodMorning.tipFa),
                speak("${uid}_l3_q7", spec.goodMorning.target, spec.goodMorning.meaningFa, spec.goodMorning.tipFa)
            )
        )

        // Lesson 4: Simple Check-In (How are you?, I am fine, And you?)
        val l1to4 = l4Terms + l3Terms + l2Terms + l1Terms
        val lesson4 = LessonItem(
            id = "${uid}_l4",
            unitId = uid,
            orderIndex = 3,
            titleFa = "احوالپرسی ساده",
            topicFa = "${spec.howAreYou.target} / ${spec.imFine.target}",
            iconType = LessonIconType.CHAT,
            exercises = listOf(
                newWord("${uid}_l4_q1", spec.howAreYou.target, spec.howAreYou.meaningFa, wrongMeanings(spec.howAreYou, l1to4), spec.howAreYou.tipFa),
                newWord("${uid}_l4_q2", spec.imFine.target, spec.imFine.meaningFa, wrongMeanings(spec.imFine, l1to4), spec.imFine.tipFa),
                newWord("${uid}_l4_q3", spec.andYou.target, spec.andYou.meaningFa, wrongMeanings(spec.andYou, l1to4), spec.andYou.tipFa),
                match(
                    id = "${uid}_l4_q4",
                    pairs = listOf(
                        spec.howAreYou.target to spec.howAreYou.meaningFa,
                        spec.imFine.target to spec.imFine.meaningFa,
                        spec.andYou.target to spec.andYou.meaningFa,
                        spec.thankYou.target to spec.thankYou.meaningFa
                    ),
                    tipFa = "احوالپرسی ساده + تشکر، پایه اولین مکالمه واقعی توست.",
                    languageNameFa = lang
                ),
                listen("${uid}_l4_q5", spec.howAreYou.target, spec.howAreYou.meaningFa, wrongMeanings(spec.howAreYou, l1to4), spec.howAreYou.tipFa),
                build(
                    id = "${uid}_l4_q6",
                    persianPrompt = spec.fineThanksFa,
                    tokens = spec.fineThanksTokens,
                    distractors = listOf(spec.bye.target, spec.no.target),
                    tipFa = spec.fineThanksTipFa
                ),
                speak("${uid}_l4_q7", spec.imFine.target, spec.imFine.meaningFa, spec.imFine.tipFa)
            )
        )

        // Lesson 5: First Mini-Dialogue combining ONLY taught L1..L4 words + First single-word Typing
        val lesson5 = LessonItem(
            id = "${uid}_l5",
            unitId = uid,
            orderIndex = 4,
            titleFa = "اولین مکالمه کوتاه",
            topicFa = "ترکیب سلام، تشکر و احوالپرسی",
            iconType = LessonIconType.BOOK,
            exercises = listOf(
                reverseEn("${uid}_l5_q1", spec.thankYou.meaningFa, spec.thankYou.target, wrongTargets(spec.thankYou, l1to4), spec.thankYou.tipFa, lang),
                reverseEn("${uid}_l5_q2", spec.goodMorning.meaningFa, spec.goodMorning.target, wrongTargets(spec.goodMorning, l1to4), spec.goodMorning.tipFa, lang),
                blank("${uid}_l5_q3", spec.blankSentenceL5, spec.blankTranslationL5Fa, spec.blankCorrectL5, spec.blankDistractorsL5, spec.blankTipL5Fa),
                build(
                    id = "${uid}_l5_q4",
                    persianPrompt = spec.comboFaL5,
                    tokens = spec.comboTokensL5,
                    distractors = listOf(spec.no.target, spec.goodNight.target),
                    tipFa = spec.comboTipL5Fa
                ),
                type(
                    id = "${uid}_l5_q5",
                    persianPrompt = spec.hello.meaningFa,
                    targetEn = spec.hello.target,
                    accepted = spec.hello.acceptedTyping,
                    hintFa = "اولین واژه‌ای که در درس ۱ یاد گرفتی (${spec.hello.target.first()}...)",
                    tipFa = spec.hello.tipFa
                ),
                speak("${uid}_l5_q6", spec.comboTokensL5.joinToString(" "), spec.comboFaL5, spec.comboTipL5Fa)
            )
        )

        // Lesson 6: Unit 1 Mastery Capstone (ONLY taught L1..L4 words)
        val lesson6 = LessonItem(
            id = "${uid}_l6",
            unitId = uid,
            orderIndex = 5,
            titleFa = "آزمون استادی یونیت ۱",
            topicFa = "تسلط کامل بر سلام و ادب پایه",
            iconType = LessonIconType.TROPHY,
            exercises = listOf(
                match(
                    id = "${uid}_l6_q1",
                    pairs = listOf(
                        spec.hello.target to spec.hello.meaningFa,
                        spec.please.target to spec.please.meaningFa,
                        spec.goodNight.target to spec.goodNight.meaningFa,
                        spec.sorry.target to spec.sorry.meaningFa
                    ),
                    tipFa = "مرور کلیدی‌ترین واژگان یونیت ۱ پیش از رفتن به یونیت ۲!",
                    languageNameFa = lang
                ),
                listen("${uid}_l6_q2", spec.imFine.target, spec.imFine.meaningFa, wrongMeanings(spec.imFine, l1to4), spec.imFine.tipFa),
                blank("${uid}_l6_q3", spec.blankSentenceL6, spec.blankTranslationL6Fa, spec.blankCorrectL6, spec.blankDistractorsL6, spec.blankTipL6Fa),
                type(
                    id = "${uid}_l6_q4",
                    persianPrompt = spec.thankYou.meaningFa,
                    targetEn = spec.thankYou.target,
                    accepted = spec.thankYou.acceptedTyping,
                    hintFa = "واژه تشکر از درس ۲ (${spec.thankYou.target.first()}...)",
                    tipFa = spec.thankYou.tipFa
                ),
                speak("${uid}_l6_q5", spec.finalSpeakTarget, spec.finalSpeakMeaningFa, spec.finalSpeakTipFa)
            )
        )

        // Timed Challenge for Unit 1: strictly ONLY L1..L4 vocabulary!
        val timedExercises = listOf(
            chooseMeaning("${uid}_t1", spec.hello.target, spec.hello.meaningFa, wrongMeanings(spec.hello, l1Terms), spec.hello.tipFa),
            reverseEn("${uid}_t2", spec.please.meaningFa, spec.please.target, wrongTargets(spec.please, l1l2), spec.please.tipFa, lang),
            listen("${uid}_t3", spec.goodMorning.target, spec.goodMorning.meaningFa, wrongMeanings(spec.goodMorning, l1to3), spec.goodMorning.tipFa),
            blank("${uid}_t4", spec.blankSentenceL5, spec.blankTranslationL5Fa, spec.blankCorrectL5, spec.blankDistractorsL5, spec.blankTipL5Fa)
        )

        return UnitItem(
            id = uid,
            number = 1,
            titleFa = spec.titleFa,
            subtitleFa = spec.subtitleFa,
            grammarGuideFa = spec.grammarGuideFa,
            lessons = listOf(lesson1, lesson2, lesson3, lesson4, lesson5, lesson6),
            timedChallengeTitleFa = spec.timedTitleFa,
            timedChallengeSeconds = 80,
            timedExercises = timedExercises
        )
    }
}
