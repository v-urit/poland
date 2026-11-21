package com.example.ui.screens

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
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.LocalFireDepartment
import androidx.compose.material.icons.filled.NotificationsActive
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.curriculum.CurriculumRepository
import com.example.data.local.SocialMemberEntity
import com.example.data.model.LeagueTier
import com.example.ui.components.DuolingoProgressBar
import com.example.ui.components.LeagueTrophyBadge
import com.example.ui.components.RankCupBadge
import com.example.ui.components.TactileButton
import com.example.ui.theme.LatinFontFamily
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.PolandMainUiState

@Composable
fun LeaguesSocialScreen(
    state: PolandMainUiState,
    onAddFriend: (String) -> Unit,
    onNudgeFriend: (SocialMemberEntity) -> Unit
) {
    val extra = LocalPolandColors.current
    var selectedTab by remember { mutableIntStateOf(0) }
    var showAddFriendDialog by remember { mutableStateOf(false) }
    var friendQuery by remember { mutableStateOf("") }

    val currentTier = LeagueTier.fromWeeklyXp(state.profile.weeklyXp)
    var inspectedTier by remember(currentTier) { mutableStateOf(currentTier) }
    val trophyListState = rememberLazyListState()

    LaunchedEffect(currentTier) {
        trophyListState.animateScrollToItem((currentTier.ordinal - 1).coerceAtLeast(0))
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        // Duolingo-authentic flat League Header + Tabs
        Column(modifier = Modifier.fillMaxWidth()) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    LeagueTrophyBadge(
                        tier = currentTier,
                        size = 48.dp,
                        isCurrent = true
                    )
                    Spacer(Modifier.width(10.dp))
                    Column {
                        Text(
                            text = "${currentTier.titleFa} (${currentTier.order} از ۱۰)",
                            style = MaterialTheme.typography.titleLarge,
                            fontWeight = FontWeight.ExtraBold,
                            color = MaterialTheme.colorScheme.onBackground
                        )
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                Icons.Default.Schedule,
                                contentDescription = null,
                                tint = extra.streakFlame,
                                modifier = Modifier.size(14.dp)
                            )
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = "۴ روز و ۱۲ ساعت تا صعود هفته بعد",
                                style = MaterialTheme.typography.labelSmall,
                                fontWeight = FontWeight.Bold,
                                color = extra.streakFlame
                            )
                        }
                    }
                }
                Surface(
                    shape = RoundedCornerShape(14.dp),
                    color = MaterialTheme.colorScheme.secondaryContainer,
                    border = BorderStroke(2.dp, MaterialTheme.colorScheme.secondary),
                    modifier = Modifier
                        .testTag("open_add_friend_button")
                        .clickable { showAddFriendDialog = true }
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            Icons.Default.PersonAdd,
                            contentDescription = "افزودن دوست",
                            tint = MaterialTheme.colorScheme.secondary,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(Modifier.width(5.dp))
                        Text(
                            text = "دوست +",
                            style = MaterialTheme.typography.labelLarge,
                            fontWeight = FontWeight.ExtraBold,
                            color = MaterialTheme.colorScheme.secondary
                        )
                    }
                }
            }

            TabRow(
                selectedTabIndex = selectedTab,
                containerColor = MaterialTheme.colorScheme.background
            ) {
                Tab(
                    selected = selectedTab == 0,
                    onClick = { selectedTab = 0 },
                    modifier = Modifier.testTag("tab_weekly_league"),
                    text = { Text("۱۰ لیگ هفتگی", fontWeight = FontWeight.ExtraBold) }
                )
                Tab(
                    selected = selectedTab == 1,
                    onClick = { selectedTab = 1 },
                    modifier = Modifier.testTag("tab_friends_board"),
                    text = { Text("دوستان (${state.friendsLeaderboard.size})", fontWeight = FontWeight.ExtraBold) }
                )
            }
            HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
        }

        if (selectedTab == 0) {
            LazyColumn(
                modifier = Modifier.fillMaxSize(),
                contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 110.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                // Full 10-League Custom Trophy Ladder (Bronze -> Silver -> Gold -> Sapphire -> Ruby -> Emerald -> Amethyst -> Pearl -> Obsidian -> Diamond!)
                item {
                    LazyRow(
                        state = trophyListState,
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                        contentPadding = PaddingValues(vertical = 4.dp)
                    ) {
                        items(LeagueTier.entries, key = { it.name }) { tier ->
                            val isCurrent = tier == currentTier
                            val isSelected = tier == inspectedTier
                            val isLocked = tier.ordinal > currentTier.ordinal
                            val tierColor = Color(tier.accentHex)

                            Surface(
                                shape = RoundedCornerShape(18.dp),
                                color = when {
                                    isSelected -> tierColor.copy(alpha = 0.16f)
                                    isCurrent -> tierColor.copy(alpha = 0.08f)
                                    else -> MaterialTheme.colorScheme.surface
                                },
                                border = BorderStroke(
                                    2.dp,
                                    when {
                                        isSelected -> tierColor
                                        isCurrent -> tierColor.copy(alpha = 0.6f)
                                        else -> extra.cardBorder
                                    }
                                ),
                                modifier = Modifier
                                    .width(92.dp)
                                    .testTag("league_trophy_${tier.name}")
                                    .clickable { inspectedTier = tier }
                            ) {
                                Column(
                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 10.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally
                                ) {
                                    LeagueTrophyBadge(
                                        tier = tier,
                                        size = 54.dp,
                                        isLocked = isLocked,
                                        isCurrent = isCurrent
                                    )
                                    Spacer(Modifier.height(4.dp))
                                    Text(
                                        text = tier.titleFa.removePrefix("لیگ "),
                                        style = MaterialTheme.typography.labelMedium,
                                        fontWeight = if (isCurrent || isSelected) FontWeight.ExtraBold else FontWeight.SemiBold,
                                        color = if (isLocked) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.onBackground,
                                        maxLines = 1
                                    )
                                    Text(
                                        text = when {
                                            isCurrent -> "فعلی"
                                            isLocked -> "${tier.minWeeklyXp} XP"
                                            else -> "باز شد ✓"
                                        },
                                        style = MaterialTheme.typography.labelSmall,
                                        fontWeight = FontWeight.Bold,
                                        color = if (isCurrent) tierColor else MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                            }
                        }
                    }
                }

                // League Continuation & Promotion Progress Card (always guides user to the next league or Diamond Tournament!)
                item {
                    val nextTier = currentTier.nextTier()
                    val cardAccent = Color(inspectedTier.accentHex)
                    val isInspectedLocked = inspectedTier.ordinal > currentTier.ordinal

                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(20.dp),
                        color = MaterialTheme.colorScheme.surface,
                        border = BorderStroke(2.dp, cardAccent.copy(alpha = 0.7f))
                    ) {
                        Column(modifier = Modifier.padding(14.dp)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                LeagueTrophyBadge(
                                    tier = inspectedTier,
                                    size = 66.dp,
                                    isLocked = isInspectedLocked,
                                    isCurrent = inspectedTier == currentTier
                                )
                                Spacer(Modifier.width(12.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = "${inspectedTier.titleFa} • سطح ${inspectedTier.order} از ۱۰",
                                        style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.ExtraBold,
                                        color = MaterialTheme.colorScheme.onBackground
                                    )
                                    Spacer(Modifier.height(2.dp))
                                    Text(
                                        text = when {
                                            inspectedTier == LeagueTier.DIAMOND && currentTier == LeagueTier.DIAMOND ->
                                                "تورنمنت هفتگی الماس فعال است! هر هفته برای حفظ جام و کسب نشان قهرمانی رقابت ادامه دارد."
                                            isInspectedLocked ->
                                                "با رسیدن به ${inspectedTier.minWeeklyXp} XP هفتگی (یا قرار گرفتن در ۳ نفر برتر هفته) به ${inspectedTier.titleFa} صعود می‌کنی!"
                                            nextTier != null ->
                                                "تنها ${(nextTier.minWeeklyXp - state.profile.weeklyXp).coerceAtLeast(0)} XP تا صعود مستقیم به ${nextTier.titleFa} (و ادامه مسیر تا لیگ الماس)!"
                                            else ->
                                                "لیگ‌های پولند در ۱۰ سطح کامل و تورنمنت‌های هفتگی ادامه دارند."
                                        },
                                        style = MaterialTheme.typography.bodySmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                            }

                            if (nextTier != null) {
                                Spacer(Modifier.height(12.dp))
                                val span = (nextTier.minWeeklyXp - currentTier.minWeeklyXp).coerceAtLeast(1)
                                val frac = ((state.profile.weeklyXp - currentTier.minWeeklyXp).toFloat() / span.toFloat()).coerceIn(0f, 1f)
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    DuolingoProgressBar(
                                        progress = frac,
                                        color = Color(nextTier.accentHex),
                                        trackColor = extra.cardBorder,
                                        height = 13.dp,
                                        modifier = Modifier.weight(1f)
                                    )
                                    Spacer(Modifier.width(10.dp))
                                    Text(
                                        text = "${state.profile.weeklyXp}/${nextTier.minWeeklyXp} XP",
                                        style = MaterialTheme.typography.labelMedium,
                                        fontWeight = FontWeight.ExtraBold,
                                        color = Color(nextTier.accentHex)
                                    )
                                }
                            }
                        }
                    }
                    Spacer(Modifier.height(4.dp))
                }

                item {
                    ZoneDividerBanner(
                        text = "▲ ناحیه صعود به لیگ بعدی (۳ نفر برتر هفته)",
                        color = MaterialTheme.colorScheme.primary
                    )
                }

                itemsIndexed(state.weeklyLeague, key = { _, m -> m.userId }) { idx, member ->
                    if (idx == 3) {
                        ZoneDividerBanner(
                            text = "ناحیه امن لیگ",
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Spacer(Modifier.height(6.dp))
                    } else if (idx == state.weeklyLeague.size - 2 && state.weeklyLeague.size > 5) {
                        ZoneDividerBanner(
                            text = "▼ ناحیه خطر سقوط",
                            color = extra.heart
                        )
                        Spacer(Modifier.height(6.dp))
                    }
                    LeaderboardMemberRow(
                        rank = idx + 1,
                        member = member,
                        showAddQuickButton = !member.isCurrentUser && !member.isFriend,
                        showNudgeButton = false,
                        onQuickAdd = { onAddFriend(member.friendCode) },
                        onNudge = {}
                    )
                }
            }
        } else {
            LazyColumn(
                modifier = Modifier.fillMaxSize(),
                contentPadding = PaddingValues(16.dp, 14.dp, 16.dp, 110.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                item {
                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(20.dp),
                        color = MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.6f),
                        border = BorderStroke(2.dp, MaterialTheme.colorScheme.secondary)
                    ) {
                        Row(
                            modifier = Modifier.padding(16.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = "کد دوستی اختصاصی تو:",
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.Bold
                                )
                                Text(
                                    text = state.profile.friendCode,
                                    fontFamily = LatinFontFamily,
                                    fontSize = 23.sp,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = MaterialTheme.colorScheme.secondary
                                )
                                Text(
                                    text = "کد دوستی‌ات رو به دوستانت بده یا با کدشان (مثلاً PLD-2285) اضافه‌شان کن!",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                            LeagueTrophyBadge(
                                tier = currentTier,
                                size = 56.dp,
                                isCurrent = true
                            )
                        }
                    }
                }

                itemsIndexed(state.friendsLeaderboard, key = { _, m -> "f_${m.userId}" }) { idx, member ->
                    LeaderboardMemberRow(
                        rank = idx + 1,
                        member = member,
                        showAddQuickButton = false,
                        showNudgeButton = !member.isCurrentUser,
                        onQuickAdd = {},
                        onNudge = { onNudgeFriend(member) }
                    )
                }

                item {
                    Spacer(Modifier.height(8.dp))
                    TactileButton(
                        text = "افزودن دوست جدید +",
                        onClick = { showAddFriendDialog = true },
                        containerColor = MaterialTheme.colorScheme.secondary,
                        shadowColor = extra.secondaryShadow,
                        modifier = Modifier.fillMaxWidth(),
                        testTagName = "friends_tab_add_button"
                    )
                }
            }
        }
    }

    if (showAddFriendDialog) {
        AlertDialog(
            onDismissRequest = { showAddFriendDialog = false },
            title = { Text("افزودن دوست جدید", fontWeight = FontWeight.ExtraBold) },
            text = {
                Column {
                    Text(
                        text = "کد دوستی (مثل PLD-2285 یا PLD-6042) یا نام کاربری دوستت را وارد کن:",
                        style = MaterialTheme.typography.bodySmall
                    )
                    Spacer(Modifier.height(12.dp))
                    OutlinedTextField(
                        value = friendQuery,
                        onValueChange = { friendQuery = it },
                        placeholder = { Text("مثلاً PLD-2285") },
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("add_friend_input")
                    )
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        onAddFriend(friendQuery)
                        friendQuery = ""
                        showAddFriendDialog = false
                    },
                    modifier = Modifier.testTag("confirm_add_friend_button")
                ) { Text("افزودن") }
            },
            dismissButton = {
                TextButton(onClick = { showAddFriendDialog = false }) { Text("انصراف") }
            }
        )
    }
}

@Composable
private fun ZoneDividerBanner(text: String, color: Color) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        HorizontalDivider(modifier = Modifier.weight(1f), thickness = 1.5.dp, color = color.copy(alpha = 0.35f))
        Text(
            text = text,
            style = MaterialTheme.typography.labelMedium,
            fontWeight = FontWeight.ExtraBold,
            color = color,
            textAlign = TextAlign.Center,
            modifier = Modifier.padding(horizontal = 10.dp)
        )
        HorizontalDivider(modifier = Modifier.weight(1f), thickness = 1.5.dp, color = color.copy(alpha = 0.35f))
    }
}

@Composable
private fun LeaderboardMemberRow(
    rank: Int,
    member: SocialMemberEntity,
    showAddQuickButton: Boolean,
    showNudgeButton: Boolean,
    onQuickAdd: () -> Unit,
    onNudge: () -> Unit
) {
    val extra = LocalPolandColors.current
    val courseFlag = CurriculumRepository.getCourse(member.activeCourseId).flagEmoji

    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(18.dp),
        color = if (member.isCurrentUser) MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.45f) else MaterialTheme.colorScheme.surface,
        border = BorderStroke(
            2.dp,
            if (member.isCurrentUser) MaterialTheme.colorScheme.primary else extra.cardBorder
        )
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 11.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (rank <= 3) {
                RankCupBadge(rank = rank, size = 38.dp)
            } else {
                Box(
                    modifier = Modifier
                        .size(36.dp)
                        .clip(CircleShape)
                        .background(MaterialTheme.colorScheme.surfaceVariant),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "$rank",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        fontWeight = FontWeight.ExtraBold
                    )
                }
            }
            Spacer(Modifier.width(10.dp))

            Column(modifier = Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = member.displayName,
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = if (member.isCurrentUser) FontWeight.ExtraBold else FontWeight.Bold
                    )
                    Spacer(Modifier.width(6.dp))
                    Text(text = courseFlag, fontSize = 15.sp)
                    if (member.isFriend) {
                        Spacer(Modifier.width(6.dp))
                        Surface(
                            shape = RoundedCornerShape(8.dp),
                            color = MaterialTheme.colorScheme.secondaryContainer
                        ) {
                            Text(
                                text = "دوست",
                                style = MaterialTheme.typography.labelSmall,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.secondary,
                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 1.dp)
                            )
                        }
                    }
                }
                Spacer(Modifier.height(2.dp))
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            Icons.Default.LocalFireDepartment,
                            contentDescription = "روزهای متوالی",
                            tint = extra.streakFlame,
                            modifier = Modifier.size(15.dp)
                        )
                        Text(
                            text = "${member.streakDays} روز",
                            style = MaterialTheme.typography.labelSmall,
                            fontWeight = FontWeight.Bold,
                            color = extra.streakFlame
                        )
                    }
                    Text(
                        text = "کل: ${member.totalXp} XP",
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }

            Column(horizontalAlignment = Alignment.End) {
                Text(
                    text = "${member.weeklyXp} XP",
                    style = MaterialTheme.typography.titleSmall,
                    color = MaterialTheme.colorScheme.primary,
                    fontWeight = FontWeight.ExtraBold
                )
                if (showAddQuickButton) {
                    Surface(
                        shape = RoundedCornerShape(10.dp),
                        color = MaterialTheme.colorScheme.secondaryContainer,
                        modifier = Modifier
                            .padding(top = 4.dp)
                            .clickable(onClick = onQuickAdd)
                    ) {
                        Text(
                            text = "+ افزودن",
                            style = MaterialTheme.typography.labelSmall,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.secondary,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp)
                        )
                    }
                } else if (showNudgeButton) {
                    Surface(
                        shape = RoundedCornerShape(10.dp),
                        color = if (member.nudgedToday) MaterialTheme.colorScheme.surfaceVariant else extra.streakFlame.copy(alpha = 0.16f),
                        modifier = Modifier
                            .padding(top = 4.dp)
                            .clickable(enabled = !member.nudgedToday, onClick = onNudge)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                Icons.Default.NotificationsActive,
                                contentDescription = "تشویق دوست",
                                tint = if (member.nudgedToday) MaterialTheme.colorScheme.onSurfaceVariant else extra.streakFlame,
                                modifier = Modifier.size(13.dp)
                            )
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = if (member.nudgedToday) "تشویق شد ✓" else "تشویق 🔥",
                                style = MaterialTheme.typography.labelSmall,
                                fontWeight = FontWeight.Bold,
                                color = if (member.nudgedToday) MaterialTheme.colorScheme.onSurfaceVariant else extra.streakFlame
                            )
                        }
                    }
                }
            }
        }
    }
}
