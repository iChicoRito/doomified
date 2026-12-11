package com.doomified.app.tracking

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import com.doomified.app.R
import uniffi.doomscroll_core.KotlinTrackingSnapshot

/**
 * Silent ongoing notification that tells the user the tracker is running.
 * Re-posted only when its text changes, because snapshots arrive per event.
 */
class TrackingNotification(private val context: Context) {

    companion object {
        const val CHANNEL_ID = "tracking_status"
        const val NOTIFICATION_ID = 1001
        const val IDLE_TEXT = "Watching for TikTok, Instagram and Facebook Reels"

        fun textFor(trackingEnabled: Boolean, appName: String?, swipes: Int?): String = when {
            !trackingEnabled -> "Tracking paused"
            appName != null -> "Tracking $appName · ${swipes ?: 0} swipes"
            else -> IDLE_TEXT
        }
    }

    private val manager =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    @Volatile
    private var lastText: String? = null

    @Volatile
    private var closed = false

    init {
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Tracking status", NotificationManager.IMPORTANCE_LOW)
                .apply { description = "Shows while Doomified is tracking short-video scrolling." },
        )
    }

    fun showIdle() = post(IDLE_TEXT)

    fun update(snapshot: KotlinTrackingSnapshot) {
        val session = snapshot.activeSession
        post(
            textFor(
                trackingEnabled = snapshot.trackingEnabled,
                appName = session?.appName,
                swipes = session?.estimatedTransitions?.toInt(),
            ),
        )
    }

    @Synchronized
    fun cancel() {
        closed = true
        manager.cancel(NOTIFICATION_ID)
    }

    @Synchronized
    private fun post(text: String) {
        if (closed || text == lastText) return
        lastText = text
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val tap = launch?.let {
            PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val notification = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_doomified)
            .setContentTitle("Doomified is running")
            .setContentText(text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_STATUS)
            .setContentIntent(tap)
            .build()
        try {
            manager.notify(NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
            // Notification permission denied: tracking keeps working without it.
        }
    }
}
