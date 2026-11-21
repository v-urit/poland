package com.example.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Flag
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Map
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.School
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.local.LessonProgressEntity
import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.ui.theme.LocalPolandColors

@Composable
fun cefrAccentColor(level: CourseLevel): Color {
    val extra = LocalPolandColors.current
    return when (level) {
        CourseLevel.BASIC -> MaterialTheme.colorScheme.primary
        CourseLevel.ELEMENTARY -> MaterialTheme.colorScheme.secondary
        CourseLevel.INTERMEDIATE -> extra.coachViolet
        CourseLevel.UPPER_INTERMEDIATE -> extra.streakFlame
        CourseLevel.ADVANCED -> Color(0xFFE91E63)
        CourseLevel.MASTERY -> extra.gold
    }
}

/**
 * Compact CEFR International Standard Roadmap Card displayed at the top of each section
 * showing exactly where the stage begins, where it leads, vocab scope, and IELTS/Cambridge equivalent.
 */
@Composable
fun CefrStageSummaryCard(
    section: CourseSection,
    completedLessons: Int,
    totalLessons: Int,
    onOpenFullRoadmap: () -> Unit,
    modifier: Modifier = Modifier
) {
    val extra = LocalPolandColors.current
    val accent = cefrAccentColor(section.level)
    val progress = if (totalLessons > 0) (completedLessons.toFloat() / totalLessons.toFloat()).coerceIn(0f, 1f) else 0f

    Surface(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
            .testTag("cefr_stage_summary_${section.level.badge}"),
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(2.dp, accent.copy(alpha = 0.45f))
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Surface(
                    shape = RoundedCornerShape(10.dp),
                    color = accent
                ) {
                    Text(
                        text = section.level.badge,
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Black,
                        color = Color.White,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                    )
                }
                Spacer(Modifier.width(10.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = section.cefrStandardNameFa,
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.ExtraBold,
                        color = accent
                    )
                    Text(
                        text = section.examEquivalentFa,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                Surface(
                    shape = RoundedCornerShape(12.dp),
                    color = accent.copy(alpha = 0.14f),
                    border = BorderStroke(1.5.dp, accent.copy(alpha = 0.55f)),
                    modifier = Modifier
                        .testTag("open_cefr_full_roadmap")
                        .clickable(onClick = onOpenFullRoadmap)
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = Icons.Default.Map,
                            contentDescription = "نقشه مسیر استاندارد",
                            tint = accent,
                            modifier = Modifier.size(16.dp)
                        )
                        Spacer(Modifier.width(4.dp))
                        Text(
                            text = "مسیر A1–C2",
                            style = MaterialTheme.typography.labelSmall,
                            fontWeight = FontWeight.ExtraBold,
                            color = accent
                        )
                    }
                }
            }

            Spacer(Modifier.height(10.dp))

            // Start -> Goal Progression Block
            Surface(
                shape = RoundedCornerShape(12.dp),
                color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.65f)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(10.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Row(verticalAlignment = Alignment.Top) {
                        Icon(
                            imageVector = Icons.Default.PlayArrow,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(16.dp).padding(top = 2.dp)
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            text = "نقطه شروع: ${section.startPointFa}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    Row(verticalAlignment = Alignment.Top) {
                        Icon(
                            imageVector = Icons.Default.Flag,
                            contentDescription = null,
                            tint = accent,
                            modifier = Modifier.size(16.dp).padding(top = 2.dp)
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            text = "نقطه هدف: ${section.endGoalFa}",
                            style = MaterialTheme.typography.bodySmall,
                            fontWeight = FontWeight.SemiBold,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    if (section.targetVocabFa.isNotBlank()) {
                        Row(verticalAlignment = Alignment.Top) {
                            Icon(
                                imageVector = Icons.Default.School,
                                contentDescription = null,
                                tint = extra.streakFlame,
                                modifier = Modifier.size(16.dp).padding(top = 2.dp)
                            )
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = "دامنه واژگان: ${section.targetVocabFa}",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }

            Spacer(Modifier.height(8.dp))

            // Stage progress bar
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "پیشرفت سطح ${section.level.badge}: $completedLessons از $totalLessons درس",
                    style = MaterialTheme.typography.labelSmall,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    text = "${(progress * 100).toInt()}٪",
                    style = MaterialTheme.typography.labelSmall,
                    fontWeight = FontWeight.Black,
                    color = accent
                )
            }
            Spacer(Modifier.height(4.dp))
            LinearProgressIndicator(
                progress = { progress },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(7.dp)
                    .clip(RoundedCornerShape(4.dp)),
                color = accent,
                trackColor = extra.cardBorder.copy(alpha = 0.55f)
            )
        }
    }
}

/**
 * Full Interactive CEFR International Roadmap Sheet (A1 Breakthrough -> C2 Mastery)
 * showing every stage's starting point, destination, Can-Do outcomes, IELTS/TOEFL mapping, and unit path.
 */
@Composable
fun CefrFullRoadmapSheetContent(
    sections: List<CourseSection>,
    selectedSectionIndex: Int,
    lessonProgress: Map<String, LessonProgressEntity>,
    onSelectSection: (Int) -> Unit,
    onClose: () -> Unit,
    courseNameFa: String = "انگلیسی",
    isSectionUnlocked: (Int) -> Boolean = { it == 0 }
) {
    val extra = LocalPolandColors.current
    val highestBadge = sections.lastOrNull()?.level?.badge ?: "C1"

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 18.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            AnimatedPolandPanda(mood = PandaMood.PEEKING_CURIOUS, size = 64.dp)
            Spacer(Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = "نقشه استاندارد جهانی $courseNameFa",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Black
                )
                Text(
                    text = "مسیر علمی و مرحله‌به‌مرحله یادگیری $courseNameFa از صفر مطلق (A1) تا سطح $highestBadge",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }

        Spacer(Modifier.height(12.dp))
        HorizontalDivider(color = extra.cardBorder)
        Spacer(Modifier.height(10.dp))

        LazyColumn(
            modifier = Modifier
                .fillMaxWidth()
                .weight(1f, fill = false),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            itemsIndexed(sections) { idx, sec ->
                val accent = cefrAccentColor(sec.level)
                val allLessons = sec.units.flatMap { it.lessons }
                val doneCount = allLessons.count { (lessonProgress[it.id]?.completions ?: 0) >= 1 }
                val isSelected = idx == selectedSectionIndex
                val unlocked = isSectionUnlocked(idx)
                val ratio = if (allLessons.isNotEmpty()) doneCount.toFloat() / allLessons.size else 0f

                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("cefr_roadmap_item_${sec.level.badge}")
                        .clickable {
                            onSelectSection(idx)
                            onClose()
                        },
                    shape = RoundedCornerShape(16.dp),
                    color = if (isSelected) accent.copy(alpha = 0.09f) else MaterialTheme.colorScheme.surface,
                    border = BorderStroke(
                        width = if (isSelected) 2.5.dp else 1.5.dp,
                        color = if (isSelected) accent else extra.cardBorder
                    )
                ) {
                    Column(modifier = Modifier.padding(14.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Box(
                                modifier = Modifier
                                    .size(38.dp)
                                    .clip(CircleShape)
                                    .background(if (unlocked) accent else MaterialTheme.colorScheme.surfaceVariant),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = sec.level.badge,
                                    color = if (unlocked) Color.White else MaterialTheme.colorScheme.onSurfaceVariant,
                                    fontWeight = FontWeight.Black,
                                    fontSize = 14.sp
                                )
                            }
                            Spacer(Modifier.width(10.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = sec.titleFa,
                                    style = MaterialTheme.typography.titleSmall,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = MaterialTheme.colorScheme.onSurface
                                )
                                if (sec.examEquivalentFa.isNotBlank()) {
                                    Text(
                                        text = sec.examEquivalentFa,
                                        style = MaterialTheme.typography.labelSmall,
                                        color = if (unlocked) accent else MaterialTheme.colorScheme.onSurfaceVariant,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }
                            if (isSelected) {
                                Surface(
                                    shape = RoundedCornerShape(8.dp),
                                    color = accent
                                ) {
                                    Text(
                                        text = "سطح فعلی",
                                        style = MaterialTheme.typography.labelSmall,
                                        color = Color.White,
                                        fontWeight = FontWeight.Bold,
                                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                                    )
                                }
                            } else if (!unlocked) {
                                Surface(
                                    shape = RoundedCornerShape(8.dp),
                                    color = MaterialTheme.colorScheme.surfaceVariant
                                ) {
                                    Row(
                                        modifier = Modifier.padding(horizontal = 7.dp, vertical = 3.dp),
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Icon(
                                            imageVector = Icons.Default.Lock,
                                            contentDescription = "قفل",
                                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                            modifier = Modifier.size(12.dp)
                                        )
                                        Spacer(Modifier.width(3.dp))
                                        Text(
                                            text = "قفل",
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                            fontWeight = FontWeight.Bold
                                        )
                                    }
                                }
                            }
                        }

                        if (sec.startPointFa.isNotBlank()) {
                            Spacer(Modifier.height(8.dp))
                            Text(
                                text = "▶ شروع: ${sec.startPointFa}",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        if (sec.endGoalFa.isNotBlank()) {
                            Spacer(Modifier.height(4.dp))
                            Text(
                                text = "🏁 هدف نهایی: ${sec.endGoalFa}",
                                style = MaterialTheme.typography.bodySmall,
                                fontWeight = FontWeight.SemiBold,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                        }
                        if (sec.targetVocabFa.isNotBlank()) {
                            Spacer(Modifier.height(4.dp))
                            Text(
                                text = "📚 ${sec.targetVocabFa} • ${sec.units.size} یونیت (${allLessons.size} درس)",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }

                        if (sec.canDoSkillsFa.isNotEmpty()) {
                            Spacer(Modifier.height(8.dp))
                            sec.canDoSkillsFa.forEach { skill ->
                                Row(
                                    modifier = Modifier.padding(vertical = 2.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Icon(
                                        imageVector = Icons.Default.CheckCircle,
                                        contentDescription = null,
                                        tint = accent,
                                        modifier = Modifier.size(14.dp)
                                    )
                                    Spacer(Modifier.width(6.dp))
                                    Text(
                                        text = skill,
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }
                        }

                        Spacer(Modifier.height(8.dp))
                        LinearProgressIndicator(
                            progress = { ratio },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(6.dp)
                                .clip(RoundedCornerShape(3.dp)),
                            color = accent,
                            trackColor = extra.cardBorder.copy(alpha = 0.5f)
                        )
                    }
                }
            }
        }

        Spacer(Modifier.height(14.dp))
        TactileButton(
            text = "بستن و ادامه یادگیری",
            onClick = onClose,
            modifier = Modifier.fillMaxWidth(),
            testTagName = "close_cefr_roadmap_button"
        )
        Spacer(Modifier.height(22.dp))
    }
}
