import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'data/curriculum/curriculum_repository.dart';
import 'data/models/models.dart';
import 'system/audio_feedback_manager.dart';
import 'ui/components/animated_poland_panda.dart';
import 'ui/components/expandable_liquid_tab_bar.dart';
import 'ui/components/poland_loading_views.dart';
import 'ui/components/quest_progress_overlay.dart';
import 'ui/components/streak_celebration_overlay.dart';
import 'ui/components/streak_widget_promo_dialog.dart';
import 'ui/components/tactile_components.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/coach_screen.dart';
import 'ui/screens/learn_path_screen.dart';
import 'ui/screens/leagues_social_screen.dart';
import 'ui/screens/lesson_screen.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/quests_shop_screen.dart';
import 'ui/theme/poland_colors.dart';
import 'ui/theme/poland_theme.dart';
import 'viewmodel/coach_controller.dart';
import 'viewmodel/poland_controller.dart';

final GlobalKey<ScaffoldMessengerState> _polandMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Poland async error guarded: $error');
    return true;
  };
  runApp(const PolandBootstrap());
}

class PolandBootstrap extends StatelessWidget {
  const PolandBootstrap({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PolandController()..init()),
        ChangeNotifierProvider(create: (_) => CoachController()),
      ],
      child: const PolandApp(),
    );
  }
}

class PolandApp extends StatelessWidget {
  const PolandApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();

    return MaterialApp(
      scaffoldMessengerKey: _polandMessengerKey,
      title: 'مِسترا • Mestra',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: PolandTheme.light(),
      darkTheme: PolandTheme.dark(),
      themeMode: ctrl.settings.themeMode.toFlutterThemeMode(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _PolandRootShell(),
    );
  }
}

class _PolandRootShell extends StatefulWidget {
  const _PolandRootShell();

  @override
  State<_PolandRootShell> createState() => _PolandRootShellState();
}

class _PolandRootShellState extends State<_PolandRootShell> {
  bool _showSplash = true;
  bool _splashRemoved = false;
  Timer? _splashTimer;

  static const _primaryTabs = <LiquidTabDestination>[
    LiquidTabDestination(
      tabIndex: 0,
      titleFa: 'یادگیری',
      selectedIcon: Icons.explore_rounded,
      unselectedIcon: Icons.explore_outlined,
    ),
    LiquidTabDestination(
      tabIndex: 1,
      titleFa: 'لیگ',
      selectedIcon: Icons.emoji_events_rounded,
      unselectedIcon: Icons.emoji_events_outlined,
    ),
    LiquidTabDestination(
      tabIndex: 3,
      titleFa: 'ماموریت',
      selectedIcon: Icons.storefront_rounded,
      unselectedIcon: Icons.storefront_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(const Duration(milliseconds: 2200), _dismissSplash);
    AudioFeedbackManager.instance.onStudioAudioUnavailable = _showStudioAudioNotice;
  }

  void _showStudioAudioNotice(String messageFa) {
    final messenger = _polandMessengerKey.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(messageFa, textDirection: TextDirection.rtl),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _dismissSplash() {
    if (!mounted || !_showSplash) return;
    setState(() => _showSplash = false);
  }

  @override
  void dispose() {
    if (AudioFeedbackManager.instance.onStudioAudioUnavailable == _showStudioAudioNotice) {
      AudioFeedbackManager.instance.onStudioAudioUnavailable = null;
    }
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();

    if (ctrl.isReady) {
      final coachCtrl = context.read<CoachController>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        coachCtrl.syncAccount(
          accountKey: ctrl.activeAccountKey,
          appSettings: ctrl.settings,
        );
      });
    }

    // Show Snackbar whenever controller emits a message
    if (ctrl.snackbarMessage != null) {
      final msg = ctrl.snackbarMessage!;
      ctrl.consumeBanner();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(msg),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          );
      });
    }

    Widget content;
    if (!ctrl.isReady) {
      content = const Scaffold(
        body: PolandSectionLoadingView(
          titleFa: 'در حال آماده‌سازی مسیر یادگیری...',
          subtitleFa: 'در حال بارگذاری دوره‌ها، پیشرفت و تنظیمات شما',
        ),
      );
    } else if (!ctrl.settings.isSignedIn) {
      content = const AuthScreen();
    } else {
      final hasActiveLesson = ctrl.activeSession != null;
      content = Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: hasActiveLesson,
            child: TickerMode(
              enabled: !hasActiveLesson,
              child: _MainTabbedScaffold(
                selectedIndex: ctrl.selectedTab,
                onSelect: ctrl.selectTab,
                primaryTabs: _primaryTabs,
              ),
            ),
          ),
          if (hasActiveLesson) const LessonScreen(),
        ],
      );
    }

    return Stack(
      children: [
        content,
        if (ctrl.goldenCelebrationTitle != null && ctrl.activeSession == null)
          GoldenCelebrationOverlay(
            lessonTitleFa: ctrl.goldenCelebrationTitle!,
            onDismiss: ctrl.dismissGoldenCelebration,
          ),
        if (ctrl.pendingStreakCelebration != null &&
            ctrl.activeSession == null &&
            ctrl.goldenCelebrationTitle == null)
          StreakCelebrationOverlay(
            event: ctrl.pendingStreakCelebration!,
            onDismiss: ctrl.dismissStreakCelebration,
            onOpenWidgetPromo: ctrl.openStreakWidgetPromo,
          ),
        if (ctrl.pendingQuestProgress != null &&
            ctrl.activeSession == null &&
            ctrl.goldenCelebrationTitle == null &&
            ctrl.pendingStreakCelebration == null)
          QuestProgressOverlay(
            event: ctrl.pendingQuestProgress!,
            onClaimQuest: (questId) => ctrl.claimQuest(questId, showSnackbar: false),
            onContinue: ctrl.dismissQuestProgressOverlay,
          ),
        if (ctrl.showWidgetPromoOverlay &&
            ctrl.activeSession == null &&
            ctrl.goldenCelebrationTitle == null &&
            ctrl.pendingStreakCelebration == null &&
            ctrl.pendingQuestProgress == null)
          StreakWidgetPromoDialog(
            streakDays: ctrl.profile.streakDays,
            completedToday: ctrl.settings.streakActiveEpochDays.contains(ctrl.todayEpochDay) ||
                ctrl.profile.lastActiveEpochDay >= ctrl.todayEpochDay,
            streakFreezes: ctrl.profile.streakFreezes,
            onDismiss: ctrl.dismissStreakWidgetPromo,
            onResultMessage: ctrl.showBanner,
          ),
        if (!_splashRemoved)
          IgnorePointer(
            ignoring: !_showSplash,
            child: AnimatedOpacity(
              opacity: _showSplash ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOut,
              onEnd: () {
                if (!_showSplash && mounted) {
                  setState(() => _splashRemoved = true);
                }
              },
              child: _SplashOverlay(onTapSkip: _dismissSplash),
            ),
          ),
      ],
    );
  }
}

class _MainTabbedScaffold extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<LiquidTabDestination> primaryTabs;

  const _MainTabbedScaffold({
    required this.selectedIndex,
    required this.onSelect,
    required this.primaryTabs,
  });

  static const _tabs = <Widget>[
    LearnPathScreen(),
    LeaguesSocialScreen(),
    CoachScreen(),
    QuestsShopScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final clampedTab = selectedIndex.clamp(0, _tabs.length - 1);
    final hasActiveChat = clampedTab == 2 &&
        context.select<CoachController, bool>((c) => c.activeConversation != null);

    final body = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: IndexedStack(
          index: clampedTab,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              TickerMode(
                enabled: clampedTab == i,
                child: _tabs[i],
              ),
          ],
        ),
      ),
    );

    return Scaffold(
      extendBody: !hasActiveChat,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(bottom: false, child: body),
          if (!hasActiveChat)
            Positioned.fill(
              child: ExpandableLiquidTabBar(
                primaryTabs: primaryTabs,
                selectedIndex: clampedTab,
                chatTabIndex: 2,
                profileTabIndex: 4,
                onSelectTab: onSelect,
                displayName: ctrl.profile.displayName,
                avatarUrl: ctrl.settings.accountAvatarUrl,
                apiBaseUrl: ctrl.settings.apiBaseUrl,
                themeMode: ctrl.settings.themeMode,
                onSelectThemeMode: ctrl.setThemeMode,
              ),
            ),
        ],
      ),
    );
  }
}

class _SplashOverlay extends StatelessWidget {
  final VoidCallback onTapSkip;

  const _SplashOverlay({required this.onTapSkip});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final extra = context.polandColors;

    return GestureDetector(
      onTap: onTapSkip,
      child: Material(
        color: isDark ? PolandColors.bgDark : PolandColors.bgLight,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? PolandColors.surfaceDark : PolandColors.surfaceLight,
                  border: Border.all(color: extra.glassBorder, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: extra.glassShadow,
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const AnimatedPolandPanda(
                  mood: PandaMood.eatingBamboo,
                  size: 196,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'مِسترا',
                style: context.tt.displaySmall?.copyWith(
                  color: context.cs.onSurface,
                  fontWeight: FontWeight.w800,
                  fontSize: 38,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'همراه هوشمند یادگیری با اُرا ✨',
                style: context.tt.titleMedium?.copyWith(
                  color: extra.onMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
