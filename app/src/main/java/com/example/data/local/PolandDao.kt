package com.example.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import kotlinx.coroutines.flow.Flow

@Dao
interface PolandDao {
    // --- User Profile ---
    @Query("SELECT * FROM user_profile WHERE id = 1")
    fun observeProfile(): Flow<UserProfileEntity?>

    @Query("SELECT * FROM user_profile WHERE id = 1")
    suspend fun getProfileOnce(): UserProfileEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertProfile(profile: UserProfileEntity)

    // --- Lesson Progress (0..4 -> Golden) ---
    @Query("SELECT * FROM lesson_progress")
    fun observeAllLessonProgress(): Flow<List<LessonProgressEntity>>

    @Query("SELECT * FROM lesson_progress WHERE lessonId = :lessonId")
    suspend fun getLessonProgress(lessonId: String): LessonProgressEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertLessonProgress(progress: LessonProgressEntity)

    // --- Unit Timed Challenges ---
    @Query("SELECT * FROM unit_timed_challenge")
    fun observeAllTimedChallenges(): Flow<List<UnitTimedChallengeEntity>>

    @Query("SELECT * FROM unit_timed_challenge WHERE unitId = :unitId")
    suspend fun getTimedChallenge(unitId: String): UnitTimedChallengeEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertTimedChallenge(challenge: UnitTimedChallengeEntity)

    // --- Mistakes Review ---
    @Query("SELECT * FROM mistakes ORDER BY createdAt DESC LIMIT 120")
    fun observeMistakes(): Flow<List<MistakeEntity>>

    @Query("SELECT * FROM mistakes ORDER BY createdAt DESC LIMIT 120")
    suspend fun getAllMistakesOnce(): List<MistakeEntity>

    @Query("SELECT * FROM mistakes WHERE id = :id LIMIT 1")
    suspend fun getMistakeById(id: Int): MistakeEntity?

    @Query("SELECT * FROM mistakes WHERE courseId = :courseId AND LOWER(targetText) = LOWER(:targetText) AND LOWER(correctAnswer) = LOWER(:correctAnswer) LIMIT 1")
    suspend fun findMistakeByContent(courseId: String, targetText: String, correctAnswer: String): MistakeEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertMistake(mistake: MistakeEntity)

    @Query("DELETE FROM mistakes WHERE id = :id")
    suspend fun deleteMistake(id: Int)

    @Query("DELETE FROM mistakes")
    suspend fun deleteAllMistakes()

    @Query("DELETE FROM lesson_progress")
    suspend fun deleteAllLessonProgress()

    @Query("DELETE FROM unit_timed_challenge")
    suspend fun deleteAllTimedChallenges()

    // --- Daily Quests ---
    @Query("SELECT * FROM daily_quests WHERE dateKey = :dateKey ORDER BY questId ASC")
    fun observeQuestsForDay(dateKey: Long): Flow<List<DailyQuestEntity>>

    @Query("SELECT * FROM daily_quests WHERE dateKey = :dateKey")
    suspend fun getQuestsForDayOnce(dateKey: Long): List<DailyQuestEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertQuests(quests: List<DailyQuestEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertQuest(quest: DailyQuestEntity)

    // --- Leagues & Friends ---
    @Query("SELECT * FROM social_members ORDER BY weeklyXp DESC, streakDays DESC")
    fun observeSocialMembers(): Flow<List<SocialMemberEntity>>

    @Query("SELECT * FROM social_members WHERE isFriend = 1 OR isCurrentUser = 1 ORDER BY weeklyXp DESC, streakDays DESC")
    fun observeFriendsLeaderboard(): Flow<List<SocialMemberEntity>>

    @Query("SELECT * FROM social_members WHERE userId = :userId")
    suspend fun getSocialMember(userId: String): SocialMemberEntity?

    @Query("SELECT * FROM social_members WHERE UPPER(friendCode) = UPPER(:query) OR LOWER(displayName) = LOWER(:query) LIMIT 1")
    suspend fun findSocialMemberByCodeOrName(query: String): SocialMemberEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertSocialMembers(members: List<SocialMemberEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertSocialMember(member: SocialMemberEntity)
}
