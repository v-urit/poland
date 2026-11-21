package com.example.data

import android.content.Context
import com.example.data.local.AppPreferences
import com.example.data.local.AppSettingsSnapshot
import com.example.data.local.DailyQuestEntity
import com.example.data.local.LessonProgressEntity
import com.example.data.local.MistakeEntity
import com.example.data.local.PolandDao
import com.example.data.local.PolandDatabase
import com.example.data.local.SocialMemberEntity
import com.example.data.local.UnitTimedChallengeEntity
import com.example.data.local.UserProfileEntity
import com.example.data.local.currentEpochDay
import com.example.data.model.LeagueTier
import com.example.data.model.PandaIconStage
import com.example.data.model.ThemeMode
import com.example.data.curriculum.CurriculumRepository
import com.example.data.remote.AddFriendRequest
import com.example.data.remote.AuthRequest
import com.example.data.remote.GoogleAuthRequest
import com.example.data.remote.LessonCompleteRequest
import com.example.data.remote.NudgeRequest
import com.example.data.remote.PolandApiFactory
import com.example.data.remote.RemoteMistakeDto
import com.example.data.remote.RemoteProfileDto
import com.example.data.remote.RemoteQuestDto
import com.example.system.DynamicIconManager
import com.example.system.GoogleSignInManager
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import org.json.JSONObject
import retrofit2.HttpException
import java.security.MessageDigest

data class LessonFinishOutcome(
    val earnedXp: Int,
    val earnedGems: Int,
    val becameGolden: Boolean,
    val newCompletionCount: Int,
    val streakDays: Int,
    val iconResetToDay1: Boolean
)

class PolandRepository(private val context: Context) {

    private val dao: PolandDao = PolandDatabase.getInstance(context).polandDao()
    val preferences: AppPreferences = AppPreferences(context)

    val settingsFlow: Flow<AppSettingsSnapshot> = preferences.settingsFlow
    val profileFlow: Flow<UserProfileEntity> = dao.observeProfile().map { it ?: UserProfileEntity() }
    val lessonProgressFlow: Flow<Map<String, LessonProgressEntity>> =
        dao.observeAllLessonProgress().map { list -> list.associateBy { it.lessonId } }
    val timedChallengesFlow: Flow<Map<String, UnitTimedChallengeEntity>> =
        dao.observeAllTimedChallenges().map { list -> list.associateBy { it.unitId } }
    val mistakesFlow: Flow<List<MistakeEntity>> = dao.observeMistakes()
    val dailyQuestsFlow: Flow<List<DailyQuestEntity>> = dao.observeQuestsForDay(currentEpochDay())
    val weeklyLeagueFlow: Flow<List<SocialMemberEntity>> = dao.observeSocialMembers()
    val friendsLeaderboardFlow: Flow<List<SocialMemberEntity>> = dao.observeFriendsLeaderboard()

    suspend fun ensureSeededAndSyncIcon() {
        val today = currentEpochDay()
        var profile = dao.getProfileOnce()
        if (profile == null) {
            profile = UserProfileEntity(
                id = 1,
                displayName = "آرش (شما)",
                friendCode = "PLD-4829",
                activeCourseId = "en",
                totalXp = 140,
                weeklyXp = 140,
                streakDays = 3,
                lastActiveEpochDay = today,
                hearts = 5,
                maxHearts = 5,
                gems = 260,
                streakFreezes = 1,
                activeDaysMask = 0b0000111
            )
            dao.upsertProfile(profile)
            seedInitialSocialMembers(profile)
        } else {
            syncCurrentUserIntoSocialTable(profile)
        }

        // Seed today's 3 daily quests if missing
        val existingQuests = dao.getQuestsForDayOnce(today)
        if (existingQuests.isEmpty()) {
            dao.upsertQuests(
                listOf(
                    DailyQuestEntity("q_xp", today, "کسب ۶۰ امتیاز تجربه", "با انجام درس‌ها یا چالش تایمی", 60, 0, 35),
                    DailyQuestEntity("q_lessons", today, "تکمیل ۲ درس کامل", "هر درس یک قدم واقعی به سوی تسلط کامل", 2, 0, 45),
                    DailyQuestEntity("q_combo", today, "ثبت کمبوی ۵ پاسخ درست", "۵ پاسخ صحیح پشت سر هم", 5, 0, 50)
                )
            )
        }

        // Sync dynamic icon on app launch & schedule low-battery daily JobScheduler
        val settings = preferences.getSnapshot()
        val stage = DynamicIconManager.syncIconForInactivity(context, settings.lastActiveEpochDay)
        if (stage != settings.activeIconStage) {
            preferences.setActiveIconStage(stage)
        }
        DynamicIconManager.scheduleDailyIconCheck(context)
    }

    private suspend fun seedInitialSocialMembers(me: UserProfileEntity) {
        val members = listOf(
            SocialMemberEntity("me", me.displayName, me.friendCode, me.weeklyXp, me.totalXp, me.streakDays, LeagueTier.fromWeeklyXp(me.weeklyXp).name, me.activeCourseId, isFriend = false, isCurrentUser = true),
            SocialMemberEntity("u_sara", "سارا محمدی", "PLD-7731", 410, 2150, 14, LeagueTier.GOLD.name, "en", isFriend = true),
            SocialMemberEntity("u_kian", "کیان رضایی", "PLD-9104", 320, 1680, 9, LeagueTier.SILVER.name, "de", isFriend = true),
            SocialMemberEntity("u_niloofar", "نیلوفر احمدی", "PLD-2285", 265, 1340, 21, LeagueTier.SILVER.name, "fr", isFriend = false),
            SocialMemberEntity("u_parsa", "پارسا کریمی", "PLD-6042", 195, 980, 6, LeagueTier.SILVER.name, "es", isFriend = false),
            SocialMemberEntity("u_tara", "تارا شریفی", "PLD-3518", 115, 640, 4, LeagueTier.BRONZE.name, "en", isFriend = false),
            SocialMemberEntity("u_amir", "امیرحسین", "PLD-8490", 85, 520, 2, LeagueTier.BRONZE.name, "de", isFriend = false),
            SocialMemberEntity("u_mahsa", "مهسا نوری", "PLD-5192", 50, 310, 1, LeagueTier.BRONZE.name, "fr", isFriend = false)
        )
        dao.upsertSocialMembers(members)
    }

    private suspend fun syncCurrentUserIntoSocialTable(me: UserProfileEntity) {
        dao.upsertSocialMember(
            SocialMemberEntity(
                userId = "me",
                displayName = me.displayName,
                friendCode = me.friendCode,
                weeklyXp = me.weeklyXp,
                totalXp = me.totalXp,
                streakDays = me.streakDays,
                leagueTier = LeagueTier.fromWeeklyXp(me.weeklyXp).name,
                activeCourseId = me.activeCourseId,
                isFriend = false,
                isCurrentUser = true
            )
        )
    }

    suspend fun selectCourse(courseId: String) {
        val p = dao.getProfileOnce() ?: UserProfileEntity()
        val updated = p.copy(activeCourseId = courseId)
        dao.upsertProfile(updated)
        syncCurrentUserIntoSocialTable(updated)
        pushSnapshotToServerBestEffort()
    }

    suspend fun updateDisplayName(name: String) {
        val clean = name.trim()
        if (clean.length < 2) return
        val p = dao.getProfileOnce() ?: UserProfileEntity()
        val updated = p.copy(displayName = clean)
        dao.upsertProfile(updated)
        syncCurrentUserIntoSocialTable(updated)
        pushSnapshotToServerBestEffort()
    }

    suspend fun recordLessonCompletion(
        courseId: String,
        unitId: String,
        lessonId: String?,
        isTimedBoss: Boolean,
        isHeartRecovery: Boolean,
        baseXp: Int,
        maxCombo: Int,
        secondsRemaining: Int
    ): LessonFinishOutcome {
        val profile = dao.getProfileOnce() ?: UserProfileEntity()
        val today = currentEpochDay()
        val isBoostActive = profile.doubleXpUntilMs > System.currentTimeMillis()
        val speedBonus = if (isTimedBoss) (secondsRemaining / 3).coerceAtMost(35) else 0
        val finalXp = (baseXp + speedBonus) * (if (isBoostActive) 2 else 1)

        var becameGolden = false
        var newCompletions = 0

        if (isTimedBoss) {
            val prev = dao.getTimedChallenge(unitId)
            dao.upsertTimedChallenge(
                UnitTimedChallengeEntity(
                    unitId = unitId,
                    courseId = courseId,
                    completed = true,
                    bestSecondsRemaining = maxOf(prev?.bestSecondsRemaining ?: 0, secondsRemaining),
                    attempts = (prev?.attempts ?: 0) + 1
                )
            )
        } else if (!lessonId.isNullOrBlank()) {
            val prev = dao.getLessonProgress(lessonId)
            val prevCount = prev?.completions ?: 0
            newCompletions = (prevCount + 1).coerceAtMost(4)
            becameGolden = prevCount < 4 && newCompletions == 4
            dao.upsertLessonProgress(
                LessonProgressEntity(
                    lessonId = lessonId,
                    courseId = courseId,
                    unitId = unitId,
                    completions = newCompletions,
                    isGolden = newCompletions >= 4,
                    lastPracticedAt = System.currentTimeMillis()
                )
            )
        }

        val earnedGems = when {
            becameGolden -> 45
            isTimedBoss -> 40
            else -> 15
        }

        val newStreak = when {
            profile.lastActiveEpochDay == today -> profile.streakDays.coerceAtLeast(1)
            profile.lastActiveEpochDay == today - 1L -> profile.streakDays + 1
            else -> 1
        }
        val newHearts = if (isHeartRecovery) (profile.hearts + 2).coerceAtMost(profile.maxHearts) else profile.hearts

        val updatedProfile = profile.copy(
            totalXp = profile.totalXp + finalXp,
            weeklyXp = profile.weeklyXp + finalXp,
            gems = profile.gems + earnedGems,
            streakDays = newStreak,
            lastActiveEpochDay = today,
            hearts = newHearts,
            activeDaysMask = profile.activeDaysMask or 1
        )
        dao.upsertProfile(updatedProfile)
        syncCurrentUserIntoSocialTable(updatedProfile)

        // Advance daily quests
        val quests = dao.getQuestsForDayOnce(today)
        quests.forEach { q ->
            val next = when (q.questId) {
                "q_xp" -> (q.currentCount + finalXp).coerceAtMost(q.targetCount)
                "q_lessons" -> (q.currentCount + 1).coerceAtMost(q.targetCount)
                "q_combo" -> maxOf(q.currentCount, maxCombo).coerceAtMost(q.targetCount)
                else -> q.currentCount
            }
            if (next != q.currentCount) {
                dao.upsertQuest(q.copy(currentCount = next))
            }
        }

        // CRITICAL: Immediately reset Dynamic Panda Launcher Icon back to Day 1 (Sleeping Panda)!
        DynamicIconManager.resetToDay1Active(context)
        preferences.recordActivityToday(PandaIconStage.DAY_1_SLEEP)

        // Best-effort sync to Go Fiber + PostgreSQL backend if logged in
        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isNotBlank() && settings.vpsAuthToken.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(settings.vpsBaseUrl)
                api.completeLesson(
                    bearer = "Bearer ${settings.vpsAuthToken}",
                    req = LessonCompleteRequest(
                        lessonId = lessonId.orEmpty(),
                        courseId = courseId,
                        earnedXp = finalXp,
                        earnedGems = earnedGems,
                        isTimedBoss = isTimedBoss,
                        unitId = unitId,
                        secondsLeft = secondsRemaining
                    )
                )
                pushSnapshotToServerBestEffort()
            } catch (_: Exception) {
                // Offline-first: local Room already saved everything cleanly
            }
        }

        return LessonFinishOutcome(
            earnedXp = finalXp,
            earnedGems = earnedGems,
            becameGolden = becameGolden,
            newCompletionCount = newCompletions,
            streakDays = newStreak,
            iconResetToDay1 = true
        )
    }

    suspend fun loseHeart(): Int {
        val p = dao.getProfileOnce() ?: UserProfileEntity()
        val next = (p.hearts - 1).coerceAtLeast(0)
        dao.upsertProfile(p.copy(hearts = next))
        pushSnapshotToServerBestEffort()
        return next
    }

    suspend fun logMistake(
        courseId: String,
        promptFa: String,
        targetText: String,
        correctAnswer: String,
        userWrongAnswer: String,
        grammarTipFa: String
    ) {
        val now = System.currentTimeMillis()
        val existing = dao.findMistakeByContent(courseId, targetText, correctAnswer)
        if (existing != null) {
            dao.insertMistake(
                existing.copy(
                    promptFa = promptFa,
                    userWrongAnswer = userWrongAnswer,
                    grammarTipFa = grammarTipFa,
                    createdAt = now
                )
            )
        } else {
            dao.insertMistake(
                MistakeEntity(
                    courseId = courseId,
                    promptFa = promptFa,
                    targetText = targetText,
                    correctAnswer = correctAnswer,
                    userWrongAnswer = userWrongAnswer,
                    grammarTipFa = grammarTipFa,
                    createdAt = now
                )
            )
        }
        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isNotBlank() && settings.vpsAuthToken.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(settings.vpsBaseUrl)
                api.upsertMistake(
                    bearer = "Bearer ${settings.vpsAuthToken}",
                    req = RemoteMistakeDto(
                        mistakeKey = computeMistakeKey(courseId, targetText, correctAnswer),
                        courseId = courseId,
                        promptFa = promptFa,
                        targetText = targetText,
                        correctAnswer = correctAnswer,
                        userWrongAnswer = userWrongAnswer,
                        grammarTipFa = grammarTipFa,
                        createdAtMs = now
                    )
                )
            } catch (_: Exception) {
                // Offline-first: synced automatically on next sync
            }
        }
    }

    suspend fun removeMistake(id: Int) {
        val existing = dao.getMistakeById(id)
        dao.deleteMistake(id)
        if (existing != null) {
            val settings = preferences.getSnapshot()
            if (settings.vpsBaseUrl.isNotBlank() && settings.vpsAuthToken.isNotBlank()) {
                try {
                    val api = PolandApiFactory.create(settings.vpsBaseUrl)
                    api.deleteMistake(
                        bearer = "Bearer ${settings.vpsAuthToken}",
                        mistakeKey = computeMistakeKey(existing.courseId, existing.targetText, existing.correctAnswer)
                    )
                } catch (_: Exception) {
                }
            }
        }
    }

    suspend fun claimQuest(quest: DailyQuestEntity): Boolean {
        if (quest.claimed || quest.currentCount < quest.targetCount) return false
        dao.upsertQuest(quest.copy(claimed = true))
        val p = dao.getProfileOnce() ?: UserProfileEntity()
        dao.upsertProfile(p.copy(gems = p.gems + quest.rewardGems))
        pushSnapshotToServerBestEffort()
        return true
    }

    suspend fun awardBonusGems(amount: Int) {
        val p = dao.getProfileOnce() ?: UserProfileEntity()
        dao.upsertProfile(p.copy(gems = p.gems + amount))
        pushSnapshotToServerBestEffort()
    }

    suspend fun buyShopOffer(offerId: String, costGems: Int): Result<String> {
        val p = dao.getProfileOnce() ?: UserProfileEntity()
        if (p.gems < costGems) return Result.failure(IllegalStateException("الماس کافی نداری! با انجام درس‌ها الماس بیشتری بگیر."))
        val updated = when (offerId) {
            "streak_freeze" -> p.copy(gems = p.gems - costGems, streakFreezes = p.streakFreezes + 1)
            "heart_refill" -> {
                if (p.hearts >= p.maxHearts) return Result.failure(IllegalStateException("قلب‌های تو همین الان کامل هستند!"))
                p.copy(gems = p.gems - costGems, hearts = p.maxHearts)
            }
            "double_xp" -> p.copy(gems = p.gems - costGems, doubleXpUntilMs = System.currentTimeMillis() + 15 * 60_000L)
            else -> return Result.failure(IllegalStateException("آیتم نامعتبر"))
        }
        dao.upsertProfile(updated)
        pushSnapshotToServerBestEffort()
        return Result.success("خرید با موفقیت انجام شد!")
    }

    suspend fun addFriend(query: String): Result<String> {
        val clean = query.trim()
        if (clean.length < 3) return Result.failure(IllegalArgumentException("کد دوستی یا نام کاربری را کامل وارد کنید"))

        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isNotBlank() && settings.vpsAuthToken.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(settings.vpsBaseUrl)
                val res = api.addFriend("Bearer ${settings.vpsAuthToken}", AddFriendRequest(clean))
                val added = res.added
                if (added != null) {
                    dao.upsertSocialMember(
                        SocialMemberEntity(
                            userId = added.userId,
                            displayName = added.displayName,
                            friendCode = added.friendCode,
                            weeklyXp = added.weeklyXp,
                            totalXp = added.totalXp,
                            streakDays = added.streakDays,
                            leagueTier = added.leagueTier,
                            activeCourseId = added.activeCourseId,
                            isFriend = true
                        )
                    )
                    return Result.success("${added.displayName} به لیست دوستانت اضافه شد!")
                }
            } catch (e: Exception) {
                return Result.failure(IllegalStateException(e.localizedMessage ?: "کاربر یافت نشد"))
            }
        }

        // Local search & add
        val existing = dao.findSocialMemberByCodeOrName(clean)
        if (existing != null) {
            if (existing.isCurrentUser) return Result.failure(IllegalArgumentException("این کد متعلق به خودت است!"))
            if (existing.isFriend) return Result.failure(IllegalStateException("${existing.displayName} قبلاً در لیست دوستانت است."))
            dao.upsertSocialMember(existing.copy(isFriend = true))
            return Result.success("${existing.displayName} به دوستانت اضافه شد!")
        }

        // Create a friend entry locally when user enters a custom name/code in offline mode
        val code = if (clean.uppercase().startsWith("PLD-")) clean.uppercase() else "PLD-${(1000..9999).random()}"
        val displayName = if (clean.uppercase().startsWith("PLD-")) "دوست $code" else clean
        dao.upsertSocialMember(
            SocialMemberEntity(
                userId = "friend_${System.currentTimeMillis()}",
                displayName = displayName,
                friendCode = code,
                weeklyXp = 180,
                totalXp = 920,
                streakDays = 5,
                leagueTier = LeagueTier.SILVER.name,
                activeCourseId = "en",
                isFriend = true
            )
        )
        return Result.success("$displayName ($code) به لیست دوستانت اضافه شد!")
    }

    suspend fun nudgeFriend(member: SocialMemberEntity): Result<String> {
        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isNotBlank() && settings.vpsAuthToken.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(settings.vpsBaseUrl)
                api.nudgeFriend(
                    "Bearer ${settings.vpsAuthToken}",
                    NudgeRequest(member.userId, "پاندا منتظرته! امروز یه درس بخون استریکت نسوزه 🔥")
                )
            } catch (_: Exception) {
            }
        }
        dao.upsertSocialMember(member.copy(nudgedToday = true))
        return Result.success("تشویق دوستانه برای ${member.displayName} ارسال شد! 🔥")
    }

    // --- Dynamic Icon Testing & Theme ---

    suspend fun previewAndApplyDynamicIcon(stage: PandaIconStage): Boolean {
        val ok = DynamicIconManager.applyStage(context, stage)
        preferences.setActiveIconStage(stage)
        return ok
    }

    suspend fun setThemeMode(mode: ThemeMode) = preferences.setThemeMode(mode)
    suspend fun setSoundEnabled(enabled: Boolean) = preferences.setSoundEnabled(enabled)
    suspend fun setOnboardingDone() = preferences.setOnboardingDone(true)

    // --- Go VPS Server Connection, Google Sign-In & Account Deletion ---

    suspend fun resolveEffectiveVpsUrl(overrideUrl: String? = null): String {
        val candidate = overrideUrl?.trim().orEmpty()
        if (candidate.isNotBlank()) return candidate
        return preferences.getSnapshot().vpsBaseUrl.trim()
    }

    suspend fun vpsGoogleSignIn(
        baseUrl: String,
        idToken: String,
        rawNonce: String,
        fallbackDisplayName: String
    ): Result<String> {
        val cleanUrl = resolveEffectiveVpsUrl(baseUrl)
        if (cleanUrl.isBlank()) {
            return Result.failure(IllegalArgumentException("سرویس حساب کاربری موقتاً در دسترس نیست"))
        }
        return try {
            val api = PolandApiFactory.create(cleanUrl)
            val local = dao.getProfileOnce() ?: UserProfileEntity()
            val authResp = api.authWithGoogle(
                GoogleAuthRequest(
                    idToken = idToken,
                    nonce = rawNonce,
                    activeCourseId = local.activeCourseId,
                    displayName = fallbackDisplayName.ifBlank { local.displayName }
                )
            )
            if (authResp.token.isBlank()) {
                return Result.failure(IllegalStateException("احراز هویت تکمیل نشد؛ دوباره تلاش کنید"))
            }
            val remote = authResp.profile
            preferences.setVpsConnection(
                baseUrl = cleanUrl,
                token = authResp.token,
                username = remote?.username.orEmpty().ifBlank { "google_user" },
                email = remote?.email.orEmpty(),
                authProvider = "google",
                avatarUrl = remote?.avatarUrl.orEmpty()
            )
            if (remote != null) {
                applyRemoteProfile(remote)
            }
            // Merge any local guest progress up to the server immediately
            syncWithVpsNow()
            val greeting = if (authResp.isNewUser) {
                "حساب گوگل شما با موفقیت در پولند ساخته شد! 🎉"
            } else {
                "خوش برگشتی ${remote?.displayName.orEmpty()}! اطلاعاتت همگام‌سازی شد ✅"
            }
            Result.success(greeting)
        } catch (e: Exception) {
            Result.failure(IllegalStateException(extractServerErrorMessage(e)))
        }
    }

    suspend fun vpsRegisterOrLogin(
        baseUrl: String,
        username: String,
        password: String,
        displayName: String,
        isRegister: Boolean
    ): Result<String> {
        val cleanUrl = resolveEffectiveVpsUrl(baseUrl)
        if (cleanUrl.isBlank()) {
            return Result.failure(IllegalArgumentException("سرویس حساب کاربری موقتاً در دسترس نیست"))
        }
        return try {
            val api = PolandApiFactory.create(cleanUrl)
            val profile = dao.getProfileOnce() ?: UserProfileEntity()
            val authResp = if (isRegister) {
                api.register(
                    AuthRequest(
                        username = username.trim(),
                        password = password,
                        displayName = displayName.ifBlank { profile.displayName },
                        activeCourseId = profile.activeCourseId
                    )
                )
            } else {
                api.login(AuthRequest(username = username.trim(), password = password))
            }
            if (authResp.token.isBlank()) return Result.failure(IllegalStateException("ورود تکمیل نشد؛ دوباره تلاش کنید"))
            val remote = authResp.profile
            preferences.setVpsConnection(
                baseUrl = cleanUrl,
                token = authResp.token,
                username = remote?.username?.ifBlank { username.trim() } ?: username.trim(),
                email = remote?.email.orEmpty(),
                authProvider = remote?.authProvider?.ifBlank { "password" } ?: "password",
                avatarUrl = remote?.avatarUrl.orEmpty()
            )
            remote?.let { applyRemoteProfile(it) }
            syncWithVpsNow()
            Result.success("ورود و همگام‌سازی حساب با موفقیت انجام شد ✅")
        } catch (e: Exception) {
            Result.failure(IllegalStateException(extractServerErrorMessage(e)))
        }
    }

    private suspend fun buildLocalSyncPayload(): RemoteProfileDto {
        val local = dao.getProfileOnce() ?: UserProfileEntity()
        val localLessons = dao.observeAllLessonProgress().first()
            .associate { it.lessonId to it.completions }
        val localTimed = dao.observeAllTimedChallenges().first()
            .associate { it.unitId to it.bestSecondsRemaining }
        val localMistakes = dao.getAllMistakesOnce().map { m ->
            RemoteMistakeDto(
                mistakeKey = computeMistakeKey(m.courseId, m.targetText, m.correctAnswer),
                courseId = m.courseId,
                promptFa = m.promptFa,
                targetText = m.targetText,
                correctAnswer = m.correctAnswer,
                userWrongAnswer = m.userWrongAnswer,
                grammarTipFa = m.grammarTipFa,
                createdAtMs = m.createdAt
            )
        }
        val localQuests = dao.getQuestsForDayOnce(currentEpochDay()).map { q ->
            RemoteQuestDto(
                questId = q.questId,
                dateKey = q.dateKey,
                titleFa = q.titleFa,
                subtitleFa = q.subtitleFa,
                targetCount = q.targetCount,
                currentCount = q.currentCount,
                rewardGems = q.rewardGems,
                claimed = q.claimed
            )
        }
        return RemoteProfileDto(
            displayName = local.displayName,
            activeCourseId = local.activeCourseId,
            totalXp = local.totalXp,
            weeklyXp = local.weeklyXp,
            streakDays = local.streakDays,
            lastActiveDay = local.lastActiveEpochDay,
            hearts = local.hearts,
            gems = local.gems,
            streakFreezes = local.streakFreezes,
            doubleXpUntilMs = local.doubleXpUntilMs,
            lessonProgress = localLessons,
            timedBestScores = localTimed,
            mistakes = localMistakes,
            dailyQuests = localQuests
        )
    }

    private suspend fun pushSnapshotToServerBestEffort() {
        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isBlank() || settings.vpsAuthToken.isBlank()) return
        try {
            val api = PolandApiFactory.create(settings.vpsBaseUrl)
            api.updateProfile(
                bearer = "Bearer ${settings.vpsAuthToken}",
                profile = buildLocalSyncPayload()
            )
        } catch (_: Exception) {
            // Offline-first: changes remain safely stored locally until connectivity returns
        }
    }

    suspend fun syncWithVpsNow(): Result<String> {
        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isBlank() || settings.vpsAuthToken.isBlank()) {
            return Result.failure(IllegalStateException("ابتدا وارد حساب کاربری خود شوید"))
        }
        return try {
            val api = PolandApiFactory.create(settings.vpsBaseUrl)
            val updated = api.updateProfile(
                bearer = "Bearer ${settings.vpsAuthToken}",
                profile = buildLocalSyncPayload()
            )
            applyRemoteProfile(updated)
            syncLeaderboardFromVps(settings.vpsBaseUrl, settings.vpsAuthToken)
            Result.success("تمام دروس، کارت‌های مرور، مأموریت‌ها و لیگ با موفقیت همگام‌سازی شد ✅")
        } catch (e: Exception) {
            Result.failure(IllegalStateException("خطای همگام‌سازی: ${extractServerErrorMessage(e)}"))
        }
    }

    suspend fun disconnectVps() {
        GoogleSignInManager.clearSession(context)
        preferences.clearVpsSession()
    }

    /**
     * Permanently deletes the user's account on the Go Fiber + PostgreSQL backend and resets local data.
     * Required for Google Play Store Account Deletion policy compliance.
     */
    suspend fun deleteAccountPermanently(): Result<String> {
        val settings = preferences.getSnapshot()
        if (settings.vpsBaseUrl.isNotBlank() && settings.vpsAuthToken.isNotBlank()) {
            try {
                val api = PolandApiFactory.create(settings.vpsBaseUrl)
                api.deleteAccount("Bearer ${settings.vpsAuthToken}")
            } catch (e: Exception) {
                return Result.failure(IllegalStateException("حذف حساب روی سرور انجام نشد: ${extractServerErrorMessage(e)}"))
            }
        }
        GoogleSignInManager.clearSession(context)
        preferences.clearVpsSession()
        preferences.setOnboardingDone(false)
        dao.deleteAllMistakes()
        dao.deleteAllLessonProgress()
        dao.deleteAllTimedChallenges()
        val freshProfile = UserProfileEntity(
            id = 1,
            displayName = "زبان‌آموز پولند",
            friendCode = "PLD-${(1000..9999).random()}",
            activeCourseId = "en",
            totalXp = 0,
            weeklyXp = 0,
            streakDays = 1,
            lastActiveEpochDay = currentEpochDay(),
            hearts = 5,
            maxHearts = 5,
            gems = 150,
            streakFreezes = 1
        )
        dao.upsertProfile(freshProfile)
        syncCurrentUserIntoSocialTable(freshProfile)
        return Result.success("حساب کاربری و تمام اطلاعات شما به‌صورت دائمی حذف شد.")
    }

    private suspend fun applyRemoteProfile(remote: RemoteProfileDto) {
        val local = dao.getProfileOnce() ?: UserProfileEntity()
        val merged = local.copy(
            displayName = remote.displayName.ifBlank { local.displayName },
            friendCode = remote.friendCode.ifBlank { local.friendCode },
            activeCourseId = remote.activeCourseId.ifBlank { local.activeCourseId },
            totalXp = maxOf(local.totalXp, remote.totalXp),
            weeklyXp = maxOf(local.weeklyXp, remote.weeklyXp),
            streakDays = maxOf(local.streakDays, remote.streakDays),
            gems = maxOf(local.gems, remote.gems),
            hearts = remote.hearts.coerceIn(0, local.maxHearts),
            streakFreezes = maxOf(local.streakFreezes, remote.streakFreezes),
            doubleXpUntilMs = maxOf(local.doubleXpUntilMs, remote.doubleXpUntilMs)
        )
        dao.upsertProfile(merged)
        syncCurrentUserIntoSocialTable(merged)

        // Restore remote 4-stage lesson mastery progress seamlessly across devices
        remote.lessonProgress.forEach { (lessonId, remoteCount) ->
            val clamped = remoteCount.coerceIn(0, 4)
            val existing = dao.getLessonProgress(lessonId)
            val mergedCount = maxOf(existing?.completions ?: 0, clamped)
            if (mergedCount > (existing?.completions ?: 0)) {
                val found = CurriculumRepository.findLesson(lessonId)
                dao.upsertLessonProgress(
                    LessonProgressEntity(
                        lessonId = lessonId,
                        courseId = found?.first?.id ?: merged.activeCourseId,
                        unitId = found?.second?.unitId ?: existing?.unitId.orEmpty(),
                        completions = mergedCount,
                        isGolden = mergedCount >= 4,
                        lastPracticedAt = System.currentTimeMillis()
                    )
                )
            }
        }
        remote.timedBestScores.forEach { (unitId, remoteBest) ->
            val existing = dao.getTimedChallenge(unitId)
            val best = maxOf(existing?.bestSecondsRemaining ?: 0, remoteBest)
            if (best > (existing?.bestSecondsRemaining ?: 0)) {
                val found = CurriculumRepository.findUnit(unitId)
                dao.upsertTimedChallenge(
                    UnitTimedChallengeEntity(
                        unitId = unitId,
                        courseId = found?.first?.id ?: merged.activeCourseId,
                        completed = true,
                        bestSecondsRemaining = best,
                        attempts = (existing?.attempts ?: 0).coerceAtLeast(1)
                    )
                )
            }
        }
        // Restore remote review cards (mistakes) from PostgreSQL without duplicates
        remote.mistakes.forEach { rm ->
            if (rm.targetText.isNotBlank() && rm.correctAnswer.isNotBlank()) {
                val existing = dao.findMistakeByContent(rm.courseId, rm.targetText, rm.correctAnswer)
                if (existing == null) {
                    dao.insertMistake(
                        MistakeEntity(
                            courseId = rm.courseId,
                            promptFa = rm.promptFa,
                            targetText = rm.targetText,
                            correctAnswer = rm.correctAnswer,
                            userWrongAnswer = rm.userWrongAnswer,
                            grammarTipFa = rm.grammarTipFa,
                            createdAt = rm.createdAtMs.takeIf { it > 0L } ?: System.currentTimeMillis()
                        )
                    )
                }
            }
        }
        // Merge today's daily quests from PostgreSQL
        val today = currentEpochDay()
        if (remote.dailyQuests.isNotEmpty()) {
            val existingById = dao.getQuestsForDayOnce(today).associateBy { it.questId }
            remote.dailyQuests.filter { it.dateKey == today }.forEach { rq ->
                val cur = existingById[rq.questId]
                dao.upsertQuest(
                    DailyQuestEntity(
                        questId = rq.questId,
                        dateKey = today,
                        titleFa = rq.titleFa.ifBlank { cur?.titleFa.orEmpty() },
                        subtitleFa = rq.subtitleFa.ifBlank { cur?.subtitleFa.orEmpty() },
                        targetCount = maxOf(rq.targetCount, cur?.targetCount ?: 1),
                        currentCount = maxOf(rq.currentCount, cur?.currentCount ?: 0),
                        rewardGems = maxOf(rq.rewardGems, cur?.rewardGems ?: 0),
                        claimed = rq.claimed || (cur?.claimed == true)
                    )
                )
            }
        }
    }

    private fun computeMistakeKey(courseId: String, targetText: String, correctAnswer: String): String {
        val raw = "${courseId.trim().lowercase()}|${targetText.trim().lowercase()}|${correctAnswer.trim().lowercase()}"
        val digest = MessageDigest.getInstance("SHA-256").digest(raw.toByteArray(Charsets.UTF_8))
        return digest.joinToString("") { "%02x".format(it) }.take(40)
    }

    private suspend fun syncLeaderboardFromVps(baseUrl: String, token: String) {
        try {
            val api = PolandApiFactory.create(baseUrl)
            val board = api.getWeeklyLeaderboard("Bearer $token")
            if (board.entries.isNotEmpty()) {
                val mapped = board.entries.map { dto ->
                    SocialMemberEntity(
                        userId = if (dto.isCurrentUser) "me" else dto.userId,
                        displayName = dto.displayName,
                        friendCode = dto.friendCode,
                        weeklyXp = dto.weeklyXp,
                        totalXp = dto.totalXp,
                        streakDays = dto.streakDays,
                        leagueTier = dto.leagueTier,
                        activeCourseId = dto.activeCourseId,
                        isFriend = dto.isFriend,
                        isCurrentUser = dto.isCurrentUser
                    )
                }
                dao.upsertSocialMembers(mapped)
            }
        } catch (_: Exception) {
        }
    }

    private fun extractServerErrorMessage(e: Exception): String {
        if (e is HttpException) {
            val raw = try {
                e.response()?.errorBody()?.string().orEmpty()
            } catch (_: Exception) {
                ""
            }
            if (raw.isNotBlank()) {
                try {
                    val serverMsg = JSONObject(raw).optString("error")
                    if (serverMsg.isNotBlank()) return serverMsg
                } catch (_: Exception) {
                }
            }
            return "خطای سرور (${e.code()})"
        }
        return e.localizedMessage?.takeIf { it.isNotBlank() } ?: "خطا در برقراری ارتباط با سرور؛ اینترنت خود را بررسی کنید"
    }
}
