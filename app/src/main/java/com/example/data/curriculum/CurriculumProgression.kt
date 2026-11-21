package com.example.data.curriculum

import com.example.data.local.LessonProgressEntity
import com.example.data.model.LanguageCourse
import com.example.data.model.LessonItem

/**
 * Strict Duolingo-style sequential progression & anti-leak gatekeeper.
 *
 * Guarantees that NO learner ever encounters vocabulary, grammar, exercises, or sections
 * above their current unlocked level unless they explicitly pass a Jump-Here checkpoint test:
 * - Section 0 (A1) is always unlocked.
 * - Section S (S > 0, e.g. A2, B1, B2, C1, C2) unlocks ONLY when:
 *     (a) every lesson in Section S-1 has been completed at least once, OR
 *     (b) the learner explicitly passed a Jump-Here checkpoint in Section S (giving a lesson completions > 0).
 * - Unit 0 of Section S unlocks ONLY when Section S itself is unlocked.
 * - Unit U (U > 0) unlocks ONLY when Unit U-1 has all lessons completed at least once,
 *   OR any lesson in Unit U already has completions > 0 (via Jump-Here checkpoint).
 * - Lesson L inside Unit U unlocks ONLY when Unit U is unlocked AND Lesson L-1 has completions >= 1.
 * - Timed Boss of Unit U unlocks ONLY when ALL lessons of Unit U have completions >= 1.
 */
object CurriculumProgression {

    fun isSectionUnlocked(
        course: LanguageCourse,
        sectionIndex: Int,
        progress: Map<String, LessonProgressEntity>
    ): Boolean {
        if (sectionIndex <= 0) return true
        val section = course.sections.getOrNull(sectionIndex) ?: return false
        val hasProgressInSection = section.units.any { unit ->
            unit.lessons.any { (progress[it.id]?.completions ?: 0) > 0 }
        }
        if (hasProgressInSection) return true

        val prevSection = course.sections.getOrNull(sectionIndex - 1) ?: return false
        val prevLessons = prevSection.units.flatMap { it.lessons }
        return prevLessons.isNotEmpty() && prevLessons.all { (progress[it.id]?.completions ?: 0) >= 1 }
    }

    fun isUnitUnlocked(
        course: LanguageCourse,
        sectionIndex: Int,
        unitIndex: Int,
        progress: Map<String, LessonProgressEntity>
    ): Boolean {
        val section = course.sections.getOrNull(sectionIndex) ?: return false
        val unit = section.units.getOrNull(unitIndex) ?: return false

        val hasProgressInUnit = unit.lessons.any { (progress[it.id]?.completions ?: 0) > 0 }
        if (hasProgressInUnit) return true

        val secUnlocked = isSectionUnlocked(course, sectionIndex, progress)
        if (!secUnlocked) return false
        if (unitIndex == 0) return true

        val prevUnit = section.units.getOrNull(unitIndex - 1) ?: return false
        return prevUnit.lessons.isNotEmpty() && prevUnit.lessons.all { (progress[it.id]?.completions ?: 0) >= 1 }
    }

    fun isLessonUnlocked(
        course: LanguageCourse,
        lessonId: String,
        progress: Map<String, LessonProgressEntity>
    ): Boolean {
        if ((progress[lessonId]?.completions ?: 0) > 0) return true
        course.sections.forEachIndexed { secIdx, sec ->
            sec.units.forEachIndexed { unitIdx, unit ->
                val lessonIdx = unit.lessons.indexOfFirst { it.id == lessonId }
                if (lessonIdx >= 0) {
                    val unitUnlocked = isUnitUnlocked(course, secIdx, unitIdx, progress)
                    if (!unitUnlocked) return false
                    return if (lessonIdx == 0) {
                        true
                    } else {
                        (progress[unit.lessons[lessonIdx - 1].id]?.completions ?: 0) >= 1
                    }
                }
            }
        }
        return false
    }

    fun isTimedBossUnlocked(
        course: LanguageCourse,
        unitId: String,
        progress: Map<String, LessonProgressEntity>
    ): Boolean {
        for (sec in course.sections) {
            val unit = sec.units.firstOrNull { it.id == unitId }
            if (unit != null) {
                return unit.lessons.isNotEmpty() && unit.lessons.all {
                    (progress[it.id]?.completions ?: 0) >= 1
                }
            }
        }
        return false
    }

    /**
     * Returns ONLY the lessons the user has unlocked or completed in [course], ordered strictly
     * from A1 Unit 1 Lesson 1 upwards. Guarantees Heart Recovery & Mistakes Distractor pools
     * NEVER leak vocabulary or grammar above the user's current level.
     */
    fun unlockedLessonsFor(
        course: LanguageCourse,
        progress: Map<String, LessonProgressEntity>
    ): List<LessonItem> {
        val result = mutableListOf<LessonItem>()
        course.sections.forEachIndexed { secIdx, sec ->
            sec.units.forEachIndexed { unitIdx, unit ->
                if (isUnitUnlocked(course, secIdx, unitIdx, progress)) {
                    unit.lessons.forEachIndexed { lIdx, lesson ->
                        val completions = progress[lesson.id]?.completions ?: 0
                        val prevDone = lIdx == 0 || (progress[unit.lessons[lIdx - 1].id]?.completions ?: 0) >= 1
                        if (completions > 0 || prevDone) {
                            result.add(lesson)
                        }
                    }
                }
            }
        }
        if (result.isEmpty()) {
            course.sections.firstOrNull()?.units?.firstOrNull()?.lessons?.firstOrNull()?.let {
                result.add(it)
            }
        }
        return result
    }

    /**
     * Returns completed lessons if the user has finished any; otherwise falls back to A1 Unit 1 Lesson 1
     * so brand-new learners only practice True-Zero beginner words in Heart Recovery.
     */
    fun completedOrStarterLessonsFor(
        course: LanguageCourse,
        progress: Map<String, LessonProgressEntity>
    ): List<LessonItem> {
        val completed = course.sections
            .flatMap { it.units }
            .flatMap { it.lessons }
            .filter { (progress[it.id]?.completions ?: 0) >= 1 }
        if (completed.isNotEmpty()) return completed
        return listOfNotNull(course.sections.firstOrNull()?.units?.firstOrNull()?.lessons?.firstOrNull())
    }

    fun highestUnlockedSectionIndex(
        course: LanguageCourse,
        progress: Map<String, LessonProgressEntity>
    ): Int {
        var highest = 0
        course.sections.indices.forEach { idx ->
            if (isSectionUnlocked(course, idx, progress)) {
                highest = idx
            }
        }
        return highest
    }
}
