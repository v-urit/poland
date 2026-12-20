import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const ROOT = process.cwd();

function read(rel) {
  return fs.readFileSync(path.join(ROOT, rel), 'utf8');
}

function walkFiles(dir, skipDirs = new Set(['node_modules', '.git', 'build', '.dart_tool', 'web_dist', 'audio', 'audio_staging_neural'])) {
  const results = [];
  if (!fs.existsSync(dir)) return results;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (skipDirs.has(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkFiles(full, skipDirs));
    } else {
      results.push(full);
    }
  }
  return results;
}

test('Security: no hardcoded real API keys or keystore secrets exist in tracked files', () => {
  const dirs = ['backend', 'flutter_app/lib', 'flutter_app/test', 'flutter_app/android/app', '.github', 'scripts'];
  // Match credential shapes rather than keeping real values as test fixtures.
  const forbiddenPatterns = [
    /\bsk-llm-[a-zA-Z0-9]{32,}\b/,
    /MELIPAYAMAK_API_KEY\s*[:=]\s*['"]?[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}/i,
    /-----BEGIN (?:RSA |EC )?PRIVATE KEY-----/,
  ];
  for (const d of dirs) {
    for (const file of walkFiles(path.join(ROOT, d))) {
      if (/\.(png|jpg|jpeg|webp|ttf|otf|polpack|mp3|jar|so)$/i.test(file)) continue;
      const content = fs.readFileSync(file, 'utf8');
      for (const pattern of forbiddenPatterns) {
        assert.equal(pattern.test(content), false, `Secret leaked in ${file}`);
      }
    }
  }
  const gitignore = read('.gitignore');
  assert.match(gitignore, /backend\/\.env/);
  assert.match(gitignore, /\*\.jks/);
  assert.match(gitignore, /flutter_app\/android\/key\.properties/);
});

test('Phone auth with a local guest preview: Google Sign-In and legacy password routes are completely removed', () => {
  assert.equal(fs.existsSync(path.join(ROOT, 'backend/internal/auth/google.go')), false);
  assert.equal(fs.existsSync(path.join(ROOT, 'flutter_app/lib/system/google_sign_in_manager.dart')), false);

  const pubspec = read('flutter_app/pubspec.yaml');
  assert.equal(pubspec.includes('google_sign_in'), false);
  assert.match(pubspec, /مِسترا/);

  const router = read('backend/internal/transport/http/router.go');
  assert.equal(router.includes('/google'), false);
  assert.equal(router.includes('/register'), false);
  assert.equal(router.includes('/login'), false);
  assert.equal(router.includes('"/phone"'), false);
  assert.match(router, /\/otp\/send/);
  assert.match(router, /\/otp\/verify/);
  assert.match(router, /Mestra Language Backend/);

  const authService = read('backend/internal/service/auth_service.go');
  assert.equal(authService.includes('AuthWithGoogle'), false);
  assert.equal(authService.includes('GoogleConfigured'), false);
  assert.match(authService, /func \(s \*AuthService\) SendPhoneOTP/);
  assert.match(authService, /func \(s \*AuthService\) VerifyPhoneOTP/);
  assert.match(authService, /MST-/);

  const authScreen = read('flutter_app/lib/ui/screens/auth_screen.dart');
  assert.match(authScreen, /ctrl\.enterGuest/);
  assert.equal(authScreen.includes('شروع سریع به‌صورت مهمان'), false);

  const mainDart = read('flutter_app/lib/main.dart');
  assert.match(mainDart, /else if \(ctrl\.shouldShowAuthOnboarding\)/);

  const controller = read('flutter_app/lib/viewmodel/poland_controller.dart');
  assert.match(controller, /void leaveGuest\(\)/);
  assert.match(controller, /bool get shouldShowAuthOnboarding => !settings\.isSignedIn && !guestMode;/);
  assert.match(controller, /verifyActiveSessionWithServer/);

  const prefs = read('flutter_app/lib/data/local/app_preferences.dart');
  assert.match(prefs, /isSessionTokenActive/);
  assert.match(prefs, /bool get hasActiveSession => AppPreferences\.isSessionTokenActive\(authToken\);/);
});

test('Android Mestra branding, HTTPS enforcement, release signing, and Myket intent', () => {
  const gradle = read('flutter_app/android/app/build.gradle.kts');
  assert.match(gradle, /namespace\s*=\s*"ir\.mestra\.app"/);
  assert.match(gradle, /applicationId\s*=\s*"ir\.mestra\.app"/);
  assert.match(gradle, /key\.properties/);
  assert.match(gradle, /check\(hasReleaseKeystore\)/);
  assert.doesNotMatch(gradle, /signingConfigs\.getByName\("debug"\)/);

  const manifest = read('flutter_app/android/app/src/main/AndroidManifest.xml');
  assert.equal(manifest.includes('پولند'), false, 'Old brand پولند must not remain in AndroidManifest.xml');
  assert.match(manifest, /android:usesCleartextTraffic="false"/);
  assert.equal(manifest.includes('android.permission.BLUETOOTH'), false);
  assert.match(manifest, /<package android:name="ir\.mservices\.market"\s*\/>/);
  assert.match(manifest, /<data android:scheme="myket"\s*\/>/);
  const labelMatches = manifest.match(/android:label="Mestra"/g) ?? [];
  assert.equal(labelMatches.length, 8, "Application, six launcher aliases and widget must use Mestra");
  const widget = read("flutter_app/android/app/src/main/kotlin/ir/mestra/app/MestraStreakWidgetProvider.kt");
  assert.doesNotMatch(widget, /R\.mipmap\.ic_launcher/);
  assert.match(widget, /OraLandscape\.draw/);

  assert.equal(
    fs.existsSync(path.join(ROOT, 'flutter_app/android/app/src/main/kotlin/com/aistudio/poland/kxrvqm/MainActivity.kt')),
    false,
  );
  const mainAct = read('flutter_app/android/app/src/main/kotlin/ir/mestra/app/MainActivity.kt');
  assert.match(mainAct, /^package ir\.mestra\.app/m);
  assert.match(mainAct, /ir\.mestra\.app\/myket/);
  assert.match(mainAct, /myket:\/\/comment\?id=/);
  assert.match(mainAct, /ir\.mservices\.market/);
  assert.match(mainAct, /https:\/\/myket\.ir\/app\//);
});

test('One-time Myket rating card policy and lesson completion wiring', () => {
  const prefs = read('flutter_app/lib/data/local/app_preferences.dart');
  assert.match(prefs, /myket_review_prompt_shown_v1/);
  assert.match(prefs, /markMyketReviewPromptShown/);
  assert.equal(prefs.includes('GOOGLE_WEB_CLIENT_ID'), false);

  const svc = read('flutter_app/lib/system/myket_review_service.dart');
  assert.match(svc, /shouldTriggerAfterLesson/);
  assert.match(svc, /ir\.mestra\.app\/myket/);

  const card = read('flutter_app/lib/ui/components/myket_review_card.dart');
  assert.match(card, /ثبت نظر و امتیاز در مایکت/);
  assert.match(card, /MyketReviewService\.openMyketComment/);

  const ctrl = read('flutter_app/lib/viewmodel/poland_controller.dart');
  assert.match(ctrl, /MyketReviewPolicy\.shouldTriggerAfterLesson/);
  assert.match(ctrl, /markMyketReviewPromptShown\(\)/);
  assert.match(ctrl, /takePendingMyketReviewPrompt\(\)/);

  const lesson = read('flutter_app/lib/ui/screens/lesson_screen.dart');
  assert.match(lesson, /showMyketReviewDialog\(context\)/);
  assert.match(lesson, /_myketPromptTimer\?\.cancel\(\)/);
});

test('Backend legal pages & VPS scripts pass bash syntax check and support Mestra + Melipayamak', () => {
  const legal = read('backend/internal/transport/http/legal_handler.go');
  assert.equal(legal.includes('پولند'), false);
  assert.match(legal, /مِسترا/);
  assert.match(legal, /mestra\.ir/);
  assert.match(legal, /۹ زبان/);
  assert.match(legal, /smsOtpReady/);
  assert.equal(legal.includes('googleAuthReady'), false);

  execFileSync('bash', ['-n', path.join(ROOT, 'backend/scripts/deploy_vps.sh')]);
  execFileSync('bash', ['-n', path.join(ROOT, 'backend/scripts/manage.sh')]);
  execFileSync('bash', ['-n', path.join(ROOT, 'backend/scripts/generate_keystore_vps.sh')]);
  execFileSync('bash', ['-n', path.join(ROOT, 'backend/scripts/generate_hd_audio_vps.sh')]);

  const deploy = read('backend/scripts/deploy_vps.sh');
  assert.match(deploy, /api\.mestra\.ir/);
  assert.match(deploy, /ensure_swap_2gb/);
  assert.match(deploy, /MELIPAYAMAK_USERNAME/);
  assert.match(deploy, /MELIPAYAMAK_PASSWORD/);
  assert.match(deploy, /MELIPAYAMAK_API_KEY/);
  assert.match(deploy, /MELIPAYAMAK_BODY_ID/);
  assert.match(deploy, /412225/);
  assert.match(deploy, /KAYA_API_KEY/);
  assert.match(deploy, /USE_IRAN_MIRRORS/);
  assert.match(deploy, /AUDIO_PACKS_URL/);
  assert.match(deploy, /generate_hd_audio_vps\.sh/);
  assert.equal(deploy.includes('GOOGLE_WEB_CLIENT_ID'), false);

  const manage = read('backend/scripts/manage.sh');
  assert.match(manage, /rotate-melipayamak-key/);
  assert.match(manage, /otp-status/);
  assert.match(manage, /audio-status/);

  const ksScript = read('backend/scripts/generate_keystore_vps.sh');
  assert.match(ksScript, /keytool -genkeypair/);
  assert.match(ksScript, /ANDROID_KEYSTORE_BASE64/);
  assert.match(ksScript, /chmod 600/);

  const audioScript = read('backend/scripts/generate_hd_audio_vps.sh');
  assert.match(audioScript, /studio_tts_pipeline\.mjs/);
  assert.match(audioScript, /--provider=neural/);
  assert.match(audioScript, /--max-seconds=0/);
  assert.match(audioScript, /tmux/);
  assert.match(audioScript, /cp -alf/);

  const compose = read('backend/docker-compose.yml');
  assert.match(compose, /shared_buffers=256MB/);
  assert.match(compose, /mem_limit:\s*512m/);
  assert.match(compose, /GOMEMLIMIT:\s*280MiB/);

  const gitignore = read('.gitignore');
  assert.match(gitignore, /^public\/audio\/$/m);
  assert.match(gitignore, /^audio_staging_neural\/$/m);
});

test('GitHub Actions workflows exist, skip 1.9GB audio on APK build, and protect keystore secrets', () => {
  const ksWf = read('.github/workflows/generate-keystore.yml');
  assert.match(ksWf, /workflow_dispatch/);
  assert.doesNotMatch(ksWf, /inputs\.keystore_password/);
  assert.match(ksWf, /-storepass:env KS_PASS/);
  assert.match(ksWf, /::add-mask::/);
  assert.match(ksWf, /keytool -genkeypair/);
  assert.match(ksWf, /SHA256/);
  assert.match(ksWf, /retention-days:\s*1/);

  const apkWf = read('.github/workflows/build-android.yml');
  assert.match(apkWf, /sparse-checkout:/);
  assert.match(apkWf, /permissions:\s+contents: read/);
  assert.match(apkWf, /publish:\s+needs: build-android-apk/);
  assert.match(apkWf, /persist-credentials: false/);
  assert.match(apkWf, /https:\/\/api\.mestra\.ir/);
  assert.match(apkWf, /ANDROID_KEYSTORE_BASE64/);
  assert.match(apkWf, /flutter build apk --release/);
  assert.match(apkWf, /apksigner/);
  assert.match(apkWf, /if:\s*always\(\)/);

  const goWf = read('.github/workflows/verify-backend.yml');
  assert.match(goWf, /go vet \.\//);
  assert.match(goWf, /go build \.\/cmd\/server/);
});

test('Gem economy & Shop rules: zero lesson gems, tiered pseudo-random path chests, pure diamonds (no bamboo), 150-gem heart refill', () => {
  const goDto = read('backend/internal/domain/dto.go');
  assert.equal(goDto.includes('EarnedGems'), false, 'Go LessonCompleteInput must not accept EarnedGems');

  const goLearning = read('backend/internal/service/learning_service.go');
  assert.equal(goLearning.includes('EarnedGems'), false, 'Go CompleteLesson must not award gems');

  const apiSvc = read('flutter_app/lib/data/remote/poland_api_service.dart');
  assert.equal(apiSvc.includes('earnedGems'), false, 'Flutter API completeLesson must not send earnedGems');

  const repo = read('flutter_app/lib/data/poland_repository.dart');
  assert.match(repo, /const earnedGems = 0;/);
  assert.match(repo, /static const int heartRefillCostGems = 150;/);
  assert.match(repo, /claimPathRewardBox/);

  const ctrl = read('flutter_app/lib/viewmodel/poland_controller.dart');
  assert.match(ctrl, /claimPathRewardBox/);

  const prefs = read('flutter_app/lib/data/local/app_preferences.dart');
  assert.match(prefs, /claimedPathRewardBoxIds/);

  const learnPath = read('flutter_app/lib/ui/screens/learn_path_screen.dart');
  assert.match(learnPath, /PathChestPlanner\.planForLessonIds/);
  assert.match(learnPath, /PathRewardChestNode/);

  const tactile = read('flutter_app/lib/ui/components/tactile_components.dart');
  assert.equal(tactile.includes('PathTreasureChestNode'), false, 'Legacy PathTreasureChestNode widget must stay deleted');
  assert.equal(tactile.includes('۴۵ الماس'), false, 'Golden celebration must not claim 45 gems');

  const lessonScreen = read('flutter_app/lib/ui/screens/lesson_screen.dart');
  assert.equal(lessonScreen.includes("label: 'الماس'"), false, 'Lesson complete screen must not render a gem reward box');

  const shopScreen = read('flutter_app/lib/ui/screens/quests_shop_screen.dart');
  assert.equal(shopScreen.includes('🎋'), false, 'QuestsShopScreen must not show bamboo emoji');
  assert.equal(shopScreen.includes('eatingBamboo'), false, 'QuestsShopScreen must not use eatingBamboo mood');
  assert.equal(shopScreen.includes('صندوقچه'), false, 'QuestsShopScreen must not reference legacy chest wording');
  assert.match(shopScreen, /💎/);

  const manifest = JSON.parse(read('flutter_app/assets/curriculum/manifest.json'));
  const manifestHeart = manifest.shopOffers.find((o) => o.id === 'heart_refill');
  assert.equal(manifestHeart?.costGems, 150, 'manifest.json heart_refill costGems must be 150');

  const coursesJson = read('flutter_app/assets/curriculum/courses.json');
  assert.match(coursesJson, /"id":\s*"heart_refill"[\s\S]{0,220}"costGems":\s*150/);

  const apkWf = read('.github/workflows/build-android.yml');
  assert.match(apkWf, /test\/gem_economy_test\.dart/);
});

