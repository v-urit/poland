package com.example.ui.screens

import android.app.Activity
import androidx.compose.animation.AnimatedVisibility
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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CloudDone
import androidx.compose.material.icons.filled.DeleteForever
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material.icons.filled.VerifiedUser
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.BuildConfig
import com.example.data.model.LeagueTier
import com.example.data.model.ThemeMode
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.DuolingoProgressBar
import com.example.ui.components.LeagueTrophyBadge
import com.example.ui.components.PandaMood
import com.example.ui.components.TactileButton
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.PolandMainUiState

@Composable
fun ProfileScreen(
    state: PolandMainUiState,
    onUpdateDisplayName: (String) -> Unit,
    onSelectTheme: (ThemeMode) -> Unit,
    onToggleSound: (Boolean) -> Unit,
    onGoogleSignIn: (Activity) -> Unit,
    onPasswordAuth: (String, String, String, Boolean) -> Unit,
    onSyncNow: () -> Unit,
    onSignOut: () -> Unit,
    onDeleteAccount: () -> Unit
) {
    val context = LocalContext.current
    val extra = LocalPolandColors.current
    var showEditName by remember { mutableStateOf(false) }
    var showDeleteAccountDialog by remember { mutableStateOf(false) }
    var showPrivacyDialog by remember { mutableStateOf(false) }
    var nameDraft by remember(state.profile.displayName) { mutableStateOf(state.profile.displayName) }

    val avatarMoods = remember {
        listOf(
            PandaMood.COOL_SUNGLASSES,
            PandaMood.CHILL_GAMING,
            PandaMood.EATING_BAMBOO,
            PandaMood.KUNG_FU,
            PandaMood.PEEKING_CURIOUS
        )
    }
    var avatarIndex by rememberSaveable { mutableIntStateOf(0) }

    var showPasswordLogin by remember { mutableStateOf(false) }
    var usernameInput by remember { mutableStateOf(state.settings.vpsUsername) }
    var passwordInput by remember { mutableStateOf("") }
    var isRegisterMode by remember { mutableStateOf(true) }

    val goldenLessonsCount = state.lessonProgress.values.count { it.isGolden }
    val timedWinsCount = state.timedChallenges.values.count { it.completed }
    val tier = LeagueTier.fromWeeklyXp(state.profile.weeklyXp)

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background),
        contentPadding = PaddingValues(bottom = 112.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        // 1. Top Avatar Banner & Identity
        item {
            Column(modifier = Modifier.fillMaxWidth()) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(190.dp)
                        .background(MaterialTheme.colorScheme.secondaryContainer),
                    contentAlignment = Alignment.Center
                ) {
                    AnimatedPolandPanda(
                        mood = avatarMoods[avatarIndex % avatarMoods.size],
                        size = 166.dp
                    )
                    Surface(
                        shape = RoundedCornerShape(14.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(2.dp, extra.cardBorder),
                        modifier = Modifier
                            .align(Alignment.BottomEnd)
                            .padding(12.dp)
                            .testTag("switch_profile_avatar_button")
                            .clickable { avatarIndex = (avatarIndex + 1) % avatarMoods.size }
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                Icons.Default.SwapHoriz,
                                contentDescription = "تغییر ژست پاندا",
                                tint = MaterialTheme.colorScheme.secondary,
                                modifier = Modifier.size(18.dp)
                            )
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = "تغییر ژست",
                                style = MaterialTheme.typography.labelMedium,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.secondary
                            )
                        }
                    }
                }

                Column(modifier = Modifier.padding(horizontal = 16.dp, vertical = 14.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            text = state.profile.displayName,
                            style = MaterialTheme.typography.headlineSmall,
                            fontWeight = FontWeight.ExtraBold
                        )
                        IconButton(
                            onClick = { showEditName = true },
                            modifier = Modifier.size(34.dp)
                        ) {
                            Icon(
                                Icons.Default.Edit,
                                contentDescription = "ویرایش نام",
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(18.dp)
                            )
                        }
                    }
                    Text(
                        text = "کد دوستی: ${state.profile.friendCode}  •  ${state.friendsLeaderboard.size} دوست فعال  •  ${state.activeCourse.flagEmoji} ${state.activeCourse.nameFa}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }

        // 2. Learning Stats 2x2 Grid
        item {
            Column(modifier = Modifier.padding(horizontal = 16.dp)) {
                Text(
                    text = "آمار یادگیری",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold
                )
                Spacer(Modifier.height(10.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    ProfileStatTile("🔥", "${state.profile.streakDays} روز", "روزهای متوالی", extra.streakFlame, Modifier.weight(1f))
                    ProfileStatTile("⚡", "${state.profile.totalXp}", "امتیاز تجربه کل", extra.goldShadow, Modifier.weight(1f))
                }
                Spacer(Modifier.height(10.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Surface(
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(18.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(2.dp, extra.cardBorder)
                    ) {
                        Row(
                            modifier = Modifier.padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            LeagueTrophyBadge(tier = tier, size = 34.dp, isCurrent = true)
                            Spacer(Modifier.width(10.dp))
                            Column {
                                Text(
                                    text = tier.titleFa,
                                    style = MaterialTheme.typography.titleMedium,
                                    color = Color(tier.accentHex),
                                    fontWeight = FontWeight.ExtraBold
                                )
                                Text(
                                    text = "لیگ ${tier.order} از ۱۰",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }
                    }
                    ProfileStatTile("🌟", "$goldenLessonsCount درس", "تسلط کامل", extra.gold, Modifier.weight(1f))
                }
            }
        }

        // 3. 7-Day Streak Strip
        item {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                shape = RoundedCornerShape(20.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(2.dp, extra.cardBorder)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Text(
                        "زنجیره فعالیت هفته اخیر 🔥",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.ExtraBold
                    )
                    Spacer(Modifier.height(12.dp))
                    val days = listOf("ش", "ی", "د", "س", "چ", "پ", "ج")
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        days.forEachIndexed { idx, label ->
                            val active = idx < state.profile.streakDays.coerceAtMost(7)
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Box(
                                    modifier = Modifier
                                        .size(36.dp)
                                        .clip(CircleShape)
                                        .background(
                                            if (active) extra.streakFlame else MaterialTheme.colorScheme.surfaceVariant
                                        ),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = if (active) "🔥" else "•",
                                        fontSize = 14.sp,
                                        color = if (active) Color.White else MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                                Spacer(Modifier.height(4.dp))
                                Text(label, style = MaterialTheme.typography.labelSmall, fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }
            }
        }

        // 4. Achievements (دستاوردها)
        item {
            Column(modifier = Modifier.padding(horizontal = 16.dp)) {
                Text(
                    text = "دستاوردها 🏅",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold
                )
                Spacer(Modifier.height(10.dp))
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(20.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(2.dp, extra.cardBorder)
                ) {
                    Column(
                        modifier = Modifier.padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(14.dp)
                    ) {
                        AchievementProgressRow(
                            emoji = "🔥",
                            title = "شعله شکست‌ناپذیر",
                            subtitle = "به ۷ روز زنجیره متوالی برس",
                            current = state.profile.streakDays.coerceAtMost(7),
                            target = 7,
                            barColor = extra.streakFlame
                        )
                        AchievementProgressRow(
                            emoji = "🏆",
                            title = "استاد تسلط",
                            subtitle = "۵ درس را به تسلط کامل ۴/۴ برسان",
                            current = goldenLessonsCount.coerceAtMost(5),
                            target = 5,
                            barColor = extra.gold
                        )
                        AchievementProgressRow(
                            emoji = "⏱️",
                            title = "قهرمان سرعت",
                            subtitle = "۳ چالش تایمی پایان یونیت را ببر",
                            current = timedWinsCount.coerceAtMost(3),
                            target = 3,
                            barColor = extra.timedBoss
                        )
                    }
                }
            }
        }

        // 5. Theme & Sound Preferences
        item {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                shape = RoundedCornerShape(20.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(2.dp, extra.cardBorder)
            ) {
                Column(modifier = Modifier.padding(16.dp)) {
                    Text(
                        "🎨 ظاهر برنامه",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.ExtraBold
                    )
                    Spacer(Modifier.height(10.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        ThemeMode.entries.forEach { mode ->
                            val selected = mode == state.settings.themeMode
                            Surface(
                                modifier = Modifier
                                    .weight(1f)
                                    .testTag("theme_${mode.name}")
                                    .clickable { onSelectTheme(mode) },
                                shape = RoundedCornerShape(14.dp),
                                color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant,
                                border = BorderStroke(2.dp, if (selected) extra.primaryShadow else extra.cardBorder)
                            ) {
                                Text(
                                    text = mode.labelFa,
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.Bold,
                                    color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface,
                                    textAlign = TextAlign.Center,
                                    modifier = Modifier.padding(vertical = 10.dp, horizontal = 4.dp)
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(14.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(
                            "🔊 افکت‌های صوتی درس‌ها",
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.Bold
                        )
                        Switch(
                            checked = state.settings.soundEnabled,
                            onCheckedChange = onToggleSound,
                            modifier = Modifier.testTag("sound_toggle_switch")
                        )
                    }
                }
            }
        }

        // 6. Account & Cloud Sync Card
        item {
            val isSignedIn = state.settings.isSignedIn
            val isGoogle = state.settings.isGoogleAccount
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                shape = RoundedCornerShape(22.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(2.dp, if (isSignedIn) MaterialTheme.colorScheme.primary else extra.cardBorder)
            ) {
                Column(modifier = Modifier.padding(16.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = when {
                                isGoogle -> Icons.Default.VerifiedUser
                                isSignedIn -> Icons.Default.CloudDone
                                else -> Icons.Default.Person
                            },
                            contentDescription = "حساب کاربری",
                            tint = if (isSignedIn) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.secondary
                        )
                        Spacer(Modifier.width(8.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = if (isSignedIn) "حساب کاربری پولند" else "ورود و ذخیره ابری پیشرفت",
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.ExtraBold
                            )
                            Text(
                                text = when {
                                    isGoogle && state.settings.vpsEmail.isNotBlank() ->
                                        "حساب گوگل تأییدشده: ${state.settings.vpsEmail}"
                                    isSignedIn ->
                                        "نام کاربری: @${state.settings.vpsUsername} • همگام‌سازی ابری فعال است"
                                    else ->
                                        "با ورود به حساب، پیشرفت تمام ۷ زبان، کارت‌های مرور، استریک و دوستانت همیشه محفوظ می‌ماند"
                                },
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }

                    Spacer(Modifier.height(14.dp))

                    if (isSignedIn) {
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            TactileButton(
                                text = "همگام‌سازی الان",
                                onClick = onSyncNow,
                                enabled = !state.vpsBusy,
                                modifier = Modifier.weight(1f),
                                testTagName = "vps_sync_now_button"
                            )
                            TextButton(
                                onClick = onSignOut,
                                modifier = Modifier
                                    .align(Alignment.CenterVertically)
                                    .testTag("sign_out_button")
                            ) {
                                Text("خروج", color = extra.heart, fontWeight = FontWeight.Bold)
                            }
                        }

                        Spacer(Modifier.height(8.dp))
                        TextButton(
                            onClick = { showDeleteAccountDialog = true },
                            modifier = Modifier
                                .align(Alignment.CenterHorizontally)
                                .testTag("delete_account_button")
                        ) {
                            Icon(
                                Icons.Default.DeleteForever,
                                contentDescription = "حذف دائمی حساب",
                                tint = extra.heart,
                                modifier = Modifier.size(18.dp)
                            )
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = "حذف دائمی حساب کاربری و داده‌ها",
                                color = extra.heart,
                                style = MaterialTheme.typography.labelMedium,
                                fontWeight = FontWeight.Bold
                            )
                        }
                    } else {
                        GoogleSignInButton(
                            text = "ورود / ثبت‌نام با حساب گوگل",
                            busy = state.vpsBusy,
                            onClick = {
                                val activity = context.findActivity()
                                if (activity != null) {
                                    onGoogleSignIn(activity)
                                }
                            },
                            testTagName = "profile_google_sign_in_button"
                        )

                        Spacer(Modifier.height(10.dp))

                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { showPasswordLogin = !showPasswordLogin }
                                .padding(vertical = 6.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text(
                                text = "ورود یا ثبت‌نام با نام کاربری و رمز عبور",
                                style = MaterialTheme.typography.labelMedium,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.secondary
                            )
                            Icon(
                                imageVector = if (showPasswordLogin) Icons.Default.ExpandLess else Icons.Default.ExpandMore,
                                contentDescription = "ورود با نام کاربری",
                                tint = MaterialTheme.colorScheme.secondary
                            )
                        }

                        AnimatedVisibility(visible = showPasswordLogin) {
                            Column {
                                Spacer(Modifier.height(8.dp))
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    OutlinedTextField(
                                        value = usernameInput,
                                        onValueChange = { usernameInput = it },
                                        label = { Text("نام کاربری") },
                                        singleLine = true,
                                        modifier = Modifier.weight(1f)
                                    )
                                    OutlinedTextField(
                                        value = passwordInput,
                                        onValueChange = { passwordInput = it },
                                        label = { Text("رمز عبور") },
                                        visualTransformation = PasswordVisualTransformation(),
                                        singleLine = true,
                                        modifier = Modifier.weight(1f)
                                    )
                                }
                                Spacer(Modifier.height(6.dp))
                                TextButton(onClick = { isRegisterMode = !isRegisterMode }) {
                                    Text(if (isRegisterMode) "حساب داری؟ ورود" else "حساب نداری؟ ثبت‌نام")
                                }
                                Spacer(Modifier.height(6.dp))
                                if (state.vpsBusy) {
                                    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                                        CircularProgressIndicator(modifier = Modifier.size(28.dp))
                                    }
                                } else {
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
                                        enabled = usernameInput.trim().length >= 3 && passwordInput.length >= 6,
                                        modifier = Modifier.fillMaxWidth(),
                                        testTagName = "vps_auth_submit_button"
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        // 7. Privacy Policy & Release Version Card
        item {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                shape = RoundedCornerShape(18.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.5.dp, extra.cardBorder)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable { showPrivacyDialog = true }
                        .padding(horizontal = 16.dp, vertical = 14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            Icons.Default.Shield,
                            contentDescription = "حریم خصوصی",
                            tint = MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(20.dp)
                        )
                        Spacer(Modifier.width(10.dp))
                        Text(
                            text = "سیاست حریم خصوصی و حقوق کاربر",
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.Bold
                        )
                    }
                    Text(
                        text = "نسخه ${BuildConfig.VERSION_NAME}",
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }

    if (showEditName) {
        AlertDialog(
            onDismissRequest = { showEditName = false },
            title = { Text("تغییر نام نمایشی", fontWeight = FontWeight.ExtraBold) },
            text = {
                OutlinedTextField(
                    value = nameDraft,
                    onValueChange = { nameDraft = it },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
            },
            confirmButton = {
                TextButton(onClick = {
                    onUpdateDisplayName(nameDraft)
                    showEditName = false
                }) { Text("ذخیره") }
            },
            dismissButton = {
                TextButton(onClick = { showEditName = false }) { Text("انصراف") }
            }
        )
    }

    if (showDeleteAccountDialog) {
        AlertDialog(
            onDismissRequest = { showDeleteAccountDialog = false },
            icon = {
                Icon(
                    Icons.Default.DeleteForever,
                    contentDescription = "هشدار حذف حساب",
                    tint = extra.heart
                )
            },
            title = {
                Text(
                    text = "حذف دائمی حساب کاربری؟",
                    fontWeight = FontWeight.ExtraBold,
                    color = extra.heart
                )
            },
            text = {
                Text(
                    text = "با تأیید این گزینه، حساب کاربری شما، ایمیل، پیشرفت دروس، کارت‌های مرور، امتیازها و لیست دوستانتان برای همیشه از سرور پولند و این دستگاه حذف می‌شوند و قابل بازگردانی نیستند.",
                    style = MaterialTheme.typography.bodyMedium
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        showDeleteAccountDialog = false
                        onDeleteAccount()
                    },
                    modifier = Modifier.testTag("confirm_delete_account_button")
                ) {
                    Text("بله، حساب را حذف کن", color = extra.heart, fontWeight = FontWeight.ExtraBold)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteAccountDialog = false }) {
                    Text("انصراف", fontWeight = FontWeight.Bold)
                }
            }
        )
    }

    if (showPrivacyDialog) {
        PolandPrivacyPolicyDialog(onDismiss = { showPrivacyDialog = false })
    }
}

@Composable
private fun ProfileStatTile(
    emoji: String,
    value: String,
    label: String,
    accent: Color,
    modifier: Modifier = Modifier
) {
    val extra = LocalPolandColors.current
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(18.dp),
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(2.dp, extra.cardBorder)
    ) {
        Row(
            modifier = Modifier.padding(14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(text = emoji, fontSize = 24.sp)
            Spacer(Modifier.width(10.dp))
            Column {
                Text(
                    text = value,
                    style = MaterialTheme.typography.titleMedium,
                    color = accent,
                    fontWeight = FontWeight.ExtraBold
                )
                Text(
                    text = label,
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

@Composable
private fun AchievementProgressRow(
    emoji: String,
    title: String,
    subtitle: String,
    current: Int,
    target: Int,
    barColor: Color
) {
    val extra = LocalPolandColors.current
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Surface(
            shape = RoundedCornerShape(14.dp),
            color = barColor.copy(alpha = 0.16f),
            border = BorderStroke(2.dp, barColor),
            modifier = Modifier.size(50.dp)
        ) {
            Box(contentAlignment = Alignment.Center) {
                Text(emoji, fontSize = 24.sp)
            }
        }
        Spacer(Modifier.width(12.dp))
        Column(modifier = Modifier.weight(1f)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(title, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.ExtraBold)
                Text(
                    "$current/$target",
                    style = MaterialTheme.typography.labelMedium,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            Text(
                subtitle,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Spacer(Modifier.height(6.dp))
            DuolingoProgressBar(
                progress = (current.toFloat() / target.coerceAtLeast(1)).coerceIn(0f, 1f),
                color = barColor,
                trackColor = extra.cardBorder,
                height = 12.dp,
                modifier = Modifier.fillMaxWidth()
            )
        }
    }
}
