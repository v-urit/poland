package ir.mestra.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

/**
 * Native Android Home Screen Streak Widget for Mestra (مِسترا).
 *
 * Shows the learner's consecutive streak days, live fire/status mood, and Ora
 * artwork directly on the Android home screen. Tapping opens Mestra immediately.
 */
class MestraStreakWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager,
        id: Int, options: android.os.Bundle) {
        updateSingleWidget(context, manager, id)
    }

    companion object {
        private const val PREFS_NAME = "mestra_streak_widget_prefs"
        private const val KEY_STREAK_DAYS = "streak_days"
        private const val KEY_COMPLETED_TODAY = "completed_today"
        private const val KEY_STREAK_FREEZES = "streak_freezes"
        private const val KEY_IS_COMEBACK = "is_comeback"

        private fun day() = java.util.Calendar.getInstance().run {
            get(java.util.Calendar.YEAR) * 366 + get(java.util.Calendar.DAY_OF_YEAR)
        }

        fun saveAndRefresh(
            context: Context,
            streakDays: Int,
            completedToday: Boolean,
            streakFreezes: Int,
            isComeback: Boolean
        ) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt("saved_day", day())
                .putInt(KEY_STREAK_DAYS, streakDays.coerceAtLeast(0))
                .putBoolean(KEY_COMPLETED_TODAY, completedToday)
                .putInt(KEY_STREAK_FREEZES, streakFreezes.coerceAtLeast(0))
                .putBoolean(KEY_IS_COMEBACK, isComeback)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, MestraStreakWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateSingleWidget(context, manager, id)
            }
        }

        fun requestPin(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val manager = AppWidgetManager.getInstance(context)
            if (!manager.isRequestPinAppWidgetSupported) return false
            val component = ComponentName(context, MestraStreakWidgetProvider::class.java)
            return manager.requestPinAppWidget(component, null, null)
        }

        private fun toPersianDigits(number: Int): String {
            val map = charArrayOf('۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹')
            val raw = number.toString()
            val sb = StringBuilder(raw.length)
            for (ch in raw) {
                if (ch in '0'..'9') {
                    sb.append(map[ch - '0'])
                } else {
                    sb.append(ch)
                }
            }
            return sb.toString()
        }

        private fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val streakDays = prefs.getInt(KEY_STREAK_DAYS, 0)
            val today = day()
            val completedToday = prefs.getInt("saved_day", -1) == today && prefs.getBoolean(KEY_COMPLETED_TODAY, false)
            val isComeback = prefs.getBoolean(KEY_IS_COMEBACK, false)

            val views = RemoteViews(context.packageName, R.layout.mestra_streak_widget)
            views.setTextViewText(R.id.widget_streak_count, toPersianDigits(streakDays) + " روز")
            views.setTextViewText(R.id.widget_streak_status, when {
                completedToday && isComeback -> "خوش برگشتی"
                completedToday -> "تمرین امروز انجام شد"
                streakDays > 0 -> "شعله‌ات را روشن نگه دار"
                else -> "اولین درس را شروع کن"
            })
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 150)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 150)
            views.setImageViewBitmap(R.id.widget_scene,
                OraLandscape.draw(today, completedToday, width, height))

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            val pendingIntent = PendingIntent.getActivity(context, 0, launchIntent, pendingFlags)
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
