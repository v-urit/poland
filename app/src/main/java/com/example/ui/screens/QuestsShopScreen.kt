package com.example.ui.screens

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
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
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CardGiftcard
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.curriculum.CurriculumRepository
import com.example.data.local.DailyQuestEntity
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.DuolingoProgressBar
import com.example.ui.components.PandaMood
import com.example.ui.components.TactileButton
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.PolandMainUiState

@Composable
fun QuestsShopScreen(
    state: PolandMainUiState,
    onClaimQuest: (DailyQuestEntity) -> Unit,
    onBuyOffer: (String, Int) -> Unit,
    onStartHeartRecovery: () -> Unit
) {
    val extra = LocalPolandColors.current
    val completedQuestsCount = state.dailyQuests.count { it.currentCount >= it.targetCount }
    val monthlyDone = (4 + completedQuestsCount).coerceAtMost(20)

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background),
        contentPadding = PaddingValues(16.dp, 16.dp, 16.dp, 110.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        // Authentic Duolingo Monthly Challenge Hero Banner!
        item {
            Box(modifier = Modifier.fillMaxWidth()) {
                Box(
                    modifier = Modifier
                        .matchParentSize()
                        .padding(top = 5.dp)
                        .clip(RoundedCornerShape(22.dp))
                        .background(extra.coachShadow)
                )
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(bottom = 5.dp)
                        .clip(RoundedCornerShape(22.dp))
                        .background(extra.coachViolet)
                        .padding(16.dp)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Surface(
                                shape = RoundedCornerShape(10.dp),
                                color = Color.White.copy(alpha = 0.22f)
                            ) {
                                Text(
                                    text = "چالش ماهانه پولند 🏆",
                                    style = MaterialTheme.typography.labelMedium,
                                    fontWeight = FontWeight.ExtraBold,
                                    color = Color.White,
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                                )
                            }
                            Spacer(Modifier.height(8.dp))
                            Text(
                                text = "نشان پاندای طلایی",
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.ExtraBold,
                                color = Color.White
                            )
                            Text(
                                text = "۲۰ ماموریت روزانه را کامل کن تا نشان ویژه ماه را بگیری!",
                                style = MaterialTheme.typography.bodySmall,
                                color = Color.White.copy(alpha = 0.92f)
                            )
                        }
                        Spacer(Modifier.width(8.dp))
                        AnimatedPolandPanda(
                            mood = PandaMood.COOL_SUNGLASSES,
                            size = 94.dp
                        )
                    }
                    Spacer(Modifier.height(12.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        DuolingoProgressBar(
                            progress = monthlyDone / 20f,
                            color = extra.gold,
                            trackColor = Color.Black.copy(alpha = 0.22f),
                            height = 14.dp,
                            modifier = Modifier.weight(1f)
                        )
                        Spacer(Modifier.width(10.dp))
                        Text(
                            text = "$monthlyDone/20",
                            style = MaterialTheme.typography.labelLarge,
                            fontWeight = FontWeight.ExtraBold,
                            color = Color.White
                        )
                    }
                }
            }
        }

        // Daily Quests Header + Gem Balance
        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "ماموریت‌های امروز",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold
                )
                Surface(
                    shape = RoundedCornerShape(14.dp),
                    color = MaterialTheme.colorScheme.secondaryContainer,
                    border = BorderStroke(2.dp, MaterialTheme.colorScheme.secondary)
                ) {
                    Text(
                        text = "${state.profile.gems} 💎",
                        style = MaterialTheme.typography.titleSmall,
                        color = MaterialTheme.colorScheme.secondary,
                        fontWeight = FontWeight.ExtraBold,
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp)
                    )
                }
            }
        }

        // Daily Quest Cards with Duolingo Glossy Progress Bar + Chest Icon
        items(state.dailyQuests, key = { it.questId }) { quest ->
            val progress = (quest.currentCount.toFloat() / quest.targetCount.coerceAtLeast(1)).coerceIn(0f, 1f)
            val ready = quest.currentCount >= quest.targetCount && !quest.claimed
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(20.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(
                    2.dp,
                    if (ready) extra.gold else extra.cardBorder
                )
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = quest.titleFa,
                                style = MaterialTheme.typography.titleSmall,
                                fontWeight = FontWeight.ExtraBold
                            )
                            Text(
                                text = quest.subtitleFa,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        Spacer(Modifier.width(8.dp))
                        Icon(
                            imageVector = if (quest.claimed) Icons.Default.CheckCircle else Icons.Default.CardGiftcard,
                            contentDescription = "صندوقچه جایزه",
                            tint = when {
                                quest.claimed -> MaterialTheme.colorScheme.primary
                                ready -> extra.gold
                                else -> extra.goldShadow.copy(alpha = 0.7f)
                            },
                            modifier = Modifier.size(30.dp)
                        )
                    }
                    Spacer(Modifier.height(10.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        DuolingoProgressBar(
                            progress = progress,
                            color = if (ready || quest.claimed) extra.gold else MaterialTheme.colorScheme.primary,
                            trackColor = extra.cardBorder,
                            height = 14.dp,
                            modifier = Modifier.weight(1f)
                        )
                        Spacer(Modifier.width(10.dp))
                        Text(
                            text = "${quest.currentCount}/${quest.targetCount}",
                            style = MaterialTheme.typography.labelLarge,
                            fontWeight = FontWeight.ExtraBold,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    if (ready) {
                        Spacer(Modifier.height(12.dp))
                        TactileButton(
                            text = "باز کردن صندوقچه (+${quest.rewardGems} 💎)",
                            onClick = { onClaimQuest(quest) },
                            containerColor = extra.gold,
                            shadowColor = extra.goldShadow,
                            contentColor = Color(0xFF422800),
                            modifier = Modifier.fillMaxWidth(),
                            testTagName = "claim_quest_${quest.questId}"
                        )
                    }
                }
            }
        }

        // Bamboo Shop Section
        item {
            Spacer(Modifier.height(6.dp))
            Text(
                text = "فروشگاه بامبو 🛍️",
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.ExtraBold
            )
            Text(
                text = "یخ‌شکن استریک: ${state.profile.streakFreezes} عدد ❄️  •  قلب‌ها: ${state.profile.hearts}/${state.profile.maxHearts} ❤️",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }

        items(CurriculumRepository.shopOffers, key = { it.id }) { offer ->
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(20.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(2.dp, extra.cardBorder)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(offer.emoji, fontSize = 34.sp)
                        Spacer(Modifier.width(12.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = offer.titleFa,
                                style = MaterialTheme.typography.titleSmall,
                                fontWeight = FontWeight.ExtraBold
                            )
                            Text(
                                text = offer.descriptionFa,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                    Spacer(Modifier.height(12.dp))
                    TactileButton(
                        text = "خرید با ${offer.costGems} الماس 💎",
                        onClick = { onBuyOffer(offer.id, offer.costGems) },
                        enabled = state.profile.gems >= offer.costGems,
                        containerColor = MaterialTheme.colorScheme.secondary,
                        shadowColor = extra.secondaryShadow,
                        modifier = Modifier.fillMaxWidth(),
                        testTagName = "buy_offer_${offer.id}"
                    )
                }
            }
        }

        item {
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(20.dp),
                color = extra.heart.copy(alpha = 0.08f),
                border = BorderStroke(2.dp, extra.heart)
            ) {
                Column(modifier = Modifier.padding(14.dp)) {
                    Text(
                        "❤️ تمرین جبرانی رایگان برای کسب قلب",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.ExtraBold
                    )
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "بدون خرج کردن الماس، با یک تمرین کوتاه ۲ قلب رایگان بگیر!",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(10.dp))
                    TactileButton(
                        text = "شروع تمرین جبرانی (+۲ قلب)",
                        onClick = onStartHeartRecovery,
                        containerColor = extra.heart,
                        shadowColor = extra.heartShadow,
                        modifier = Modifier.fillMaxWidth(),
                        testTagName = "free_heart_practice_button"
                    )
                }
            }
        }
    }
}
