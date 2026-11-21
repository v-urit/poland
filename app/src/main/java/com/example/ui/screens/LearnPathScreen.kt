package com.example.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.AutoFixHigh
import androidx.compose.material.icons.filled.FastForward
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.LocalFireDepartment
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Map
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.curriculum.CurriculumProgression
import com.example.data.curriculum.CurriculumRepository
import com.example.data.model.UnitItem
import com.example.system.AudioFeedbackManager
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.CefrFullRoadmapSheetContent
import com.example.ui.components.LessonPathNode
import com.example.ui.components.PandaMood
import com.example.ui.components.PathTreasureChestNode
import com.example.ui.components.TactileButton
import com.example.ui.components.TimedBossNode
import com.example.ui.components.ReviewCardsSheetContent
import com.example.ui.components.TopHudBar
import com.example.ui.components.UnitSectionBanner
import com.example.ui.theme.LatinFontFamily
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.PolandMainUiState

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LearnPathScreen(
    state: PolandMainUiState,
    claimedPathChests: Set<String>,
    audioManager: AudioFeedbackManager,
    onSelectCourse: (String) -> Unit,
    onSelectSection: (Int) -> Unit,
    onStartLesson: (String) -> Unit,
    onStartTimedBoss: (String) -> Unit,
    onClaimPathChest: (String) -> Unit,
    onStartJumpHere: (String) -> Unit,
    onStartMistakesReview: () -> Unit,
    onDeleteMistake: (Int) -> Unit = {},
    onStartHeartRecovery: () -> Unit,
    onOpenShop: () -> Unit = {}
) {
    val extra = LocalPolandColors.current
    var showCourseSheet by remember { mutableStateOf(false) }
    var showStreakSheet by remember { mutableStateOf(false) }
    var showHeartsSheet by remember { mutableStateOf(false) }
    var showRoadmapSheet by remember { mutableStateOf(false) }
    var showReviewCardsSheet by remember { mutableStateOf(false) }
    var grammarGuideUnit by remember { mutableStateOf<UnitItem?>(null) }

    val activeSection = state.activeCourse.sections.getOrElse(state.selectedSectionIndex) {
        state.activeCourse.sections.first()
    }

    // Authentic Duolingo rotating vibrant Unit Color Palette (Emerald -> Violet -> Sky -> Orange)
    val unitPalettes = listOf(
        MaterialTheme.colorScheme.primary to extra.primaryShadow,
        extra.coachViolet to extra.coachShadow,
        MaterialTheme.colorScheme.secondary to extra.secondaryShadow,
        extra.streakFlame to extra.streakShadow
    )
    val sidekickMoods = listOf(
        PandaMood.EATING_BAMBOO,
        PandaMood.PEEKING_CURIOUS,
        PandaMood.COOL_SUNGLASSES,
        PandaMood.CHILL_GAMING
    )

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        // 1. Duolingo-style Flat Sticky Top HUD
        TopHudBar(
            course = state.activeCourse,
            profile = state.profile,
            onCourseClick = { showCourseSheet = true },
            onStreakClick = { showStreakSheet = true },
            onGemsClick = onOpenShop,
            onHeartsClick = { showHeartsSheet = true }
        )

        // 2. Main Winding Learning Path
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(bottom = 112.dp, top = 12.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            // Section Selector Strip (A1 Basic / A2-B1 Intermediate / B2 Advanced)
            item {
                LazyRow(
                    modifier = Modifier.fillMaxWidth(),
                    contentPadding = PaddingValues(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    itemsIndexed(state.activeCourse.sections) { idx, sec ->
                        val selected = idx == state.selectedSectionIndex
                        val secUnlocked = CurriculumProgression.isSectionUnlocked(
                            state.activeCourse,
                            idx,
                            state.lessonProgress
                        )
                        Surface(
                            shape = RoundedCornerShape(14.dp),
                            color = if (selected) MaterialTheme.colorScheme.secondaryContainer else MaterialTheme.colorScheme.surface,
                            border = BorderStroke(
                                2.dp,
                                if (selected) MaterialTheme.colorScheme.secondary else extra.cardBorder
                            ),
                            modifier = Modifier
                                .testTag("section_tab_$idx")
                                .clickable { onSelectSection(idx) }
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Surface(
                                    shape = RoundedCornerShape(8.dp),
                                    color = when {
                                        selected -> MaterialTheme.colorScheme.secondary
                                        secUnlocked -> MaterialTheme.colorScheme.primary.copy(alpha = 0.16f)
                                        else -> MaterialTheme.colorScheme.surfaceVariant
                                    }
                                ) {
                                    Text(
                                        text = sec.level.badge,
                                        style = MaterialTheme.typography.labelSmall,
                                        fontWeight = FontWeight.ExtraBold,
                                        color = when {
                                            selected -> Color.White
                                            secUnlocked -> MaterialTheme.colorScheme.primary
                                            else -> MaterialTheme.colorScheme.onSurfaceVariant
                                        },
                                        modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                    )
                                }
                                Spacer(Modifier.width(7.dp))
                                Text(
                                    text = sec.level.titleFa,
                                    style = MaterialTheme.typography.labelLarge,
                                    fontWeight = FontWeight.Bold,
                                    color = when {
                                        selected -> MaterialTheme.colorScheme.secondary
                                        secUnlocked -> MaterialTheme.colorScheme.onSurface
                                        else -> MaterialTheme.colorScheme.onSurfaceVariant
                                    }
                                )
                                if (!secUnlocked) {
                                    Spacer(Modifier.width(5.dp))
                                    Icon(
                                        imageVector = Icons.Default.Lock,
                                        contentDescription = "سطح قفل‌شده",
                                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                        modifier = Modifier.size(14.dp)
                                    )
                                }
                            }
                        }
                    }

                    // Compact optional CEFR roadmap pill inside the selector strip (zero screen clutter!)
                    if (state.activeCourse.sections.any { it.cefrStandardNameFa.isNotBlank() }) {
                        item(key = "cefr_roadmap_chip") {
                            Surface(
                                shape = RoundedCornerShape(14.dp),
                                color = MaterialTheme.colorScheme.surface,
                                border = BorderStroke(2.dp, extra.cardBorder),
                                modifier = Modifier
                                    .testTag("open_cefr_full_roadmap")
                                    .clickable { showRoadmapSheet = true }
                            ) {
                                Row(
                                    modifier = Modifier.padding(horizontal = 11.dp, vertical = 8.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Icon(
                                        imageVector = Icons.Default.Map,
                                        contentDescription = "نقشه مسیر CEFR",
                                        tint = MaterialTheme.colorScheme.primary,
                                        modifier = Modifier.size(16.dp)
                                    )
                                    Spacer(Modifier.width(5.dp))
                                    Text(
                                        text = "مسیر استاندارد",
                                        style = MaterialTheme.typography.labelLarge,
                                        fontWeight = FontWeight.Bold,
                                        color = MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
            }

            // Compact Review Cards & Mistakes Hub Pill (strictly filtered to the active language!)
            val activeCourseMistakes = state.mistakes.filter { it.courseId == state.activeCourse.id }
            if (activeCourseMistakes.isNotEmpty()) {
                item {
                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp)
                            .testTag("mistakes_review_banner")
                            .clickable { showReviewCardsSheet = true },
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(2.dp, extra.coachViolet)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                imageVector = Icons.Default.AutoFixHigh,
                                contentDescription = "کارت‌های مرور اشتباهات",
                                tint = extra.coachViolet,
                                modifier = Modifier.size(22.dp)
                            )
                            Spacer(Modifier.width(10.dp))
                            Text(
                                text = "کارت‌های مرور: ${activeCourseMistakes.size} اشتباه اخیر (${state.activeCourse.nameFa})",
                                style = MaterialTheme.typography.titleSmall,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.onSurface,
                                modifier = Modifier.weight(1f)
                            )
                            Surface(
                                shape = RoundedCornerShape(10.dp),
                                color = extra.coachViolet
                            ) {
                                Text(
                                    text = "مرور",
                                    style = MaterialTheme.typography.labelMedium,
                                    color = Color.White,
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(14.dp))
                }
            }

            // Units & Authentic Duolingo Serpentine S-Curve Path (strictly gated by CEFR level!)
            val sectionUnlocked = CurriculumProgression.isSectionUnlocked(
                state.activeCourse,
                state.selectedSectionIndex,
                state.lessonProgress
            )
            if (!sectionUnlocked) {
                item(key = "section_locked_notice_${activeSection.id}") {
                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 4.dp),
                        shape = RoundedCornerShape(16.dp),
                        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.7f),
                        border = BorderStroke(1.5.dp, extra.cardBorder)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                imageVector = Icons.Default.Lock,
                                contentDescription = "سطح قفل است",
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(20.dp)
                            )
                            Spacer(Modifier.width(10.dp))
                            Text(
                                text = "سطح ${activeSection.level.badge} به ترتیب استاندارد قفل است. بخش قبلی را کامل کن یا اگر از قبل مسلط هستی آزمون تعیین سطح بده.",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                    Spacer(Modifier.height(10.dp))
                }
            }

            activeSection.units.forEachIndexed { unitIdx, unit ->
                val (unitColor, unitShadow) = unitPalettes[unitIdx % unitPalettes.size]
                val sideMood = sidekickMoods[unitIdx % sidekickMoods.size]

                // Strict Duolingo progression: higher sections & later units remain locked until prerequisites finish
                val unitUnlocked = CurriculumProgression.isUnitUnlocked(
                    state.activeCourse,
                    state.selectedSectionIndex,
                    unitIdx,
                    state.lessonProgress
                )

                // Bold Colored Unit Header Banner + Guidebook Button
                item(key = "unit_header_${unit.id}") {
                    UnitSectionBanner(
                        unitLabelFa = "بخش ${state.selectedSectionIndex + 1} (${activeSection.level.badge}) • یونیت ${unit.number}",
                        titleFa = unit.titleFa,
                        subtitleFa = unit.subtitleFa,
                        bannerColor = unitColor,
                        bannerShadow = unitShadow,
                        onGuideClick = { grammarGuideUnit = unit },
                        guideTag = "unit_guide_${unit.id}"
                    )
                    Spacer(Modifier.height(16.dp))
                }

                // Jump-Here Checkpoint Pill on locked sections/units (just like Duolingo!)
                if (!unitUnlocked) {
                    item(key = "jump_here_${unit.id}") {
                        val jumpLabel = if (!sectionUnlocked && unitIdx == 0) {
                            "پرش به سطح ${activeSection.level.badge}؟ (آزمون تعیین سطح)"
                        } else {
                            "پرش به این یونیت؟ (آزمون سریع)"
                        }
                        Surface(
                            modifier = Modifier
                                .padding(bottom = 12.dp)
                                .testTag("jump_here_${unit.id}")
                                .clickable { onStartJumpHere(unit.id) },
                            shape = RoundedCornerShape(16.dp),
                            color = MaterialTheme.colorScheme.surface,
                            border = BorderStroke(2.dp, unitColor)
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 16.dp, vertical = 9.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(
                                    imageVector = Icons.Default.FastForward,
                                    contentDescription = "پرش به اینجا",
                                    tint = unitColor,
                                    modifier = Modifier.size(18.dp)
                                )
                                Spacer(Modifier.width(6.dp))
                                Text(
                                    text = jumpLabel,
                                    style = MaterialTheme.typography.labelLarge,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = unitColor
                                )
                            }
                        }
                    }
                }

                // Serpentine S-Curve Lesson Nodes (explicit 6-lesson curve matching all 6 lessons per unit)
                val sCurveOffsets = listOf(0.dp, (-60).dp, (-28).dp, 42.dp, 58.dp, 0.dp)
                val nextActiveIndex = unit.lessons.indexOfFirst {
                    (state.lessonProgress[it.id]?.completions ?: 0) < 4
                }

                unit.lessons.forEachIndexed { idx, lesson ->
                    item(key = "lesson_row_${lesson.id}") {
                        val prog = state.lessonProgress[lesson.id]
                        val completions = prog?.completions ?: 0
                        val unlocked = CurriculumProgression.isLessonUnlocked(
                            state.activeCourse,
                            lesson.id,
                            state.lessonProgress
                        )
                        val isCurrentNext = unlocked && idx == nextActiveIndex
                        val xShift = sCurveOffsets[idx % sCurveOffsets.size]

                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            // Animated Panda character cheering beside the path (like Duo/Lily beside Duolingo's winding trail!)
                            if (idx == 1) {
                                AnimatedPolandPanda(
                                    mood = sideMood,
                                    size = 104.dp,
                                    modifier = Modifier
                                        .align(Alignment.CenterEnd)
                                        .padding(end = 18.dp)
                                )
                            }

                            LessonPathNode(
                                titleFa = lesson.titleFa,
                                iconType = lesson.iconType,
                                completions = completions,
                                unlocked = unlocked,
                                isCurrentNext = isCurrentNext,
                                unitAccentColor = unitColor,
                                unitAccentShadow = unitShadow,
                                onClick = { onStartLesson(lesson.id) },
                                modifier = Modifier.offset(x = xShift),
                                nodeTag = "lesson_node_${lesson.id}"
                            )
                        }
                    }

                    // Place an interactive Treasure Chest right along the winding path after Lesson 2!
                    if (idx == 1 && unit.lessons.size >= 3) {
                        item(key = "path_chest_${unit.id}") {
                            val chestUnlocked = unitUnlocked &&
                                (state.lessonProgress[unit.lessons[0].id]?.completions ?: 0) >= 1
                            val chestClaimed = claimedPathChests.contains(unit.id)
                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(vertical = 6.dp),
                                contentAlignment = Alignment.Center
                            ) {
                                PathTreasureChestNode(
                                    unlocked = chestUnlocked,
                                    claimed = chestClaimed,
                                    onClick = { onClaimPathChest(unit.id) },
                                    modifier = Modifier.offset(x = 42.dp),
                                    nodeTag = "path_chest_${unit.id}"
                                )
                            }
                        }
                    }
                }

                // End-of-Unit Timed Boss Challenge (STRICT: unlocks ONLY after ALL lessons in the unit are completed!)
                item(key = "timed_boss_${unit.id}") {
                    val bossUnlocked = CurriculumProgression.isTimedBossUnlocked(
                        state.activeCourse,
                        unit.id,
                        state.lessonProgress
                    )
                    val bossState = state.timedChallenges[unit.id]
                    Spacer(Modifier.height(10.dp))
                    TimedBossNode(
                        titleFa = unit.timedChallengeTitleFa,
                        unlocked = bossUnlocked,
                        completed = bossState?.completed == true,
                        bestSecondsRemaining = bossState?.bestSecondsRemaining ?: 0,
                        onClick = { onStartTimedBoss(unit.id) },
                        nodeTag = "timed_boss_${unit.id}"
                    )
                    Spacer(Modifier.height(28.dp))
                }
            }
        }
    }

    // --- Course Switcher Bottom Sheet (Duolingo Flag Dropdown) ---
    if (showCourseSheet) {
        ModalBottomSheet(onDismissRequest = { showCourseSheet = false }) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp, vertical = 10.dp)
            ) {
                Text(
                    text = "دوره‌های زبان من (${CurriculumRepository.allCourses.size} زبان)",
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.ExtraBold
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    text = "پیشرفت هر زبان جداگانه ذخیره می‌شه؛ هر وقت خواستی زبانت رو عوض کن.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.height(14.dp))
                CurriculumRepository.allCourses.forEach { c ->
                    val selected = c.id == state.activeCourse.id
                    val allCourseLessons = c.sections.flatMap { s -> s.units.flatMap { it.lessons } }
                    val doneLessons = allCourseLessons.count { (state.lessonProgress[it.id]?.completions ?: 0) >= 1 }
                    val unlockedSecIdx = CurriculumProgression.highestUnlockedSectionIndex(c, state.lessonProgress)
                    val currentCefrBadge = c.sections.getOrNull(unlockedSecIdx)?.level?.badge ?: "A1"
                    val narrator = com.example.system.AudioFeedbackManager.narratorForLanguage(c.ttsLanguageTag)
                    val firstBadge = c.sections.firstOrNull()?.level?.badge ?: "A1"
                    val lastBadge = c.sections.lastOrNull()?.level?.badge ?: "C2"
                    val unitTotal = c.sections.sumOf { it.units.size }

                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 5.dp)
                            .testTag("select_course_${c.id}")
                            .clickable {
                                onSelectCourse(c.id)
                                showCourseSheet = false
                            },
                        shape = RoundedCornerShape(16.dp),
                        color = if (selected) MaterialTheme.colorScheme.secondaryContainer else MaterialTheme.colorScheme.surface,
                        border = BorderStroke(
                            2.dp,
                            if (selected) MaterialTheme.colorScheme.secondary else extra.cardBorder
                        )
                    ) {
                        Row(
                            modifier = Modifier.padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(text = c.flagEmoji, fontSize = 30.sp)
                            Spacer(Modifier.width(12.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Text(
                                        text = c.nameFa,
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.ExtraBold
                                    )
                                    Surface(
                                        shape = RoundedCornerShape(8.dp),
                                        color = if (selected) MaterialTheme.colorScheme.secondary.copy(alpha = 0.16f)
                                        else MaterialTheme.colorScheme.surfaceVariant
                                    ) {
                                        Text(
                                            text = "سطح فعلی: $currentCefrBadge",
                                            style = MaterialTheme.typography.labelSmall,
                                            fontWeight = FontWeight.Bold,
                                            color = if (selected) MaterialTheme.colorScheme.secondary else MaterialTheme.colorScheme.onSurfaceVariant,
                                            modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp)
                                        )
                                    }
                                }
                                Spacer(Modifier.height(2.dp))
                                Text(
                                    text = "${c.nativeName} • CEFR $firstBadge تا $lastBadge • $unitTotal یونیت ($doneLessons از ${allCourseLessons.size} درس)",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                                Text(
                                    text = "🎙️ گوینده اختصاصی: ${narrator.displayNameFa} • ${narrator.accentDescriptionFa}",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.primary,
                                    maxLines = 1
                                )
                            }
                            if (selected) {
                                Text(
                                    text = "فعال ✓",
                                    style = MaterialTheme.typography.labelLarge,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = MaterialTheme.colorScheme.secondary
                                )
                            }
                        }
                    }
                }
                Spacer(Modifier.height(24.dp))
            }
        }
    }

    // --- Rich Duolingo Unit Guidebook Bottom Sheet (Grammar + Key Phrases with Audio TTS!) ---
    grammarGuideUnit?.let { unit ->
        ModalBottomSheet(onDismissRequest = { grammarGuideUnit = null }) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 10.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    AnimatedPolandPanda(mood = PandaMood.PEEKING_CURIOUS, size = 68.dp)
                    Spacer(Modifier.width(12.dp))
                    Column {
                        Text(
                            text = "دفترچه راهنمای یونیت ${unit.number}",
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.primary,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = unit.titleFa,
                            style = MaterialTheme.typography.titleLarge,
                            fontWeight = FontWeight.ExtraBold
                        )
                    }
                }
                Spacer(Modifier.height(12.dp))
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    color = MaterialTheme.colorScheme.surfaceVariant,
                    border = BorderStroke(1.5.dp, extra.cardBorder)
                ) {
                    Text(
                        text = "💡 ${unit.grammarGuideFa}",
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.padding(14.dp)
                    )
                }
                Spacer(Modifier.height(14.dp))
                Text(
                    text = "عبارات کلیدی این یونیت (برای شنیدن بزن):",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(8.dp))

                val keyPhrases = remember(unit.id) {
                    unit.lessons
                        .flatMap { com.example.data.curriculum.LessonRoundEngine.extractVerifiedPairs(it) }
                        .filter { it.first.isNotBlank() && it.second.isNotBlank() && it.first.length <= 54 }
                        .distinctBy { it.first.lowercase() }
                        .take(5)
                }

                keyPhrases.forEach { (phrase, meaning) ->
                    Surface(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 4.dp)
                            .clickable {
                                audioManager.speak(phrase, state.activeCourse.ttsLanguageTag, false)
                            },
                        shape = RoundedCornerShape(14.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(1.5.dp, extra.cardBorder)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            IconButton(
                                onClick = { audioManager.speak(phrase, state.activeCourse.ttsLanguageTag, false) },
                                modifier = Modifier.size(48.dp)
                            ) {
                                Icon(
                                    Icons.AutoMirrored.Filled.VolumeUp,
                                    contentDescription = "تلفظ",
                                    tint = MaterialTheme.colorScheme.secondary
                                )
                            }
                            Spacer(Modifier.width(8.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                val isArabicCourse = state.activeCourse.id == "ar"
                                val phrasePron = remember(phrase, state.activeCourse.id) {
                                    com.example.data.curriculum.PersianPronunciationEngine.transcribe(
                                        phrase,
                                        state.activeCourse.id
                                    )
                                }
                                CompositionLocalProvider(
                                    LocalLayoutDirection provides if (isArabicCourse) LayoutDirection.Rtl else LayoutDirection.Ltr
                                ) {
                                    Text(
                                        text = phrase,
                                        fontFamily = if (isArabicCourse) MaterialTheme.typography.titleMedium.fontFamily else LatinFontFamily,
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 16.sp,
                                        color = MaterialTheme.colorScheme.onSurface
                                    )
                                }
                                if (phrasePron.isNotBlank()) {
                                    com.example.ui.components.PronunciationSubtitle(
                                        pronunciation = phrasePron,
                                        fontSize = 12.sp
                                    )
                                }
                                Text(
                                    text = meaning,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }
                    }
                }
                Spacer(Modifier.height(14.dp))
                TactileButton(
                    text = "عالیه، بزن بریم!",
                    onClick = { grammarGuideUnit = null },
                    modifier = Modifier.fillMaxWidth(),
                    testTagName = "close_guidebook_button"
                )
                Spacer(Modifier.height(22.dp))
            }
        }
    }

    // --- Streak Popover Bottom Sheet ---
    if (showStreakSheet) {
        ModalBottomSheet(onDismissRequest = { showStreakSheet = false }) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 10.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Icon(
                    imageVector = Icons.Default.LocalFireDepartment,
                    contentDescription = null,
                    tint = extra.streakFlame,
                    modifier = Modifier.size(54.dp)
                )
                Text(
                    text = "${state.profile.streakDays} روز زنجیره متوالی!",
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.ExtraBold,
                    color = extra.streakFlame
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    text = "یخ‌شکن استریک موجود: ${state.profile.streakFreezes} عدد ❄️",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.height(16.dp))
                val days = listOf("ش", "ی", "د", "س", "چ", "پ", "ج")
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly
                ) {
                    days.forEachIndexed { idx, label ->
                        val active = idx < state.profile.streakDays.coerceAtMost(7)
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(CircleShape)
                                    .background(if (active) extra.streakFlame else MaterialTheme.colorScheme.surfaceVariant),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = if (active) "🔥" else "•",
                                    fontSize = 15.sp,
                                    color = if (active) Color.White else MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                            Spacer(Modifier.height(4.dp))
                            Text(label, style = MaterialTheme.typography.labelSmall, fontWeight = FontWeight.Bold)
                        }
                    }
                }
                Spacer(Modifier.height(20.dp))
                TactileButton(
                    text = "ادامه تمرین",
                    onClick = { showStreakSheet = false },
                    containerColor = extra.streakFlame,
                    shadowColor = extra.streakShadow,
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(22.dp))
            }
        }
    }

    // --- Hearts Popover Bottom Sheet ---
    if (showHeartsSheet) {
        ModalBottomSheet(onDismissRequest = { showHeartsSheet = false }) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 10.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    repeat(state.profile.maxHearts) { idx ->
                        Icon(
                            imageVector = Icons.Default.Favorite,
                            contentDescription = null,
                            tint = if (idx < state.profile.hearts) extra.heart else extra.cardBorder,
                            modifier = Modifier.size(34.dp)
                        )
                    }
                }
                Spacer(Modifier.height(10.dp))
                Text(
                    text = "${state.profile.hearts} از ${state.profile.maxHearts} قلب داری",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold
                )
                Spacer(Modifier.height(6.dp))
                Text(
                    text = "با هر پاسخ اشتباه ۱ قلب کم می‌شه. می‌تونی همین الان تمرین جبرانی کوتاه انجام بدی و ۲ قلب رایگان بگیری!",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(18.dp))
                HorizontalDivider(color = extra.cardBorder)
                Spacer(Modifier.height(16.dp))
                TactileButton(
                    text = "تمرین جبرانی رایگان (+۲ قلب ❤️)",
                    onClick = {
                        showHeartsSheet = false
                        onStartHeartRecovery()
                    },
                    containerColor = extra.heart,
                    shadowColor = extra.heartShadow,
                    modifier = Modifier.fillMaxWidth(),
                    testTagName = "hearts_sheet_recovery_button"
                )
                Spacer(Modifier.height(22.dp))
            }
        }
    }

    // --- Full CEFR International Roadmap Bottom Sheet ---
    if (showRoadmapSheet) {
        ModalBottomSheet(onDismissRequest = { showRoadmapSheet = false }) {
            CefrFullRoadmapSheetContent(
                courseNameFa = state.activeCourse.nameFa,
                sections = state.activeCourse.sections,
                selectedSectionIndex = state.selectedSectionIndex,
                lessonProgress = state.lessonProgress,
                isSectionUnlocked = { idx ->
                    CurriculumProgression.isSectionUnlocked(
                        state.activeCourse,
                        idx,
                        state.lessonProgress
                    )
                },
                onSelectSection = onSelectSection,
                onClose = { showRoadmapSheet = false }
            )
        }
    }

    // --- Interactive Review Cards Sheet (کارت‌های مرور اشتباهات) ---
    if (showReviewCardsSheet) {
        val courseMistakes = state.mistakes.filter { it.courseId == state.activeCourse.id }
        ModalBottomSheet(onDismissRequest = { showReviewCardsSheet = false }) {
            ReviewCardsSheetContent(
                courseId = state.activeCourse.id,
                courseNameFa = state.activeCourse.nameFa,
                ttsLanguageTag = state.activeCourse.ttsLanguageTag,
                mistakes = courseMistakes,
                audioManager = audioManager,
                onDeleteMistake = onDeleteMistake,
                onStartReviewQuiz = onStartMistakesReview,
                onClose = { showReviewCardsSheet = false }
            )
        }
    }
}
