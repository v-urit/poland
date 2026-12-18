import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/membership_plan.dart';
import '../../viewmodel/coach_controller.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';

class MembershipGate extends StatelessWidget {
  final Widget child;
  const MembershipGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final learner = context.watch<PolandController>();
    final coach = context.watch<CoachController>();
    if (learner.settings.isSignedIn && coach.accountKey == learner.activeAccountKey) {
      if (coach.quotaStatus.isPaid) return child;
      if (coach.isLoadingList) return const Center(child: CircularProgressIndicator());
    }
    return const _Plans();
  }
}

class MembershipLink extends StatelessWidget {
  const MembershipLink({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.all_inclusive_rounded),
        title: const Text('اشتراک مِسترا'),
        subtitle: const Text('قلب نامحدود و گفتگو با اُرا'),
        trailing: const Icon(Icons.chevron_left_rounded),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('اشتراک مِسترا')),
            body: const _Plans(pushed: true),
          ),
        )),
      ),
    );
  }
}

class _Plans extends StatelessWidget {
  final bool pushed;
  const _Plans({this.pushed = false});

  @override
  Widget build(BuildContext context) {
    final learner = context.watch<PolandController>();
    final coach = context.watch<CoachController>();
    final tier = learner.unlimitedHearts ? coach.quotaStatus.tier : 'free';
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
        children: [
          if (!pushed) Text('گفتگو با اُرا', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          for (final plan in MembershipPlan.values)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: plan == MembershipPlan.pro
                      ? const [Color(0xff21173f), Color(0xff6542b5)]
                      : const [Color(0xff083c42), Color(0xff086960)],
                ),
              ),
              child: DefaultTextStyle(
                style: theme.textTheme.bodyMedium!.copyWith(color: Colors.white, height: 1.7),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(plan.title,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 23)),
                      Text(plan.priceFa,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ])),
                    AnimatedOraCompanion(
                      mood: plan == MembershipPlan.pro ? OraMood.thinking : OraMood.happyNod,
                      size: 78,
                      forceDarkSurface: false,
                    ),
                  ]),
                  const Divider(color: Colors.white30, height: 24),
                  for (final line in [
                    'قلب نامحدود برای تمرین',
                    plan == MembershipPlan.pro ? 'گفتگوی نامحدود با اُرا' : 'روزانه ۵۰ پیام به اُرا',
                    if (plan == MembershipPlan.pro) 'حالت تحلیل عمیق (Thinking)',
                  ])
                    Row(children: [
                      const Icon(Icons.check_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(line)),
                    ]),
                  if (tier == plan.tier)
                    const Padding(padding: EdgeInsets.only(top: 12), child: Text('اشتراک فعلی شما')),
                ]),
              ),
            ),
          const Text('خرید از مایکت در این نسخهٔ آزمایشی فعال نیست.', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          if (learner.guestMode)
            FilledButton(
              onPressed: () {
                if (pushed) Navigator.of(context).pop();
                learner.leaveGuest();
              },
              child: const Text('ورود با شماره موبایل'),
            )
          else
            OutlinedButton.icon(
              onPressed: coach.refreshQuota,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('بررسی دوبارهٔ اشتراک'),
            ),
        ],
      ),
    );
  }
}
