package com.example.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "user_profile")
data class UserProfileEntity(
    @PrimaryKey val id: Int = 1,
    val displayName: String = "زبان‌آموز پولند",
    val friendCode: String = "PLD-4829",
    val activeCourseId: String = "en",
    val totalXp: Int = 120,
    val weeklyXp: Int = 120,
    val streakDays: Int = 1,
    val lastActiveEpochDay: Long = currentEpochDay(),
    val hearts: Int = 5,
    val maxHearts: Int = 5,
    val gems: Int = 220,
    val streakFreezes: Int = 1,
    val doubleXpUntilMs: Long = 0L,
    val dailyGoalMinutes: Int = 10,
    val activeDaysMask: Int = 1 // bitmask for last 7 days display
)

@Entity(tableName = "lesson_progress")
data class LessonProgressEntity(
    @PrimaryKey val lessonId: String,
    val courseId: String,
    val unitId: String,
    val completions: Int = 0, // 0..4 (4 = Golden Legendary!)
    val isGolden: Boolean = false,
    val lastPracticedAt: Long = System.currentTimeMillis()
)

@Entity(tableName = "unit_timed_challenge")
data class UnitTimedChallengeEntity(
    @PrimaryKey val unitId: String,
    val courseId: String,
    val completed: Boolean = false,
    val bestSecondsRemaining: Int = 0,
    val attempts: Int = 0
)

@Entity(tableName = "mistakes")
data class MistakeEntity(
    @PrimaryKey(autoGenerate = true) val id: Int = 0,
    val courseId: String,
    val promptFa: String,
    val targetText: String,
    val correctAnswer: String,
    val userWrongAnswer: String,
    val grammarTipFa: String,
    val createdAt: Long = System.currentTimeMillis()
)

@Entity(tableName = "daily_quests")
data class DailyQuestEntity(
    @PrimaryKey val questId: String,
    val dateKey: Long,
    val titleFa: String,
    val subtitleFa: String,
    val targetCount: Int,
    val currentCount: Int = 0,
    val rewardGems: Int,
    val claimed: Boolean = false
)

@Entity(tableName = "social_members")
data class SocialMemberEntity(
    @PrimaryKey val userId: String,
    val displayName: String,
    val friendCode: String,
    val weeklyXp: Int,
    val totalXp: Int,
    val streakDays: Int,
    val leagueTier: String,
    val activeCourseId: String,
    val isFriend: Boolean = false,
    val isCurrentUser: Boolean = false,
    val nudgedToday: Boolean = false
)
