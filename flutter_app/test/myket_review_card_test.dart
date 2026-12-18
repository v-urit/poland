import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/system/myket_review_service.dart';
import 'package:poland/ui/components/myket_review_card.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MyketReviewService.testLaunchOverride = null;
  });

  tearDown(() {
    MyketReviewService.testLaunchOverride = null;
  });

  test('MyketReviewPolicy triggers strictly once after any real lesson completion', () {
    expect(
      MyketReviewPolicy.shouldTriggerAfterLesson(
        alreadyShown: false,
        hasFinishOutcome: true,
        isHeartRecovery: false,
      ),
      isTrue,
    );
    expect(
      MyketReviewPolicy.shouldTriggerAfterLesson(
        alreadyShown: true,
        hasFinishOutcome: true,
        isHeartRecovery: false,
      ),
      isFalse,
    );
    expect(
      MyketReviewPolicy.shouldTriggerAfterLesson(
        alreadyShown: false,
        hasFinishOutcome: false,
        isHeartRecovery: false,
      ),
      isFalse,
    );
    expect(
      MyketReviewPolicy.shouldTriggerAfterLesson(
        alreadyShown: false,
        hasFinishOutcome: true,
        isHeartRecovery: true,
      ),
      isFalse,
    );
    expect(
      MyketReviewPolicy.buildCommentIntentUri().toString(),
      'myket://comment?id=ir.mestra.app',
    );
  });

  test('AppPreferences persists myketReviewPromptShown as true permanently', () async {
    final before = await AppPreferences.instance.load();
    expect(before.myketReviewPromptShown, isFalse);

    await AppPreferences.instance.markMyketReviewPromptShown();
    final after = await AppPreferences.instance.load();
    expect(after.myketReviewPromptShown, isTrue);
  });

  testWidgets('MyketReviewCardDialog opens Myket comment intent when tapped', (tester) async {
    var launched = false;
    MyketReviewService.testLaunchOverride = () async {
      launched = true;
      return MyketLaunchOutcome.openedMyketApp;
    };

    await tester.pumpWidget(
      MaterialApp(
        theme: PolandTheme.light(),
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showMyketReviewDialog(ctx),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const Key('myket_review_dialog')), findsOneWidget);
    expect(find.text('ثبت نظر و امتیاز در مایکت'), findsOneWidget);

    await tester.tap(find.byKey(const Key('myket_review_submit_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(launched, isTrue);
    expect(find.byKey(const Key('myket_review_dialog')), findsNothing);
  });
}
