package com.example.ui.components

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Flip
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.curriculum.PersianPronunciationEngine
import com.example.data.local.MistakeEntity
import com.example.system.AudioFeedbackManager
import com.example.ui.theme.LatinFontFamily
import com.example.ui.theme.LocalPolandColors

/**
 * Interactive Review Flashcards Sheet (کارت‌های مرور اشتباهات) for the active language.
 * Displays each saved wrong word with vocalized Persian pronunciation, studio narrator audio,
 * tap-to-reveal translation & grammar tip, one-tap mastery removal, and review quiz launch.
 */
@Composable
fun ReviewCardsSheetContent(
    courseId: String,
    courseNameFa: String,
    ttsLanguageTag: String,
    mistakes: List<MistakeEntity>,
    audioManager: AudioFeedbackManager,
    onDeleteMistake: (Int) -> Unit,
    onStartReviewQuiz: () -> Unit,
    onClose: () -> Unit
) {
    val extra = LocalPolandColors.current

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp)
            .padding(bottom = 22.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = "کارت‌های مرور اشتباهات ($courseNameFa)",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold
                )
                Spacer(Modifier.height(2.dp))
                Text(
                    text = "${mistakes.size} کارت آماده مرور — روی هر کارت بزن تا معنی و نکته نمایش داده شود",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            TextButton(onClick = onClose) {
                Text("بستن", fontWeight = FontWeight.Bold)
            }
        }

        Spacer(Modifier.height(12.dp))

        if (mistakes.isEmpty()) {
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(18.dp),
                color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.55f),
                border = BorderStroke(1.5.dp, MaterialTheme.colorScheme.primary)
            ) {
                Column(
                    modifier = Modifier.padding(20.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("🎉", fontSize = 36.sp)
                    Spacer(Modifier.height(8.dp))
                    Text(
                        text = "همه اشتباهات $courseNameFa مرور و تسلط شدند!",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.ExtraBold,
                        textAlign = TextAlign.Center
                    )
                }
            }
        } else {
            LazyColumn(
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(max = 400.dp),
                contentPadding = PaddingValues(vertical = 4.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                items(mistakes, key = { it.id }) { mistake ->
                    ReviewFlashCardItem(
                        mistake = mistake,
                        courseId = courseId,
                        ttsLanguageTag = ttsLanguageTag,
                        audioManager = audioManager,
                        onMarkMastered = { onDeleteMistake(mistake.id) }
                    )
                }
            }

            Spacer(Modifier.height(14.dp))
            HorizontalDivider(color = extra.cardBorder)
            Spacer(Modifier.height(14.dp))

            TactileButton(
                text = "شروع آزمون مرور اشتباهات (${mistakes.size.coerceAtMost(5)} سؤال) 🎯",
                onClick = {
                    onClose()
                    onStartReviewQuiz()
                },
                containerColor = extra.coachViolet,
                shadowColor = extra.coachShadow,
                modifier = Modifier.fillMaxWidth(),
                testTagName = "start_mistakes_quiz_from_cards_button"
            )
        }
    }
}

@Composable
private fun ReviewFlashCardItem(
    mistake: MistakeEntity,
    courseId: String,
    ttsLanguageTag: String,
    audioManager: AudioFeedbackManager,
    onMarkMastered: () -> Unit
) {
    val extra = LocalPolandColors.current
    var revealed by remember(mistake.id) { mutableStateOf(false) }

    // Determine which side is the foreign language phrase to speak & show vocalized pronunciation
    val targetIsForeign = remember(mistake.id, courseId) {
        if (courseId == "ar") {
            !mistake.targetText.any { it == 'پ' || it == 'چ' || it == 'ژ' || it == 'گ' } &&
                !mistake.promptFa.contains("به عربی")
        } else {
            mistake.targetText.none { it in '\u0600'..'\u06FF' }
        }
    }
    val foreignPhrase = if (targetIsForeign) mistake.targetText else mistake.correctAnswer
    val persianMeaning = if (targetIsForeign) mistake.correctAnswer else mistake.targetText
    val isRtlTarget = courseId == "ar"

    Surface(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("review_card_${mistake.id}")
            .clickable { revealed = !revealed },
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(
            width = 2.dp,
            color = if (revealed) extra.coachViolet else extra.cardBorder
        )
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    val pronunciation = remember(foreignPhrase, courseId) {
                        PersianPronunciationEngine.transcribe(foreignPhrase, courseId)
                    }
                    CompositionLocalProvider(
                        LocalLayoutDirection provides if (isRtlTarget) LayoutDirection.Rtl else LayoutDirection.Ltr
                    ) {
                        Text(
                            text = foreignPhrase,
                            style = MaterialTheme.typography.titleMedium,
                            fontFamily = if (isRtlTarget) null else LatinFontFamily,
                            fontWeight = FontWeight.ExtraBold,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    if (pronunciation.isNotBlank()) {
                        Spacer(Modifier.height(3.dp))
                        PronunciationSubtitle(
                            pronunciation = pronunciation,
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.secondary
                        )
                    }
                }
                Spacer(Modifier.width(8.dp))
                // Normal speed audio
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = MaterialTheme.colorScheme.secondaryContainer,
                    modifier = Modifier
                        .size(44.dp)
                        .testTag("review_card_speak_${mistake.id}")
                        .clickable {
                            audioManager.speak(foreignPhrase, ttsLanguageTag, slow = false)
                        }
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.VolumeUp,
                            contentDescription = "پخش تلفظ",
                            tint = MaterialTheme.colorScheme.secondary,
                            modifier = Modifier.size(22.dp)
                        )
                    }
                }
                Spacer(Modifier.width(6.dp))
                // Slow audio
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant,
                    modifier = Modifier
                        .size(44.dp)
                        .clickable {
                            audioManager.speak(foreignPhrase, ttsLanguageTag, slow = true)
                        }
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Text("🐢", fontSize = 17.sp)
                    }
                }
            }

            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = Icons.Default.Flip,
                        contentDescription = "نمایش پاسخ",
                        tint = extra.coachViolet,
                        modifier = Modifier.size(16.dp)
                    )
                    Spacer(Modifier.width(4.dp))
                    Text(
                        text = if (revealed) "پنهان کردن پاسخ" else "لمس کن تا معنی را ببینی",
                        style = MaterialTheme.typography.labelMedium,
                        color = extra.coachViolet,
                        fontWeight = FontWeight.Bold
                    )
                }
                TextButton(
                    onClick = onMarkMastered,
                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp),
                    modifier = Modifier.testTag("review_card_mastered_${mistake.id}")
                ) {
                    Icon(
                        imageVector = Icons.Default.CheckCircle,
                        contentDescription = "یاد گرفتم",
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(16.dp)
                    )
                    Spacer(Modifier.width(4.dp))
                    Text(
                        text = "یاد گرفتم",
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.primary
                    )
                }
            }

            AnimatedVisibility(visible = revealed) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 8.dp)
                        .background(
                            MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.65f),
                            RoundedCornerShape(12.dp)
                        )
                        .padding(12.dp)
                ) {
                    Text(
                        text = "معنی صحیح: $persianMeaning",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.primary
                    )
                    if (mistake.userWrongAnswer.isNotBlank() &&
                        !mistake.userWrongAnswer.equals(mistake.correctAnswer, ignoreCase = true)
                    ) {
                        Spacer(Modifier.height(4.dp))
                        Text(
                            text = "پاسخ اشتباه قبلی: ${mistake.userWrongAnswer}",
                            style = MaterialTheme.typography.bodySmall,
                            color = extra.heart
                        )
                    }
                    if (mistake.grammarTipFa.isNotBlank()) {
                        Spacer(Modifier.height(4.dp))
                        Text(
                            text = "💡 ${mistake.grammarTipFa}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
        }
    }
}
