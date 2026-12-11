package com.doomified.app.bridge

import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.SystemClock
import com.doomified.app.tracking.NormalizedEvent
import com.doomified.app.tracking.UsageStatsHelper
import uniffi.doomscroll_core.KotlinNodeSummary
import uniffi.doomscroll_core.KotlinNormalizedEvent
import uniffi.doomscroll_core.KotlinTrackingSnapshot
import uniffi.doomscroll_core.getTrackingSnapshot
import uniffi.doomscroll_core.ingestNormalizedEvent
import uniffi.doomscroll_core.initDatabase
import uniffi.doomscroll_core.notifyForegroundApp
import uniffi.doomscroll_core.notifyScreenState
import uniffi.doomscroll_core.notifyServiceDisconnected
import uniffi.doomscroll_core.resetTrackingState
import java.io.File
import java.util.TimeZone
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Bounded non-blocking dispatcher pushing sanitized events off the Android main thread
 * over UniFFI into the Rust tracking core without requiring the Flutter/Dart runtime.
 */
class RustEventDispatcher(
    private val capacity: Int = DEFAULT_QUEUE_CAPACITY,
    private val foregroundProbe: (() -> String?)? = null,
    private val elapsedClockMs: () -> Long = { SystemClock.elapsedRealtime() },
    private val wallClockMs: () -> Long = { System.currentTimeMillis() },
    private val snapshotSink: ((KotlinTrackingSnapshot) -> Unit)? = null,
) {
    constructor(
        context: Context,
        usageStatsHelper: UsageStatsHelper,
        onSnapshot: ((KotlinTrackingSnapshot) -> Unit)? = null,
    ) : this(
        capacity = DEFAULT_QUEUE_CAPACITY,
        foregroundProbe = { usageStatsHelper.currentForegroundPackage(System.currentTimeMillis()) },
        elapsedClockMs = { SystemClock.elapsedRealtime() },
        wallClockMs = { System.currentTimeMillis() },
        snapshotSink = combineSinks(
            if ((context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
                createDebugSnapshotSink(context)
            } else {
                null
            },
            onSnapshot,
        ),
    ) {
        val dbFile = File(context.filesDir, "doomscroll_tracker.db")
        val tzOffsetMin = TimeZone.getDefault().getOffset(System.currentTimeMillis()) / 60_000
        initDatabase(dbFile.absolutePath, tzOffsetMin)
    }

    companion object {
        const val DEFAULT_QUEUE_CAPACITY = 256
        const val SNAPSHOT_FILE_NAME = "rust_tracking_snapshot.json"
        private const val FOREGROUND_POLL_MS = 2_000L

        private fun combineSinks(
            a: ((KotlinTrackingSnapshot) -> Unit)?,
            b: ((KotlinTrackingSnapshot) -> Unit)?,
        ): ((KotlinTrackingSnapshot) -> Unit)? = when {
            a == null -> b
            b == null -> a
            else -> { snapshot -> a(snapshot); b(snapshot) }
        }

        private fun createDebugSnapshotSink(context: Context): (KotlinTrackingSnapshot) -> Unit {
            val file = File(context.cacheDir, SNAPSHOT_FILE_NAME)
            return { snapshot ->
                try {
                    file.writeText(formatSnapshotJson(snapshot))
                } catch (_: Exception) {
                    // Ignore debug snapshot write errors.
                }
            }
        }

        private fun formatSnapshotJson(s: KotlinTrackingSnapshot): String = buildString {
            append('{')
            append("\"trackingEnabled\":").append(s.trackingEnabled).append(',')
            append("\"eventsIngested\":").append(s.eventsIngested).append(',')
            append("\"hasActiveSession\":").append(s.hasActiveSession).append(',')
            append("\"completedCount\":").append(s.completedSessions.size).append(',')
            append("\"totalFeedMs\":").append(s.totalFeedMs).append(',')
            append("\"totalDoomscrollMs\":").append(s.totalDoomscrollMs).append(',')
            append("\"totalEstimatedTransitions\":").append(s.totalEstimatedTransitions).append(',')
            val active = s.activeSession
            append("\"activeSession\":")
            if (active == null) {
                append("null")
            } else {
                append('{')
                append("\"appName\":\"").append(active.appName).append("\",")
                append("\"packageName\":\"").append(active.packageName).append("\",")
                append("\"activeMs\":").append(active.activeMs).append(',')
                append("\"estimatedTransitions\":").append(active.estimatedTransitions?.toString() ?: "null").append(',')
                append("\"classification\":\"").append(active.classification).append("\",")
                append("\"confidence\":\"").append(active.confidence).append('"')
                append('}')
            }
            append('}')
        }
    }

    private sealed interface Command {
        data class Ingest(val event: NormalizedEvent) : Command
        data class ScreenState(val interactive: Boolean, val elapsedMs: Long, val wallMs: Long) : Command
        data class Foreground(val pkg: String?, val elapsedMs: Long, val wallMs: Long) : Command
        data class Disconnect(val elapsedMs: Long, val wallMs: Long) : Command
        data class Flush(val latch: CountDownLatch) : Command
        data object Shutdown : Command
    }

    private val queue = ArrayBlockingQueue<Command>(capacity)
    private val running = AtomicBoolean(true)
    private val hasActiveSession = AtomicBoolean(false)
    private val droppedCount = AtomicLong(0L)
    private val scheduler: ScheduledExecutorService? = if (foregroundProbe != null) {
        Executors.newSingleThreadScheduledExecutor { r ->
            Thread(r, "doomscroll-fg-reconciler").apply { isDaemon = true }
        }
    } else {
        null
    }

    private val worker = Thread(
        { processLoop() },
        "doomscroll-rust-ingest",
    ).apply {
        isDaemon = true
        start()
    }

    init {
        scheduler?.scheduleWithFixedDelay(
            {
                if (running.get() && hasActiveSession.get()) {
                    val pkg = try {
                        foregroundProbe?.invoke()
                    } catch (_: Exception) {
                        null
                    }
                    enqueueForegroundApp(pkg, elapsedClockMs(), wallClockMs())
                }
            },
            FOREGROUND_POLL_MS,
            FOREGROUND_POLL_MS,
            TimeUnit.MILLISECONDS,
        )
    }

    fun enqueueEvent(event: NormalizedEvent): Boolean = offer(Command.Ingest(event))

    fun enqueueScreenState(isInteractive: Boolean, elapsedMs: Long, wallMs: Long): Boolean =
        offer(Command.ScreenState(isInteractive, elapsedMs, wallMs))

    fun enqueueForegroundApp(packageName: String?, elapsedMs: Long, wallMs: Long): Boolean =
        offer(Command.Foreground(packageName, elapsedMs, wallMs))

    fun enqueueServiceDisconnected(elapsedMs: Long, wallMs: Long): Boolean =
        offer(Command.Disconnect(elapsedMs, wallMs))

    fun droppedEventsCount(): Long = droppedCount.get()

    fun flushForTest(timeoutMs: Long = 5_000L): Boolean {
        if (!running.get()) return false
        val latch = CountDownLatch(1)
        if (!queue.offer(Command.Flush(latch), timeoutMs, TimeUnit.MILLISECONDS)) {
            return false
        }
        return latch.await(timeoutMs, TimeUnit.MILLISECONDS)
    }

    fun shutdown() {
        if (!running.compareAndSet(true, false)) return
        scheduler?.shutdownNow()
        queue.clear()
        queue.offer(Command.Shutdown)
        worker.join(1_000L)
    }

    fun currentSnapshot(): KotlinTrackingSnapshot = getTrackingSnapshot()

    fun resetCoreForTest() {
        resetTrackingState()
        hasActiveSession.set(false)
    }

    private fun offer(command: Command): Boolean {
        if (!running.get()) return false
        val accepted = queue.offer(command)
        if (!accepted) {
            droppedCount.incrementAndGet()
        }
        return accepted
    }

    private fun processLoop() {
        while (true) {
            val cmd = try {
                queue.take()
            } catch (_: InterruptedException) {
                break
            }

            when (cmd) {
                is Command.Ingest -> {
                    val snapshot = ingestNormalizedEvent(toKotlinFfiEvent(cmd.event))
                    handleSnapshot(snapshot)
                }
                is Command.ScreenState -> {
                    val snapshot = notifyScreenState(cmd.interactive, cmd.elapsedMs, cmd.wallMs)
                    handleSnapshot(snapshot)
                }
                is Command.Foreground -> {
                    val snapshot = notifyForegroundApp(cmd.pkg, cmd.elapsedMs, cmd.wallMs)
                    handleSnapshot(snapshot)
                }
                is Command.Disconnect -> {
                    val snapshot = notifyServiceDisconnected(cmd.elapsedMs, cmd.wallMs)
                    handleSnapshot(snapshot)
                }
                is Command.Flush -> cmd.latch.countDown()
                Command.Shutdown -> break
            }
        }
    }

    private fun handleSnapshot(snapshot: KotlinTrackingSnapshot) {
        hasActiveSession.set(snapshot.hasActiveSession)
        snapshotSink?.invoke(snapshot)
    }

    private fun toKotlinFfiEvent(event: NormalizedEvent): KotlinNormalizedEvent =
        KotlinNormalizedEvent(
            packageName = event.packageName,
            appVersion = event.appVersion,
            eventType = event.eventType.name,
            elapsedRealtimeMs = event.elapsedRealtimeMs,
            wallClockEpochMs = event.wallClockEpochMs,
            windowClassName = event.windowClassName,
            sourceClassName = event.sourceClassName,
            sourceViewId = event.sourceViewId,
            isScrollable = event.isScrollable,
            scrollDeltaX = event.scrollDeltaX,
            scrollDeltaY = event.scrollDeltaY,
            scrollX = event.scrollX,
            scrollY = event.scrollY,
            maxScrollX = event.maxScrollX,
            maxScrollY = event.maxScrollY,
            fromIndex = event.fromIndex,
            toIndex = event.toIndex,
            itemCount = event.itemCount,
            visibleViewIds = event.visibleViewIds,
            containerHierarchy = event.containerHierarchy.map { node ->
                KotlinNodeSummary(
                    depth = node.depth.toUInt(),
                    className = node.className,
                    viewId = node.viewId,
                    scrollable = node.scrollable,
                    selected = node.selected,
                )
            },
            foregroundPackage = event.foregroundPackage,
            isForegroundConfirmed = event.isForegroundConfirmed,
            isScreenInteractive = event.isScreenInteractive,
        )
}
