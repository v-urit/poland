import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/models.dart';
import '../theme/poland_colors.dart';
import 'profile_avatar.dart';

/// Destination descriptor for the primary Liquid Glass navigation strip.
class LiquidTabDestination {
  final int tabIndex;
  final String titleFa;
  final IconData selectedIcon;
  final IconData unselectedIcon;

  const LiquidTabDestination({
    required this.tabIndex,
    required this.titleFa,
    required this.selectedIcon,
    required this.unselectedIcon,
  });
}

enum _AccessoryFocus {
  collapsed,
  chat,
  profile,
}

/// Pure, deterministic layout calculator for the floating Liquid Glass tab bar.
/// Matches the 3-tab strip + dual-orb accessory capsule (`چت` + `پروفایل`) geometry.
@immutable
class ExpandableBarLayout {
  static const double maxRowWidth = 540.0;
  static const double horizontalInset = 16.0;
  static const double barHeight = 60.0;
  static const double tabStripHeight = 52.0;
  static const double barGap = 8.0;
  static const double avatarSize = 44.0;
  static const double segmentInset = (barHeight - avatarSize) / 2.0; // 8.0
  static const double avatarGap = 8.0;
  static const double detailGap = 10.0;
  static const double minBottom = 14.0;
  static const double menuWidth = 224.0;
  static const double menuGap = 12.0;
  static const double menuRowHeight = 46.0;
  static const double menuPadding = 6.0;
  static const double menuRadius = 22.0;

  final double rowWidth;
  final double tabStripWidth;
  final double accessoryWidth;
  final double pillWidth;
  final double chatCollapsedStart;
  final double profileCollapsedStart;
  final double bottomOffset;

  const ExpandableBarLayout({
    required this.rowWidth,
    required this.tabStripWidth,
    required this.accessoryWidth,
    required this.pillWidth,
    required this.chatCollapsedStart,
    required this.profileCollapsedStart,
    required this.bottomOffset,
  });

  factory ExpandableBarLayout.resolve({
    required double screenWidth,
    required double bottomInset,
  }) {
    final safeScreen = screenWidth.isFinite && screenWidth > 0 ? screenWidth : 390.0;
    final rowWidth = math.min(
      math.max(304.0, safeScreen - horizontalInset * 2.0),
      maxRowWidth,
    );
    // Unified dual-orb accessory capsule: [8 | 44 (Chat) | 8 | 44 (Profile) | 8] = 112
    const accessoryWidth = segmentInset * 2.0 + avatarSize * 2.0 + avatarGap;
    final tabStripWidth = math.max(176.0, rowWidth - barGap - accessoryWidth);
    final pillWidth = math.max(156.0, rowWidth - barHeight * 2.0 - barGap * 2.0);
    final accessoryCollapsedStart = tabStripWidth + barGap;
    final chatCollapsedStart = accessoryCollapsedStart + segmentInset;
    final profileCollapsedStart = chatCollapsedStart + avatarSize + avatarGap;
    final bottomOffset = math.max(bottomInset, minBottom);

    return ExpandableBarLayout(
      rowWidth: rowWidth,
      tabStripWidth: tabStripWidth,
      accessoryWidth: accessoryWidth,
      pillWidth: pillWidth,
      chatCollapsedStart: chatCollapsedStart,
      profileCollapsedStart: profileCollapsedStart,
      bottomOffset: bottomOffset,
    );
  }
}

/// Floating Apple Liquid Glass Expandable Bottom Tab Bar styled with pure
/// shadcn/ui Zinc monochrome glass.
///
/// Layout:
/// - **Main Liquid Glass Pill**: 3 primary tabs (`یادگیری`, `لیگ`, `ماموریت`)
/// - **Accessory Liquid Glass Capsule**:
///   1. **Chat Orb (`چت`)** — 1 tap navigates immediately to Chat and expands the `چت` pill.
///   2. **Profile Orb (`پروفایل`)** — shows person icon (or user's actual profile photo when set);
///      1 tap navigates immediately to Profile and expands the `پروفایل` pill with quick Theme switcher.
class ExpandableLiquidTabBar extends StatefulWidget {
  final List<LiquidTabDestination> primaryTabs;
  final int selectedIndex;
  final int chatTabIndex;
  final int profileTabIndex;
  final ValueChanged<int> onSelectTab;
  final String avatarUrl;
  final String displayName;
  final String apiBaseUrl;
  final ThemeModeSetting themeMode;
  final ValueChanged<ThemeModeSetting> onSelectThemeMode;

  const ExpandableLiquidTabBar({
    super.key,
    required this.primaryTabs,
    required this.selectedIndex,
    required this.chatTabIndex,
    required this.profileTabIndex,
    required this.onSelectTab,
    required this.avatarUrl,
    required this.displayName,
    required this.apiBaseUrl,
    required this.themeMode,
    required this.onSelectThemeMode,
  });

  @override
  State<ExpandableLiquidTabBar> createState() => _ExpandableLiquidTabBarState();
}

class _ExpandableLiquidTabBarState extends State<ExpandableLiquidTabBar>
    with TickerProviderStateMixin {
  static const SpringDescription _barSpring = SpringDescription(
    mass: 0.85,
    stiffness: 270,
    damping: 22,
  );

  static const SpringDescription _menuOpenSpring = SpringDescription(
    mass: 0.6,
    stiffness: 150,
    damping: 16,
  );

  static const SpringDescription _menuCloseSpring = SpringDescription(
    mass: 0.6,
    stiffness: 160,
    damping: 22,
  );

  late final AnimationController _expansionCtrl;
  late final AnimationController _focusCtrl; // 0.0 = chat, 1.0 = profile
  late final AnimationController _menuCtrl;

  _AccessoryFocus _focus = _AccessoryFocus.collapsed;
  bool _themeMenuOpen = false;
  bool _reduceMotion = false;
  int _highlightedMenuRow = -1;
  int _lastPrimaryTabIndex = 0;

  bool get _isCollapsed => _focus == _AccessoryFocus.collapsed;

  @override
  void initState() {
    super.initState();
    if (widget.selectedIndex == widget.chatTabIndex) {
      _focus = _AccessoryFocus.chat;
    } else if (widget.selectedIndex == widget.profileTabIndex) {
      _focus = _AccessoryFocus.profile;
    } else {
      _focus = _AccessoryFocus.collapsed;
      _lastPrimaryTabIndex = widget.selectedIndex;
    }

    _expansionCtrl = AnimationController.unbounded(
      vsync: this,
      value: _isCollapsed ? 0.0 : 1.0,
    );
    _focusCtrl = AnimationController.unbounded(
      vsync: this,
      value: _focus == _AccessoryFocus.profile ? 1.0 : 0.0,
    );
    _menuCtrl = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _expansionCtrl.value = _isCollapsed ? 0.0 : 1.0;
      _focusCtrl.value = _focus == _AccessoryFocus.profile ? 1.0 : 0.0;
      _menuCtrl.value = _themeMenuOpen ? 1.0 : 0.0;
    }
  }

  @override
  void didUpdateWidget(covariant ExpandableLiquidTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      if (widget.selectedIndex == widget.chatTabIndex) {
        if (_focus != _AccessoryFocus.chat) {
          _closeMenu();
          setState(() => _focus = _AccessoryFocus.chat);
          _animateSpring(_expansionCtrl, 1.0, _barSpring);
          _animateSpring(_focusCtrl, 0.0, _barSpring);
        }
      } else if (widget.selectedIndex == widget.profileTabIndex) {
        if (_focus != _AccessoryFocus.profile) {
          _closeMenu();
          setState(() => _focus = _AccessoryFocus.profile);
          _animateSpring(_expansionCtrl, 1.0, _barSpring);
          _animateSpring(_focusCtrl, 1.0, _barSpring);
        }
      } else {
        _lastPrimaryTabIndex = widget.selectedIndex;
        if (!_isCollapsed || _themeMenuOpen) {
          _closeMenu();
          setState(() => _focus = _AccessoryFocus.collapsed);
          _animateSpring(_expansionCtrl, 0.0, _barSpring);
        }
      }
    }
  }

  @override
  void dispose() {
    _expansionCtrl.dispose();
    _focusCtrl.dispose();
    _menuCtrl.dispose();
    super.dispose();
  }

  void _animateSpring(
    AnimationController ctrl,
    double target,
    SpringDescription spring,
  ) {
    if (_reduceMotion || (ctrl.value - target).abs() < 0.001) {
      ctrl.value = target;
      return;
    }
    // Preserve velocity when reversing an in-flight transition.
    final sim = ScrollSpringSimulation(spring, ctrl.value, target, ctrl.velocity);
    ctrl.animateWith(sim);
  }

  void _onTapChatOrb() {
    HapticFeedback.lightImpact();
    _closeMenu();
    // Navigate immediately on FIRST tap
    if (widget.selectedIndex != widget.chatTabIndex) {
      widget.onSelectTab(widget.chatTabIndex);
    }
    if (_focus != _AccessoryFocus.chat) {
      setState(() => _focus = _AccessoryFocus.chat);
      _animateSpring(_expansionCtrl, 1.0, _barSpring);
      _animateSpring(_focusCtrl, 0.0, _barSpring);
    }
  }

  void _onTapProfileOrb() {
    HapticFeedback.lightImpact();
    _closeMenu();
    // Navigate immediately on FIRST tap
    if (widget.selectedIndex != widget.profileTabIndex) {
      widget.onSelectTab(widget.profileTabIndex);
    }
    if (_focus != _AccessoryFocus.profile) {
      setState(() => _focus = _AccessoryFocus.profile);
      _animateSpring(_expansionCtrl, 1.0, _barSpring);
      _animateSpring(_focusCtrl, 1.0, _barSpring);
    }
  }

  void _toggleThemeMenu() {
    HapticFeedback.selectionClick();
    if (_themeMenuOpen) {
      _closeMenu();
    } else {
      setState(() {
        _themeMenuOpen = true;
        _highlightedMenuRow = -1;
      });
      _animateSpring(_menuCtrl, 1.0, _menuOpenSpring);
    }
  }

  void _closeMenu() {
    if (!_themeMenuOpen) return;
    setState(() {
      _themeMenuOpen = false;
      _highlightedMenuRow = -1;
    });
    _animateSpring(_menuCtrl, 0.0, _menuCloseSpring);
  }

  void _collapseToTabs() {
    HapticFeedback.selectionClick();
    if (_themeMenuOpen) {
      _animateSpring(_menuCtrl, 0.0, _menuCloseSpring);
    }
    if (!_isCollapsed) {
      _animateSpring(_expansionCtrl, 0.0, _barSpring);
    }
    setState(() {
      _focus = _AccessoryFocus.collapsed;
      _themeMenuOpen = false;
      _highlightedMenuRow = -1;
    });
    if (widget.selectedIndex == widget.chatTabIndex ||
        widget.selectedIndex == widget.profileTabIndex) {
      widget.onSelectTab(_lastPrimaryTabIndex);
    }
  }

  void _handleSelectTheme(ThemeModeSetting mode) {
    HapticFeedback.selectionClick();
    widget.onSelectThemeMode(mode);
    _closeMenu();
  }

  (Color ink, Color tint, IconData icon, String labelFa) _themeAppearance(
    ThemeModeSetting mode,
    PolandExtraColors extra,
    bool isDark,
  ) {
    switch (mode) {
      case ThemeModeSetting.light:
        return (
          isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
          isDark ? const Color(0xFF2D2310) : const Color(0xFFFEF3C7),
          Icons.light_mode_rounded,
          'حالت روشن',
        );
      case ThemeModeSetting.dark:
        return (
          isDark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B),
          isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
          Icons.dark_mode_rounded,
          'حالت تاریک',
        );
      case ThemeModeSetting.system:
        return (
          extra.onlineInk,
          extra.onlineTint,
          Icons.brightness_auto_rounded,
          'سیستم',
        );
    }
  }

  IconData _lastPrimaryIcon() {
    for (final t in widget.primaryTabs) {
      if (t.tabIndex == _lastPrimaryTabIndex) return t.selectedIcon;
    }
    return widget.primaryTabs.first.selectedIcon;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.viewInsets.bottom > 80) {
      return const SizedBox.shrink();
    }

    final extra = context.polandColors;
    final cs = context.cs;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final hasCustomPhoto = widget.avatarUrl.trim().isNotEmpty;

    final safeWidth = mq.size.width - mq.padding.horizontal;
    final inset = ((safeWidth - 304) / 2).clamp(0.0, ExpandableBarLayout.horizontalInset);
    final layout = ExpandableBarLayout.resolve(
      screenWidth: safeWidth,
      bottomInset: mq.padding.bottom,
    );

    final (themeInk, themeTint, themeIcon, themeLabelFa) =
        _themeAppearance(widget.themeMode, extra, isDark);

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        // Backdrop dismiss ONLY when floating Theme Menu is open
        if (_themeMenuOpen)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeMenu,
              child: AnimatedContainer(
                duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
                color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.10),
              ),
            ),
          ),

        // Centered floating Liquid Glass stage at the bottom of the viewport
        Positioned(
          left: mq.padding.left + inset,
          right: mq.padding.right + inset,
          bottom: layout.bottomOffset,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: layout.rowWidth,
              height: ExpandableBarLayout.barHeight + 240,
              child: AnimatedBuilder(
                animation: Listenable.merge([_expansionCtrl, _focusCtrl, _menuCtrl]),
                builder: (context, _) {
                  final exp = _expansionCtrl.value.clamp(0.0, 1.0);
                  final focus = _focusCtrl.value.clamp(0.0, 1.0); // 0 = chat, 1 = profile
                  final menuT = _menuCtrl.value.clamp(0.0, 1.06);
                  final menuClamped = menuT.clamp(0.0, 1.0);

                  final navWidth = lerpDouble(
                    layout.tabStripWidth,
                    ExpandableBarLayout.barHeight,
                    exp,
                  )!;

                  // Unified accessory glass behind both orbs in collapsed state
                  final accStart = lerpDouble(
                    layout.tabStripWidth + ExpandableBarLayout.barGap,
                    ExpandableBarLayout.barHeight + ExpandableBarLayout.barGap,
                    exp,
                  )!;
                  final accWidth = lerpDouble(
                    layout.accessoryWidth,
                    layout.rowWidth -
                        ExpandableBarLayout.barHeight -
                        ExpandableBarLayout.barGap,
                    exp,
                  )!;

                  // Chat Orb <-> Expanded Chat Glass Pill
                  const chatExpandedStart =
                      ExpandableBarLayout.barHeight + ExpandableBarLayout.barGap;
                  final chatExpandedWidth = lerpDouble(
                    layout.pillWidth,
                    ExpandableBarLayout.barHeight,
                    focus,
                  )!;
                  final chatStart = lerpDouble(
                    layout.chatCollapsedStart,
                    chatExpandedStart,
                    exp,
                  )!;
                  final chatWidth = lerpDouble(
                    ExpandableBarLayout.avatarSize,
                    chatExpandedWidth,
                    exp,
                  )!;

                  // Profile Orb <-> Expanded Profile Glass Pill
                  final profExpandedStart = lerpDouble(
                    layout.rowWidth - ExpandableBarLayout.barHeight,
                    ExpandableBarLayout.barHeight * 2.0 + ExpandableBarLayout.barGap * 2.0,
                    focus,
                  )!;
                  final profExpandedWidth = lerpDouble(
                    ExpandableBarLayout.barHeight,
                    layout.pillWidth,
                    focus,
                  )!;
                  final profStart = lerpDouble(
                    layout.profileCollapsedStart,
                    profExpandedStart,
                    exp,
                  )!;
                  final profWidth = lerpDouble(
                    ExpandableBarLayout.avatarSize,
                    profExpandedWidth,
                    exp,
                  )!;

                  final orbInsetShift = lerpDouble(0.0, ExpandableBarLayout.segmentInset, exp)!;

                  final stripOpacity = (1.0 - exp * 1.5).clamp(0.0, 1.0);
                  final collapsedIconOpacity = ((exp - 0.35) / 0.65).clamp(0.0, 1.0);
                  // Spring progress can reverse mid-frame. Only mount details
                  // once the actual segment fits its avatar, text and action.
                  const detailStart = ExpandableBarLayout.segmentInset +
                      ExpandableBarLayout.avatarSize + ExpandableBarLayout.detailGap;
                  double reveal(double width, double reserved) =>
                      ((width - detailStart - reserved) / 36).clamp(0.0, 1.0);
                  final chatDetailOpacity = reveal(chatWidth, 12);
                  final profDetailOpacity = reveal(profWidth, 8 + 6 + 40);
                  final presenceDotScale = (1.0 - profDetailOpacity).clamp(0.0, 1.0);

                  double toLeft(double start, double width) =>
                      isRtl ? (layout.rowWidth - start - width) : start;

                  final menuStart = (layout.rowWidth - ExpandableBarLayout.menuWidth)
                      .clamp(0.0, math.max(0.0, layout.rowWidth - ExpandableBarLayout.menuWidth))
                      .toDouble();
                  final menuLeft = toLeft(menuStart, ExpandableBarLayout.menuWidth);

                  final isChatSelected = widget.selectedIndex == widget.chatTabIndex;
                  final isProfileSelected = widget.selectedIndex == widget.profileTabIndex;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Floating Theme Menu (Light / Dark / System)
                      if (menuClamped > 0.01)
                        Positioned(
                          left: menuLeft,
                          bottom: ExpandableBarLayout.barHeight +
                              ExpandableBarLayout.menuGap -
                              (1.0 - menuClamped) * 16.0,
                          width: ExpandableBarLayout.menuWidth,
                          child: Opacity(
                            opacity: menuClamped,
                            child: Transform.scale(
                              scale: lerpDouble(0.88, 1.0, menuT.clamp(0.0, 1.04))!,
                              alignment: isRtl
                                  ? Alignment.bottomLeft
                                  : Alignment.bottomRight,
                              child: _FloatingThemeMenu(
                                themeMode: widget.themeMode,
                                highlightedIndex: _highlightedMenuRow,
                                onHighlightChanged: (idx) {
                                  if (idx != _highlightedMenuRow) {
                                    setState(() => _highlightedMenuRow = idx);
                                  }
                                },
                                onSelectTheme: _handleSelectTheme,
                              ),
                            ),
                          ),
                        ),

                      // 2. Navigation Segment (3-Tab Strip <-> Collapsed Back-to-Tabs Orb)
                      Positioned(
                        left: toLeft(0, navWidth),
                        bottom: 0,
                        width: navWidth,
                        height: ExpandableBarLayout.barHeight,
                        child: _LiquidGlassSurface(
                          radius: ExpandableBarLayout.barHeight / 2.0,
                          visible: true,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (stripOpacity > 0.02)
                                IgnorePointer(
                                  ignoring: !_isCollapsed,
                                  child: Opacity(
                                    opacity: stripOpacity,
                                    child: Padding(
                                      padding: const EdgeInsets.all(4.0),
                                      child: _GlassTabStrip(
                                        tabs: widget.primaryTabs,
                                        selectedTabIndex: widget.selectedIndex,
                                        onSelect: (tabIdx) {
                                          HapticFeedback.selectionClick();
                                          _closeMenu();
                                          widget.onSelectTab(tabIdx);
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              if (collapsedIconOpacity > 0.02)
                                IgnorePointer(
                                  ignoring: _isCollapsed,
                                  child: Opacity(
                                    opacity: collapsedIconOpacity,
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        key: const Key('expandable_tab_collapse_btn'),
                                        onTap: _collapseToTabs,
                                        customBorder: const CircleBorder(),
                                        child: SizedBox(
                                          width: ExpandableBarLayout.barHeight,
                                          height: ExpandableBarLayout.barHeight,
                                          child: Center(
                                            child: Icon(
                                              _lastPrimaryIcon(),
                                              size: 22,
                                              color: cs.onSurface,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // 3. Shared Accessory Capsule Glass (visible in collapsed state behind Chat + Profile)
                      if (exp < 0.92)
                        Positioned(
                          left: toLeft(accStart, accWidth),
                          bottom: 0,
                          width: accWidth,
                          height: ExpandableBarLayout.barHeight,
                          child: IgnorePointer(
                            child: _LiquidGlassSurface(
                              radius: ExpandableBarLayout.barHeight / 2.0,
                              visible: true,
                              opacityOverride: (1.0 - exp * 1.45).clamp(0.0, 1.0),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),

                      // 4. Chat Segment (Chat Orb beside Profile <-> Expanded "چت" Glass Pill)
                      Positioned(
                        left: toLeft(chatStart, chatWidth),
                        bottom: 0,
                        width: chatWidth,
                        height: ExpandableBarLayout.barHeight,
                        child: _LiquidGlassSurface(
                          radius: ExpandableBarLayout.barHeight / 2.0,
                          visible: exp > 0.08,
                          opacityOverride: exp,
                          child: GestureDetector(
                            key: const Key('expandable_tab_chat_orb'),
                            behavior: HitTestBehavior.opaque,
                            onTap: _onTapChatOrb,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                if (chatDetailOpacity > 0.02)
                                  Positioned.directional(
                                    textDirection: Directionality.of(context),
                                    start: detailStart,
                                    end: 12,
                                    top: 0,
                                    bottom: 0,
                                    child: Opacity(
                                      opacity: chatDetailOpacity,
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'چت',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: cs.onSurface,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            'گفتگو و تمرین',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.labelSmall?.copyWith(
                                              color: extra.onMuted,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                Positioned.directional(
                                  textDirection: Directionality.of(context),
                                  start: orbInsetShift,
                                  top: ExpandableBarLayout.segmentInset,
                                  child: Container(
                                    width: ExpandableBarLayout.avatarSize,
                                    height: ExpandableBarLayout.avatarSize,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isChatSelected
                                          ? (isDark
                                              ? const Color(0xFFFAFAFA)
                                              : const Color(0xFF18181B))
                                          : (isDark
                                              ? const Color(0xFF27272A)
                                              : const Color(0xFFE4E4E7)),
                                      border: Border.all(
                                        color: isChatSelected
                                            ? (isDark
                                                ? const Color(0xFFFAFAFA)
                                                : const Color(0xFF18181B))
                                            : (isDark
                                                ? const Color(0xFF3F3F46)
                                                : const Color(0xFFD4D4D8)),
                                        width: isChatSelected ? 1.5 : 1.0,
                                      ),
                                    ),
                                    child: Center(
                                      child: _ChatBubbleIcon(
                                        size: 21,
                                        color: isChatSelected
                                            ? (isDark
                                                ? const Color(0xFF09090B)
                                                : const Color(0xFFFAFAFA))
                                            : (isDark
                                                ? const Color(0xFFFAFAFA)
                                                : const Color(0xFF18181B)),
                                        dotColor: isChatSelected
                                            ? (isDark
                                                ? const Color(0xFFFAFAFA)
                                                : const Color(0xFF18181B))
                                            : (isDark
                                                ? const Color(0xFF27272A)
                                                : const Color(0xFFE4E4E7)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 5. Profile Segment (Profile Orb <-> Expanded "پروفایل" Glass Pill + Theme Button)
                      Positioned(
                        left: toLeft(profStart, profWidth),
                        bottom: 0,
                        width: profWidth,
                        height: ExpandableBarLayout.barHeight,
                        child: _LiquidGlassSurface(
                          radius: ExpandableBarLayout.barHeight / 2.0,
                          visible: exp > 0.08,
                          opacityOverride: exp,
                          child: GestureDetector(
                            key: const Key('expandable_tab_profile_orb'),
                            behavior: HitTestBehavior.opaque,
                            onTap: _onTapProfileOrb,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                if (profDetailOpacity > 0.02)
                                  Positioned.directional(
                                    textDirection: Directionality.of(context),
                                    start: detailStart,
                                    end: 8,
                                    top: 0,
                                    bottom: 0,
                                    child: Opacity(
                                      opacity: profDetailOpacity,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'پروفایل',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: context.tt.titleSmall?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color: cs.onSurface,
                                                    height: 1.2,
                                                  ),
                                                ),
                                                const SizedBox(height: 1),
                                                Text(
                                                  themeLabelFa,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: context.tt.labelSmall?.copyWith(
                                                    color: extra.onMuted,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          _CircularGlassActionButton(
                                            key: const Key('expandable_theme_menu_btn'),
                                            icon: themeIcon,
                                            inkColor: themeInk,
                                            tintColor: themeTint,
                                            isActive: _themeMenuOpen,
                                            onTap: _toggleThemeMenu,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                Positioned.directional(
                                  textDirection: Directionality.of(context),
                                  start: orbInsetShift,
                                  top: ExpandableBarLayout.segmentInset,
                                  child: SizedBox(
                                    width: ExpandableBarLayout.avatarSize,
                                    height: ExpandableBarLayout.avatarSize,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        if (hasCustomPhoto)
                                          PolandProfileAvatar(
                                            key: const Key('expandable_profile_photo'),
                                            avatarUrl: widget.avatarUrl,
                                            displayName: widget.displayName,
                                            apiBaseUrl: widget.apiBaseUrl,
                                            size: ExpandableBarLayout.avatarSize,
                                            borderColor: isProfileSelected
                                                ? extra.accent
                                                : extra.glassBorder,
                                          )
                                        else
                                          Container(
                                            key: const Key('expandable_profile_default_icon'),
                                            width: ExpandableBarLayout.avatarSize,
                                            height: ExpandableBarLayout.avatarSize,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isProfileSelected
                                                  ? (isDark
                                                      ? const Color(0xFFFAFAFA)
                                                      : const Color(0xFF18181B))
                                                  : (isDark
                                                      ? const Color(0xFF27272A)
                                                      : const Color(0xFFE4E4E7)),
                                              border: Border.all(
                                                color: isProfileSelected
                                                    ? (isDark
                                                        ? const Color(0xFFFAFAFA)
                                                        : const Color(0xFF18181B))
                                                    : (isDark
                                                        ? const Color(0xFF3F3F46)
                                                        : const Color(0xFFD4D4D8)),
                                                width: isProfileSelected ? 1.5 : 1.0,
                                              ),
                                            ),
                                            child: Icon(
                                              isProfileSelected
                                                  ? Icons.person_rounded
                                                  : Icons.person_outline_rounded,
                                              size: 21,
                                              color: isProfileSelected
                                                  ? (isDark
                                                      ? const Color(0xFF09090B)
                                                      : const Color(0xFFFAFAFA))
                                                  : (isDark
                                                      ? const Color(0xFFFAFAFA)
                                                      : const Color(0xFF18181B)),
                                            ),
                                          ),
                                        if (presenceDotScale > 0.05)
                                          Positioned.directional(
                                            textDirection: Directionality.of(context),
                                            end: -2,
                                            bottom: -2,
                                            child: Transform.scale(
                                              scale: presenceDotScale,
                                              child: Container(
                                                width: 18,
                                                height: 18,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: extra.ring,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: extra.glassShadow,
                                                      blurRadius: 4,
                                                      offset: const Offset(0, 1),
                                                    ),
                                                  ],
                                                ),
                                                padding: const EdgeInsets.all(2),
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: themeTint,
                                                  ),
                                                  child: Icon(
                                                    themeIcon,
                                                    size: 10,
                                                    color: themeInk,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Android uses the existing tinted panel without sampling the page behind
/// it. This avoids reading stale frames during rapid tab switches.
class _NavigationSurface extends StatelessWidget {
  final ImageFilter filter;
  final Widget child;

  const _NavigationSurface({required this.filter, required this.child});

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.android) return child;
    return BackdropFilter(filter: filter, child: child);
  }
}

class _LiquidGlassSurface extends StatelessWidget {
  final double radius;
  final bool visible;
  final double opacityOverride;
  final Widget child;

  const _LiquidGlassSurface({
    required this.radius,
    required this.visible,
    this.opacityOverride = 1.0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final extra = context.polandColors;
    final isDark = context.isDark;
    final effectiveOpacity = visible ? opacityOverride.clamp(0.0, 1.0) : 0.0;

    if (effectiveOpacity <= 0.01) return child;

    final borderRadius = BorderRadius.circular(radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: extra.glassShadow.withValues(
              alpha: extra.glassShadow.a * effectiveOpacity,
            ),
            blurRadius: isDark ? 24 : 18,
            offset: const Offset(0, 8),
            spreadRadius: isDark ? -2 : -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: _NavigationSurface(
          filter: ImageFilter.blur(
            sigmaX: 22.0 * effectiveOpacity,
            sigmaY: 22.0 * effectiveOpacity,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        const Color(0xFF18181B).withValues(alpha: 0.90 * effectiveOpacity),
                        const Color(0xFF111113).withValues(alpha: 0.92 * effectiveOpacity),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.92 * effectiveOpacity),
                        const Color(0xFFFAFAFA).withValues(alpha: 0.86 * effectiveOpacity),
                      ],
              ),
              border: Border.all(
                color: extra.glassBorder.withValues(
                  alpha: extra.glassBorder.a * effectiveOpacity,
                ),
                width: 1.0,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _GlassTabStrip extends StatelessWidget {
  final List<LiquidTabDestination> tabs;
  final int selectedTabIndex;
  final ValueChanged<int> onSelect;

  const _GlassTabStrip({
    required this.tabs,
    required this.selectedTabIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final extra = context.polandColors;
    final activePos = tabs.indexWhere((t) => t.tabIndex == selectedTabIndex);
    final hasActiveInStrip = activePos >= 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = constraints.maxWidth / tabs.length;
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        final pillLeft = hasActiveInStrip
            ? (isRtl
                ? (tabs.length - 1 - activePos) * itemWidth
                : activePos * itemWidth)
            : 0.0;

        return Stack(
          children: [
            if (hasActiveInStrip)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                left: pillLeft,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: extra.tabSelection,
                    borderRadius: BorderRadius.circular(
                      ExpandableBarLayout.tabStripHeight / 2.0,
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: _GlassTabButton(
                      destination: tabs[i],
                      selected: i == activePos,
                      activeColor: extra.accent,
                      inactiveColor: extra.onMuted,
                      onTap: () => onSelect(tabs[i].tabIndex),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _GlassTabButton extends StatelessWidget {
  final LiquidTabDestination destination;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _GlassTabButton({
    required this.destination,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.06 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: Icon(
                selected ? destination.selectedIcon : destination.unselectedIcon,
                size: 20,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              destination.titleFa,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.tt.labelSmall?.copyWith(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularGlassActionButton extends StatelessWidget {
  final IconData icon;
  final Color inkColor;
  final Color tintColor;
  final bool isActive;
  final VoidCallback onTap;

  const _CircularGlassActionButton({
    super.key,
    required this.icon,
    required this.inkColor,
    required this.tintColor,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tintColor,
          border: Border.all(
            color: isActive ? inkColor : inkColor.withValues(alpha: 0.25),
            width: isActive ? 1.5 : 1.0,
          ),
        ),
        child: Center(
          child: Icon(
            icon,
            size: 18,
            color: inkColor,
          ),
        ),
      ),
    );
  }
}

class _FloatingThemeMenu extends StatelessWidget {
  final ThemeModeSetting themeMode;
  final int highlightedIndex;
  final ValueChanged<int> onHighlightChanged;
  final ValueChanged<ThemeModeSetting> onSelectTheme;

  const _FloatingThemeMenu({
    required this.themeMode,
    required this.highlightedIndex,
    required this.onHighlightChanged,
    required this.onSelectTheme,
  });

  int _resolveRow(double dy, int count) {
    final idx = ((dy - ExpandableBarLayout.menuPadding) /
            ExpandableBarLayout.menuRowHeight)
        .floor();
    if (idx < 0 || idx >= count) return -1;
    return idx;
  }

  @override
  Widget build(BuildContext context) {
    final extra = context.polandColors;
    final cs = context.cs;
    final isDark = context.isDark;

    final rows = <_ThemeRowItem>[
      _ThemeRowItem(
        keyName: 'menu_theme_light',
        label: 'حالت روشن',
        icon: Icons.light_mode_rounded,
        ink: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
        tint: isDark ? const Color(0xFF2D2310) : const Color(0xFFFEF3C7),
        selected: themeMode == ThemeModeSetting.light,
        onTap: () => onSelectTheme(ThemeModeSetting.light),
      ),
      _ThemeRowItem(
        keyName: 'menu_theme_dark',
        label: 'حالت تاریک',
        icon: Icons.dark_mode_rounded,
        ink: isDark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B),
        tint: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
        selected: themeMode == ThemeModeSetting.dark,
        onTap: () => onSelectTheme(ThemeModeSetting.dark),
      ),
      _ThemeRowItem(
        keyName: 'menu_theme_system',
        label: 'هماهنگ با سیستم',
        icon: Icons.brightness_auto_rounded,
        ink: extra.onlineInk,
        tint: extra.onlineTint,
        selected: themeMode == ThemeModeSetting.system,
        onTap: () => onSelectTheme(ThemeModeSetting.system),
      ),
    ];

    final radius = BorderRadius.circular(ExpandableBarLayout.menuRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: extra.glassShadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: _NavigationSurface(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.all(ExpandableBarLayout.menuPadding),
            decoration: BoxDecoration(
              borderRadius: radius,
              color: isDark
                  ? PolandColors.surfaceDark.withValues(alpha: 0.95)
                  : PolandColors.surfaceLight.withValues(alpha: 0.96),
              border: Border.all(color: extra.glassBorder, width: 1.0),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onPanStart: (d) =>
                  onHighlightChanged(_resolveRow(d.localPosition.dy, rows.length)),
              onPanUpdate: (d) =>
                  onHighlightChanged(_resolveRow(d.localPosition.dy, rows.length)),
              onPanEnd: (_) {
                if (highlightedIndex >= 0 && highlightedIndex < rows.length) {
                  rows[highlightedIndex].onTap();
                }
                onHighlightChanged(-1);
              },
              onPanCancel: () => onHighlightChanged(-1),
              child: Stack(
                children: [
                  if (highlightedIndex >= 0 && highlightedIndex < rows.length)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOutCubic,
                      left: 0,
                      right: 0,
                      top: highlightedIndex * ExpandableBarLayout.menuRowHeight,
                      height: ExpandableBarLayout.menuRowHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: extra.surfaceFill,
                          borderRadius: BorderRadius.circular(
                            (highlightedIndex == 0 || highlightedIndex == rows.length - 1)
                                ? ExpandableBarLayout.menuRadius -
                                    ExpandableBarLayout.menuPadding
                                : 12,
                          ),
                        ),
                      ),
                    ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < rows.length; i++)
                        GestureDetector(
                          key: Key(rows[i].keyName),
                          behavior: HitTestBehavior.opaque,
                          onTap: rows[i].onTap,
                          child: SizedBox(
                            height: ExpandableBarLayout.menuRowHeight,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: rows[i].tint,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        rows[i].icon,
                                        size: 14,
                                        color: rows[i].ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      rows[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.tt.titleSmall?.copyWith(
                                        fontWeight: rows[i].selected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (rows[i].selected)
                                    Icon(
                                      Icons.check_rounded,
                                      size: 17,
                                      color: extra.accent,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeRowItem {
  final String keyName;
  final String label;
  final IconData icon;
  final Color ink;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeRowItem({
    required this.keyName,
    required this.label,
    required this.icon,
    required this.ink,
    required this.tint,
    required this.selected,
    required this.onTap,
  });
}

/// Custom high-contrast solid chat bubble icon with 3 crisp message dots.
/// Painted directly via Canvas so it stays razor-sharp in Light & Dark modes.
class _ChatBubbleIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color dotColor;

  const _ChatBubbleIcon({
    required this.size,
    required this.color,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ChatBubblePainter(
        color: color,
        dotColor: dotColor,
      ),
    );
  }
}

class _ChatBubblePainter extends CustomPainter {
  final Color color;
  final Color dotColor;

  const _ChatBubblePainter({
    required this.color,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final cx = 12.2 * s;
    final cy = 11.4 * s;
    final r = 8.4 * s;

    const startDeg = 152.0;
    const sweepDeg = 330.0;
    const startRad = startDeg * math.pi / 180.0;
    const sweepRad = sweepDeg * math.pi / 180.0;

    final startX = cx + r * math.cos(startRad);
    final startY = cy + r * math.sin(startRad);
    final tailTipX = 3.5 * s;
    final tailTipY = 20.0 * s;

    final path = Path()
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        startRad,
        sweepRad,
        false,
      )
      ..quadraticBezierTo(5.5 * s, 19.6 * s, tailTipX, tailTipY)
      ..quadraticBezierTo(4.0 * s, 18.0 * s, startX, startY)
      ..close();

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(path, fillPaint);

    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final dotR = 1.25 * s;
    canvas.drawCircle(Offset(8.5 * s, 11.4 * s), dotR, dotPaint);
    canvas.drawCircle(Offset(12.2 * s, 11.4 * s), dotR, dotPaint);
    canvas.drawCircle(Offset(15.9 * s, 11.4 * s), dotR, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _ChatBubblePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dotColor != dotColor;
}
