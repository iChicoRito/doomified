package com.doomscroll.tracker.tracking

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.PowerManager
import java.util.concurrent.atomic.AtomicBoolean

data class UsageEventSample(
    val packageName: String,
    val timestampMs: Long,
    val isActivityResumed: Boolean,
)

/**
 * Pure foreground tracker that retains the last resumed package across quiet video-watch
 * intervals where Android emits no new ACTIVITY_RESUMED events.
 */
class ForegroundTracker(
    private val cacheTtlMs: Long = 750L,
    private val initialLookbackMs: Long = 60_000L,
) {
    private var lastQueryEpochMs: Long = -1L
    private var lastResumedTimestampMs: Long = -1L
    private var cachedForegroundPackage: String? = null

    fun resolveForegroundPackage(
        nowEpochMs: Long,
        isScreenInteractive: Boolean,
        queryEvents: (sinceEpochMs: Long, untilEpochMs: Long) -> List<UsageEventSample>,
    ): String? {
        if (!isScreenInteractive) {
            cachedForegroundPackage = null
            lastQueryEpochMs = nowEpochMs
            return null
        }

        if (lastQueryEpochMs >= 0L && (nowEpochMs - lastQueryEpochMs) in 0L until cacheTtlMs) {
            return cachedForegroundPackage
        }

        val sinceEpochMs = if (lastQueryEpochMs < 0L) {
            (nowEpochMs - initialLookbackMs).coerceAtLeast(0L)
        } else {
            (lastQueryEpochMs - 2_000L).coerceAtLeast(0L)
        }

        val samples = queryEvents(sinceEpochMs, nowEpochMs)
        for (sample in samples) {
            if (sample.isActivityResumed && sample.timestampMs >= lastResumedTimestampMs) {
                lastResumedTimestampMs = sample.timestampMs
                cachedForegroundPackage = sample.packageName
            }
        }
        lastQueryEpochMs = nowEpochMs
        return cachedForegroundPackage
    }
}

class UsageStatsHelper(
    private val context: Context,
    private val onScreenStateChanged: ((Boolean) -> Unit)? = null,
) {

    private val usageStatsManager: UsageStatsManager? =
        context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
    private val powerManager: PowerManager? =
        context.getSystemService(Context.POWER_SERVICE) as? PowerManager
    private val foregroundTracker = ForegroundTracker()
    private val screenInteractive = AtomicBoolean(powerManager?.isInteractive ?: true)
    private val receiverRegistered = AtomicBoolean(false)

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    screenInteractive.set(false)
                    onScreenStateChanged?.invoke(false)
                }
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    screenInteractive.set(true)
                    onScreenStateChanged?.invoke(true)
                }
            }
        }
    }

    fun registerScreenReceiver() {
        if (!receiverRegistered.compareAndSet(false, true)) return
        screenInteractive.set(powerManager?.isInteractive ?: true)
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            context.registerReceiver(screenReceiver, filter)
        }
    }

    fun unregisterScreenReceiver() {
        if (!receiverRegistered.compareAndSet(true, false)) return
        try {
            context.unregisterReceiver(screenReceiver)
        } catch (_: IllegalArgumentException) {
            // Receiver already unregistered.
        }
    }

    fun isScreenInteractive(): Boolean {
        val current = powerManager?.isInteractive ?: screenInteractive.get()
        screenInteractive.set(current)
        return current
    }

    fun currentForegroundPackage(nowEpochMs: Long = System.currentTimeMillis()): String? {
        val interactive = isScreenInteractive()
        val manager = usageStatsManager ?: return null
        return foregroundTracker.resolveForegroundPackage(nowEpochMs, interactive) { sinceMs, untilMs ->
            val events = try {
                manager.queryEvents(sinceMs, untilMs)
            } catch (_: SecurityException) {
                null
            } ?: return@resolveForegroundPackage emptyList()

            val result = ArrayList<UsageEventSample>()
            val holder = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(holder)
                if (holder.eventType == UsageEvents.Event.ACTIVITY_RESUMED && holder.packageName != null) {
                    result.add(
                        UsageEventSample(
                            packageName = holder.packageName,
                            timestampMs = holder.timeStamp,
                            isActivityResumed = true,
                        ),
                    )
                }
            }
            result
        }
    }
}
