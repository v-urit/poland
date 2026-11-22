import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../data/local/app_preferences.dart';
import '../data/models/models.dart';

/// Bridges to Android's 6 launcher activity-aliases (`LauncherDay1Sleep` .. `LauncherDay7EmptyGray`)
/// via a MethodChannel implemented in `flutter_app/android/app/src/main/kotlin/.../MainActivity.kt`.
/// Gracefully no-ops on platforms where dynamic launcher aliases are unsupported.
class DynamicIconManager {
  DynamicIconManager._();

  static const MethodChannel _channel = MethodChannel('com.example.poland/dynamic_icon');

  static Future<PandaIconStage> syncIconForInactivity() async {
    final settings = await AppPreferences.instance.load();
    final today = AppPreferences.currentEpochDay();
    final inactiveDays = (today - settings.lastLessonEpochDay).clamp(0, 30);
    final stage = PandaIconStage.fromInactiveDays(inactiveDays);
    await applyStage(stage);
    return stage;
  }

  static Future<void> applyStage(PandaIconStage stage) async {
    await AppPreferences.instance.setPandaIconStage(stage);
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('setIconStage', {
        'stageNumber': stage.stageNumber,
        'aliasSuffix': stage.aliasSuffix,
      });
    } catch (_) {
      // Gracefully ignore when running in tests or unsupported launchers
    }
  }
}
