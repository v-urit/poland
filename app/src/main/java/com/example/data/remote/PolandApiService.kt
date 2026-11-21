package com.example.data.remote

import com.squareup.moshi.JsonClass
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory
import retrofit2.http.Body
import retrofit2.http.DELETE
import retrofit2.http.GET
import retrofit2.http.Header
import retrofit2.http.POST
import retrofit2.http.PUT
import retrofit2.http.Path
import java.util.concurrent.TimeUnit

@JsonClass(generateAdapter = true)
data class HealthResponse(
    val status: String = "",
    val service: String = "",
    val version: String = "",
    val dbReady: Boolean = true,
    val aiReady: Boolean = false,
    val googleAuthReady: Boolean = false
)

@JsonClass(generateAdapter = true)
data class AuthRequest(
    val username: String,
    val password: String,
    val displayName: String? = null,
    val activeCourseId: String? = null
)

@JsonClass(generateAdapter = true)
data class GoogleAuthRequest(
    val idToken: String,
    val nonce: String,
    val activeCourseId: String? = null,
    val displayName: String? = null
)

@JsonClass(generateAdapter = true)
data class AuthResponse(
    val token: String = "",
    val profile: RemoteProfileDto? = null,
    val isNewUser: Boolean = false
)

@JsonClass(generateAdapter = true)
data class RemoteMistakeDto(
    val mistakeKey: String = "",
    val courseId: String = "en",
    val promptFa: String = "",
    val targetText: String = "",
    val correctAnswer: String = "",
    val userWrongAnswer: String = "",
    val grammarTipFa: String = "",
    val createdAtMs: Long = 0L
)

@JsonClass(generateAdapter = true)
data class RemoteQuestDto(
    val questId: String = "",
    val dateKey: Long = 0L,
    val titleFa: String = "",
    val subtitleFa: String = "",
    val targetCount: Int = 1,
    val currentCount: Int = 0,
    val rewardGems: Int = 0,
    val claimed: Boolean = false
)

@JsonClass(generateAdapter = true)
data class RemoteProfileDto(
    val id: String = "",
    val username: String = "",
    val email: String = "",
    val avatarUrl: String = "",
    val authProvider: String = "",
    val displayName: String = "",
    val friendCode: String = "",
    val activeCourseId: String = "en",
    val totalXp: Int = 0,
    val weeklyXp: Int = 0,
    val leagueTier: String = "BRONZE",
    val streakDays: Int = 1,
    val lastActiveDay: Long = 0L,
    val hearts: Int = 5,
    val gems: Int = 150,
    val streakFreezes: Int = 1,
    val doubleXpUntilMs: Long = 0L,
    val lessonProgress: Map<String, Int> = emptyMap(),
    val timedBestScores: Map<String, Int> = emptyMap(),
    val mistakes: List<RemoteMistakeDto> = emptyList(),
    val dailyQuests: List<RemoteQuestDto> = emptyList()
)

@JsonClass(generateAdapter = true)
data class LessonCompleteRequest(
    val lessonId: String = "",
    val courseId: String = "en",
    val earnedXp: Int = 0,
    val earnedGems: Int = 0,
    val isTimedBoss: Boolean = false,
    val unitId: String = "",
    val secondsLeft: Int = 0
)

@JsonClass(generateAdapter = true)
data class LessonCompleteResponse(
    val profile: RemoteProfileDto? = null,
    val becameGolden: Boolean = false
)

@JsonClass(generateAdapter = true)
data class LeaderboardEntryDto(
    val userId: String = "",
    val displayName: String = "",
    val friendCode: String = "",
    val weeklyXp: Int = 0,
    val totalXp: Int = 0,
    val streakDays: Int = 1,
    val leagueTier: String = "BRONZE",
    val activeCourseId: String = "en",
    val isFriend: Boolean = false,
    val isCurrentUser: Boolean = false
)

@JsonClass(generateAdapter = true)
data class WeeklyLeaderboardResponse(
    val leagueTier: String = "BRONZE",
    val entries: List<LeaderboardEntryDto> = emptyList()
)

@JsonClass(generateAdapter = true)
data class FriendsResponse(
    val myFriendCode: String = "",
    val friends: List<LeaderboardEntryDto> = emptyList()
)

@JsonClass(generateAdapter = true)
data class AddFriendRequest(val query: String)

@JsonClass(generateAdapter = true)
data class AddFriendResponse(val added: LeaderboardEntryDto? = null)

@JsonClass(generateAdapter = true)
data class NudgeRequest(val targetUserId: String, val message: String)

@JsonClass(generateAdapter = true)
data class CoachExplainRequest(
    val targetLanguage: String,
    val question: String,
    val userAnswer: String,
    val correctAnswer: String
)

@JsonClass(generateAdapter = true)
data class CoachChatRequest(
    val targetLanguage: String,
    val scenario: String,
    val history: String,
    val message: String
)

@JsonClass(generateAdapter = true)
data class CoachReplyResponse(val reply: String = "")

@JsonClass(generateAdapter = true)
data class CoachPracticeRequest(
    val targetLanguage: String,
    val topic: String,
    val level: String
)

@JsonClass(generateAdapter = true)
data class GeneratedQuestionDto(
    val prompt: String = "",
    val targetText: String = "",
    val options: List<String> = emptyList(),
    val correctAnswer: String = "",
    val tip: String = ""
)

@JsonClass(generateAdapter = true)
data class CoachPracticeResponse(
    val questions: List<GeneratedQuestionDto> = emptyList()
)

@JsonClass(generateAdapter = true)
data class NeuralTtsRequest(
    val text: String,
    val languageTag: String = "en-US",
    val slow: Boolean = false,
    val voiceName: String = "Sulafat"
)

@JsonClass(generateAdapter = true)
data class NeuralTtsResponse(
    val audioBase64: String = "",
    val sampleRate: Int = 24000,
    val mimeType: String = "audio/pcm",
    val cached: Boolean = false
)

interface PolandApiService {
    @GET("health")
    suspend fun health(): HealthResponse

    @POST("api/v1/auth/google")
    suspend fun authWithGoogle(@Body body: GoogleAuthRequest): AuthResponse

    @POST("api/v1/auth/register")
    suspend fun register(@Body body: AuthRequest): AuthResponse

    @POST("api/v1/auth/login")
    suspend fun login(@Body body: AuthRequest): AuthResponse

    @DELETE("api/v1/account")
    suspend fun deleteAccount(@Header("Authorization") bearer: String): Map<String, String>

    @GET("api/v1/profile")
    suspend fun getProfile(@Header("Authorization") bearer: String): RemoteProfileDto

    @PUT("api/v1/profile")
    suspend fun updateProfile(
        @Header("Authorization") bearer: String,
        @Body profile: RemoteProfileDto
    ): RemoteProfileDto

    @POST("api/v1/progress/lesson")
    suspend fun completeLesson(
        @Header("Authorization") bearer: String,
        @Body req: LessonCompleteRequest
    ): LessonCompleteResponse

    @POST("api/v1/mistakes")
    suspend fun upsertMistake(
        @Header("Authorization") bearer: String,
        @Body req: RemoteMistakeDto
    ): RemoteMistakeDto

    @DELETE("api/v1/mistakes/{key}")
    suspend fun deleteMistake(
        @Header("Authorization") bearer: String,
        @Path("key") mistakeKey: String
    ): Map<String, String>

    @GET("api/v1/leaderboard/weekly")
    suspend fun getWeeklyLeaderboard(@Header("Authorization") bearer: String): WeeklyLeaderboardResponse

    @GET("api/v1/friends")
    suspend fun getFriends(@Header("Authorization") bearer: String): FriendsResponse

    @POST("api/v1/friends/add")
    suspend fun addFriend(
        @Header("Authorization") bearer: String,
        @Body req: AddFriendRequest
    ): AddFriendResponse

    @POST("api/v1/friends/nudge")
    suspend fun nudgeFriend(
        @Header("Authorization") bearer: String,
        @Body req: NudgeRequest
    ): Map<String, String>

    @POST("api/v1/coach/explain")
    suspend fun coachExplain(@Body req: CoachExplainRequest): CoachReplyResponse

    @POST("api/v1/coach/chat")
    suspend fun coachChat(@Body req: CoachChatRequest): CoachReplyResponse

    @POST("api/v1/coach/practice")
    suspend fun coachPractice(@Body req: CoachPracticeRequest): CoachPracticeResponse

    @POST("api/v1/tts")
    suspend fun synthesizeSpeech(@Body req: NeuralTtsRequest): NeuralTtsResponse
}

object PolandApiFactory {
    private val moshi: Moshi = Moshi.Builder()
        .addLast(KotlinJsonAdapterFactory())
        .build()

    private val okHttp: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(15, TimeUnit.SECONDS)
        .readTimeout(60, TimeUnit.SECONDS)
        .writeTimeout(30, TimeUnit.SECONDS)
        .build()

    private val fastTtsOkHttp: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(4000, TimeUnit.MILLISECONDS)
        .readTimeout(20000, TimeUnit.MILLISECONDS)
        .writeTimeout(4000, TimeUnit.MILLISECONDS)
        .build()

    fun create(baseUrl: String): PolandApiService = buildService(baseUrl, okHttp)

    fun createFastTts(baseUrl: String): PolandApiService = buildService(baseUrl, fastTtsOkHttp)

    internal fun normalizeBaseUrl(baseUrl: String): String {
        val trimmed = baseUrl.trim()
        val withScheme = when {
            trimmed.startsWith("https://", ignoreCase = true) ||
                trimmed.startsWith("http://", ignoreCase = true) -> trimmed
            trimmed.startsWith("10.0.2.2") ||
                trimmed.startsWith("127.0.0.1") ||
                trimmed.startsWith("localhost") -> "http://$trimmed"
            else -> "https://$trimmed"
        }
        return withScheme.trimEnd('/') + "/"
    }

    private fun buildService(baseUrl: String, client: OkHttpClient): PolandApiService {
        return Retrofit.Builder()
            .baseUrl(normalizeBaseUrl(baseUrl))
            .client(client)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()
            .create(PolandApiService::class.java)
    }
}
