package com.example.system

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import com.example.data.local.currentEpochDay
import com.example.data.model.PandaIconStage

object DynamicIconManager {

    private const val TAG = "DynamicIconManager"
    private const val NAMESPACE_PREFIX = "com.example"
    private const val ICON_JOB_ID = 7071
    private const val TWELVE_HOURS_MS = 12L * 60L * 60L * 1000L

    /**
     * Evaluates elapsed inactive days since [lastActiveEpochDay] and switches
     * the launcher alias ONLY if the stage differs from what is currently enabled.
     */
    fun syncIconForInactivity(context: Context, lastActiveEpochDay: Long): PandaIconStage {
        val daysInactive = (currentEpochDay() - lastActiveEpochDay).coerceAtLeast(0L)
        val targetStage = PandaIconStage.fromInactiveDays(daysInactive)
        applyStage(context, targetStage)
        return targetStage
    }

    /**
     * Immediately resets the launcher icon back to Day 1 (Sleeping Panda)
     * whenever the user completes a lesson or activity.
     */
    fun resetToDay1Active(context: Context): PandaIconStage {
        applyStage(context, PandaIconStage.DAY_1_SLEEP)
        return PandaIconStage.DAY_1_SLEEP
    }

    /**
     * Activates exactly one launcher activity-alias and disables the other 5.
     * Enabling the target alias first ensures Android launchers never lose the icon.
     */
    fun applyStage(context: Context, target: PandaIconStage): Boolean {
        return try {
            val pm = context.packageManager
            val pkg = context.packageName
            val targetComponent = ComponentName(pkg, "$NAMESPACE_PREFIX${target.aliasSuffix}")

            val alreadyEnabled = pm.getComponentEnabledSetting(targetComponent) ==
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED

            // Ensure target is enabled first
            if (!alreadyEnabled) {
                pm.setComponentEnabledSetting(
                    targetComponent,
                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                    PackageManager.DONT_KILL_APP
                )
            }

            // Disable all other aliases
            for (stage in PandaIconStage.entries) {
                if (stage == target) continue
                val other = ComponentName(pkg, "$NAMESPACE_PREFIX${stage.aliasSuffix}")
                val state = pm.getComponentEnabledSetting(other)
                if (state != PackageManager.COMPONENT_ENABLED_STATE_DISABLED) {
                    pm.setComponentEnabledSetting(
                        other,
                        PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                        PackageManager.DONT_KILL_APP
                    )
                }
            }
            Log.d(TAG, "Dynamic panda launcher icon switched to stage ${target.stageNumber} (${target.aliasSuffix})")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to update dynamic launcher icon", e)
            false
        }
    }

    /**
     * Schedules an ultra-low-battery periodic JobScheduler check (runs at most twice daily,
     * batched by Android Doze mode — negligible battery usage).
     */
    fun scheduleDailyIconCheck(context: Context) {
        try {
            val scheduler = context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as? JobScheduler ?: return
            val existing = scheduler.getPendingJob(ICON_JOB_ID)
            if (existing != null) return

            val serviceComponent = ComponentName(context, PandaIconJobService::class.java)
            val jobBuilder = JobInfo.Builder(ICON_JOB_ID, serviceComponent)
                .setPeriodic(TWELVE_HOURS_MS)
                .setPersisted(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                jobBuilder.setRequiresBatteryNotLow(true)
            }
            val job = jobBuilder.build()
            scheduler.schedule(job)
        } catch (e: Exception) {
            Log.w(TAG, "Could not schedule PandaIconJobService: ${e.message}")
        }
    }
}
