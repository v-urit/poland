import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Result returned when asking Android to pin the Mestra Home Screen Streak Widget.
enum WidgetPinResult {
  requested,
  unsupported,
  failed,
}

/// Bridges Flutter streak progress to the native Android Home Screen AppWidget
/// (`MestraStreakWidgetProvider`). Safely no-ops on Web and unit tests.
class MestraWidgetService {
  MestraWidgetService._();

  static const MethodChannel _channel = MethodChannel('ir.mestra.app/widget');

  /// Pushes the user's latest consecutive streak days and today's completion state
  /// to Android SharedPreferences and triggers an immediate home-screen widget refresh.
  static Future<void> syncStreakWidget({
    required int streakDays,
    required bool completedToday,
    required int streakFreezes,
    bool isComeback = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('syncStreakWidget', <String, dynamic>{
        'streakDays': streakDays,
        'completedToday': completedToday,
        'streakFreezes': streakFreezes,
        'isComeback': isComeback,
      });
    } catch (_) {
      // Safe no-op in widget tests or when running without native channel
    }
  }

  /// Invokes Android O+ `AppWidgetManager.requestPinAppWidget` to place the Mestra
  /// Streak Widget directly on the user's home screen.
  static Future<WidgetPinResult> requestPinWidget({
    required int streakDays,
    required bool completedToday,
    required int streakFreezes,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return WidgetPinResult.unsupported;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('requestPinWidget', <String, dynamic>{
        'streakDays': streakDays,
        'completedToday': completedToday,
        'streakFreezes': streakFreezes,
      });
      return ok == true ? WidgetPinResult.requested : WidgetPinResult.unsupported;
    } catch (_) {
      return WidgetPinResult.failed;
    }
  }
}
