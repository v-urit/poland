import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/ui/components/animated_poland_panda.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy progress is retained only for the signed-in learner', () async {
    SharedPreferences.setMockInitialValues({
      'remote_user_id': 'first',
      'auth_token': 'fixture-first',
      'monthly_quest_key_v1': 'month',
      'monthly_quest_points_v1': 8,
      'sound_effects': false,
    });
    final prefs = AppPreferences.instance;
    expect((await prefs.load()).monthlyQuestPoints, 8);
    await prefs.markPathRewardBoxClaimed('box-1');
    await prefs.markMyketReviewPromptShown();
    await prefs.recordLessonActivityToday();
    await prefs.savePathAnchor(courseId: 'de', levelCode: 'a2', unitId: 'u2');
    await prefs.clearAuthSession();
    await prefs.saveAuthSession(userId: 'second', username: 'second', token: 'fixture-second');
    final second = await prefs.load();
    expect(second.monthlyQuestPoints, 0);
    expect(second.claimedPathRewardBoxIds, isEmpty);
    expect(second.myketReviewPromptShown, isFalse);
    expect(second.streakActiveEpochDays, isEmpty);
    expect(second.pathUnitAnchors, isEmpty);
    expect(second.soundEffectsEnabled, isFalse);
    await prefs.clearAuthSession();
    await prefs.saveAuthSession(userId: 'first', username: 'first', token: 'fixture-new');
    final first = await prefs.load();
    expect(first.monthlyQuestPoints, 8);
    expect(first.claimedPathRewardBoxIds, contains('box-1'));
    expect(first.pathUnitAnchors['de_a2'], 'u2');
    expect(first.myketReviewPromptShown, isTrue);
    await prefs.clearLearnerPreferences();
    expect((await prefs.load()).claimedPathRewardBoxIds, isEmpty);
  });

  testWidgets('Ora pauses offscreen and follows the system motion preference', (tester) async {
    Widget scene({bool reduced = false, bool visible = true}) => MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: TickerMode(
              enabled: visible,
              child: const Center(
                child: AnimatedPolandPanda(mood: PandaMood.happyJump, size: 96),
              ),
            ),
          ),
        );
    await tester.pumpWidget(scene());
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(scene(visible: false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(scene(reduced: true));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(scene());
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
