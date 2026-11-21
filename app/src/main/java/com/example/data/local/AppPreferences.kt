package com.example.data.local

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.core.stringSetPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.BuildConfig
import com.example.data.model.PandaIconStage
import com.example.data.model.ThemeMode
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

private val Context.polandDataStore: DataStore<Preferences> by preferencesDataStore(name = "poland_prefs")

data class AppSettingsSnapshot(
    val themeMode: ThemeMode = ThemeMode.SYSTEM,
    val soundEnabled: Boolean = true,
    val lastActiveEpochDay: Long = currentEpochDay(),
    val activeIconStage: PandaIconStage = PandaIconStage.DAY_1_SLEEP,
    val vpsBaseUrl: String = defaultConfiguredApiBaseUrl(),
    val vpsAuthToken: String = "",
    val vpsUsername: String = "",
    val vpsEmail: String = "",
    val vpsAuthProvider: String = "",
    val vpsAvatarUrl: String = "",
    val onboardingDone: Boolean = false,
    val claimedPathChests: Set<String> = emptySet()
) {
    val isSignedIn: Boolean get() = vpsAuthToken.isNotBlank()
    val isGoogleAccount: Boolean get() = isSignedIn && vpsAuthProvider.equals("google", ignoreCase = true)
}

fun defaultConfiguredApiBaseUrl(): String {
    val configured = try {
        BuildConfig.POLAND_API_BASE_URL.trim().trimEnd('/')
    } catch (_: Exception) {
        ""
    }
    return if (configured.isBlank() || configured.contains("api.yourdomain.com")) "" else configured
}

fun currentEpochDay(): Long = System.currentTimeMillis() / 86_400_000L

class AppPreferences(private val context: Context) {

    private object Keys {
        val THEME_MODE = stringPreferencesKey("theme_mode")
        val SOUND_ENABLED = booleanPreferencesKey("sound_enabled")
        val LAST_ACTIVE_DAY = longPreferencesKey("last_active_epoch_day")
        val ACTIVE_ICON_STAGE = intPreferencesKey("active_icon_stage")
        val VPS_BASE_URL = stringPreferencesKey("vps_base_url")
        val VPS_AUTH_TOKEN = stringPreferencesKey("vps_auth_token")
        val VPS_USERNAME = stringPreferencesKey("vps_username")
        val VPS_EMAIL = stringPreferencesKey("vps_email")
        val VPS_AUTH_PROVIDER = stringPreferencesKey("vps_auth_provider")
        val VPS_AVATAR_URL = stringPreferencesKey("vps_avatar_url")
        val ONBOARDING_DONE = booleanPreferencesKey("onboarding_done")
        val CLAIMED_PATH_CHESTS = stringSetPreferencesKey("claimed_path_chests")
    }

    val settingsFlow: Flow<AppSettingsSnapshot> = context.polandDataStore.data.map { prefs ->
        val theme = ThemeMode.entries.firstOrNull { it.name == prefs[Keys.THEME_MODE] } ?: ThemeMode.SYSTEM
        val stageNum = prefs[Keys.ACTIVE_ICON_STAGE] ?: 1
        val savedUrl = prefs[Keys.VPS_BASE_URL]?.trim().orEmpty()
        AppSettingsSnapshot(
            themeMode = theme,
            soundEnabled = prefs[Keys.SOUND_ENABLED] ?: true,
            lastActiveEpochDay = prefs[Keys.LAST_ACTIVE_DAY] ?: currentEpochDay(),
            activeIconStage = PandaIconStage.fromStageNumber(stageNum),
            vpsBaseUrl = savedUrl.ifBlank { defaultConfiguredApiBaseUrl() },
            vpsAuthToken = prefs[Keys.VPS_AUTH_TOKEN] ?: "",
            vpsUsername = prefs[Keys.VPS_USERNAME] ?: "",
            vpsEmail = prefs[Keys.VPS_EMAIL] ?: "",
            vpsAuthProvider = prefs[Keys.VPS_AUTH_PROVIDER] ?: "",
            vpsAvatarUrl = prefs[Keys.VPS_AVATAR_URL] ?: "",
            onboardingDone = prefs[Keys.ONBOARDING_DONE] ?: false,
            claimedPathChests = prefs[Keys.CLAIMED_PATH_CHESTS] ?: emptySet()
        )
    }

    suspend fun getSnapshot(): AppSettingsSnapshot = settingsFlow.first()

    suspend fun setThemeMode(mode: ThemeMode) {
        context.polandDataStore.edit { it[Keys.THEME_MODE] = mode.name }
    }

    suspend fun setSoundEnabled(enabled: Boolean) {
        context.polandDataStore.edit { it[Keys.SOUND_ENABLED] = enabled }
    }

    suspend fun recordActivityToday(stage: PandaIconStage = PandaIconStage.DAY_1_SLEEP) {
        context.polandDataStore.edit {
            it[Keys.LAST_ACTIVE_DAY] = currentEpochDay()
            it[Keys.ACTIVE_ICON_STAGE] = stage.stageNumber
        }
    }

    suspend fun setActiveIconStage(stage: PandaIconStage) {
        context.polandDataStore.edit {
            it[Keys.ACTIVE_ICON_STAGE] = stage.stageNumber
        }
    }

    suspend fun setVpsConnection(
        baseUrl: String,
        token: String,
        username: String,
        email: String = "",
        authProvider: String = "password",
        avatarUrl: String = ""
    ) {
        context.polandDataStore.edit {
            it[Keys.VPS_BASE_URL] = baseUrl.trim().trimEnd('/')
            it[Keys.VPS_AUTH_TOKEN] = token
            it[Keys.VPS_USERNAME] = username
            it[Keys.VPS_EMAIL] = email
            it[Keys.VPS_AUTH_PROVIDER] = authProvider
            it[Keys.VPS_AVATAR_URL] = avatarUrl
            it[Keys.ONBOARDING_DONE] = true
        }
    }

    suspend fun setVpsBaseUrlOnly(baseUrl: String) {
        context.polandDataStore.edit {
            it[Keys.VPS_BASE_URL] = baseUrl.trim().trimEnd('/')
        }
    }

    suspend fun clearVpsSession() {
        context.polandDataStore.edit {
            it[Keys.VPS_AUTH_TOKEN] = ""
            it[Keys.VPS_USERNAME] = ""
            it[Keys.VPS_EMAIL] = ""
            it[Keys.VPS_AUTH_PROVIDER] = ""
            it[Keys.VPS_AVATAR_URL] = ""
        }
    }

    suspend fun setOnboardingDone(done: Boolean) {
        context.polandDataStore.edit { it[Keys.ONBOARDING_DONE] = done }
    }

    suspend fun addClaimedPathChest(unitId: String) {
        context.polandDataStore.edit { prefs ->
            val current = prefs[Keys.CLAIMED_PATH_CHESTS] ?: emptySet()
            prefs[Keys.CLAIMED_PATH_CHESTS] = current + unitId
        }
    }
}
