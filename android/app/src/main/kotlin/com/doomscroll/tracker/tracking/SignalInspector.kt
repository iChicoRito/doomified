package com.doomscroll.tracker.tracking

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import java.io.File
import java.util.concurrent.ConcurrentHashMap

/**
 * Debug-only structural event logger for Phase 1 PoC signal capture.
 * Performs zero work in non-debuggable builds and never logs user text or media content.
 */
class SignalInspector(
    private val isDebuggable: Boolean,
    private val versionResolver: (String) -> String? = { null },
    private val clockMs: () -> Long = { System.currentTimeMillis() },
    private val logSink: (String, String) -> Unit = { tag, message -> Log.w(tag, message) },
    private val fileSink: ((String) -> Unit)? = null,
) {
    constructor(context: Context) : this(
        isDebuggable = (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0,
        versionResolver = { packageName -> resolvePackageVersion(context, packageName) },
        clockMs = { System.currentTimeMillis() },
        logSink = { tag, message -> Log.w(tag, message) },
        fileSink = if ((context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) {
            createCacheFileSink(context)
        } else {
            null
        },
    )

    companion object {
        const val TAG = "DoomscrollSignal"
        const val CONTENT_THROTTLE_MS = 150L
        const val CAPTURE_FILE_NAME = "doomscroll_signals.jsonl"
        private const val MAX_CAPTURE_BYTES = 8L * 1024L * 1024L
        private val versionCache = ConcurrentHashMap<String, String>()
        private val fileLock = Any()

        fun clearDebugCapture(context: Context) {
            synchronized(fileLock) {
                File(context.cacheDir, CAPTURE_FILE_NAME).delete()
            }
        }

        private fun createCacheFileSink(context: Context): (String) -> Unit {
            val file = File(context.cacheDir, CAPTURE_FILE_NAME)
            return { jsonLine ->
                synchronized(fileLock) {
                    try {
                        if (file.exists() && file.length() > MAX_CAPTURE_BYTES) {
                            file.writeText("")
                        }
                        file.appendText("$jsonLine\n")
                    } catch (_: Exception) {
                        // Ignore debug capture write errors on constrained devices.
                    }
                }
            }
        }

        private fun resolvePackageVersion(context: Context, packageName: String): String? {
            versionCache[packageName]?.let { return it }
            return try {
                val pm = context.packageManager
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
    }

    private var lastContentSignature: String? = null
    private var lastContentLoggedMs: Long = -1L

    fun inspect(event: NormalizedEvent): Boolean {
        if (!isDebuggable) return false

        val nowMs = clockMs()
        if (event.eventType == NormalizedEventType.WINDOW_CONTENT_CHANGED) {
            val signature = buildString {
                append(event.packageName)
                append('|')
                append(event.sourceClassName.orEmpty())
                append('|')
                append(event.sourceViewId.orEmpty())
                append('|')
                append(event.visibleViewIds.joinToString(","))
            }
            if (signature == lastContentSignature &&
                lastContentLoggedMs >= 0L &&
                (nowMs - lastContentLoggedMs) in 0L until CONTENT_THROTTLE_MS
            ) {
                return false
            }
            lastContentSignature = signature
            lastContentLoggedMs = nowMs
        }

        val appVersion = versionResolver(event.packageName)
        val json = formatSanitizedJson(event, appVersion)
        logSink(TAG, json)
        fileSink?.invoke(json)
        return true
    }

    fun formatSanitizedJson(event: NormalizedEvent, appVersion: String?): String = buildString {
        append('{')
        appendField("packageName", event.packageName); append(',')
        appendField("appLabel", event.appLabel); append(',')
        appendNullableStringField("appVersion", appVersion); append(',')
        appendField("eventType", event.eventType.name); append(',')
        appendNumericField("elapsedRealtimeMs", event.elapsedRealtimeMs); append(',')
        appendNullableStringField("windowClassName", event.windowClassName); append(',')
        appendNullableStringField("sourceClassName", event.sourceClassName); append(',')
        appendNullableStringField("sourceViewId", event.sourceViewId); append(',')
        append("\"isScrollable\":").append(event.isScrollable).append(',')
        appendNullableIntField("scrollDeltaX", event.scrollDeltaX); append(',')
        appendNullableIntField("scrollDeltaY", event.scrollDeltaY); append(',')
        appendNullableIntField("scrollX", event.scrollX); append(',')
        appendNullableIntField("scrollY", event.scrollY); append(',')
        appendNullableIntField("maxScrollX", event.maxScrollX); append(',')
        appendNullableIntField("maxScrollY", event.maxScrollY); append(',')
        appendNullableIntField("fromIndex", event.fromIndex); append(',')
        appendNullableIntField("toIndex", event.toIndex); append(',')
        appendNullableIntField("itemCount", event.itemCount); append(',')
        appendNullableStringField("foregroundPackage", event.foregroundPackage); append(',')
        append("\"isForegroundConfirmed\":").append(event.isForegroundConfirmed).append(',')
        append("\"isScreenInteractive\":").append(event.isScreenInteractive).append(',')
        append("\"visibleViewIds\":[")
        event.visibleViewIds.forEachIndexed { idx, id ->
            if (idx > 0) append(',')
            appendQuoted(id)
        }
        append("],\"containerHierarchy\":[")
        event.containerHierarchy.forEachIndexed { idx, node ->
            if (idx > 0) append(',')
            append('{')
            appendNumericField("depth", node.depth.toLong()); append(',')
            appendNullableStringField("className", node.className); append(',')
            appendNullableStringField("viewId", node.viewId); append(',')
            append("\"scrollable\":").append(node.scrollable).append(',')
            append("\"selected\":").append(node.selected)
            append('}')
        }
        append("]}")
    }

    private fun StringBuilder.appendField(key: String, value: String) {
        appendQuoted(key).append(':').appendQuoted(value)
    }

    private fun StringBuilder.appendNullableStringField(key: String, value: String?) {
        appendQuoted(key).append(':')
        if (value == null) append("null") else appendQuoted(value)
    }

    private fun StringBuilder.appendNumericField(key: String, value: Long) {
        appendQuoted(key).append(':').append(value)
    }

    private fun StringBuilder.appendNullableIntField(key: String, value: Int?) {
        appendQuoted(key).append(':').append(value?.toString() ?: "null")
    }

    private fun StringBuilder.appendQuoted(value: String): StringBuilder {
        append('"')
        for (ch in value) {
            when (ch) {
                '"' -> append("\\\"")
                '\\' -> append("\\\\")
                '\n' -> append("\\n")
                '\r' -> append("\\r")
                '\t' -> append("\\t")
                else -> append(ch)
            }
        }
        append('"')
        return this
    }
}
