package com.example.system

import android.app.job.JobParameters
import android.app.job.JobService
import com.example.data.local.AppPreferences
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Lightweight Doze-friendly background job that checks days since last activity
 * once every ~12 hours and updates the dynamic panda launcher icon if needed.
 * Finishes in a few milliseconds for near-zero battery consumption.
 */
class PandaIconJobService : JobService() {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun onStartJob(params: JobParameters?): Boolean {
        scope.launch {
            try {
                val prefs = AppPreferences(applicationContext)
                val snapshot = prefs.getSnapshot()
                val stage = DynamicIconManager.syncIconForInactivity(
                    context = applicationContext,
                    lastActiveEpochDay = snapshot.lastActiveEpochDay
                )
                if (stage != snapshot.activeIconStage) {
                    prefs.setActiveIconStage(stage)
                }
            } finally {
                jobFinished(params, false)
            }
        }
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean {
        scope.cancel()
        return true
    }
}
