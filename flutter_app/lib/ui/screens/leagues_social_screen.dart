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
    final friends = members.where((m) => m.isCurrentUser || (m.isFriend && !m.id.startsWith('bot_'))).toList();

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
                Text('رتبه‌بندی هفتگی', style: context.tt.headlineSmall),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
                      colors: [Color.alphaBlend(Color(tier.accentHex).withValues(alpha: .19),
                          context.cs.surface), context.cs.surfaceContainerLow]),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      LeagueTrophyBadge(tier: tier, size: 72, isCurrent: true),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tier.titleFa, style: context.tt.titleLarge),
                        Text('${ctrl.profile.weeklyXp} امتیاز این هفته', style: context.tt.bodyMedium),
                      ])),
                    ]),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(value: progressToNext, minHeight: 6,
                      borderRadius: BorderRadius.circular(4), color: Color(tier.accentHex),
                      backgroundColor: context.cs.onSurface.withValues(alpha: .09)),
                    const SizedBox(height: 8),
                    Text(nextTier == null ? 'بالاترین لیگ Mestra' :
                        '${nextTier.minWeeklyXp - ctrl.profile.weeklyXp} امتیاز تا ${nextTier.titleFa}',
                        style: context.tt.bodySmall),
                    const SizedBox(height: 12),
                    SizedBox(height: 74, child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: LeagueTier.values.length,
                      itemExtent: 68,
                      itemBuilder: (_, i) {
                        final t = LeagueTier.values[i];
                        return Opacity(opacity: t.order > tier.order ? .65 : 1,
                          child: Column(children: [
                            LeagueTrophyBadge(tier: t, size: 39, locked: t.order > tier.order),
                            Text(t.titleFa.replaceFirst('لیگ ', ''), maxLines: 1,
                              overflow: TextOverflow.ellipsis, style: context.tt.labelSmall),
                            if (t == tier) Container(width: 18, height: 2, color: Color(t.accentHex)),
                          ]));
                      },
                    )),
                  ]),
                ),
                const SizedBox(height: 16),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('لیگ هفتگی')),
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
                  border: Border.all(color: Colors.transparent, width: 1.5),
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
                  if (_tab == 0 && idx == 0 && members.length >= 3)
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
                              'سه نفر برتر هفته',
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
                            : Colors.transparent,
                        width: m.isCurrentUser ? 1.2 : 0,
                      ),
                    ),
                    child: Row(
                      children: [
                        RankCupBadge(rank: rank, size: 34),
                        const SizedBox(width: 10),
                        CircleAvatar(
                          backgroundColor: Color.alphaBlend(Color(m.avatarColorHex).withValues(alpha: .28), context.cs.surface),
                          foregroundColor: context.cs.onSurface,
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
                              Text(m.id.startsWith('bot_')
                                  ? 'تمرینی · ${m.streakDays} روز پیاپی'
                                  : '${m.streakDays} روز پیاپی', style: context.tt.labelSmall),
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
                          '${m.weeklyXp} XP', textDirection: TextDirection.ltr,
                          style: context.tt.titleSmall?.copyWith(
                            color: context.cs.onSurface,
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
