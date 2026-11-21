package com.example.ui.screens

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.slideInVertically
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Psychology
import androidx.compose.material.icons.filled.Timer
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.example.data.curriculum.CurriculumRepository
import com.example.data.curriculum.PersianPronunciationEngine
import com.example.data.model.Exercise
import com.example.system.AudioFeedbackManager
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.DuolingoProgressBar
import com.example.ui.components.PandaMood
import com.example.ui.components.PronunciationSubtitle
import com.example.ui.components.TactileButton
import com.example.ui.theme.LatinFontFamily
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.ActiveLessonSession
import java.text.Normalizer

@OptIn(ExperimentalLayoutApi::class, ExperimentalMaterial3Api::class)
@Composable
fun LessonScreen(
    session: ActiveLessonSession,
    heartsRemaining: Int,
    audioManager: AudioFeedbackManager,
    onSubmitAnswer: (String, Boolean) -> Unit,
    onAskPandaWhy: () -> Unit,
    onContinue: () -> Unit,
    onExit: () -> Unit
) {
    val extra = LocalPolandColors.current
    val activeCourse = remember(session.courseId) { CurriculumRepository.getCourse(session.courseId) }
    val isTargetRtl = session.courseId == "ar"
    val targetLayoutDir = if (isTargetRtl) LayoutDirection.Rtl else LayoutDirection.Ltr
    var showQuitConfirmSheet by remember { mutableStateOf(false) }

    val isInProgress = session.finishedOutcome == null && !session.timedOut && !session.outOfHearts
    BackHandler {
        if (isInProgress) {
            showQuitConfirmSheet = true
        } else {
            onExit()
        }
    }

    DisposableEffect(Unit) {
        onDispose { audioManager.stopSpeech() }
    }

    // 1. Duolingo-Style Lesson Complete Screen with Randomized Animated Panda!
    session.finishedOutcome?.let { outcome ->
        val randomVictoryMood = remember(outcome) {
            listOf(
                PandaMood.COOL_SUNGLASSES,
                PandaMood.CHILL_GAMING,
                PandaMood.KUNG_FU
            ).random()
        }
        val gradedCount = session.exercises.count { it !is Exercise.VocabIntro }
        val accuracyPercent = if (gradedCount <= 0) 100 else {
            ((session.correctCount * 100) / gradedCount).coerceIn(10, 100)
        }
        val masteryHeadline = remember(outcome) {
            listOf(
                "آفرین! به این درس کاملاً مسلط شدی 🌟",
                "فوق‌العاده بود! تسلط کامل را فتح کردی 🚀",
                "تبریک! یک قدم واقعی به استادی نزدیک‌تر شدی 🏅"
            ).random()
        }
        val moodHeadline = when {
            outcome.becameGolden -> masteryHeadline
            session.isTimedBoss -> "چالش تایمی رو بردی! ⏱️🔥"
            randomVictoryMood == PandaMood.COOL_SUNGLASSES -> "چه استایلی! این مرحله رو عالی زدی 😎"
            randomVictoryMood == PandaMood.CHILL_GAMING -> "خیلی مسلط و با آرامش تمومش کردی! 🎮"
            else -> "استاد کونگ‌فوی زبان! رشدت واقعاً چشمگیره 🥋"
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .background(MaterialTheme.colorScheme.background)
                .statusBarsPadding()
                .navigationBarsPadding()
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            AnimatedPolandPanda(
                mood = randomVictoryMood,
                size = 196.dp
            )
            Spacer(Modifier.height(14.dp))
            Text(
                text = moodHeadline,
                style = MaterialTheme.typography.headlineMedium,
                fontWeight = FontWeight.ExtraBold,
                color = if (outcome.becameGolden) extra.goldShadow else MaterialTheme.colorScheme.primary,
                textAlign = TextAlign.Center
            )
            Spacer(Modifier.height(6.dp))
            val nextStageHint = when (outcome.newCompletionCount) {
                1 -> "دور ۱ (آموزش و تست فوری) کامل شد ✓ • نوبت «آزمون معنی و شنیداری» است!"
                2 -> "دور ۲ (آزمون معنی) کامل شد ✓ • نوبت «املا و نوشتار» است!"
                3 -> "دور ۳ (املا و نوشتار) کامل شد ✓ • آماده «آزمون طلایی 🏆» هستی!"
                else -> "هر ۴ مرحله آموزش، آزمون، املا و آزمون طلایی را با استادی کامل کردی! 🌟"
            }
            Text(
                text = if (!session.isTimedBoss && !session.isHeartRecovery && outcome.newCompletionCount in 1..4) {
                    nextStageHint
                } else {
                    "پاندا بهت افتخار می‌کنه! هر روز تمرین هدفمند یعنی تسلط واقعی."
                },
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center
            )

            Spacer(Modifier.height(24.dp))

            // Authentic Duolingo bordered stat cards
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                DuolingoSummaryBox("تجربه (XP)", "+${outcome.earnedXp}", extra.gold, Modifier.weight(1f))
                DuolingoSummaryBox("دقت پاسخ", "$accuracyPercent%", MaterialTheme.colorScheme.primary, Modifier.weight(1f))
                DuolingoSummaryBox("الماس", "+${outcome.earnedGems} 💎", extra.gem, Modifier.weight(1f))
            }

            Spacer(Modifier.height(12.dp))
            Surface(
                shape = RoundedCornerShape(16.dp),
                color = extra.streakFlame.copy(alpha = 0.12f),
                border = BorderStroke(2.dp, extra.streakFlame)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 18.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "🔥 زنجیره فعال تو: ${outcome.streakDays} روز متوالی",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.ExtraBold,
                        color = extra.streakFlame
                    )
                }
            }

            Spacer(Modifier.height(28.dp))
            TactileButton(
                text = "ادامه",
                onClick = onExit,
                containerColor = MaterialTheme.colorScheme.secondary,
                shadowColor = extra.secondaryShadow,
                modifier = Modifier.fillMaxWidth(),
                testTagName = "lesson_finish_button"
            )
        }
        return
    }

    // 2. Timed Out or Out of Hearts Screen
    if (session.timedOut || session.outOfHearts) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .background(MaterialTheme.colorScheme.background)
                .statusBarsPadding()
                .navigationBarsPadding()
                .padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            AnimatedPolandPanda(
                mood = PandaMood.NO_HAPPY,
                size = 176.dp
            )
            Spacer(Modifier.height(16.dp))
            Text(
                text = if (session.timedOut) "وقت چالش تایمی تموم شد! ⏱️" else "قلب‌هایت تمام شد! 💔",
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.ExtraBold,
                color = extra.heart
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = if (session.timedOut)
                    "ناراحت نباش! یه نفس عمیق بکش و دوباره سریع‌تر امتحان کن."
                else
                    "می‌توانی با «تمرین جبرانی» رایگان یا فروشگاه بامبو قلب‌هایت را پر کنی.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center
            )
            Spacer(Modifier.height(24.dp))
            TactileButton(
                text = "بازگشت به مسیر",
                onClick = onExit,
                containerColor = extra.heart,
                shadowColor = extra.heartShadow,
                modifier = Modifier.fillMaxWidth(),
                testTagName = "lesson_abort_back"
            )
        }
        return
    }

    val exercise = session.currentExercise ?: return

    // Local per-question answer states keyed by exercise.id
    var selectedOption by remember(exercise.id) { mutableStateOf<String?>(null) }
    val selectedPoolIndices = remember(exercise.id) { mutableStateListOf<Int>() }
    val wordBankPool = remember(exercise.id) {
        if (exercise is Exercise.WordBank) {
            (exercise.orderedTokens + exercise.distractors).shuffled()
        } else {
            emptyList()
        }
    }
    var typedInput by remember(exercise.id) { mutableStateOf("") }
    var spokenText by remember(exercise.id) { mutableStateOf("") }

    // Auto-speak listening exercises, VocabIntro teaching cards, and brand-new EN->FA word prompts!
    LaunchedEffect(exercise.id) {
        when (exercise) {
            is Exercise.VocabIntro -> {
                audioManager.speak(exercise.targetText, session.ttsLanguageTag, slow = false)
            }
            is Exercise.Listening -> {
                audioManager.speak(exercise.targetText, session.ttsLanguageTag, slow = false)
            }
            is Exercise.MultipleChoice -> {
                if (exercise.speakTarget && !exercise.isReverseFaToEn &&
                    (exercise.promptFa.contains("واژه جدید") || exercise.promptFa.contains("آزمون فوری") || exercise.targetText.split(" ").size <= 3)
                ) {
                    audioManager.speak(exercise.targetText, session.ttsLanguageTag, slow = false)
                }
            }
            else -> Unit
        }
    }

    val progressAnim by animateFloatAsState(
        targetValue = session.progressFraction.coerceAtLeast(0.08f),
        label = "lesson_progress"
    )

    // Live reactive panda mood inside the lesson!
    val promptPandaMood = when {
        session.feedbackState?.isCorrect == true -> PandaMood.HAPPY_JUMP
        session.feedbackState?.isCorrect == false -> PandaMood.NO_HAPPY
        session.isTimedBoss -> PandaMood.KUNG_FU
        else -> PandaMood.PEEKING_CURIOUS
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .statusBarsPadding()
            .navigationBarsPadding()
    ) {
        Column(modifier = Modifier.fillMaxSize()) {
            // Top Duolingo Progress & Timer/Hearts Bar
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(
                    onClick = { showQuitConfirmSheet = true },
                    modifier = Modifier.testTag("lesson_close_button")
                ) {
                    Icon(
                        Icons.Default.Close,
                        contentDescription = "خروج از درس",
                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.size(26.dp)
                    )
                }

                val barColor = when {
                    session.isTimedBoss -> extra.timedBoss
                    !session.isHeartRecovery && session.repetitionRound >= 4 -> extra.gold
                    else -> MaterialTheme.colorScheme.primary
                }
                DuolingoProgressBar(
                    progress = progressAnim,
                    color = barColor,
                    trackColor = extra.cardBorder,
                    height = 16.dp,
                    modifier = Modifier.weight(1f)
                )

                Spacer(Modifier.width(12.dp))

                if (session.isTimedBoss) {
                    val urgent = session.remainingSeconds <= 15
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = if (urgent) extra.heart else extra.timedBoss.copy(alpha = 0.14f),
                        border = BorderStroke(1.5.dp, extra.timedBoss)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                Icons.Default.Timer,
                                contentDescription = "زمان باقی‌مانده",
                                tint = if (urgent) Color.White else extra.timedBoss,
                                modifier = Modifier.size(17.dp)
                            )
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = "${session.remainingSeconds}s",
                                style = MaterialTheme.typography.labelLarge,
                                fontWeight = FontWeight.ExtraBold,
                                color = if (urgent) Color.White else extra.timedBoss
                            )
                        }
                    }
                } else {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            Icons.Default.Favorite,
                            contentDescription = "قلب‌ها",
                            tint = extra.heart,
                            modifier = Modifier.size(23.dp)
                        )
                        Spacer(Modifier.width(4.dp))
                        Text(
                            text = "$heartsRemaining",
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.ExtraBold,
                            color = extra.heart
                        )
                    }
                }
            }

            // Subtitle + Combo Streak Pill
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 18.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = session.titleFa,
                    style = MaterialTheme.typography.labelMedium,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                if (session.comboCount >= 2) {
                    Surface(
                        shape = RoundedCornerShape(10.dp),
                        color = extra.streakFlame.copy(alpha = 0.16f),
                        border = BorderStroke(1.5.dp, extra.streakFlame)
                    ) {
                        Text(
                            text = "کمبو ${session.comboCount}x 🔥",
                            style = MaterialTheme.typography.labelMedium,
                            fontWeight = FontWeight.ExtraBold,
                            color = extra.streakFlame,
                            modifier = Modifier.padding(horizontal = 9.dp, vertical = 3.dp)
                        )
                    }
                }
            }

            // Main Exercise Content Area
            Column(
                modifier = Modifier
                    .weight(1f)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 18.dp, vertical = 14.dp)
            ) {
                // Duolingo-style "NEW WORD" purple sparkle pill on fresh vocabulary intros
                val isNewWordIntro = exercise is Exercise.VocabIntro || exercise.promptFa.contains("واژه جدید")
                if (isNewWordIntro) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Surface(
                            shape = RoundedCornerShape(10.dp),
                            color = extra.coachViolet.copy(alpha = 0.14f),
                            border = BorderStroke(1.5.dp, extra.coachViolet)
                        ) {
                            Text(
                                text = if (exercise is Exercise.VocabIntro) "✨ آموزش واژه جدید" else "✨ واژه جدید",
                                style = MaterialTheme.typography.labelMedium,
                                fontWeight = FontWeight.ExtraBold,
                                color = extra.coachViolet,
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                            )
                        }
                        if (exercise is Exercise.VocabIntro && exercise.indexLabelFa.isNotBlank()) {
                            Surface(
                                shape = RoundedCornerShape(10.dp),
                                color = MaterialTheme.colorScheme.secondaryContainer
                            ) {
                                Text(
                                    text = exercise.indexLabelFa,
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.Bold,
                                    color = MaterialTheme.colorScheme.onSecondaryContainer,
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(8.dp))
                }

                val headerInstruction = when (exercise) {
                    is Exercise.VocabIntro -> "این واژه را یاد بگیر و به تلفظش گوش بده"
                    is Exercise.WordBank -> "این جمله را با کلمات پایین بسازید"
                    is Exercise.TypeTranslation -> "املای ${activeCourse.nameFa} را بنویسید"
                    else -> exercise.promptFa.removePrefix("واژه جدید:").trim()
                }

                Text(
                    text = headerInstruction,
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold,
                    color = MaterialTheme.colorScheme.onBackground
                )
                Spacer(Modifier.height(14.dp))

                when (exercise) {
                    is Exercise.VocabIntro -> {
                        VocabIntroCard(
                            exercise = exercise,
                            courseId = session.courseId,
                            isRtlTarget = isTargetRtl,
                            onSpeakNormal = { audioManager.speak(exercise.targetText, session.ttsLanguageTag, false) },
                            onSpeakSlow = { audioManager.speak(exercise.targetText, session.ttsLanguageTag, true) }
                        )
                    }

                    is Exercise.MultipleChoice -> {
                        val shuffledOptions = remember(exercise.id) { exercise.options.shuffled() }
                        if (exercise.isReverseFaToEn) {
                            // Reverse Recall (FA -> Target): Panda shows Persian prompt, user picks Target option!
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                AnimatedPolandPanda(mood = promptPandaMood, size = 90.dp)
                                Spacer(Modifier.width(10.dp))
                                Surface(
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(18.dp),
                                    color = MaterialTheme.colorScheme.surface,
                                    border = BorderStroke(2.dp, extra.cardBorder)
                                ) {
                                    Text(
                                        text = exercise.targetText,
                                        style = MaterialTheme.typography.titleLarge,
                                        fontWeight = FontWeight.ExtraBold,
                                        color = MaterialTheme.colorScheme.onSurface,
                                        modifier = Modifier.padding(horizontal = 16.dp, vertical = 14.dp)
                                    )
                                }
                            }
                        } else {
                            // Authentic Duolingo Mascot + Target-Language Speech Bubble Prompt Row!
                            PandaSpeechPromptRow(
                                mood = promptPandaMood,
                                targetText = exercise.targetText,
                                pronunciationFa = remember(exercise.targetText, session.courseId) {
                                    PersianPronunciationEngine.transcribe(exercise.targetText, session.courseId)
                                },
                                isRtlTarget = isTargetRtl,
                                onSpeakNormal = { audioManager.speak(exercise.targetText, session.ttsLanguageTag, false) },
                                onSpeakSlow = { audioManager.speak(exercise.targetText, session.ttsLanguageTag, true) }
                            )
                        }
                        Spacer(Modifier.height(20.dp))
                        shuffledOptions.forEach { opt ->
                            val fb = session.feedbackState
                            val resultState: Boolean? = when {
                                fb == null -> null
                                opt == exercise.correctAnswer -> true
                                selectedOption == opt && !fb.isCorrect -> false
                                else -> null
                            }
                            val optionPron = if (exercise.isReverseFaToEn) {
                                remember(opt, session.courseId) {
                                    PersianPronunciationEngine.transcribe(opt, session.courseId)
                                }
                            } else {
                                null
                            }
                            OptionChoiceCard(
                                text = opt,
                                pronunciationFa = optionPron,
                                selected = selectedOption == opt,
                                enabled = fb == null,
                                isLtrText = exercise.isReverseFaToEn && !isTargetRtl,
                                resultState = resultState,
                                onClick = {
                                    selectedOption = opt
                                    onSubmitAnswer(opt, opt == exercise.correctAnswer)
                                }
                            )
                            Spacer(Modifier.height(10.dp))
                        }
                    }

                    is Exercise.FillBlank -> {
                        val shuffledOptions = remember(exercise.id) { exercise.options.shuffled() }
                        val displayedSentence = exercise.sentenceWithBlank.replace("___", selectedOption ?: "______")
                        val sentencePron = remember(displayedSentence, session.courseId) {
                            PersianPronunciationEngine.transcribe(displayedSentence, session.courseId)
                        }
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            AnimatedPolandPanda(mood = promptPandaMood, size = 86.dp)
                            Spacer(Modifier.width(10.dp))
                            Surface(
                                modifier = Modifier
                                    .weight(1f)
                                    .clickable {
                                        val speakSentence = if (selectedOption != null) {
                                            exercise.sentenceWithBlank.replace("___", selectedOption!!)
                                        } else {
                                            exercise.targetText
                                        }
                                        audioManager.speak(speakSentence, session.ttsLanguageTag, false)
                                    },
                                shape = RoundedCornerShape(18.dp),
                                color = MaterialTheme.colorScheme.surface,
                                border = BorderStroke(2.dp, extra.cardBorder)
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 12.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    IconButton(
                                        onClick = {
                                            val speakSentence = if (selectedOption != null) {
                                                exercise.sentenceWithBlank.replace("___", selectedOption!!)
                                            } else {
                                                exercise.targetText
                                            }
                                            audioManager.speak(speakSentence, session.ttsLanguageTag, false)
                                        },
                                        modifier = Modifier.size(48.dp)
                                    ) {
                                        Icon(
                                            Icons.AutoMirrored.Filled.VolumeUp,
                                            contentDescription = "پخش تلفظ جمله",
                                            tint = MaterialTheme.colorScheme.secondary,
                                            modifier = Modifier.size(24.dp)
                                        )
                                    }
                                    Column(modifier = Modifier.weight(1f)) {
                                        CompositionLocalProvider(LocalLayoutDirection provides targetLayoutDir) {
                                            Text(
                                                text = displayedSentence,
                                                fontFamily = if (isTargetRtl) MaterialTheme.typography.titleMedium.fontFamily else LatinFontFamily,
                                                fontSize = 19.sp,
                                                fontWeight = FontWeight.Bold,
                                                color = MaterialTheme.colorScheme.onSurface
                                            )
                                        }
                                        if (sentencePron.isNotBlank()) {
                                            Spacer(Modifier.height(2.dp))
                                            PronunciationSubtitle(
                                                pronunciation = sentencePron,
                                                fontSize = 12.sp
                                            )
                                        }
                                        Spacer(Modifier.height(6.dp))
                                        Text(
                                            text = exercise.translationFa,
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                }
                            }
                        }
                        Spacer(Modifier.height(22.dp))
                        FlowRow(
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            shuffledOptions.forEach { opt ->
                                val fb = session.feedbackState
                                val resultState: Boolean? = when {
                                    fb == null -> null
                                    opt == exercise.correctAnswer -> true
                                    selectedOption == opt && !fb.isCorrect -> false
                                    else -> null
                                }
                                OptionChipLtr(
                                    text = opt,
                                    pronunciationFa = remember(opt, session.courseId) {
                                        PersianPronunciationEngine.transcribe(opt, session.courseId)
                                    },
                                    selected = selectedOption == opt,
                                    enabled = fb == null,
                                    isRtlTarget = isTargetRtl,
                                    resultState = resultState,
                                    onClick = {
                                        selectedOption = opt
                                        onSubmitAnswer(opt, opt == exercise.correctAnswer)
                                    }
                                )
                            }
                        }
                    }

                    is Exercise.Listening -> {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.Center,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            // Big Duolingo blue audio button
                            Box(
                                modifier = Modifier
                                    .size(86.dp)
                                    .testTag("tts_play_normal")
                                    .clickable { audioManager.speak(exercise.targetText, session.ttsLanguageTag, false) }
                            ) {
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .padding(top = 6.dp)
                                        .clip(RoundedCornerShape(24.dp))
                                        .background(extra.secondaryShadow)
                                )
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .padding(bottom = 6.dp)
                                        .clip(RoundedCornerShape(24.dp))
                                        .background(MaterialTheme.colorScheme.secondary),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Icon(
                                        Icons.AutoMirrored.Filled.VolumeUp,
                                        contentDescription = "پخش صدا",
                                        tint = Color.White,
                                        modifier = Modifier.size(40.dp)
                                    )
                                }
                            }
                            Spacer(Modifier.width(16.dp))
                            // Duolingo slow turtle audio button
                            Box(
                                modifier = Modifier
                                    .size(64.dp)
                                    .testTag("tts_play_slow")
                                    .clickable { audioManager.speak(exercise.targetText, session.ttsLanguageTag, true) }
                            ) {
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .padding(top = 5.dp)
                                        .clip(RoundedCornerShape(18.dp))
                                        .background(extra.secondaryShadow)
                                )
                                Box(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .padding(bottom = 5.dp)
                                        .clip(RoundedCornerShape(18.dp))
                                        .background(MaterialTheme.colorScheme.secondary),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(text = "🐢", fontSize = 26.sp)
                                }
                            }
                        }
                        Spacer(Modifier.height(22.dp))
                        val shuffledListeningOptions = remember(exercise.id) { exercise.options.shuffled() }
                        shuffledListeningOptions.forEach { opt ->
                            val fb = session.feedbackState
                            val resultState: Boolean? = when {
                                fb == null -> null
                                opt == exercise.correctAnswer -> true
                                selectedOption == opt && !fb.isCorrect -> false
                                else -> null
                            }
                            OptionChoiceCard(
                                text = opt,
                                selected = selectedOption == opt,
                                enabled = fb == null,
                                resultState = resultState,
                                onClick = {
                                    selectedOption = opt
                                    onSubmitAnswer(opt, opt == exercise.correctAnswer)
                                }
                            )
                            Spacer(Modifier.height(10.dp))
                        }
                    }

                    is Exercise.WordBank -> {
                        val persianSentence = remember(exercise.id) {
                            extractSourceSentenceFa(exercise.promptFa)
                        }
                        // Mascot + Persian source sentence (NEVER leak the English answer!)
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            AnimatedPolandPanda(mood = promptPandaMood, size = 82.dp)
                            Spacer(Modifier.width(10.dp))
                            Surface(
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(16.dp),
                                color = MaterialTheme.colorScheme.surface,
                                border = BorderStroke(2.dp, extra.cardBorder)
                            ) {
                                Text(
                                    text = persianSentence,
                                    style = MaterialTheme.typography.titleMedium,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.padding(14.dp)
                                )
                            }
                        }
                        Spacer(Modifier.height(18.dp))

                        // Duolingo-style Lined Sentence Answer Tray
                        Column(modifier = Modifier.fillMaxWidth()) {
                            HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
                            CompositionLocalProvider(LocalLayoutDirection provides targetLayoutDir) {
                                FlowRow(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(vertical = 12.dp, horizontal = 4.dp),
                                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    if (selectedPoolIndices.isEmpty()) {
                                        Text(
                                            text = "روی کلمات پایین بزن تا جمله ساخته شود...",
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                            modifier = Modifier.padding(vertical = 10.dp)
                                        )
                                    } else {
                                        selectedPoolIndices.forEachIndexed { pos, poolIdx ->
                                            val word = wordBankPool.getOrNull(poolIdx).orEmpty()
                                            OptionChipLtr(
                                                text = word,
                                                pronunciationFa = remember(word, session.courseId) {
                                                    PersianPronunciationEngine.transcribe(word, session.courseId)
                                                },
                                                selected = true,
                                                enabled = session.feedbackState == null,
                                                isRtlTarget = isTargetRtl,
                                                onClick = {
                                                    audioManager.playSoftTap()
                                                    selectedPoolIndices.removeAt(pos)
                                                }
                                            )
                                        }
                                    }
                                }
                            }
                            HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
                        }

                        Spacer(Modifier.height(22.dp))
                        CompositionLocalProvider(LocalLayoutDirection provides targetLayoutDir) {
                            FlowRow(
                                horizontalArrangement = Arrangement.spacedBy(10.dp),
                                verticalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                wordBankPool.forEachIndexed { poolIdx, word ->
                                    val used = selectedPoolIndices.contains(poolIdx)
                                    OptionChipLtr(
                                        text = word,
                                        pronunciationFa = remember(word, session.courseId) {
                                            PersianPronunciationEngine.transcribe(word, session.courseId)
                                        },
                                        selected = false,
                                        enabled = !used && session.feedbackState == null,
                                        isRtlTarget = isTargetRtl,
                                        onClick = {
                                            audioManager.speak(word, session.ttsLanguageTag, false)
                                            selectedPoolIndices.add(poolIdx)
                                        }
                                    )
                                }
                            }
                        }
                    }

                    is Exercise.MatchingPairs -> {
                        MatchingPairsExerciseView(
                            exercise = exercise,
                            courseId = session.courseId,
                            enabled = session.feedbackState == null,
                            isTargetRtl = isTargetRtl,
                            onSpeak = { audioManager.speak(it, session.ttsLanguageTag, false) },
                            onTapRight = { audioManager.playSoftTap() },
                            onPairMatched = {
                                audioManager.stopSpeech()
                                audioManager.playPairMatch()
                            },
                            onPairMismatch = {
                                audioManager.stopSpeech()
                                audioManager.playWrongChime()
                            },
                            onAllMatched = { onSubmitAnswer("همه جفت‌ها صحیح", true) }
                        )
                    }

                    is Exercise.TypeTranslation -> {
                        val persianSentence = remember(exercise.id) {
                            extractSourceSentenceFa(exercise.promptFa)
                        }
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            AnimatedPolandPanda(mood = promptPandaMood, size = 82.dp)
                            Spacer(Modifier.width(10.dp))
                            Surface(
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(16.dp),
                                color = MaterialTheme.colorScheme.surface,
                                border = BorderStroke(2.dp, extra.cardBorder)
                            ) {
                                Column(modifier = Modifier.padding(14.dp)) {
                                    Text(
                                        text = persianSentence,
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.Bold
                                    )
                                    if (exercise.hintFa.isNotBlank()) {
                                        Spacer(Modifier.height(4.dp))
                                        Text(
                                            text = "راهنما: ${exercise.hintFa}",
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                }
                            }
                        }
                        Spacer(Modifier.height(16.dp))
                        CompositionLocalProvider(LocalLayoutDirection provides targetLayoutDir) {
                            OutlinedTextField(
                                value = typedInput,
                                onValueChange = { if (session.feedbackState == null) typedInput = it },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .testTag("type_translation_input"),
                                placeholder = {
                                    Text(
                                        text = "پاسخ را به ${activeCourse.nameFa} بنویسید...",
                                        style = MaterialTheme.typography.bodyMedium
                                    )
                                },
                                shape = RoundedCornerShape(16.dp),
                                singleLine = true
                            )
                        }
                    }

                    is Exercise.Speaking -> {
                        SpeakingExerciseView(
                            exercise = exercise,
                            courseId = session.courseId,
                            languageTag = session.ttsLanguageTag,
                            isRtlTarget = isTargetRtl,
                            audioManager = audioManager,
                            spokenText = spokenText,
                            onSpokenResult = { recognized ->
                                spokenText = recognized
                                val normTarget = normalizeAnswer(exercise.targetText)
                                val normHeard = normalizeAnswer(recognized)
                                val hasCjk = normTarget.any { it in '\u4E00'..'\u9FFF' }
                                val match = if (hasCjk) {
                                    val targetChars = normTarget.filter { it in '\u4E00'..'\u9FFF' }
                                    val matchedChars = targetChars.count { it in normHeard }
                                    targetChars.isEmpty() || matchedChars * 2 >= targetChars.length
                                } else {
                                    val targetWords = normTarget.split(" ").filter { it.length > 1 }
                                    val heardWords = normHeard.split(" ").filter { it.isNotBlank() }.toSet()
                                    val matchedCount = targetWords.count { tw ->
                                        heardWords.any { hw -> hw == tw || hw.contains(tw) || tw.contains(hw) }
                                    }
                                    val needed = if (targetWords.size <= 2) 1 else ((targetWords.size + 1) / 2)
                                    targetWords.isEmpty() || matchedCount >= needed
                                }
                                onSubmitAnswer(recognized, match)
                            },
                            onSkipSpeaking = {
                                onSubmitAnswer(exercise.targetText, true)
                            }
                        )
                    }
                }
                Spacer(Modifier.height(96.dp))
            }

            // Bottom CTA Button:
            // - VocabIntro (Teach Card): Instant "یاد گرفتم! ادامه" button (zero penalty!)
            // - WordBank / TypeTranslation: Tactile "بررسی" check button
            // - Single-tap quizzes (MultipleChoice, FillBlank, Listening): evaluate immediately on tap!
            if (session.feedbackState == null && exercise is Exercise.VocabIntro) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 18.dp, vertical = 14.dp)
                ) {
                    TactileButton(
                        text = "یاد گرفتم! بریم بعدی",
                        onClick = {
                            audioManager.playSoftTap()
                            onContinue()
                        },
                        containerColor = MaterialTheme.colorScheme.primary,
                        shadowColor = extra.primaryShadow,
                        modifier = Modifier.fillMaxWidth(),
                        testTagName = "vocab_intro_continue"
                    )
                }
            } else if (session.feedbackState == null && (exercise is Exercise.WordBank || exercise is Exercise.TypeTranslation)) {
                val canCheck = when (exercise) {
                    is Exercise.WordBank -> selectedPoolIndices.isNotEmpty()
                    is Exercise.TypeTranslation -> typedInput.isNotBlank()
                }
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 18.dp, vertical = 14.dp)
                ) {
                    TactileButton(
                        text = "بررسی",
                        enabled = canCheck,
                        onClick = {
                            when (exercise) {
                                is Exercise.WordBank -> {
                                    val ans = selectedPoolIndices.mapNotNull { wordBankPool.getOrNull(it) }.joinToString(" ")
                                    val ok = normalizeAnswer(ans) == normalizeAnswer(exercise.correctAnswer)
                                    onSubmitAnswer(ans, ok)
                                }
                                is Exercise.TypeTranslation -> {
                                    val ans = typedInput.trim()
                                    val ok = exercise.acceptedAnswers.any {
                                        normalizeAnswer(it) == normalizeAnswer(ans)
                                    }
                                    onSubmitAnswer(ans, ok)
                                }
                            }
                        },
                        modifier = Modifier.fillMaxWidth(),
                        testTagName = "lesson_check_button"
                    )
                }
            }
        }

        // Authentic Duolingo Slide-Up Answer Feedback Banner
        AnimatedVisibility(
            visible = session.feedbackState != null,
            enter = slideInVertically { it },
            modifier = Modifier.align(Alignment.BottomCenter)
        ) {
            val fb = session.feedbackState ?: return@AnimatedVisibility
            val bg = if (fb.isCorrect) {
                if (extra.isDark) Color(0xFF1A2F1C) else Color(0xFFD7FFB8)
            } else {
                if (extra.isDark) Color(0xFF331B1E) else Color(0xFFFFDFE0)
            }
            val titleColor = if (fb.isCorrect) {
                if (extra.isDark) Color(0xFF7BE832) else Color(0xFF58A700)
            } else {
                extra.heart
            }

            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
                color = bg,
                shadowElevation = 14.dp
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp, vertical = 18.dp)
                ) {
                    Text(
                        text = if (fb.isCorrect) "عالی بود! کاملاً درسته ✅" else "پاسخ صحیح: ${fb.correctAnswer}",
                        style = MaterialTheme.typography.titleMedium,
                        color = titleColor,
                        fontWeight = FontWeight.ExtraBold
                    )
                    val correctAnswerIsTarget = !fb.isCorrect && (
                        exercise is Exercise.TypeTranslation ||
                            exercise is Exercise.WordBank ||
                            exercise is Exercise.FillBlank ||
                            exercise is Exercise.Speaking ||
                            (exercise is Exercise.MultipleChoice && exercise.isReverseFaToEn)
                        )
                    if (correctAnswerIsTarget) {
                        val ansPron = remember(fb.correctAnswer, session.courseId) {
                            PersianPronunciationEngine.transcribe(fb.correctAnswer, session.courseId)
                        }
                        if (ansPron.isNotBlank()) {
                            Spacer(Modifier.height(2.dp))
                            PronunciationSubtitle(
                                pronunciation = "تلفظ: $ansPron",
                                fontSize = 12.5.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                fontWeight = FontWeight.SemiBold
                            )
                        }
                    }
                    if (fb.grammarTipFa.isNotBlank()) {
                        Spacer(Modifier.height(4.dp))
                        Text(
                            text = "💡 ${fb.grammarTipFa}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }

                    if (!fb.isCorrect) {
                        Spacer(Modifier.height(10.dp))
                        if (session.aiExplanationLoading) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp)
                                Spacer(Modifier.width(8.dp))
                                Text("پاندا در حال تحلیل اشتباهت است...", style = MaterialTheme.typography.bodySmall)
                            }
                        } else if (session.aiExplanationResult != null) {
                            Surface(
                                shape = RoundedCornerShape(14.dp),
                                color = MaterialTheme.colorScheme.surface
                            ) {
                                Text(
                                    text = session.aiExplanationResult.text,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurface,
                                    modifier = Modifier.padding(12.dp)
                                )
                            }
                        } else {
                            Surface(
                                shape = RoundedCornerShape(14.dp),
                                color = MaterialTheme.colorScheme.surface,
                                border = BorderStroke(1.5.dp, extra.coachViolet),
                                modifier = Modifier
                                    .testTag("ask_panda_why_button")
                                    .clickable(onClick = onAskPandaWhy)
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Icon(
                                        Icons.Default.Psychology,
                                        contentDescription = "توضیح پاندا",
                                        tint = extra.coachViolet,
                                        modifier = Modifier.size(18.dp)
                                    )
                                    Spacer(Modifier.width(6.dp))
                                    Text(
                                        text = "چرا اشتباه شد؟ از مربی پاندا بپرس 🐼",
                                        style = MaterialTheme.typography.labelLarge,
                                        color = extra.coachViolet
                                    )
                                }
                            }
                        }
                    }

                    Spacer(Modifier.height(14.dp))
                    TactileButton(
                        text = "ادامه",
                        onClick = onContinue,
                        containerColor = if (fb.isCorrect) MaterialTheme.colorScheme.primary else extra.heart,
                        shadowColor = if (fb.isCorrect) extra.primaryShadow else extra.heartShadow,
                        modifier = Modifier.fillMaxWidth(),
                        testTagName = "lesson_continue_button"
                    )
                }
            }
        }
    }

    // --- Mid-Lesson Exit Confirmation Bottom Sheet with Animated Grumpy NO HAPPY Panda! ---
    if (showQuitConfirmSheet) {
        ModalBottomSheet(
            onDismissRequest = { showQuitConfirmSheet = false },
            containerColor = MaterialTheme.colorScheme.surface
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 24.dp, vertical = 10.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                AnimatedPolandPanda(
                    mood = PandaMood.NO_HAPPY,
                    size = 164.dp
                )
                Spacer(Modifier.height(10.dp))
                Text(
                    text = "صبر کن! وسط درس نرو!",
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.ExtraBold,
                    color = MaterialTheme.colorScheme.onSurface,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(6.dp))
                Text(
                    text = "اگه الان از درس خارج بشی، کل پیشرفت این مرحله از دست می‌ره و پاندا خیلی ناراحت می‌شه!",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(22.dp))
                TactileButton(
                    text = "ادامه یادگیری",
                    onClick = { showQuitConfirmSheet = false },
                    containerColor = MaterialTheme.colorScheme.secondary,
                    shadowColor = extra.secondaryShadow,
                    modifier = Modifier.fillMaxWidth(),
                    testTagName = "quit_sheet_keep_learning"
                )
                Spacer(Modifier.height(10.dp))
                TextButton(
                    onClick = {
                        showQuitConfirmSheet = false
                        onExit()
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("quit_sheet_confirm_exit")
                ) {
                    Text(
                        text = "خروج از درس",
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.ExtraBold,
                        color = extra.heart
                    )
                }
                Spacer(Modifier.height(18.dp))
            }
        }
    }
}

@Composable
private fun PandaSpeechPromptRow(
    mood: PandaMood,
    targetText: String,
    pronunciationFa: String = "",
    isRtlTarget: Boolean = false,
    onSpeakNormal: () -> Unit,
    onSpeakSlow: () -> Unit
) {
    val extra = LocalPolandColors.current
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically
    ) {
        AnimatedPolandPanda(mood = mood, size = 94.dp)
        Spacer(Modifier.width(10.dp))
        Surface(
            modifier = Modifier
                .weight(1f)
                .clickable(onClick = onSpeakNormal),
            shape = RoundedCornerShape(18.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(2.dp, extra.cardBorder)
        ) {
            Row(
                modifier = Modifier.padding(horizontal = 6.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(
                    onClick = onSpeakNormal,
                    modifier = Modifier
                        .size(48.dp)
                        .testTag("prompt_speak_normal")
                ) {
                    Icon(
                        Icons.AutoMirrored.Filled.VolumeUp,
                        contentDescription = "تلفظ عادی",
                        tint = MaterialTheme.colorScheme.secondary,
                        modifier = Modifier.size(26.dp)
                    )
                }
                Column(modifier = Modifier.weight(1f)) {
                    CompositionLocalProvider(
                        LocalLayoutDirection provides if (isRtlTarget) LayoutDirection.Rtl else LayoutDirection.Ltr
                    ) {
                        Text(
                            text = targetText,
                            fontFamily = if (isRtlTarget) MaterialTheme.typography.titleMedium.fontFamily else LatinFontFamily,
                            fontSize = 19.sp,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    if (pronunciationFa.isNotBlank()) {
                        Spacer(Modifier.height(2.dp))
                        PronunciationSubtitle(
                            pronunciation = pronunciationFa,
                            fontSize = 12.5.sp
                        )
                    }
                }
                IconButton(
                    onClick = onSpeakSlow,
                    modifier = Modifier
                        .size(48.dp)
                        .testTag("prompt_speak_slow")
                ) {
                    Text("🐢", fontSize = 18.sp)
                }
            }
        }
    }
}

@Composable
private fun OptionChoiceCard(
    text: String,
    pronunciationFa: String? = null,
    selected: Boolean,
    enabled: Boolean,
    isLtrText: Boolean = false,
    resultState: Boolean? = null,
    onClick: () -> Unit
) {
    val extra = LocalPolandColors.current
    val borderColor by animateColorAsState(
        targetValue = when (resultState) {
            true -> MaterialTheme.colorScheme.primary
            false -> extra.heart
            null -> if (selected) MaterialTheme.colorScheme.secondary else extra.cardBorder
        },
        label = "opt_border"
    )
    val lipColor = when (resultState) {
        true -> extra.primaryShadow
        false -> extra.heartShadow
        null -> if (selected) extra.secondaryShadow else extra.cardBorderShadow
    }
    val bgColor = when (resultState) {
        true -> if (extra.isDark) Color(0xFF1A2F1C) else Color(0xFFD7FFB8)
        false -> if (extra.isDark) Color(0xFF331B1E) else Color(0xFFFFDFE0)
        null -> if (selected) MaterialTheme.colorScheme.secondaryContainer else MaterialTheme.colorScheme.surface
    }
    val textColor = when (resultState) {
        true -> if (extra.isDark) Color(0xFF7BE832) else Color(0xFF468A00)
        false -> extra.heart
        null -> if (selected) MaterialTheme.colorScheme.secondary else MaterialTheme.colorScheme.onSurface
    }
    val pronColor = when (resultState) {
        true, false -> textColor.copy(alpha = 0.85f)
        null -> MaterialTheme.colorScheme.onSecondaryContainer
    }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(enabled = enabled, onClick = onClick)
    ) {
        Box(
            modifier = Modifier
                .matchParentSize()
                .padding(top = 4.dp)
                .clip(RoundedCornerShape(16.dp))
                .background(lipColor)
        )
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .padding(bottom = 4.dp),
            shape = RoundedCornerShape(16.dp),
            color = bgColor,
            border = BorderStroke(2.dp, borderColor)
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 12.dp)
            ) {
                if (isLtrText) {
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        Text(
                            text = text,
                            fontFamily = LatinFontFamily,
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            color = textColor,
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                } else {
                    Text(
                        text = text,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                        color = textColor,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
                if (!pronunciationFa.isNullOrBlank()) {
                    Spacer(Modifier.height(2.dp))
                    PronunciationSubtitle(
                        pronunciation = pronunciationFa,
                        fontSize = 12.sp,
                        color = pronColor,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
}

@Composable
private fun OptionChipLtr(
    text: String,
    pronunciationFa: String = "",
    selected: Boolean,
    enabled: Boolean,
    isRtlTarget: Boolean = false,
    resultState: Boolean? = null,
    onClick: () -> Unit
) {
    val extra = LocalPolandColors.current
    val showRaised = enabled || resultState != null
    val lipColor = when (resultState) {
        true -> extra.primaryShadow
        false -> extra.heartShadow
        null -> when {
            !enabled -> Color.Transparent
            selected -> extra.secondaryShadow
            else -> extra.cardBorderShadow
        }
    }
    val bgColor = when (resultState) {
        true -> if (extra.isDark) Color(0xFF1A2F1C) else Color(0xFFD7FFB8)
        false -> if (extra.isDark) Color(0xFF331B1E) else Color(0xFFFFDFE0)
        null -> when {
            !enabled -> MaterialTheme.colorScheme.surfaceVariant
            selected -> MaterialTheme.colorScheme.secondaryContainer
            else -> MaterialTheme.colorScheme.surface
        }
    }
    val borderColor = when (resultState) {
        true -> MaterialTheme.colorScheme.primary
        false -> extra.heart
        null -> when {
            !enabled -> extra.cardBorder.copy(alpha = 0.5f)
            selected -> MaterialTheme.colorScheme.secondary
            else -> extra.cardBorder
        }
    }
    val textColor = when (resultState) {
        true -> if (extra.isDark) Color(0xFF7BE832) else Color(0xFF468A00)
        false -> extra.heart
        null -> if (enabled) MaterialTheme.colorScheme.onSurface else Color.Transparent
    }
    val pronColor = when {
        resultState != null -> textColor.copy(alpha = 0.85f)
        !enabled -> Color.Transparent
        else -> MaterialTheme.colorScheme.onSecondaryContainer
    }
    Box(
        modifier = Modifier.clickable(enabled = enabled, onClick = onClick)
    ) {
        if (showRaised) {
            Box(
                modifier = Modifier
                    .matchParentSize()
                    .padding(top = 3.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(lipColor)
            )
        }
        Surface(
            modifier = Modifier.padding(bottom = if (showRaised) 3.dp else 0.dp),
            shape = RoundedCornerShape(14.dp),
            color = bgColor,
            border = BorderStroke(2.dp, borderColor)
        ) {
            Column(
                modifier = Modifier.padding(horizontal = 13.dp, vertical = 8.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    text = text,
                    fontFamily = if (isRtlTarget) MaterialTheme.typography.titleSmall.fontFamily else LatinFontFamily,
                    fontWeight = FontWeight.Bold,
                    fontSize = 15.sp,
                    color = textColor,
                    textAlign = TextAlign.Center
                )
                if (pronunciationFa.isNotBlank()) {
                    PronunciationSubtitle(
                        pronunciation = pronunciationFa,
                        fontSize = 11.5.sp,
                        color = pronColor,
                        textAlign = TextAlign.Center
                    )
                }
            }
        }
    }
}

@Composable
private fun MatchingPairsExerciseView(
    exercise: Exercise.MatchingPairs,
    courseId: String,
    enabled: Boolean,
    isTargetRtl: Boolean = false,
    onSpeak: (String) -> Unit,
    onTapRight: () -> Unit,
    onPairMatched: () -> Unit,
    onPairMismatch: () -> Unit,
    onAllMatched: () -> Unit
) {
    val extra = LocalPolandColors.current
    val leftItems = remember(exercise.id) { exercise.pairs.map { it.first }.shuffled() }
    val rightItems = remember(exercise.id) { exercise.pairs.map { it.second }.shuffled() }
    val pairMap = remember(exercise.id) { exercise.pairs.toMap() }

    var pickedLeft by remember(exercise.id) { mutableStateOf<String?>(null) }
    var pickedRight by remember(exercise.id) { mutableStateOf<String?>(null) }
    val matchedLefts = remember(exercise.id) { mutableStateListOf<String>() }
    var mismatchFlash by remember(exercise.id) { mutableStateOf(false) }

    fun tryMatch(l: String?, r: String?) {
        if (l == null || r == null) return
        if (pairMap[l] == r) {
            matchedLefts.add(l)
            pickedLeft = null
            pickedRight = null
            mismatchFlash = false
            if (matchedLefts.size == exercise.pairs.size) {
                onAllMatched()
            } else {
                onPairMatched()
            }
        } else {
            mismatchFlash = true
            pickedLeft = null
            pickedRight = null
            onPairMismatch()
        }
    }

    if (mismatchFlash) {
        Text(
            text = "این دو کلمه جفت نیستند؛ دوباره امتحان کن!",
            style = MaterialTheme.typography.labelMedium,
            fontWeight = FontWeight.Bold,
            color = extra.heart
        )
        Spacer(Modifier.height(8.dp))
    }

    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            leftItems.forEach { word ->
                val isMatched = matchedLefts.contains(word)
                val isPicked = pickedLeft == word
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable(enabled = enabled && !isMatched) {
                            if (pickedRight == null) {
                                onSpeak(word)
                            }
                            pickedLeft = word
                            tryMatch(word, pickedRight)
                        },
                    shape = RoundedCornerShape(16.dp),
                    color = when {
                        isMatched -> MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
                        isPicked -> MaterialTheme.colorScheme.secondaryContainer
                        else -> MaterialTheme.colorScheme.surface
                    },
                    border = BorderStroke(
                        2.dp,
                        when {
                            isMatched -> extra.cardBorder.copy(alpha = 0.4f)
                            isPicked -> MaterialTheme.colorScheme.secondary
                            else -> extra.cardBorder
                        }
                    )
                ) {
                    val wordPron = remember(word, courseId) {
                        PersianPronunciationEngine.transcribe(word, courseId)
                    }
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 11.dp, horizontal = 8.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            text = word,
                            fontFamily = if (isTargetRtl) MaterialTheme.typography.titleSmall.fontFamily else LatinFontFamily,
                            fontWeight = FontWeight.Bold,
                            textAlign = TextAlign.Center,
                            color = if (isMatched) MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f) else MaterialTheme.colorScheme.onSurface
                        )
                        if (wordPron.isNotBlank()) {
                            PronunciationSubtitle(
                                pronunciation = wordPron,
                                fontSize = 11.5.sp,
                                textAlign = TextAlign.Center,
                                color = if (isMatched) {
                                    MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.35f)
                                } else {
                                    MaterialTheme.colorScheme.onSecondaryContainer
                                }
                            )
                        }
                    }
                }
            }
        }
        Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            rightItems.forEach { meaning ->
                val isMatched = matchedLefts.any { pairMap[it] == meaning }
                val isPicked = pickedRight == meaning
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable(enabled = enabled && !isMatched) {
                            onTapRight()
                            pickedRight = meaning
                            tryMatch(pickedLeft, meaning)
                        },
                    shape = RoundedCornerShape(16.dp),
                    color = when {
                        isMatched -> MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f)
                        isPicked -> MaterialTheme.colorScheme.secondaryContainer
                        else -> MaterialTheme.colorScheme.surface
                    },
                    border = BorderStroke(
                        2.dp,
                        when {
                            isMatched -> extra.cardBorder.copy(alpha = 0.4f)
                            isPicked -> MaterialTheme.colorScheme.secondary
                            else -> extra.cardBorder
                        }
                    )
                ) {
                    Text(
                        text = meaning,
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold,
                        textAlign = TextAlign.Center,
                        color = if (isMatched) MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.4f) else MaterialTheme.colorScheme.onSurface,
                        modifier = Modifier.padding(vertical = 15.dp, horizontal = 8.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun SpeakingExerciseView(
    exercise: Exercise.Speaking,
    courseId: String,
    languageTag: String,
    isRtlTarget: Boolean = false,
    audioManager: AudioFeedbackManager,
    spokenText: String,
    onSpokenResult: (String) -> Unit,
    onSkipSpeaking: () -> Unit
) {
    val context = LocalContext.current
    val extra = LocalPolandColors.current
    var isListening by remember { mutableStateOf(false) }
    var micError by remember { mutableStateOf<String?>(null) }

    val speechRecognizer = remember {
        if (SpeechRecognizer.isRecognitionAvailable(context)) {
            SpeechRecognizer.createSpeechRecognizer(context)
        } else null
    }

    DisposableEffect(speechRecognizer) {
        onDispose { speechRecognizer?.destroy() }
    }

    fun startSpeech() {
        audioManager.stopSpeech()
        val sr = speechRecognizer
        if (sr == null) {
            micError = "تشخیص گفتار روی این دستگاه فعال نیست؛ می‌توانی گزینه پایین را بزنی."
            return
        }
        micError = null
        isListening = true
        sr.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() { isListening = false }
            override fun onError(error: Int) {
                isListening = false
                micError = "صدا واضح دریافت نشد؛ دوباره امتحان کن یا رد شو."
            }
            override fun onResults(results: Bundle?) {
                isListening = false
                val heard = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull().orEmpty()
                if (heard.isNotBlank()) onSpokenResult(heard)
            }
            override fun onPartialResults(partialResults: Bundle?) {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
        })
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, languageTag)
        }
        sr.startListening(intent)
    }

    val permLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) startSpeech() else micError = "مجوز میکروفون داده نشد."
    }

    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
        PandaSpeechPromptRow(
            mood = PandaMood.PEEKING_CURIOUS,
            targetText = exercise.targetText,
            pronunciationFa = remember(exercise.targetText, courseId) {
                PersianPronunciationEngine.transcribe(exercise.targetText, courseId)
            },
            isRtlTarget = isRtlTarget,
            onSpeakNormal = { audioManager.speak(exercise.targetText, languageTag, false) },
            onSpeakSlow = { audioManager.speak(exercise.targetText, languageTag, true) }
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = "معنی: ${exercise.meaningFa}",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
        Spacer(Modifier.height(24.dp))

        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(64.dp)
                .testTag("speaking_mic_button")
                .clickable {
                    val hasPerm = ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
                    if (hasPerm) startSpeech() else permLauncher.launch(Manifest.permission.RECORD_AUDIO)
                }
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(top = 5.dp)
                    .clip(RoundedCornerShape(18.dp))
                    .background(if (isListening) extra.heartShadow else extra.secondaryShadow)
            )
            Row(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(bottom = 5.dp)
                    .clip(RoundedCornerShape(18.dp))
                    .background(if (isListening) extra.heart else MaterialTheme.colorScheme.secondary),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.Center
            ) {
                Icon(Icons.Default.Mic, contentDescription = "شروع صحبت", tint = Color.White, modifier = Modifier.size(26.dp))
                Spacer(Modifier.width(8.dp))
                Text(
                    text = if (isListening) "در حال گوش دادن..." else "برای صحبت کردن لمس کن",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.ExtraBold,
                    color = Color.White
                )
            }
        }

        if (spokenText.isNotBlank()) {
            Spacer(Modifier.height(10.dp))
            Text("شنیده شد: «$spokenText»", style = MaterialTheme.typography.bodySmall)
        }
        micError?.let {
            Spacer(Modifier.height(8.dp))
            Text(it, style = MaterialTheme.typography.bodySmall, color = extra.heart, textAlign = TextAlign.Center)
        }

        Spacer(Modifier.height(18.dp))
        TextButton(
            onClick = onSkipSpeaking,
            modifier = Modifier.testTag("speaking_skip_button")
        ) {
            Text(
                text = "الان نمی‌توانم صحبت کنم",
                style = MaterialTheme.typography.labelLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
}

@Composable
private fun VocabIntroCard(
    exercise: Exercise.VocabIntro,
    courseId: String,
    isRtlTarget: Boolean,
    onSpeakNormal: () -> Unit,
    onSpeakSlow: () -> Unit
) {
    val extra = LocalPolandColors.current
    val pronunciationFa = remember(exercise.targetText, courseId) {
        PersianPronunciationEngine.transcribe(exercise.targetText, courseId)
    }

    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        // Tactile Flashcard Hero Container
        Surface(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(2.dp, extra.coachViolet.copy(alpha = 0.45f)),
            shadowElevation = 4.dp
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 20.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                AnimatedPolandPanda(
                    mood = PandaMood.PEEKING_CURIOUS,
                    size = 86.dp
                )
                Spacer(Modifier.height(10.dp))

                // Target Word / Phrase in proper script direction
                CompositionLocalProvider(
                    LocalLayoutDirection provides if (isRtlTarget) LayoutDirection.Rtl else LayoutDirection.Ltr
                ) {
                    Text(
                        text = exercise.targetText,
                        style = MaterialTheme.typography.headlineMedium,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.onSurface,
                        textAlign = TextAlign.Center,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("vocab_intro_target")
                    )
                }

                // Crisp Vocalized Persian Pronunciation Guide directly under the word
                if (pronunciationFa.isNotBlank()) {
                    Spacer(Modifier.height(6.dp))
                    Surface(
                        shape = RoundedCornerShape(12.dp),
                        color = MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.5f)
                    ) {
                        PronunciationSubtitle(
                            pronunciation = pronunciationFa,
                            fontSize = 15.sp,
                            fontWeight = FontWeight.SemiBold,
                            textAlign = TextAlign.Center,
                            modifier = Modifier
                                .padding(horizontal = 14.dp, vertical = 4.dp)
                                .testTag("vocab_intro_pronunciation")
                        )
                    }
                }

                Spacer(Modifier.height(16.dp))

                // Normal + Slow (🐢) Studio Audio Replay Controls (>= 48.dp touch target)
                Row(
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.secondary,
                        border = BorderStroke(2.dp, extra.secondaryShadow),
                        modifier = Modifier
                            .height(48.dp)
                            .testTag("vocab_intro_speak_normal")
                            .clickable(onClick = onSpeakNormal)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 18.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(
                                Icons.AutoMirrored.Filled.VolumeUp,
                                contentDescription = "پخش تلفظ عادی",
                                tint = Color.White,
                                modifier = Modifier.size(22.dp)
                            )
                            Text(
                                text = "تلفظ واضح",
                                style = MaterialTheme.typography.labelLarge,
                                fontWeight = FontWeight.ExtraBold,
                                color = Color.White
                            )
                        }
                    }

                    Surface(
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.secondaryContainer,
                        border = BorderStroke(2.dp, MaterialTheme.colorScheme.secondary.copy(alpha = 0.5f)),
                        modifier = Modifier
                            .height(48.dp)
                            .testTag("vocab_intro_speak_slow")
                            .clickable(onClick = onSpeakSlow)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 16.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Text(text = "🐢", fontSize = 18.sp)
                            Text(
                                text = "آهسته",
                                style = MaterialTheme.typography.labelLarge,
                                fontWeight = FontWeight.ExtraBold,
                                color = MaterialTheme.colorScheme.secondary
                            )
                        }
                    }
                }

                Spacer(Modifier.height(20.dp))
                HorizontalDivider(color = extra.cardBorder)
                Spacer(Modifier.height(18.dp))

                // Clear Highlighted Persian Meaning Box
                Text(
                    text = "معنی فارسی",
                    style = MaterialTheme.typography.labelMedium,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.height(6.dp))
                Surface(
                    shape = RoundedCornerShape(16.dp),
                    color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.55f),
                    border = BorderStroke(1.5.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text(
                        text = exercise.meaningFa,
                        style = MaterialTheme.typography.headlineSmall,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.primary,
                        textAlign = TextAlign.Center,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 14.dp)
                            .testTag("vocab_intro_meaning")
                    )
                }
            }
        }

        if (exercise.grammarTipFa.isNotBlank()) {
            Spacer(Modifier.height(14.dp))
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(16.dp),
                color = extra.gold.copy(alpha = 0.12f),
                border = BorderStroke(1.5.dp, extra.gold.copy(alpha = 0.55f))
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                    verticalAlignment = Alignment.Top
                ) {
                    Text(text = "💡", fontSize = 18.sp)
                    Spacer(Modifier.width(8.dp))
                    Text(
                        text = exercise.grammarTipFa,
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                }
            }
        }
    }
}

@Composable
private fun DuolingoSummaryBox(title: String, value: String, accent: Color, modifier: Modifier = Modifier) {
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(18.dp),
        color = accent,
        border = BorderStroke(2.dp, accent)
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                text = title,
                style = MaterialTheme.typography.labelSmall,
                fontWeight = FontWeight.ExtraBold,
                color = Color.White,
                modifier = Modifier.padding(vertical = 5.dp)
            )
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(2.dp),
                shape = RoundedCornerShape(15.dp),
                color = MaterialTheme.colorScheme.surface
            ) {
                Text(
                    text = value,
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.ExtraBold,
                    color = accent,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.padding(vertical = 12.dp)
                )
            }
        }
    }
}

private fun extractSourceSentenceFa(promptFa: String): String {
    val start = promptFa.indexOf('«')
    val end = promptFa.lastIndexOf('»')
    if (start >= 0 && end > start + 1) {
        return promptFa.substring(start + 1, end).trim()
    }
    return promptFa.substringAfter(':', promptFa).trim()
}

internal fun normalizeAnswer(raw: String): String {
    val preNormalized = raw
        .lowercase()
        .replace("ß", "ss")
        .replace("ё", "е")
        // Unify Arabic/Persian Alef, Yeh, Kaf, Ta-Marbuta & strip Arabic harakat
        .replace(Regex("[\\u064B-\\u065F\\u0670\\u0640]"), "")
        .replace('أ', 'ا')
        .replace('إ', 'ا')
        .replace('آ', 'ا')
        .replace('ى', 'ي')
        .replace('ی', 'ي')
        .replace('ک', 'ك')
        .replace('ة', 'ه')

    val strippedAccents = Normalizer.normalize(preNormalized, Normalizer.Form.NFD)
        .replace(Regex("\\p{M}+"), "")
        .replace(Regex("[^\\p{L}\\p{N}\\s]"), "")
        .replace(Regex("\\s+"), " ")
        .trim()

    // In Chinese (Hanzi), remove whitespace so WordBank token spacing matches typed Hanzi cleanly
    return if (strippedAccents.any { it in '\u4E00'..'\u9FFF' }) {
        strippedAccents.replace(" ", "")
    } else {
        strippedAccents
    }
}
