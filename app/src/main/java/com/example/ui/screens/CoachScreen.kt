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
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.AutoAwesome
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.data.curriculum.CurriculumRepository
import com.example.data.model.Exercise
import com.example.system.AudioFeedbackManager
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.PandaMood
import com.example.ui.theme.LocalPolandColors
import com.example.viewmodel.CoachViewModel
import com.example.viewmodel.PolandMainUiState

@Composable
fun CoachScreen(
    mainState: PolandMainUiState,
    coachViewModel: CoachViewModel,
    audioManager: AudioFeedbackManager,
    onLaunchCustomPractice: (String, List<Exercise>) -> Unit
) {
    val extra = LocalPolandColors.current
    val coachState by coachViewModel.uiState.collectAsStateWithLifecycle()
    var messageInput by remember { mutableStateOf("") }
    var showPracticeDialog by remember { mutableStateOf(false) }
    var practiceTopic by remember { mutableStateOf("") }

    val course = mainState.activeCourse
    val vpsConnected = mainState.settings.vpsBaseUrl.isNotBlank()
    val chatListState = rememberLazyListState()

    LaunchedEffect(course.id) {
        coachViewModel.ensureScenarioInitialized(course.id)
    }

    LaunchedEffect(coachState.messages.size) {
        if (coachState.messages.isNotEmpty()) {
            chatListState.animateScrollToItem(coachState.messages.lastIndex)
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        // Duolingo-crisp Coach Header with Animated Peeking Panda
        Column(modifier = Modifier.fillMaxWidth()) {
            Column(modifier = Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    AnimatedPolandPanda(mood = PandaMood.PEEKING_CURIOUS, size = 62.dp)
                    Spacer(Modifier.width(10.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = "مربی پاندای هوشمند",
                            style = MaterialTheme.typography.titleLarge,
                            fontWeight = FontWeight.ExtraBold,
                            color = MaterialTheme.colorScheme.onBackground
                        )
                        Text(
                            text = if (vpsConnected)
                                "آماده مکالمه و رفع اشکال هوشمند ${course.nameFa}"
                            else
                                "همراه هوشمند یادگیری ${course.nameFa}",
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.primary
                        )
                    }
                    Surface(
                        shape = RoundedCornerShape(14.dp),
                        color = extra.coachViolet.copy(alpha = 0.14f),
                        border = BorderStroke(2.dp, extra.coachViolet),
                        modifier = Modifier
                            .testTag("generate_ai_practice_button")
                            .clickable { showPracticeDialog = true }
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                Icons.Default.AutoAwesome,
                                contentDescription = "تولید تمرین شخصی",
                                tint = extra.coachViolet,
                                modifier = Modifier.size(17.dp)
                            )
                            Spacer(Modifier.width(4.dp))
                            Text(
                                text = "تمرین شخصی",
                                style = MaterialTheme.typography.labelMedium,
                                fontWeight = FontWeight.ExtraBold,
                                color = extra.coachViolet
                            )
                        }
                    }
                }

                Spacer(Modifier.height(10.dp))

                LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(CurriculumRepository.coachScenarios) { sc ->
                        val selected = sc.id == coachState.selectedScenario.id
                        Surface(
                            shape = RoundedCornerShape(14.dp),
                            color = if (selected) extra.coachViolet else MaterialTheme.colorScheme.surface,
                            border = BorderStroke(2.dp, if (selected) extra.coachShadow else extra.cardBorder),
                            modifier = Modifier
                                .testTag("scenario_${sc.id}")
                                .clickable { coachViewModel.selectScenario(sc, course.id) }
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 7.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(sc.emoji, fontSize = 15.sp)
                                Spacer(Modifier.width(6.dp))
                                Text(
                                    text = sc.titleFa,
                                    style = MaterialTheme.typography.labelLarge,
                                    fontWeight = FontWeight.Bold,
                                    color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                            }
                        }
                    }
                }
            }
            HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
        }

        // Chat Feed
        LazyColumn(
            state = chatListState,
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth(),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            items(coachState.messages, key = { it.id }) { msg ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = if (msg.fromUser) Arrangement.Start else Arrangement.End
                ) {
                    Surface(
                        modifier = Modifier.fillMaxWidth(0.86f),
                        shape = RoundedCornerShape(18.dp),
                        color = if (msg.fromUser)
                            MaterialTheme.colorScheme.secondary
                        else
                            MaterialTheme.colorScheme.surface,
                        border = BorderStroke(
                            2.dp,
                            if (msg.fromUser) extra.secondaryShadow else extra.cardBorder
                        )
                    ) {
                        Column(modifier = Modifier.padding(14.dp)) {
                            Text(
                                text = msg.text,
                                style = MaterialTheme.typography.bodyMedium,
                                color = if (msg.fromUser) Color.White else MaterialTheme.colorScheme.onSurface
                            )
                            if (!msg.fromUser) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.End
                                ) {
                                    IconButton(
                                        onClick = {
                                            val firstLine = msg.text.lines().firstOrNull().orEmpty()
                                            audioManager.speak(firstLine, course.ttsLanguageTag, false)
                                        },
                                        modifier = Modifier.size(48.dp)
                                    ) {
                                        Icon(
                                            Icons.AutoMirrored.Filled.VolumeUp,
                                            contentDescription = "پخش تلفظ پیام پاندا",
                                            tint = MaterialTheme.colorScheme.secondary,
                                            modifier = Modifier.size(22.dp)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }

            if (coachState.isSending) {
                item {
                    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(8.dp)) {
                        CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp)
                        Spacer(Modifier.width(8.dp))
                        Text("پاندا در حال فکر کردن و نوشتن پاسخ است...", style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
        }

        // Message Composer Bar
        Column(modifier = Modifier.fillMaxWidth()) {
            HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(MaterialTheme.colorScheme.surface)
                    .padding(horizontal = 12.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                OutlinedTextField(
                    value = messageInput,
                    onValueChange = { messageInput = it },
                    placeholder = { Text("به ${course.nameFa} با پاندا صحبت کن...") },
                    shape = RoundedCornerShape(16.dp),
                    singleLine = true,
                    modifier = Modifier
                        .weight(1f)
                        .testTag("coach_chat_input")
                )
                Spacer(Modifier.width(8.dp))
                Surface(
                    shape = CircleShape,
                    color = MaterialTheme.colorScheme.primary,
                    modifier = Modifier
                        .size(48.dp)
                        .testTag("coach_send_button")
                        .clickable(enabled = messageInput.isNotBlank() && !coachState.isSending) {
                            audioManager.playSoftTap()
                            coachViewModel.sendMessage(messageInput, course.id, course.nameFa)
                            messageInput = ""
                        }
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            Icons.AutoMirrored.Filled.Send,
                            contentDescription = "ارسال پیام",
                            tint = Color.White
                        )
                    }
                }
            }
        }
    }

    if (showPracticeDialog) {
        AlertDialog(
            onDismissRequest = { showPracticeDialog = false },
            title = { Text("تولید تمرین شخصی‌سازی‌شده ✨", fontWeight = FontWeight.ExtraBold) },
            text = {
                Column {
                    Text(
                        text = "موضوع دلخواهت را برای زبان ${course.nameFa} بنویس تا پاندا یک مینی‌درس اختصاصی برایت بسازد:",
                        style = MaterialTheme.typography.bodySmall
                    )
                    Spacer(Modifier.height(10.dp))
                    OutlinedTextField(
                        value = practiceTopic,
                        onValueChange = { practiceTopic = it },
                        placeholder = { Text("مثلاً: سفارش غذا، زمان گذشته، مصاحبه کاری") },
                        singleLine = true,
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("practice_topic_input")
                    )
                    if (coachState.isGeneratingPractice) {
                        Spacer(Modifier.height(12.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp)
                            Spacer(Modifier.width(8.dp))
                            Text("در حال طراحی سوالات...", style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(
                    enabled = !coachState.isGeneratingPractice,
                    onClick = {
                        val levelLabel = course.sections.getOrElse(mainState.selectedSectionIndex) { course.sections.first() }.level.badge
                        coachViewModel.generatePractice(
                            courseId = course.id,
                            courseNameFa = course.nameFa,
                            topic = practiceTopic,
                            levelFa = levelLabel
                        ) { title, exercises ->
                            showPracticeDialog = false
                            practiceTopic = ""
                            onLaunchCustomPractice(title, exercises)
                        }
                    },
                    modifier = Modifier.testTag("confirm_generate_practice")
                ) { Text("ساخت تمرین") }
            },
            dismissButton = {
                TextButton(onClick = { showPracticeDialog = false }) { Text("بستن") }
            }
        )
    }
}
