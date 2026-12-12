import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/local/poland_entities.dart';
import '../../data/models/models.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/league_trophy_badge.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

class LeaguesSocialScreen extends StatefulWidget {
  const LeaguesSocialScreen({super.key});

  @override
  State<LeaguesSocialScreen> createState() => _LeaguesSocialScreenState();
}

class _LeaguesSocialScreenState extends State<LeaguesSocialScreen> {
  int _tab = 0; // 0 = Weekly League, 1 = Friends

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final tier = ctrl.currentLeagueTier;
    final nextTier = tier.nextTier();
    final members = List<SocialMemberEntity>.from(ctrl.socialMembers)
      ..sort((a, b) => b.weeklyXp.compareTo(a.weeklyXp));
    final friends = members.where((m) => m.isFriend || m.isCurrentUser).toList();

    final progressToNext = nextTier == null
        ? 1.0
        : ((ctrl.profile.weeklyXp - tier.minWeeklyXp) /
                (nextTier.minWeeklyXp - tier.minWeeklyXp))
            .clamp(0.0, 1.0);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('لیگ‌های هفتگی و دوستان', style: context.tt.headlineMedium),
                const SizedBox(height: 14),
                // 10-League Trophy Ladder
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: LeagueTier.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      final t = LeagueTier.values[idx];
                      final isCurrent = t == tier;
                      final locked = t.order > tier.order;
                      return Container(
                        width: 74,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? Color(t.accentHex).withValues(alpha: 0.16)
                              : context.cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isCurrent ? Color(t.accentHex) : context.polandColors.border,
                            width: isCurrent ? 2.5 : 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            LeagueTrophyBadge(
                              tier: t,
                              size: isCurrent ? 48 : 40,
                              locked: locked,
                              isCurrent: isCurrent,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.titleFa.replaceFirst('لیگ ', ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.labelSmall?.copyWith(
                                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                // Active League Summary Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.polandColors.border, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          LeagueTrophyBadge(tier: tier, size: 52, isCurrent: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tier.titleFa, style: context.tt.titleLarge),
                                Text(
                                  nextTier != null
                                      ? 'امتیاز هفتگی: ${ctrl.profile.weeklyXp} / ${nextTier.minWeeklyXp} XP تا ${nextTier.titleFa}'
                                      : 'بالاترین لیگ مِسترا! (${ctrl.profile.weeklyXp} XP هفتگی)',
                                  style: context.tt.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DuolingoProgressBar(
                        progress: progressToNext,
                        color: Color(tier.accentHex),
                        height: 12,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('جدول لیگ هفتگی')),
                    ButtonSegment(value: 1, label: Text('دوستان من')),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (s) => setState(() => _tab = s.first),
                ),
              ],
            ),
          ),
        ),

        if (_tab == 1)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.polandColors.border, width: 1.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('کد دوستی تو:', style: context.tt.labelSmall),
                          Text(
                            ctrl.profile.friendCode,
                            style: context.tt.titleLarge?.copyWith(color: context.cs.onSurface),
                          ),
                        ],
                      ),
                    ),
                    TactileButton(
                      text: 'افزودن دوست',
                      height: 44,
                      backgroundColor: context.cs.primary,
                      shadowColor: context.isDark
                          ? const Color(0xFFD4D4D8)
                          : const Color(0xFF09090B),
                      textColor: context.cs.onPrimary,
                      onPressed: () => _showAddFriendDialog(context, ctrl),
                    ),
                  ],
                ),
              ),
            ),
          ),

        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
          sliver: SliverList.builder(
            itemCount: (_tab == 0 ? members : friends).length,
            itemBuilder: (context, idx) {
              final list = _tab == 0 ? members : friends;
              final m = list[idx];
              final rank = idx + 1;
              return Column(
                children: [
                  if (_tab == 0 && idx == 3)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: context.polandColors.onlineInk.withValues(alpha: 0.55),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '▲ منطقه صعود به لیگ بعدی ▲',
                              style: context.tt.labelSmall?.copyWith(
                                color: context.polandColors.onlineInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: context.polandColors.onlineInk.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: m.isCurrentUser
                          ? context.cs.surfaceContainerHighest
                          : context.cs.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: m.isCurrentUser
                            ? context.cs.primary
                            : context.polandColors.border,
                        width: m.isCurrentUser ? 2 : 1.3,
                      ),
                    ),
                    child: Row(
                      children: [
                        RankCupBadge(rank: rank, size: 34),
                        const SizedBox(width: 10),
                        CircleAvatar(
                          backgroundColor: Color(m.avatarColorHex),
                          foregroundColor: Colors.white,
                          child: Text(
                            m.name.isNotEmpty ? m.name.substring(0, 1) : 'پ',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.isCurrentUser ? '${m.name} (شما)' : m.name,
                                style: context.tt.titleSmall,
                              ),
                              Text('🔥 ${m.streakDays} روز استریک', style: context.tt.labelSmall),
                            ],
                          ),
                        ),
                        if (_tab == 1 && !m.isCurrentUser)
                          IconButton(
                            onPressed: () => ctrl.nudgeFriend(m),
                            tooltip: 'تلنگر انگیزشی',
                            icon: const Icon(Icons.notifications_active_rounded,
                                color: PolandColors.streakFlame),
                          ),
                        Text(
                          '${m.weeklyXp} XP',
                          style: context.tt.titleSmall?.copyWith(
                            color: context.polandColors.idleInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }

  void _showAddFriendDialog(BuildContext context, PolandController ctrl) {
    final codeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('افزودن دوست جدید 🤝'),
        content: TextField(
          controller: codeCtrl,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'کد دوستی (مثلاً PLD-7312)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('انصراف')),
          FilledButton(
            onPressed: () {
              final code = codeCtrl.text.trim();
              Navigator.of(ctx).pop();
              if (code.isNotEmpty) ctrl.addFriend(code);
            },
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
  }
}
