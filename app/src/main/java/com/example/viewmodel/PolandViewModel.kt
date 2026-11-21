package com.example.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.LessonFinishOutcome
import com.example.data.PolandRepository
import com.example.data.curriculum.CurriculumRepository
import com.example.data.local.AppSettingsSnapshot
import com.example.data.local.DailyQuestEntity
import com.example.data.local.LessonProgressEntity
import com.example.data.local.MistakeEntity
import com.example.data.local.SocialMemberEntity
import com.example.data.local.UnitTimedChallengeEntity
import com.example.data.local.UserProfileEntity
import com.example.data.model.Exercise
import com.example.data.model.LanguageCourse
import com.example.data.model.PandaIconStage
import com.example.data.model.ThemeMode
import com.example.data.remote.AiCoachResult
import com.example.data.remote.AiRepository
import com.example.data.remote.VpsAiRepository
import android.app.Activity
import com.example.system.AudioFeedbackManager
import com.example.system.GoogleSignInManager
import com.example.system.GoogleSignInResult
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class PolandMainUiState(
    val profile: UserProfileEntity = UserProfileEntity(),
    val settings: AppSettingsSnapshot = AppSettingsSnapshot(),
    val activeCourse: LanguageCourse = CurriculumRepository.allCourses.first(),
    val lessonProgress: Map<String, LessonProgressEntity> = emptyMap(),
    val timedChallenges: Map<String, UnitTimedChallengeEntity> = emptyMap(),
    val mistakes: List<MistakeEntity> = emptyList(),
    val dailyQuests: List<DailyQuestEntity> = emptyList(),
    val weeklyLeague: List<SocialMemberEntity> = emptyList(),
    val friendsLeaderboard: List<SocialMemberEntity> = emptyList(),
    val selectedSectionIndex: Int = 0,
    val bannerMessage: String? = null,
    val goldenCelebrationLessonTitle: String? = null,
    val vpsBusy: Boolean = false
)

data class ActiveLessonSession(
    val titleFa: String,
    val courseId: String,
    val ttsLanguageTag: String,
    val unitId: String,
    val lessonId: String?,
    val isTimedBoss: Boolean = false,
    val isHeartRecovery: Boolean = false,
    val repetitionRound: Int = 1, // 1..4
    val exercises: List<Exercise> = emptyList(),
    val currentIndex: Int = 0,
    val comboCount: Int = 0,
    val maxCombo: Int = 0,
    val correctCount: Int = 0,
    val remainingSeconds: Int = 0,
    val totalSeconds: Int = 0,
    val timedOut: Boolean = false,
    val outOfHearts: Boolean = false,
    val pendingOutOfHearts: Boolean = false,
    val feedbackState: AnswerFeedback? = null,
    val aiExplanationLoading: Boolean = false,
    val aiExplanationResult: AiCoachResult? = null,
    val finishedOutcome: LessonFinishOutcome? = null
) {
    val currentExercise: Exercise? get() = exercises.getOrNull(currentIndex)
    val progressFraction: Float
        get() = if (exercises.isEmpty()) 0f else (currentIndex.toFloat() / exercises.size.toFloat()).coerceIn(0f, 1f)
}

data class AnswerFeedback(
    val isCorrect: Boolean,
    val userAnswer: String,
    val correctAnswer: String,
    val grammarTipFa: String
)

class PolandViewModel(application: Application) : AndroidViewModel(application) {

    val repository = PolandRepository(application)
    val aiRepository: AiRepository = VpsAiRepository(repository.preferences)
    val audioManager = AudioFeedbackManager(application, repository.preferences)

    private val _selectedSectionIndex = MutableStateFlow(0)
    private val _bannerMessage = MutableStateFlow<String?>(null)
    private val _goldenCelebrationTitle = MutableStateFlow<String?>(null)
    private val _vpsBusy = MutableStateFlow(false)

    private val _activeSession = MutableStateFlow<ActiveLessonSession?>(null)
    val activeSession: StateFlow<ActiveLessonSession?> = _activeSession.asStateFlow()

    private var timerJob: Job? = null

    val uiState: StateFlow<PolandMainUiState> = combine(
        repository.profileFlow,
        repository.settingsFlow,
        repository.lessonProgressFlow,
        repository.timedChallengesFlow,
        combine(
            repository.mistakesFlow,
            repository.dailyQuestsFlow,
            repository.weeklyLeagueFlow,
            repository.friendsLeaderboardFlow,
            combine(_selectedSectionIndex, _bannerMessage, _goldenCelebrationTitle, _vpsBusy) { s, b, g, v ->
                Quad(s, b, g, v)
            }
        ) { mistakes, quests, league, friends, extras ->
            Penta(mistakes, quests, league, friends, extras)
        }
    ) { profile, settings, progress, timed, tail ->
        audioManager.setSoundEnabled(settings.soundEnabled)
        val course = CurriculumRepository.getCourse(profile.activeCourseId)
        val safeSectionIdx = tail.extras.first.coerceIn(0, (course.sections.size - 1).coerceAtLeast(0))
        PolandMainUiState(
            profile = profile,
            settings = settings,
            activeCourse = course,
            lessonProgress = progress,
            timedChallenges = timed,
            mistakes = tail.mistakes,
            dailyQuests = tail.quests,
            weeklyLeague = tail.league,
            friendsLeaderboard = tail.friends,
            selectedSectionIndex = safeSectionIdx,
            bannerMessage = tail.extras.second,
            goldenCelebrationLessonTitle = tail.extras.third,
            vpsBusy = tail.extras.fourth
        )
    }.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000L),
        initialValue = PolandMainUiState()
    )

    init {
        viewModelScope.launch {
            repository.ensureSeededAndSyncIcon()
        }
    }

    fun selectCourse(courseId: String) {
        val targetCourse = CurriculumRepository.getCourse(courseId)
        val bestSection = com.example.data.curriculum.CurriculumProgression
            .highestUnlockedSectionIndex(targetCourse, uiState.value.lessonProgress)
        _selectedSectionIndex.value = bestSection
        viewModelScope.launch { repository.selectCourse(courseId) }
    }

    fun selectSection(index: Int) {
        _selectedSectionIndex.value = index
    }

    fun clearBanner() {
        _bannerMessage.value = null
    }

    fun dismissGoldenCelebration() {
        _goldenCelebrationTitle.value = null
    }

    fun showMessage(msg: String) {
        _bannerMessage.value = msg
    }

    // --- Start Normal 4-Repetition Lesson ---

    fun startLesson(lessonId: String) {
        val state = uiState.value
        if (state.profile.hearts <= 0) {
            showMessage("قلب‌هایت تمام شده! با تمرین جبرانی یا از فروشگاه بامبو قلبت را پر کن ❤️")
            return
        }
        val found = CurriculumRepository.findLesson(lessonId) ?: return
        val (course, lesson) = found
        if (!com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, lessonId, state.lessonProgress)) {
            showMessage("این درس هنوز قفل است! لطفاً درس‌های قبلی را به ترتیب کامل کن تا مرحله‌به‌مرحله باز شود 🔒")
            return
        }
        val parentUnit = CurriculumRepository.findUnit(lesson.unitId)?.second
        val currentCompletions = state.lessonProgress[lessonId]?.completions ?: 0
        val nextRound = (currentCompletions + 1).coerceAtMost(4)
        val roundMeta = com.example.data.curriculum.LessonRoundEngine.metadataFor(nextRound, course.nameFa)
        val exercises = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(
            lesson = lesson,
            round = nextRound,
            unit = parentUnit,
            languageNameFa = course.nameFa
        )

        timerJob?.cancel()
        _activeSession.value = ActiveLessonSession(
            titleFa = "${lesson.titleFa} • دور $nextRound از ۴ (${roundMeta.stageTitleFa})",
            courseId = course.id,
            ttsLanguageTag = course.ttsLanguageTag,
            unitId = lesson.unitId,
            lessonId = lesson.id,
            isTimedBoss = false,
            repetitionRound = nextRound,
            exercises = exercises
        )
    }

    // --- Start Unit Timed Boss Challenge ---

    fun startTimedUnitChallenge(unitId: String) {
        val state = uiState.value
        if (state.profile.hearts <= 0) {
            showMessage("برای ورود به چالش تایمی حداقل ۱ قلب لازم است ❤️")
            return
        }
        val found = CurriculumRepository.findUnit(unitId) ?: return
        val (course, unit) = found
        if (!com.example.data.curriculum.CurriculumProgression.isTimedBossUnlocked(course, unitId, state.lessonProgress)) {
            showMessage("برای باز شدن چالش تایمی، ابتدا تمام درس‌های این یونیت را به ترتیب کامل کن 🔒")
            return
        }

        timerJob?.cancel()
        _activeSession.value = ActiveLessonSession(
            titleFa = unit.timedChallengeTitleFa,
            courseId = course.id,
            ttsLanguageTag = course.ttsLanguageTag,
            unitId = unit.id,
            lessonId = null,
            isTimedBoss = true,
            exercises = unit.timedExercises,
            remainingSeconds = unit.timedChallengeSeconds,
            totalSeconds = unit.timedChallengeSeconds
        )
        startCountdownTimer()
    }

    // --- Start Heart Recovery / Mistakes Review / AI Custom Practice ---

    fun startHeartRecoveryPractice() {
        val state = uiState.value
        val course = state.activeCourse
        // Strict anti-leak: ONLY practice from lessons the user has already completed (or A1 Unit 1 Lesson 1 if new)!
        val eligibleLessons = com.example.data.curriculum.CurriculumProgression
            .completedOrStarterLessonsFor(course, state.lessonProgress)
        val gentlePool = eligibleLessons
            .flatMap { it.exercises }
            .filter { it !is Exercise.TypeTranslation }
            .take(4)
        val pool = if (gentlePool.isNotEmpty()) {
            gentlePool
        } else {
            eligibleLessons.flatMap { it.exercises }.take(4)
        }
        if (pool.isEmpty()) return
        timerJob?.cancel()
        _activeSession.value = ActiveLessonSession(
            titleFa = "تمرین جبرانی برای کسب ۲ قلب ❤️",
            courseId = course.id,
            ttsLanguageTag = course.ttsLanguageTag,
            unitId = "recovery",
            lessonId = null,
            isHeartRecovery = true,
            exercises = pool
        )
    }

    fun startMistakesPractice() {
        val state = uiState.value
        val course = state.activeCourse
        // Strict per-language filtering: never mix mistakes from another language!
        val courseMistakes = state.mistakes.filter { it.courseId == course.id }
        if (courseMistakes.isEmpty()) {
            showMessage("عالیه! فعلاً هیچ اشتباه ثبت‌شده‌ای در زبان ${course.nameFa} نداری 🎉")
            return
        }
        // Strict anti-leak: pull distractors ONLY from unlocked/completed lessons in the active course!
        val unlockedLessons = com.example.data.curriculum.CurriculumProgression
            .unlockedLessonsFor(course, state.lessonProgress)
        val coursePairs = unlockedLessons
            .flatMap { com.example.data.curriculum.LessonRoundEngine.extractVerifiedPairs(it) }
            .distinctBy { it.first.lowercase() }

        val persianMeaningsSet = coursePairs.map { it.second.trim() }.toSet()
        val exercises = courseMistakes.take(5).map { m ->
            val answerIsPersian = if (course.id == "ar") {
                m.correctAnswer.trim() in persianMeaningsSet || m.correctAnswer.any { it == 'پ' || it == 'چ' || it == 'ژ' || it == 'گ' }
            } else {
                m.correctAnswer.any { it in '\u0600'..'\u06FF' }
            }
            val targetIsPersian = if (course.id == "ar") {
                m.targetText.trim() in persianMeaningsSet || m.targetText.any { it == 'پ' || it == 'چ' || it == 'ژ' || it == 'گ' }
            } else {
                m.targetText.any { it in '\u0600'..'\u06FF' }
            }
            val candidatePool = if (answerIsPersian) {
                coursePairs.map { it.second }
            } else {
                coursePairs.map { it.first }
            }
            val distractors = buildList {
                if (m.userWrongAnswer.isNotBlank() &&
                    !m.userWrongAnswer.equals(m.correctAnswer, ignoreCase = true)
                ) {
                    add(m.userWrongAnswer)
                }
                for (cand in candidatePool.shuffled()) {
                    if (size >= 3) break
                    if (cand.isNotBlank() &&
                        !cand.equals(m.correctAnswer, ignoreCase = true) &&
                        none { it.equals(cand, ignoreCase = true) }
                    ) {
                        add(cand)
                    }
                }
            }
            Exercise.MultipleChoice(
                id = "mistake_${m.id}",
                promptFa = m.promptFa,
                targetText = m.targetText,
                options = (listOf(m.correctAnswer) + distractors).distinct().shuffled(),
                correctAnswer = m.correctAnswer,
                grammarTipFa = m.grammarTipFa,
                speakTarget = !targetIsPersian,
                isReverseFaToEn = targetIsPersian
            )
        }
        timerJob?.cancel()
        _activeSession.value = ActiveLessonSession(
            titleFa = "مرور اشتباهات اخیر (${course.nameFa}) 🐼",
            courseId = course.id,
            ttsLanguageTag = course.ttsLanguageTag,
            unitId = "mistakes",
            lessonId = null,
            isHeartRecovery = true,
            exercises = exercises
        )
    }

    fun removeMistakeCard(mistakeId: Int) {
        viewModelScope.launch {
            repository.removeMistake(mistakeId)
        }
    }

    fun startCustomExercises(titleFa: String, exercises: List<Exercise>) {
        if (exercises.isEmpty()) return
        val course = uiState.value.activeCourse
        timerJob?.cancel()
        _activeSession.value = ActiveLessonSession(
            titleFa = titleFa,
            courseId = course.id,
            ttsLanguageTag = course.ttsLanguageTag,
            unitId = "ai_custom",
            lessonId = null,
            exercises = exercises
        )
    }

    private fun startCountdownTimer() {
        timerJob?.cancel()
        timerJob = viewModelScope.launch {
            while (true) {
                delay(1000L)
                val session = _activeSession.value ?: break
                if (session.finishedOutcome != null || session.timedOut || session.outOfHearts) break
                val nextSec = (session.remainingSeconds - 1).coerceAtLeast(0)
                if (nextSec in 1..10) {
                    audioManager.playTickWarning()
                }
                _activeSession.update { cur ->
                    cur?.copy(
                        remainingSeconds = nextSec,
                        timedOut = nextSec == 0
                    )
                }
                if (nextSec == 0) break
            }
        }
    }

    fun submitAnswer(userAnswer: String, isCorrect: Boolean) {
        val session = _activeSession.value ?: return
        val exercise = session.currentExercise ?: return
        if (session.feedbackState != null) return

        if (isCorrect) {
            audioManager.stopSpeech()
            audioManager.playCorrectChime()
            // Automatically clear mastered mistake from review cards & PostgreSQL when answered correctly
            if (exercise.id.startsWith("mistake_")) {
                val mistakeId = exercise.id.removePrefix("mistake_").toIntOrNull()
                if (mistakeId != null) {
                    viewModelScope.launch { repository.removeMistake(mistakeId) }
                }
            }
            val newCombo = session.comboCount + 1
            _activeSession.update {
                it?.copy(
                    comboCount = newCombo,
                    maxCombo = maxOf(it.maxCombo, newCombo),
                    correctCount = it.correctCount + 1,
                    feedbackState = AnswerFeedback(
                        isCorrect = true,
                        userAnswer = userAnswer,
                        correctAnswer = exercise.correctAnswer,
                        grammarTipFa = exercise.grammarTipFa
                    )
                )
            }
        } else {
            audioManager.stopSpeech()
            audioManager.playWrongChime()
            viewModelScope.launch {
                val heartsLeft = if (session.isHeartRecovery) uiState.value.profile.hearts else repository.loseHeart()
                repository.logMistake(
                    courseId = session.courseId,
                    promptFa = exercise.promptFa,
                    targetText = exercise.targetText,
                    correctAnswer = exercise.correctAnswer,
                    userWrongAnswer = userAnswer,
                    grammarTipFa = exercise.grammarTipFa
                )
                _activeSession.update { cur ->
                    cur?.copy(
                        comboCount = 0,
                        // Show feedback banner first so learner sees the correct answer; show Out-of-Hearts on Continue!
                        pendingOutOfHearts = !cur.isHeartRecovery && heartsLeft <= 0,
                        feedbackState = AnswerFeedback(
                            isCorrect = false,
                            userAnswer = userAnswer,
                            correctAnswer = exercise.correctAnswer,
                            grammarTipFa = exercise.grammarTipFa
                        )
                    )
                }
            }
        }
    }

    fun askPandaWhyWrong() {
        val session = _activeSession.value ?: return
        val exercise = session.currentExercise ?: return
        val fb = session.feedbackState ?: return
        val course = CurriculumRepository.getCourse(session.courseId)

        _activeSession.update { it?.copy(aiExplanationLoading = true, aiExplanationResult = null) }
        viewModelScope.launch {
            val result = aiRepository.explainMistake(
                targetLanguageFa = course.nameFa,
                questionFa = "${exercise.promptFa} (${exercise.targetText})",
                userAnswer = fb.userAnswer,
                correctAnswer = fb.correctAnswer,
                builtInTip = fb.grammarTipFa
            )
            _activeSession.update {
                it?.copy(aiExplanationLoading = false, aiExplanationResult = result)
            }
        }
    }

    fun advanceLessonStep() {
        audioManager.stopSpeech()
        val session = _activeSession.value ?: return
        if (session.pendingOutOfHearts) {
            timerJob?.cancel()
            _activeSession.update {
                it?.copy(
                    outOfHearts = true,
                    pendingOutOfHearts = false,
                    feedbackState = null,
                    aiExplanationLoading = false,
                    aiExplanationResult = null
                )
            }
            return
        }
        val nextIdx = session.currentIndex + 1
        if (nextIdx >= session.exercises.size) {
            timerJob?.cancel()
            viewModelScope.launch {
                val baseXp = if (session.isTimedBoss) 55 else 25 + (session.maxCombo * 3)
                val outcome = repository.recordLessonCompletion(
                    courseId = session.courseId,
                    unitId = session.unitId,
                    lessonId = session.lessonId,
                    isTimedBoss = session.isTimedBoss,
                    isHeartRecovery = session.isHeartRecovery,
                    baseXp = baseXp,
                    maxCombo = session.maxCombo,
                    secondsRemaining = session.remainingSeconds
                )
                if (outcome.becameGolden) {
                    audioManager.playGoldenFanfare()
                    _goldenCelebrationTitle.value = session.titleFa
                }
                _activeSession.update {
                    it?.copy(
                        feedbackState = null,
                        aiExplanationResult = null,
                        finishedOutcome = outcome
                    )
                }
            }
        } else {
            _activeSession.update {
                it?.copy(
                    currentIndex = nextIdx,
                    feedbackState = null,
                    aiExplanationLoading = false,
                    aiExplanationResult = null
                )
            }
        }
    }

    fun exitLessonSession() {
        timerJob?.cancel()
        audioManager.stopSpeech()
        _activeSession.value = null
    }

    // --- Shop, Quests, Friends, Icon Simulator, Theme, Go VPS ---

    fun claimQuest(quest: DailyQuestEntity) {
        viewModelScope.launch {
            if (repository.claimQuest(quest)) {
                audioManager.playGoldenFanfare()
                showMessage("صندوقچه باز شد! +${quest.rewardGems} الماس بامبو دریافت کردی 💎")
            }
        }
    }

    fun buyShopOffer(offerId: String, costGems: Int) {
        viewModelScope.launch {
            repository.buyShopOffer(offerId, costGems)
                .onSuccess { msg ->
                    audioManager.playCorrectChime()
                    showMessage(msg)
                }
                .onFailure { err -> showMessage(err.message ?: "خطا در خرید") }
        }
    }

    fun addFriend(query: String) {
        viewModelScope.launch {
            repository.addFriend(query)
                .onSuccess { msg ->
                    audioManager.playCorrectChime()
                    showMessage(msg)
                }
                .onFailure { err -> showMessage(err.message ?: "خطا در افزودن دوست") }
        }
    }

    fun nudgeFriend(member: SocialMemberEntity) {
        viewModelScope.launch {
            repository.nudgeFriend(member).onSuccess { showMessage(it) }
        }
    }

    fun claimPathChest(unitId: String) {
        if (uiState.value.settings.claimedPathChests.contains(unitId)) return
        viewModelScope.launch {
            repository.preferences.addClaimedPathChest(unitId)
            repository.awardBonusGems(25)
            audioManager.playGoldenFanfare()
            showMessage("صندوقچه مسیر باز شد! +۲۵ الماس بامبو جایزه گرفتی 💎")
        }
    }

    fun startJumpHereCheckpoint(unitId: String) {
        val found = CurriculumRepository.findUnit(unitId) ?: return
        val (course, unit) = found
        val firstLesson = unit.lessons.firstOrNull() ?: return
        val pool = (unit.timedExercises + firstLesson.exercises).take(5)
        timerJob?.cancel()
        _activeSession.value = ActiveLessonSession(
            titleFa = "آزمون پرش به یونیت ${unit.number}: ${unit.titleFa}",
            courseId = course.id,
            ttsLanguageTag = course.ttsLanguageTag,
            unitId = unit.id,
            lessonId = firstLesson.id,
            isTimedBoss = false,
            repetitionRound = 1,
            exercises = pool
        )
    }

    fun setThemeMode(mode: ThemeMode) {
        viewModelScope.launch { repository.setThemeMode(mode) }
    }

    fun setSoundEnabled(enabled: Boolean) {
        viewModelScope.launch { repository.setSoundEnabled(enabled) }
    }

    fun updateDisplayName(name: String) {
        viewModelScope.launch {
            repository.updateDisplayName(name)
            showMessage("نام نمایشی ذخیره شد ✅")
        }
    }

    fun vpsAuth(username: String, password: String, displayName: String, isRegister: Boolean) {
        viewModelScope.launch {
            _vpsBusy.value = true
            val effectiveUrl = repository.resolveEffectiveVpsUrl()
            repository.vpsRegisterOrLogin(effectiveUrl, username, password, displayName, isRegister)
                .onSuccess { showMessage(it) }
                .onFailure { showMessage(it.message ?: "خطا در ورود به حساب کاربری") }
            _vpsBusy.value = false
        }
    }

    fun syncVpsNow() {
        viewModelScope.launch {
            _vpsBusy.value = true
            repository.syncWithVpsNow()
                .onSuccess { showMessage(it) }
                .onFailure { showMessage(it.message ?: "خطای همگام‌سازی") }
            _vpsBusy.value = false
        }
    }

    fun signInWithGoogle(activity: Activity) {
        viewModelScope.launch {
            _vpsBusy.value = true
            try {
                val effectiveUrl = repository.resolveEffectiveVpsUrl()
                if (effectiveUrl.isBlank()) {
                    showMessage("سرویس حساب کاربری در این نسخه فعال نیست؛ می‌توانید به‌صورت مهمان ادامه دهید.")
                    return@launch
                }
                when (val result = GoogleSignInManager.signIn(activity)) {
                    is GoogleSignInResult.Success -> {
                        repository.vpsGoogleSignIn(
                            baseUrl = effectiveUrl,
                            idToken = result.idToken,
                            rawNonce = result.rawNonce,
                            fallbackDisplayName = result.displayName
                        ).onSuccess { msg ->
                            audioManager.playCorrectChime()
                            showMessage(msg)
                        }.onFailure { err ->
                            showMessage(err.message ?: "خطا در تأیید حساب گوگل")
                        }
                    }
                    is GoogleSignInResult.Cancelled -> {
                        // User closed the Google sheet cleanly
                    }
                    is GoogleSignInResult.Error -> {
                        showMessage(result.messageFa)
                    }
                }
            } finally {
                _vpsBusy.value = false
            }
        }
    }

    fun continueAsGuest() {
        viewModelScope.launch {
            repository.setOnboardingDone()
        }
    }

    fun deleteAccountPermanently() {
        viewModelScope.launch {
            _vpsBusy.value = true
            repository.deleteAccountPermanently()
                .onSuccess { showMessage(it) }
                .onFailure { showMessage(it.message ?: "خطا در حذف حساب کاربری") }
            _vpsBusy.value = false
        }
    }

    fun disconnectVps() {
        viewModelScope.launch {
            repository.disconnectVps()
            showMessage("از حساب کاربری خارج شدید (پیشرفت محلی روی گوشی حفظ شده است)")
        }
    }

    override fun onCleared() {
        super.onCleared()
        timerJob?.cancel()
        audioManager.release()
    }
}

private data class Quad<A, B, C, D>(val first: A, val second: B, val third: C, val fourth: D)
private data class Penta<A, B, C, D, E>(val mistakes: A, val quests: B, val league: C, val friends: D, val extras: E)
