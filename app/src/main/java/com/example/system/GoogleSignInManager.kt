package com.example.system

import android.app.Activity
import android.content.Context
import android.content.MutableContextWrapper
import android.util.Base64
import android.util.Log
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.credentials.exceptions.NoCredentialException
import com.example.BuildConfig
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import java.security.MessageDigest
import java.security.SecureRandom

sealed interface GoogleSignInResult {
    data class Success(
        val idToken: String,
        val rawNonce: String,
        val email: String,
        val displayName: String,
        val avatarUrl: String
    ) : GoogleSignInResult

    data object Cancelled : GoogleSignInResult
    data class Error(val messageFa: String) : GoogleSignInResult
}

/**
 * Production Sign in with Google helper using Jetpack Credential Manager.
 *
 * Security design:
 * - Generates a 32-byte cryptographically random nonce per attempt.
 * - Sends SHA-256(nonce) to Google so the returned signed ID Token binds to this session.
 * - Sends both [idToken] and [rawNonce] to our Go VPS backend for RS256 + nonce verification.
 * - Uses [MutableContextWrapper] around the foreground Activity per official Android guidance.
 */
object GoogleSignInManager {

    private const val TAG = "GoogleSignInManager"

    fun configuredWebClientId(): String {
        val raw = try {
            BuildConfig.GOOGLE_WEB_CLIENT_ID.trim()
        } catch (_: Exception) {
            ""
        }
        return if (raw.isBlank() || raw.startsWith("YOUR_GOOGLE_WEB_CLIENT_ID")) "" else raw
    }

    fun isConfigured(): Boolean = configuredWebClientId().isNotBlank()

    suspend fun signIn(activity: Activity): GoogleSignInResult {
        val webClientId = configuredWebClientId()
        if (webClientId.isBlank()) {
            return GoogleSignInResult.Error(
                "شناسه Google Web Client ID تنظیم نشده است. لطفاً مقدار GOOGLE_WEB_CLIENT_ID را در بخش Secrets تنظیم کنید."
            )
        }

        val credentialManager = CredentialManager.create(activity)
        val rawNonce = generateSecureRandomNonce()
        val hashedNonce = sha256Hex(rawNonce)
        val activityWrapper = MutableContextWrapper(activity)

        // Primary flow: explicit Sign in with Google button flow (works even on first sign-up)
        val buttonOption = GetSignInWithGoogleOption.Builder(serverClientId = webClientId)
            .setNonce(hashedNonce)
            .build()
        val buttonRequest = GetCredentialRequest.Builder()
            .addCredentialOption(buttonOption)
            .build()

        return try {
            val response = credentialManager.getCredential(
                context = activityWrapper,
                request = buttonRequest
            )
            parseGoogleCredential(response, rawNonce)
        } catch (_: GetCredentialCancellationException) {
            GoogleSignInResult.Cancelled
        } catch (_: NoCredentialException) {
            // Fallback: standard GetGoogleIdOption with filter disabled for all device Google accounts
            tryFallbackGoogleIdOption(credentialManager, activityWrapper, webClientId, rawNonce, hashedNonce)
        } catch (e: GetCredentialException) {
            Log.w(TAG, "CredentialManager sign-in error: ${e.type} - ${e.message}")
            GoogleSignInResult.Error(mapCredentialErrorToPersian(e))
        } catch (e: Exception) {
            Log.w(TAG, "Unexpected Google Sign-In error: ${e.message}")
            GoogleSignInResult.Error("ورود با گوگل ناموفق بود. اتصال اینترنت و حساب گوگل دستگاه را بررسی کنید.")
        }
    }

    private suspend fun tryFallbackGoogleIdOption(
        credentialManager: CredentialManager,
        activityWrapper: MutableContextWrapper,
        webClientId: String,
        rawNonce: String,
        hashedNonce: String
    ): GoogleSignInResult {
        return try {
            val idOption = GetGoogleIdOption.Builder()
                .setFilterByAuthorizedAccounts(false)
                .setAutoSelectEnabled(false)
                .setServerClientId(webClientId)
                .setNonce(hashedNonce)
                .build()
            val request = GetCredentialRequest.Builder()
                .addCredentialOption(idOption)
                .build()
            val response = credentialManager.getCredential(
                context = activityWrapper,
                request = request
            )
            parseGoogleCredential(response, rawNonce)
        } catch (_: GetCredentialCancellationException) {
            GoogleSignInResult.Cancelled
        } catch (_: NoCredentialException) {
            GoogleSignInResult.Error("هیچ حساب گوگلی روی این دستگاه یافت نشد. ابتدا در تنظیمات گوشی وارد حساب Google شوید.")
        } catch (e: GetCredentialException) {
            Log.w(TAG, "Fallback Google ID option error: ${e.type} - ${e.message}")
            GoogleSignInResult.Error(mapCredentialErrorToPersian(e))
        } catch (e: Exception) {
            Log.w(TAG, "Fallback unexpected error: ${e.message}")
            GoogleSignInResult.Error("خطا در ارتباط با سرویس ورود گوگل.")
        }
    }

    private fun parseGoogleCredential(
        response: GetCredentialResponse,
        rawNonce: String
    ): GoogleSignInResult {
        val credential = response.credential
        if (credential is CustomCredential &&
            credential.type == GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
        ) {
            return try {
                val googleCred = GoogleIdTokenCredential.createFrom(credential.data)
                GoogleSignInResult.Success(
                    idToken = googleCred.idToken,
                    rawNonce = rawNonce,
                    email = googleCred.id,
                    displayName = googleCred.displayName.orEmpty(),
                    avatarUrl = googleCred.profilePictureUri?.toString().orEmpty()
                )
            } catch (e: GoogleIdTokenParsingException) {
                Log.w(TAG, "Invalid Google ID token response", e)
                GoogleSignInResult.Error("پاسخ دریافتی از گوگل نامعتبر بود. لطفاً دوباره تلاش کنید.")
            }
        }
        return GoogleSignInResult.Error("نوع اعتبارنامه دریافتی پشتیبانی نمی‌شود.")
    }

    suspend fun clearSession(context: Context) {
        try {
            val credentialManager = CredentialManager.create(context)
            credentialManager.clearCredentialState(ClearCredentialStateRequest())
        } catch (e: Exception) {
            Log.d(TAG, "clearCredentialState skipped: ${e.message}")
        }
    }

    private fun generateSecureRandomNonce(byteLength: Int = 32): String {
        val bytes = ByteArray(byteLength)
        SecureRandom().nextBytes(bytes)
        return Base64.encodeToString(bytes, Base64.NO_WRAP or Base64.URL_SAFE or Base64.NO_PADDING)
    }

    internal fun sha256Hex(input: String): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(input.toByteArray(Charsets.UTF_8))
        return digest.joinToString("") { "%02x".format(it) }
    }

    private fun mapCredentialErrorToPersian(e: GetCredentialException): String {
        val msg = e.message.orEmpty()
        return when {
            msg.contains("28436") || msg.contains("16:") || msg.contains("developer", ignoreCase = true) ->
                "تنظیمات OAuth (SHA-1 یا Web Client ID) در Google Cloud Console هنوز کامل نیست."
            msg.contains("network", ignoreCase = true) || msg.contains("7:") ->
                "اتصال اینترنت برقرار نیست؛ لطفاً شبکه خود را بررسی کنید."
            else ->
                "ورود با حساب گوگل انجام نشد. لطفاً دوباره تلاش کنید."
        }
    }
}
