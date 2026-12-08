import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'data/curriculum/curriculum_repository.dart';
import 'data/models/models.dart';
import 'system/audio_feedback_manager.dart';
import 'ui/components/animated_poland_panda.dart';
import 'ui/components/poland_loading_views.dart';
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
      title: 'پولند',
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

class _NavDest {
  final String titleFa;
  final IconData selectedIcon;
  final IconData unselectedIcon;

  const _NavDest(this.titleFa, this.selectedIcon, this.unselectedIcon);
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

  static const _destinations = <_NavDest>[
    _NavDest('یادگیری', Icons.explore, Icons.explore_outlined),
    _NavDest('لیگ', Icons.emoji_events, Icons.emoji_events_outlined),
    _NavDest('مربی', Icons.psychology, Icons.psychology_outlined),
    _NavDest('ماموریت', Icons.storefront, Icons.storefront_outlined),
    _NavDest('پروفایل', Icons.person, Icons.person_outlined),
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
    } else if (ctrl.shouldShowAuthOnboarding && ctrl.activeSession == null) {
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
                destinations: _destinations,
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
        if (ctrl.goldenCelebrationTitle != null)
          GoldenCelebrationOverlay(
            lessonTitleFa: ctrl.goldenCelebrationTitle!,
            onDismiss: ctrl.dismissGoldenCelebration,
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
  final List<_NavDest> destinations;

  const _MainTabbedScaffold({
    required this.selectedIndex,
    required this.onSelect,
    required this.destinations,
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
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 600;
    final bg = Theme.of(context).scaffoldBackgroundColor;

    final clampedTab = selectedIndex.clamp(0, _tabs.length - 1);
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

    if (useRail) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                backgroundColor: bg,
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelect,
                labelType: NavigationRailLabelType.all,
                indicatorColor: context.cs.secondaryContainer,
                selectedIconTheme: const IconThemeData(color: PolandColors.duoSkyBlue),
                selectedLabelTextStyle: context.tt.labelSmall?.copyWith(
                  color: PolandColors.duoSkyBlue,
                  fontWeight: FontWeight.w800,
                ),
                destinations: destinations
                    .map(
                      (d) => NavigationRailDestination(
                        icon: Icon(d.unselectedIcon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.titleFa),
                      ),
                    )
                    .toList(),
              ),
              VerticalDivider(width: 2, thickness: 2, color: context.polandColors.border),
              Expanded(child: body),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(height: 2, thickness: 2, color: context.polandColors.border),
          NavigationBar(
            backgroundColor: bg,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelect,
            indicatorColor: context.cs.secondaryContainer,
            destinations: destinations
                .map(
                  (d) => NavigationDestination(
                    icon: Icon(d.unselectedIcon, color: context.cs.onSurfaceVariant),
                    selectedIcon: Icon(d.selectedIcon, color: PolandColors.duoSkyBlue),
                    label: d.titleFa,
                  ),
                )
                .toList(),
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
    return GestureDetector(
      onTap: onTapSkip,
      child: Material(
        color: PolandColors.duoGreen,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AnimatedPolandPanda(
                mood: PandaMood.eatingBamboo,
                size: 230,
              ),
              const SizedBox(height: 16),
              Text(
                'پولند',
                style: context.tt.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 38,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'یادگیری زبان با پاندای بامبوخور 🎋',
                style: context.tt.titleMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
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
