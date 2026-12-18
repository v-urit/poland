import 'dart:async';
import 'ui/screens/membership.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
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
    if (kDebugMode) debugPrint('Mestra async error (${error.runtimeType})\n$stack');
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
        ChangeNotifierProvider(create: (context) {
          final learner = context.read<PolandController>();
          final coach = CoachController();
          coach.addListener(() {
            learner.syncPaidAccount(coach.quotaStatus.isPaid ? coach.accountKey : '');
          });
          return coach;
        }),
      ],
      child: const PolandApp(),
    );
  }
}

class PolandApp extends StatelessWidget {
  const PolandApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.select<PolandController, ThemeModeSetting>((c) => c.settings.themeMode);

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
      themeMode: theme.toFlutterThemeMode(),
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
  Object? _lastCoachSettings;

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
    _splashTimer = Timer(const Duration(milliseconds: 850), _dismissSplash);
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

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (ctrl.isReady && !identical(_lastCoachSettings, ctrl.settings)) {
      _lastCoachSettings = ctrl.settings;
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
    if (ctrl.startupFailed) {
      content = Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.refresh_rounded, size: 44),
                  const SizedBox(height: 16),
                  Text('بارگذاری درس‌ها کامل نشد', style: context.tt.titleLarge),
                  const SizedBox(height: 12),
                  const Text('دوباره تلاش کن. اگر مشکل ادامه داشت، برنامه را ببند و باز کن.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: ctrl.init, child: const Text('تلاش دوباره')),
                ],
              ),
            ),
          ),
        ),
      );
    } else if (!ctrl.isReady) {
      content = const Scaffold(
        body: PolandSectionLoadingView(
          titleFa: 'در حال آماده‌سازی مسیر یادگیری...',
          subtitleFa: 'در حال بارگذاری دوره‌ها، پیشرفت و تنظیمات شما',
        ),
      );
    } else if (ctrl.shouldShowAuthOnboarding) {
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
        ExcludeSemantics(
          excluding: !reduceMotion && _showSplash && !ctrl.startupFailed,
          child: TickerMode(
            enabled: reduceMotion || !_showSplash || ctrl.startupFailed,
            child: content,
          ),
        ),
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
        if (!_splashRemoved && !reduceMotion && !ctrl.startupFailed)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_showSplash,
              child: AnimatedOpacity(
                opacity: _showSplash ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                onEnd: () {
                  if (!_showSplash && mounted) {
                    setState(() => _splashRemoved = true);
                  }
                },
                child: _SplashOverlay(onTapSkip: _dismissSplash),
              ),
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
    MembershipGate(child: CoachScreen()),
    QuestsShopScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final clampedTab = selectedIndex.clamp(0, _tabs.length - 1);
    final hasActiveChat = clampedTab == 2 && ctrl.unlimitedHearts &&
        context.select<CoachController, bool>((c) => c.activeConversation != null);

    final body = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: IndexedStack(
          index: clampedTab,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              _RetainedTab(selected: clampedTab == i, child: _tabs[i]),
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

/// Mount a tab on first visit, then keep its scroll position and form state.
/// Only the incoming page animates, so rapid taps cannot stack transitions.
class _RetainedTab extends StatefulWidget {
  final bool selected;
  final Widget child;
  const _RetainedTab({required this.selected, required this.child});

  @override
  State<_RetainedTab> createState() => _RetainedTabState();
}

class _RetainedTabState extends State<_RetainedTab> with SingleTickerProviderStateMixin {
  late final AnimationController _enter;
  late bool _visited;

  @override
  void initState() {
    super.initState();
    _visited = widget.selected;
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(_RetainedTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected == oldWidget.selected) return;
    if (widget.selected) {
      _visited = true;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _enter.forward(from: 0);
        return;
      }
    }
    _enter.value = 1;
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visited) return const SizedBox.shrink();
    final eased = _enter.drive(CurveTween(curve: Curves.easeOutCubic));
    return TickerMode(
      enabled: widget.selected,
      child: ExcludeFocus(
        excluding: !widget.selected,
        child: FadeTransition(
          opacity: eased.drive(Tween<double>(begin: 0.78, end: 1)),
          child: SlideTransition(
            position: eased.drive(Tween<Offset>(begin: const Offset(0, 0.012), end: Offset.zero)),
            child: widget.child,
          ),
        ),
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
      behavior: HitTestBehavior.opaque,
      child: Material(
        color: isDark ? PolandColors.bgDark : PolandColors.bgLight,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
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
      ),
    );
  }
}
