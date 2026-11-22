package com.aistudio.poland.kxrvqm

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.poland/dynamic_icon"
        private val ALL_ALIASES = listOf(
            ".LauncherDay1Sleep",
            ".LauncherDay2Peek",
            ".LauncherDay3Suspicious",
            ".LauncherDay4Surprised",
            ".LauncherDay5SitUp",
            ".LauncherDay7EmptyGray"
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "setIconStage") {
                val targetAlias = call.argument<String>("aliasSuffix") ?: ".LauncherDay1Sleep"
                try {
                    val pm = applicationContext.packageManager
                    for (suffix in ALL_ALIASES) {
                        val comp = ComponentName(packageName, packageName + suffix)
                        val newState = if (suffix == targetAlias) {
                            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                        } else {
                            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                        }
                        pm.setComponentEnabledSetting(comp, newState, PackageManager.DONT_KILL_APP)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("ICON_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
