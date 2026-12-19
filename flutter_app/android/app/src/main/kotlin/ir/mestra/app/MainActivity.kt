package ir.mestra.app

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var practice: PracticeAudio? = null

    override fun onStop() {
        practice?.cancel()
        super.onStop()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        practice?.close()
        practice = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
    companion object {
        private const val ICON_CHANNEL = "com.example.poland/dynamic_icon"
        private const val MYKET_CHANNEL = "ir.mestra.app/myket"
        private const val WIDGET_CHANNEL = "ir.mestra.app/widget"
        private const val MYKET_PACKAGE = "ir.mservices.market"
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
        practice = PracticeAudio(applicationContext, MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.mestra.app/practice"))

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ICON_CHANNEL).setMethodCallHandler { call, result ->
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MYKET_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "openMyketComment") {
                val targetPkg = call.argument<String>("packageName")?.takeIf { it.isNotBlank() } ?: packageName
                try {
                    val myketIntent = Intent(Intent.ACTION_VIEW, Uri.parse("myket://comment?id=$targetPkg")).apply {
                        setPackage(MYKET_PACKAGE)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(myketIntent)
                    result.success("myket")
                } catch (_: ActivityNotFoundException) {
                    try {
                        val webIntent = Intent(Intent.ACTION_VIEW, Uri.parse("https://myket.ir/app/$targetPkg")).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(webIntent)
                        result.success("web")
                    } catch (e: Exception) {
                        result.error("MYKET_UNAVAILABLE", e.message, null)
                    }
                } catch (e: Exception) {
                    result.error("MYKET_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "syncStreakWidget" -> {
                    val streakDays = call.argument<Int>("streakDays") ?: 0
                    val completedToday = call.argument<Boolean>("completedToday") ?: false
                    val streakFreezes = call.argument<Int>("streakFreezes") ?: 0
                    val isComeback = call.argument<Boolean>("isComeback") ?: false
                    try {
                        MestraStreakWidgetProvider.saveAndRefresh(
                            applicationContext,
                            streakDays = streakDays,
                            completedToday = completedToday,
                            streakFreezes = streakFreezes,
                            isComeback = isComeback
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("WIDGET_SYNC_ERROR", e.message, null)
                    }
                }
                "requestPinWidget" -> {
                    val streakDays = call.argument<Int>("streakDays") ?: 0
                    val completedToday = call.argument<Boolean>("completedToday") ?: false
                    val streakFreezes = call.argument<Int>("streakFreezes") ?: 0
                    try {
                        MestraStreakWidgetProvider.saveAndRefresh(
                            applicationContext,
                            streakDays = streakDays,
                            completedToday = completedToday,
                            streakFreezes = streakFreezes,
                            isComeback = false
                        )
                        result.success(MestraStreakWidgetProvider.requestPin(applicationContext))
                    } catch (e: Exception) {
                        result.error("WIDGET_PIN_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
