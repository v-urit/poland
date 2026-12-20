import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/poland_repository.dart';
import 'package:poland/data/remote/poland_api_service.dart';
import 'package:poland/ui/screens/auth_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/visual_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadVisualFonts();
    PolandDatabase.forceMemoryStore = true;
    SharedPreferences.setMockInitialValues({});
    final coursesJson = File('assets/curriculum/courses.json').readAsStringSync();
    CurriculumRepository.loadFromJsonString(coursesJson);
    final lexJson = File('assets/pronunciation/lexicons.json').readAsStringSync();
    PersianPronunciationEngine.loadFromJsonString(lexJson);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'api_base_url': 'https://mestra-otp-test.local'});
  });

  test('IranPhoneHelper normalizes Persian/Arabic numerals and rejects invalid mobile numbers', () {
    expect(IranPhoneHelper.normalizePhone('09123456789'), '09123456789');
    expect(IranPhoneHelper.normalizePhone('۰۹۱۲ ۳۴۵ ۶۷۸۹'), '09123456789');
    expect(IranPhoneHelper.normalizePhone('+98 912-345-6789'), '09123456789');
    expect(IranPhoneHelper.normalizePhone('00989123456789'), '09123456789');
    expect(IranPhoneHelper.normalizePhone('9123456789'), '09123456789');
    expect(IranPhoneHelper.isValidPhone('08123456789'), isFalse);
    expect(IranPhoneHelper.isValidPhone('12345'), isFalse);
    expect(IranPhoneHelper.normalizeOtpDigits('۴۸۲۹۱۵'), '482915');
    expect(IranPhoneHelper.formatDisplay('09123456789'), '0912 345 6789');
  });

  test('AppPreferences.isSessionTokenActive enforces non-empty and non-expired JWT sessions', () {
    final now = DateTime.utc(2026, 12, 15, 12, 0, 0);
    String buildJwt(Map<String, dynamic> payload) {
      final h = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
      final p = base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
      return '$h.$p.sig';
    }

    final futureExp = now.add(const Duration(days: 7)).millisecondsSinceEpoch ~/ 1000;
    final pastExp = now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch ~/ 1000;

    expect(AppPreferences.isSessionTokenActive('', now: now), isFalse);
    expect(AppPreferences.isSessionTokenActive('   ', now: now), isFalse);
    expect(AppPreferences.isSessionTokenActive('a.not-valid-base64!.c', now: now), isFalse);
    expect(AppPreferences.isSessionTokenActive(buildJwt({'sub': 'u1', 'exp': pastExp}), now: now), isFalse);
    expect(AppPreferences.isSessionTokenActive(buildJwt({'sub': 'u1', 'exp': futureExp}), now: now), isTrue);
  });

  testWidgets('Guest entry works without a session or subscription', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_done': true,
      'auth_token': '',
      'api_base_url': 'https://mestra-otp-test.local',
    });
    final repo = PolandRepository(api: PolandApiClient(client: MockClient((_) async => http.Response('{}', 200))));
    final ctrl = PolandController(repository: repo);
    await ctrl.init();

    expect(ctrl.settings.isSignedIn, isFalse);
    expect(ctrl.shouldShowAuthOnboarding, isTrue);
    await tester.pumpWidget(ChangeNotifierProvider<PolandController>.value(
      value: ctrl,
      child: MaterialApp(theme: PolandTheme.light(), home: const AuthScreen()),
    ));
    final guest = find.byKey(const Key('guest_entry'));
    await tester.ensureVisible(guest);
    await tester.tap(guest);
    await tester.pump();
    expect(ctrl.shouldShowAuthOnboarding, isFalse);
    expect(ctrl.settings.isSignedIn, isFalse);
    expect(ctrl.unlimitedHearts, isFalse);
    ctrl.leaveGuest();
    expect(ctrl.shouldShowAuthOnboarding, isTrue);
  });

  testWidgets('A compact phone respects the server retry delay and keeps edits usable', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var requests = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/otp/send')) {
        requests++;
        return http.Response('{"error":"retry","retryAfterSeconds":3}', 429);
      }
      return http.Response('{}', 200);
    });
    final ctrl = PolandController(repository: PolandRepository(api: PolandApiClient(client: client)));
    await ctrl.init();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.light(),
          home: const Directionality(textDirection: TextDirection.rtl, child: AuthScreen()),
        ),
      ),
    );
    final input = find.byKey(const Key('auth_phone_input'));
    final send = find.byKey(const Key('auth_send_otp_btn'));
    await tester.enterText(input, '۰۹۱۲۳۴۵۶۷۸۹');
    await tester.pump();
    await tester.tap(send);
    await tester.pump();
    expect(find.text('دریافت کد تا 3 ثانیه دیگر'), findsOneWidget);
    await tester.tap(send);
    await tester.pump();
    expect(requests, 1);
    await tester.enterText(input, '۰۹۱۲۳۴۵۶۷۸۸');
    await tester.pump();
    expect(find.text('دریافت کد تأیید'), findsOneWidget);
    expect(find.text('retry'), findsNothing);
    await tester.enterText(input, '۰۹۱۲۳۴۵۶۷۸۹');
    await tester.pump();
    expect(find.textContaining('دریافت کد تا'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('دریافت کد تأیید'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('AuthScreen replaces Google login with 2-step Melipayamak Phone OTP and signs user in cleanly', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final capturedBodies = <String, Map<String, dynamic>>{};
    final mockHttp = MockClient((req) async {
      final body = req.body.isNotEmpty
          ? (jsonDecode(req.body) as Map<String, dynamic>)
          : <String, dynamic>{};

      if (req.url.path.endsWith('/api/v1/auth/otp/send')) {
        capturedBodies['send'] = body;
        return http.Response(
          jsonEncode({
            'sent': true,
            'phone': '09123456789',
            'maskedPhone': '0912***6789',
            'expiresInSeconds': 120,
            'resendAfterSeconds': 60,
            'codeLength': 6,
            'provider': 'melipayamak',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (req.url.path.endsWith('/api/v1/auth/otp/verify')) {
        capturedBodies['verify'] = body;
        return http.Response(
          jsonEncode({
            'token': 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ1X290cF8xIn0.sig',
            'isNewUser': true,
            'profile': {
              'id': 'u_otp_1',
              'username': 'u_456789',
              'email': '',
              'phone': '09123456789',
              'avatarUrl': '',
              'authProvider': 'phone',
              'displayName': 'فراگیر مِسترا',
              'friendCode': 'MST-4821',
              'activeCourseId': 'en',
              'totalXp': 0,
              'weeklyXp': 0,
              'leagueTier': 'BRONZE',
              'streakDays': 1,
              'lastActiveDay': AppPreferences.currentEpochDay(),
              'hearts': 5,
              'gems': 150,
              'streakFreezes': 1,
            },
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (req.url.path.endsWith('/api/v1/profile')) {
        return http.Response(
          jsonEncode({
            'profile': {
              'id': 'u_otp_1',
              'username': 'u_456789',
              'phone': '09123456789',
              'authProvider': 'phone',
              'displayName': 'فراگیر مِسترا',
              'friendCode': 'MST-4821',
              'activeCourseId': 'en',
              'hearts': 5,
              'gems': 150,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response('{}', 200);
    });

    final repo = PolandRepository(api: PolandApiClient(client: mockHttp));
    final ctrl = PolandController(repository: repo);
    await ctrl.init();

    final rootKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: rootKey,
              child: const AuthScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Zero Google, Email/Password, cloud-save, or 6-digit SMS subtitle on AuthScreen
    expect(find.textContaining('گوگل'), findsNothing);
    expect(find.textContaining('ایمیل'), findsNothing);
    expect(find.textContaining('رمز عبور'), findsNothing);
    expect(find.text('ورود به عنوان مهمان'), findsOneWidget);
    expect(find.textContaining('ذخیره ابری'), findsNothing);
    expect(find.textContaining('پیامک می‌شود'), findsNothing);
    expect(find.text('ورود و ثبت‌نام با شماره موبایل'), findsOneWidget);
    expect(find.text('دریافت کد تأیید'), findsOneWidget);

    // Step 1: Enter Persian mobile digits and capture dark-mode PNG
    await tester.enterText(find.byKey(const Key('auth_phone_input')), '۰۹۱۲۳۴۵۶۷۸۹');
    await tester.pump();
    await captureVisual(tester, rootKey, '../.visual_checks/r4_auth_phone_entry_dark.png');

    await tester.tap(find.byKey(const Key('auth_send_otp_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(capturedBodies['send']?['phone'], '09123456789');
    expect(find.text('کد تأیید را وارد کنید'), findsOneWidget);
    expect(find.textContaining('0912***6789'), findsOneWidget);
    expect(find.text('تغییر شماره'), findsOneWidget);
    expect(find.textContaining('ارسال مجدد کد تا'), findsOneWidget);

    // Step 2: Enter Persian 6-digit OTP and capture dark-mode PNG
    await tester.enterText(find.byKey(const Key('auth_otp_input')), '۴۸۲ ۹۱۵');
    await tester.pump();
    await captureVisual(tester, rootKey, '../.visual_checks/r4_auth_otp_verify_dark.png');

    await tester.tap(find.byKey(const Key('auth_verify_otp_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(capturedBodies['verify']?['phone'], '09123456789');
    expect(capturedBodies['verify']?['code'], '482915');
    expect(ctrl.settings.isSignedIn, isTrue);
    expect(ctrl.settings.authProvider, 'phone');
    expect(ctrl.settings.accountPhone, '09123456789');

    // Signing out must immediately lock the app back to the phone-number screen
    await ctrl.signOut();
    expect(ctrl.settings.isSignedIn, isFalse);
    expect(ctrl.shouldShowAuthOnboarding, isTrue);

    // Cleanly pump past countdown timer or dispose widget tree before test exit
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
