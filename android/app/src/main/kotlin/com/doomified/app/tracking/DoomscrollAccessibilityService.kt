package com.doomified.app.tracking

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import android.view.accessibility.AccessibilityEvent
import com.doomified.app.bridge.RustEventDispatcher
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicBoolean

class DoomscrollAccessibilityService : AccessibilityService() {

    companion object {
        val isConnected = AtomicBoolean(false)
        private val versionCache = ConcurrentHashMap<String, String>()
    }

    private var usageStatsHelper: UsageStatsHelper? = null
    private var signalInspector: SignalInspector? = null
    private var rustDispatcher: RustEventDispatcher? = null
    private var trackingNotification: TrackingNotification? = null

    override fun onServiceConnected() {
        super.onServiceConnected()
        ensureInitialized()
        isConnected.set(true)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        try {
            ensureInitialized()
            val helper = usageStatsHelper ?: return
            val inspector = signalInspector ?: return
            val dispatcher = rustDispatcher ?: return

            val packageName = event.packageName?.toString()
            if (!TargetPackages.isSupported(packageName)) return
            if (EventSanitizer.mapEventType(event.eventType) == null) return

            val nowElapsedMs = SystemClock.elapsedRealtime()
            val nowEpochMs = System.currentTimeMillis()
            val foregroundPkg = helper.currentForegroundPackage(nowEpochMs)
            val screenInteractive = helper.isScreenInteractive()
            val rootNode = try {
                rootInActiveWindow
            } catch (_: Exception) {
                null
            }

            val normalized = EventSanitizer.sanitize(
                event = event,
                rootNode = rootNode,
                foregroundPackage = foregroundPkg,
                isScreenInteractive = screenInteractive,
                elapsedRealtimeMs = nowElapsedMs,
                wallClockEpochMs = nowEpochMs,
                appVersion = packageName?.let { resolveVersion(it) },
            ) ?: return

            dispatcher.enqueueEvent(normalized)
            inspector.inspect(normalized)
        } catch (_: Exception) {
            // Never let third-party accessibility quirks crash the service.
        }
    }

    override fun onInterrupt() {
        // No audio/haptic feedback is used.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        teardown()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        teardown()
        super.onDestroy()
    }

    private fun ensureInitialized() {
        if (usageStatsHelper == null) {
            val helper = UsageStatsHelper(applicationContext) { interactive ->
                rustDispatcher?.enqueueScreenState(
                    interactive,
                    SystemClock.elapsedRealtime(),
                    System.currentTimeMillis(),
                )
            }
            helper.registerScreenReceiver()
            usageStatsHelper = helper
            val notification = TrackingNotification(applicationContext)
            trackingNotification = notification
            val dispatcher = RustEventDispatcher(applicationContext, helper) { snapshot ->
                try {
                    notification.update(snapshot)
                } catch (_: Exception) {
                    // A notification failure must never stop tracking.
                }
            }
            rustDispatcher = dispatcher
            try {
                notification.update(dispatcher.currentSnapshot())
            } catch (_: Exception) {
                notification.showIdle()
            }
        }
        if (signalInspector == null) {
            signalInspector = SignalInspector(applicationContext)
        }
    }

    private fun resolveVersion(packageName: String): String? {
        versionCache[packageName]?.let { return it }
        return try {
            val pm = applicationContext.packageManager
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(packageName, 0)
            }
            val version = info.versionName ?: return null
            versionCache[packageName] = version
            version
        } catch (_: Exception) {
            null
        }
    }

    private fun teardown() {
        isConnected.set(false)
        rustDispatcher?.enqueueServiceDisconnected(
            SystemClock.elapsedRealtime(),
            System.currentTimeMillis(),
        )
        rustDispatcher?.shutdown()
        rustDispatcher = null
        trackingNotification?.cancel()
        trackingNotification = null
        usageStatsHelper?.unregisterScreenReceiver()
        usageStatsHelper = null
        signalInspector = null
    }
}
