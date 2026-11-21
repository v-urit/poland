package com.example

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.EmojiEvents
import androidx.compose.material.icons.filled.Explore
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Psychology
import androidx.compose.material.icons.filled.Storefront
import androidx.compose.material.icons.outlined.EmojiEvents
import androidx.compose.material.icons.outlined.Explore
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.Psychology
import androidx.compose.material.icons.outlined.Storefront
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.ui.components.AnimatedPolandPanda
import com.example.ui.components.GoldenCelebrationOverlay
import com.example.ui.components.PandaMood
import com.example.ui.screens.AuthScreen
import com.example.ui.screens.CoachScreen
import com.example.ui.screens.LearnPathScreen
import com.example.ui.screens.LeaguesSocialScreen
import com.example.ui.screens.LessonScreen
import com.example.ui.screens.ProfileScreen
import com.example.ui.screens.QuestsShopScreen
import com.example.ui.theme.LocalPolandColors
import com.example.ui.theme.PolandTheme
import com.example.viewmodel.CoachViewModel
import com.example.viewmodel.PolandViewModel
import kotlinx.coroutines.delay

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val mainViewModel: PolandViewModel = viewModel()
            val coachViewModel: CoachViewModel = viewModel(
                factory = object : ViewModelProvider.Factory {
                    @Suppress("UNCHECKED_CAST")
                    override fun <T : ViewModel> create(modelClass: Class<T>): T {
                        return CoachViewModel(mainViewModel.aiRepository) as T
                    }
                }
            )
            PolandAppRoot(
                mainViewModel = mainViewModel,
                coachViewModel = coachViewModel
            )
        }
    }
}

private data class NavTabItem(
    val titleFa: String,
    val selectedIcon: ImageVector,
    val unselectedIcon: ImageVector,
    val tag: String
)

@Composable
fun PolandAppRoot(
    mainViewModel: PolandViewModel,
    coachViewModel: CoachViewModel
) {
    val state by mainViewModel.uiState.collectAsStateWithLifecycle()
    val activeSession by mainViewModel.activeSession.collectAsStateWithLifecycle()
    val claimedPathChests = state.settings.claimedPathChests
    var selectedTab by rememberSaveable { mutableIntStateOf(0) }
    var showBambooSplash by rememberSaveable { mutableStateOf(true) }
    val snackbarHostState = remember { SnackbarHostState() }

    BackHandler(enabled = selectedTab != 0 && activeSession == null && !showBambooSplash && state.goldenCelebrationLessonTitle == null) {
        selectedTab = 0
    }

    // Animated Bamboo-Munching Panda entry splash (auto-dismisses after 2.2s or on tap!)
    LaunchedEffect(Unit) {
        if (showBambooSplash) {
            delay(2200L)
            showBambooSplash = false
        }
    }

    LaunchedEffect(state.bannerMessage) {
        val msg = state.bannerMessage ?: return@LaunchedEffect
        snackbarHostState.showSnackbar(msg)
        mainViewModel.clearBanner()
    }

    val navItems = remember {
        listOf(
            NavTabItem("یادگیری", Icons.Filled.Explore, Icons.Outlined.Explore, "nav_learn"),
            NavTabItem("لیگ", Icons.Filled.EmojiEvents, Icons.Outlined.EmojiEvents, "nav_leagues"),
            NavTabItem("مربی", Icons.Filled.Psychology, Icons.Outlined.Psychology, "nav_coach"),
            NavTabItem("ماموریت", Icons.Filled.Storefront, Icons.Outlined.Storefront, "nav_quests"),
            NavTabItem("پروفایل", Icons.Filled.Person, Icons.Outlined.Person, "nav_profile")
        )
    }

    PolandTheme(themeMode = state.settings.themeMode) {
        val extra = LocalPolandColors.current
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.background
        ) {
            Box(modifier = Modifier.fillMaxSize()) {
                val showAuthOnboarding = !state.settings.onboardingDone && !state.settings.isSignedIn
                if (activeSession != null) {
                    LessonScreen(
                        session = activeSession!!,
                        heartsRemaining = state.profile.hearts,
                        audioManager = mainViewModel.audioManager,
                        onSubmitAnswer = mainViewModel::submitAnswer,
                        onAskPandaWhy = mainViewModel::askPandaWhyWrong,
                        onContinue = mainViewModel::advanceLessonStep,
                        onExit = mainViewModel::exitLessonSession
                    )
                } else if (showAuthOnboarding) {
                    Scaffold(
                        contentWindowInsets = WindowInsets(0, 0, 0, 0),
                        snackbarHost = { SnackbarHost(snackbarHostState) }
                    ) { _ ->
                        AuthScreen(
                            state = state,
                            onGoogleSignIn = mainViewModel::signInWithGoogle,
                            onPasswordAuth = mainViewModel::vpsAuth,
                            onContinueAsGuest = mainViewModel::continueAsGuest
                        )
                    }
                } else {
                    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
                        val useNavRail = maxWidth >= 600.dp

                        Scaffold(
                            contentWindowInsets = WindowInsets.safeDrawing,
                            snackbarHost = { SnackbarHost(snackbarHostState) },
                            bottomBar = {
                                if (!useNavRail) {
                                    Column(modifier = Modifier.fillMaxWidth()) {
                                        HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
                                        NavigationBar(
                                            containerColor = MaterialTheme.colorScheme.background,
                                            tonalElevation = 0.dp
                                        ) {
                                            navItems.forEachIndexed { idx, item ->
                                                val selected = idx == selectedTab
                                                NavigationBarItem(
                                                    selected = selected,
                                                    onClick = { selectedTab = idx },
                                                    modifier = Modifier.testTag(item.tag),
                                                    colors = NavigationBarItemDefaults.colors(
                                                        selectedIconColor = MaterialTheme.colorScheme.secondary,
                                                        selectedTextColor = MaterialTheme.colorScheme.secondary,
                                                        indicatorColor = MaterialTheme.colorScheme.secondaryContainer,
                                                        unselectedIconColor = MaterialTheme.colorScheme.onSurfaceVariant,
                                                        unselectedTextColor = MaterialTheme.colorScheme.onSurfaceVariant
                                                    ),
                                                    icon = {
                                                        Icon(
                                                            imageVector = if (selected) item.selectedIcon else item.unselectedIcon,
                                                            contentDescription = item.titleFa
                                                        )
                                                    },
                                                    label = {
                                                        Text(
                                                            item.titleFa,
                                                            style = MaterialTheme.typography.labelSmall,
                                                            fontWeight = if (selected) FontWeight.ExtraBold else FontWeight.Medium
                                                        )
                                                    }
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        ) { innerPadding ->
                            Row(
                                modifier = Modifier
                                    .fillMaxSize()
                                    .padding(innerPadding)
                            ) {
                                if (useNavRail) {
                                    NavigationRail(containerColor = MaterialTheme.colorScheme.background) {
                                        navItems.forEachIndexed { idx, item ->
                                            val selected = idx == selectedTab
                                            NavigationRailItem(
                                                selected = selected,
                                                onClick = { selectedTab = idx },
                                                modifier = Modifier.testTag(item.tag),
                                                icon = {
                                                    Icon(
                                                        imageVector = if (selected) item.selectedIcon else item.unselectedIcon,
                                                        contentDescription = item.titleFa
                                                    )
                                                },
                                                label = { Text(item.titleFa) }
                                            )
                                        }
                                    }
                                }

                                Box(
                                    modifier = Modifier.fillMaxSize(),
                                    contentAlignment = Alignment.TopCenter
                                ) {
                                    Box(modifier = Modifier.widthIn(max = 720.dp).fillMaxSize()) {
                                        when (selectedTab) {
                                            0 -> LearnPathScreen(
                                                state = state,
                                                claimedPathChests = claimedPathChests,
                                                audioManager = mainViewModel.audioManager,
                                                onSelectCourse = mainViewModel::selectCourse,
                                                onSelectSection = mainViewModel::selectSection,
                                                onStartLesson = mainViewModel::startLesson,
                                                onStartTimedBoss = mainViewModel::startTimedUnitChallenge,
                                                onClaimPathChest = mainViewModel::claimPathChest,
                                                onStartJumpHere = mainViewModel::startJumpHereCheckpoint,
                                                onStartMistakesReview = mainViewModel::startMistakesPractice,
                                                onDeleteMistake = mainViewModel::removeMistakeCard,
                                                onStartHeartRecovery = mainViewModel::startHeartRecoveryPractice,
                                                onOpenShop = { selectedTab = 3 }
                                            )
                                            1 -> LeaguesSocialScreen(
                                                state = state,
                                                onAddFriend = mainViewModel::addFriend,
                                                onNudgeFriend = mainViewModel::nudgeFriend
                                            )
                                            2 -> CoachScreen(
                                                mainState = state,
                                                coachViewModel = coachViewModel,
                                                audioManager = mainViewModel.audioManager,
                                                onLaunchCustomPractice = mainViewModel::startCustomExercises
                                            )
                                            3 -> QuestsShopScreen(
                                                state = state,
                                                onClaimQuest = mainViewModel::claimQuest,
                                                onBuyOffer = mainViewModel::buyShopOffer,
                                                onStartHeartRecovery = mainViewModel::startHeartRecoveryPractice
                                            )
                                            4 -> ProfileScreen(
                                                state = state,
                                                onUpdateDisplayName = mainViewModel::updateDisplayName,
                                                onSelectTheme = mainViewModel::setThemeMode,
                                                onToggleSound = mainViewModel::setSoundEnabled,
                                                onGoogleSignIn = mainViewModel::signInWithGoogle,
                                                onPasswordAuth = mainViewModel::vpsAuth,
                                                onSyncNow = mainViewModel::syncVpsNow,
                                                onSignOut = mainViewModel::disconnectVps,
                                                onDeleteAccount = mainViewModel::deleteAccountPermanently
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Golden Transformation Celebration Overlay (triggers when a green lesson completes 4/4!)
                state.goldenCelebrationLessonTitle?.let { title ->
                    GoldenCelebrationOverlay(
                        lessonTitle = title,
                        onDismiss = mainViewModel::dismissGoldenCelebration
                    )
                }

                // Animated Bamboo-Munching Panda Launch Splash Screen!
                AnimatedVisibility(
                    visible = showBambooSplash,
                    exit = fadeOut()
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .background(MaterialTheme.colorScheme.primary)
                            .testTag("bamboo_splash_overlay")
                            .clickable { showBambooSplash = false },
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.Center
                    ) {
                        AnimatedPolandPanda(
                            mood = PandaMood.EATING_BAMBOO,
                            size = 230.dp
                        )
                        Spacer(Modifier.height(16.dp))
                        Text(
                            text = "پولند",
                            style = MaterialTheme.typography.displaySmall,
                            fontWeight = FontWeight.ExtraBold,
                            color = Color.White
                        )
                        Spacer(Modifier.height(6.dp))
                        Text(
                            text = "یادگیری زبان با پاندای بامبوخور 🎋",
                            style = MaterialTheme.typography.titleMedium,
                            color = Color.White.copy(alpha = 0.92f)
                        )
                    }
                }
            }
        }
    }
}
