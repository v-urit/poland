package com.example.ui.screens

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.PandaMood
import com.example.ui.components.TactileButton
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.PolandMainUiState

fun Context.findActivity(): Activity? {
    var current: Context = this
    while (current is ContextWrapper) {
        if (current is Activity) return current
        current = current.baseContext
    }
    return null
}

/**
 * Clean, brand-compliant Sign in with Google button with crisp vector 4-color Google "G" emblem
 * and tactile Duolingo-style depth.
 */
@Composable
fun GoogleSignInButton(
    text: String,
    busy: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    testTagName: String = "google_sign_in_button"
) {
    val extra = LocalPolandColors.current
    val borderColor = extra.cardBorder

    Box(
        modifier = modifier
            .fillMaxWidth()
            .height(58.dp)
            .testTag(testTagName)
            .clickable(enabled = !busy, onClick = onClick)
    ) {
        // Tactile bottom shadow lip
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(top = 4.dp)
                .clip(RoundedCornerShape(16.dp))
                .background(borderColor)
        )
        // Main crisp button surface
        Surface(
            modifier = Modifier
                .fillMaxSize()
                .padding(bottom = 4.dp),
            shape = RoundedCornerShape(16.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(2.dp, borderColor)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(horizontal = 16.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.Center
            ) {
                if (busy) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(22.dp),
                        strokeWidth = 2.5.dp,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Spacer(Modifier.width(12.dp))
                    Text(
                        text = "در حال اتصال به گوگل...",
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                } else {
                    GoogleGLogo(modifier = Modifier.size(22.dp))
                    Spacer(Modifier.width(12.dp))
                    Text(
                        text = text,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                }
            }
        }
    }
}

@Composable
fun GoogleGLogo(modifier: Modifier = Modifier) {
    Canvas(modifier = modifier) {
        val strokeWidth = size.minDimension * 0.21f
        val inset = strokeWidth / 2f
        val arcSize = Size(size.width - strokeWidth, size.height - strokeWidth)
        val topLeft = Offset(inset, inset)

        // Red top-left arc
        drawArc(
            color = Color(0xFFEA4335),
            startAngle = 215f,
            sweepAngle = 100f,
            useCenter = false,
            topLeft = topLeft,
            size = arcSize,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Butt)
        )
        // Yellow left arc
        drawArc(
            color = Color(0xFFFBBC05),
            startAngle = 145f,
            sweepAngle = 72f,
            useCenter = false,
            topLeft = topLeft,
            size = arcSize,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Butt)
        )
        // Green bottom arc
        drawArc(
            color = Color(0xFF34A853),
            startAngle = 42f,
            sweepAngle = 105f,
            useCenter = false,
            topLeft = topLeft,
            size = arcSize,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Butt)
        )
        // Blue right arc
        drawArc(
            color = Color(0xFF4285F4),
            startAngle = -10f,
            sweepAngle = 56f,
            useCenter = false,
            topLeft = topLeft,
            size = arcSize,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Butt)
        )
        // Blue horizontal crossbar
        drawLine(
            color = Color(0xFF4285F4),
            start = Offset(size.width * 0.50f, size.height * 0.50f),
            end = Offset(size.width * 0.94f, size.height * 0.50f),
            strokeWidth = strokeWidth,
            cap = StrokeCap.Butt
        )
    }
}

@Composable
fun PolandPrivacyPolicyDialog(onDismiss: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        icon = {
            Icon(
                Icons.Default.Shield,
                contentDescription = "حریم خصوصی",
                tint = MaterialTheme.colorScheme.primary
            )
        },
        title = {
            Text(
                text = "سیاست حریم خصوصی پولند",
                fontWeight = FontWeight.ExtraBold,
                textAlign = TextAlign.Center
            )
        },
        text = {
            Column(
                modifier = Modifier.verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text(
                    text = "اپلیکیشن پولند به حریم خصوصی شما احترام می‌گذارد و صرفاً حداقل اطلاعات لازم برای ذخیره پیشرفت یادگیری را نگهداری می‌کند:",
                    style = MaterialTheme.typography.bodyMedium
                )
                Text(
                    text = "• ورود با گوگل: نام نمایشی، ایمیل تأییدشده و شناسه یکتای حساب برای ذخیره و همگام‌سازی پیشرفت شما در حساب پولند استفاده می‌شود.",
                    style = MaterialTheme.typography.bodySmall
                )
                Text(
                    text = "• پیشرفت یادگیری: دروس تکمیل‌شده (A1 تا C2)، کارت‌های مرور اشتباهات، امتیاز تجربه (XP)، روزهای متوالی و لیست دوستان ذخیره می‌شود.",
                    style = MaterialTheme.typography.bodySmall
                )
                Text(
                    text = "• میکروفون: فقط هنگام تمرین مکالمه فعال می‌شود و هیچ فایل صوتی از شما ذخیره یا ارسال نمی‌گردد.",
                    style = MaterialTheme.typography.bodySmall
                )
                Text(
                    text = "• حذف دائمی حساب: هر زمان بخواهید می‌توانید از بخش «پروفایل ← حذف دائمی حساب کاربری» تمام اطلاعات خود را به‌صورت آنی و دائمی از سرور پاک کنید.",
                    style = MaterialTheme.typography.bodySmall,
                    fontWeight = FontWeight.Bold
                )
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) {
                Text("متوجه شدم", fontWeight = FontWeight.Bold)
            }
        }
    )
}

@Composable
fun AuthScreen(
    state: PolandMainUiState,
    onGoogleSignIn: (Activity) -> Unit,
    onPasswordAuth: (String, String, String, Boolean) -> Unit,
    onContinueAsGuest: () -> Unit
) {
    val context = LocalContext.current
    val extra = LocalPolandColors.current

    var showPasswordForm by remember { mutableStateOf(false) }
    var isRegisterMode by remember { mutableStateOf(true) }
    var usernameInput by remember { mutableStateOf("") }
    var passwordInput by remember { mutableStateOf("") }
    var showPrivacyDialog by remember { mutableStateOf(false) }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    listOf(
                        MaterialTheme.colorScheme.primary.copy(alpha = 0.14f),
                        MaterialTheme.colorScheme.background,
                        MaterialTheme.colorScheme.background
                    )
                )
            )
            .windowInsetsPadding(WindowInsets.safeDrawing),
        contentAlignment = Alignment.TopCenter
    ) {
        Column(
            modifier = Modifier
                .widthIn(max = 520.dp)
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 22.dp, vertical = 20.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Spacer(Modifier.height(10.dp))

            AnimatedPolandPanda(
                mood = PandaMood.EATING_BAMBOO,
                size = 168.dp
            )

            Spacer(Modifier.height(14.dp))

            Text(
                text = "به پولند خوش آمدی!",
                style = MaterialTheme.typography.headlineMedium,
                fontWeight = FontWeight.ExtraBold,
                color = MaterialTheme.colorScheme.onBackground,
                textAlign = TextAlign.Center
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = "یادگیری استاندارد ۷ زبان زنده دنیا (A1 تا C2) با تلفظ فارسی، گوینده اختصاصی هر زبان، لیگ هفتگی و ذخیره ابری پیشرفت",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center,
                lineHeight = 22.sp
            )

            Spacer(Modifier.height(26.dp))

            // Primary Hero CTA: Sign in with Google
            GoogleSignInButton(
                text = "ورود و ثبت‌نام سریع با گوگل",
                busy = state.vpsBusy,
                onClick = {
                    val activity = context.findActivity()
                    if (activity != null) {
                        onGoogleSignIn(activity)
                    }
                },
                testTagName = "onboarding_google_sign_in_button"
            )

            Spacer(Modifier.height(14.dp))

            // Optional Username/Password Toggle (for devices without Google Play Services)
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                HorizontalDivider(modifier = Modifier.weight(1f), color = extra.cardBorder)
                TextButton(
                    onClick = { showPasswordForm = !showPasswordForm },
                    modifier = Modifier.testTag("toggle_password_auth_button")
                ) {
                    Text(
                        text = if (showPasswordForm) "بستن ورود با نام کاربری" else "یا ورود با نام کاربری و رمز عبور",
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        fontWeight = FontWeight.Bold
                    )
                }
                HorizontalDivider(modifier = Modifier.weight(1f), color = extra.cardBorder)
            }

            AnimatedVisibility(visible = showPasswordForm) {
                Surface(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 6.dp),
                    shape = RoundedCornerShape(18.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.5.dp, extra.cardBorder)
                ) {
                    Column(
                        modifier = Modifier.padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        OutlinedTextField(
                            value = usernameInput,
                            onValueChange = { usernameInput = it },
                            label = { Text("نام کاربری (حداقل ۳ حرف)") },
                            leadingIcon = { Icon(Icons.Default.Person, contentDescription = null) },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                        OutlinedTextField(
                            value = passwordInput,
                            onValueChange = { passwordInput = it },
                            label = { Text("رمز عبور (حداقل ۶ کاراکتر)") },
                            leadingIcon = { Icon(Icons.Default.Lock, contentDescription = null) },
                            visualTransformation = PasswordVisualTransformation(),
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            TextButton(onClick = { isRegisterMode = !isRegisterMode }) {
                                Text(if (isRegisterMode) "قبلاً حساب ساختی؟ ورود" else "حساب نداری؟ ثبت‌نام")
                            }
                        }
                        TactileButton(
                            text = if (isRegisterMode) "ثبت‌نام در پولند" else "ورود به حساب",
                            onClick = {
                                onPasswordAuth(
                                    usernameInput,
                                    passwordInput,
                                    state.profile.displayName,
                                    isRegisterMode
                                )
                            },
                            enabled = !state.vpsBusy &&
                                usernameInput.trim().length >= 3 && passwordInput.length >= 6,
                            modifier = Modifier.fillMaxWidth(),
                            testTagName = "onboarding_password_submit_button"
                        )
                    }
                }
            }

            Spacer(Modifier.height(18.dp))

            // Guest option so learners can start immediately & link Google anytime without losing progress
            TextButton(
                onClick = onContinueAsGuest,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(48.dp)
                    .testTag("continue_as_guest_button")
            ) {
                Text(
                    text = "شروع سریع به‌صورت مهمان (بعداً با گوگل همگام‌سازی کن)",
                    style = MaterialTheme.typography.labelLarge,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.secondary
                )
            }

            Spacer(Modifier.height(8.dp))

            TextButton(
                onClick = { showPrivacyDialog = true },
                modifier = Modifier.testTag("onboarding_privacy_button")
            ) {
                Text(
                    text = "سیاست حریم خصوصی و امنیت داده‌ها",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }

    if (showPrivacyDialog) {
        PolandPrivacyPolicyDialog(onDismiss = { showPrivacyDialog = false })
    }
}
