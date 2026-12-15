import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Result of invoking the Myket rating/comment intent.
enum MyketLaunchOutcome {
  openedMyketApp,
  openedWebFallback,
  unsupportedPlatform,
  failed,
}

/// Pure, unit-testable policy governing the one-time Myket rating prompt and deep-link URIs.
class MyketReviewPolicy {
  MyketReviewPolicy._();

  static const String appPackageId = 'ir.mestra.app';
  static const String myketStorePackage = 'ir.mservices.market';

  /// Returns true ONLY when the user finishes an actual lesson (any language/level)
  /// and has NEVER been shown the Myket rating prompt before.
  static bool shouldTriggerAfterLesson({
    required bool alreadyShown,
    required bool hasFinishOutcome,
    required bool isHeartRecovery,
  }) {
    if (alreadyShown) return false;
    if (!hasFinishOutcome) return false;
    if (isHeartRecovery) return false;
    return true;
  }

  static Uri buildCommentIntentUri([String packageId = appPackageId]) =>
      Uri.parse('myket://comment?id=${packageId.trim().isEmpty ? appPackageId : packageId.trim()}');

  static Uri buildWebFallbackUri([String packageId = appPackageId]) =>
      Uri.parse('https://myket.ir/app/${packageId.trim().isEmpty ? appPackageId : packageId.trim()}');
}

/// Native Android bridge to Myket's official comment/rating intent (`ir.mestra.app/myket`).
class MyketReviewService {
  MyketReviewService._();

  static const MethodChannel _channel = MethodChannel('ir.mestra.app/myket');

  /// Optional test hook allowing widget/unit tests to intercept Myket intent launches.
  @visibleForTesting
  static Future<MyketLaunchOutcome> Function()? testLaunchOverride;

  static Future<MyketLaunchOutcome> openMyketComment({
    String packageId = MyketReviewPolicy.appPackageId,
  }) async {
    final override = testLaunchOverride;
    if (override != null) {
      return override();
    }
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return MyketLaunchOutcome.unsupportedPlatform;
    }
    try {
      final res = await _channel.invokeMethod<String>('openMyketComment', {
        'packageName': packageId,
      });
      if (res == 'myket') return MyketLaunchOutcome.openedMyketApp;
      if (res == 'web') return MyketLaunchOutcome.openedWebFallback;
      return MyketLaunchOutcome.failed;
    } catch (_) {
      return MyketLaunchOutcome.failed;
    }
  }
}
