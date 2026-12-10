package com.doomscroll.tracker.tracking

enum class NormalizedEventType {
    WINDOW_STATE_CHANGED,
    WINDOW_CONTENT_CHANGED,
    VIEW_SCROLLED,
}

object TargetPackages {
    const val TIKTOK_GLOBAL = "com.zhiliaoapp.musically"
    const val TIKTOK_REGIONAL = "com.ss.android.ugc.trill"
    const val INSTAGRAM = "com.instagram.android"
    const val FACEBOOK = "com.facebook.katana"

    val ALLOWLIST: Set<String> = setOf(
        TIKTOK_GLOBAL,
        TIKTOK_REGIONAL,
        INSTAGRAM,
        FACEBOOK,
    )

    fun isSupported(packageName: String?): Boolean =
        packageName != null && ALLOWLIST.contains(packageName)

    fun appLabel(packageName: String): String = when (packageName) {
        TIKTOK_GLOBAL, TIKTOK_REGIONAL -> "TikTok"
        INSTAGRAM -> "Instagram"
        FACEBOOK -> "Facebook"
        else -> "Unknown"
    }
}

data class ContainerNodeSummary(
    val depth: Int,
    val className: String?,
    val viewId: String?,
    val scrollable: Boolean,
    val selected: Boolean,
)

data class NormalizedEvent(
    val packageName: String,
    val appLabel: String,
    val appVersion: String? = null,
    val eventType: NormalizedEventType,
    val elapsedRealtimeMs: Long,
    val wallClockEpochMs: Long,
    val windowClassName: String?,
    val sourceClassName: String?,
    val sourceViewId: String?,
    val isScrollable: Boolean,
    val scrollDeltaX: Int?,
    val scrollDeltaY: Int?,
    val scrollX: Int?,
    val scrollY: Int?,
    val maxScrollX: Int?,
    val maxScrollY: Int?,
    val fromIndex: Int?,
    val toIndex: Int?,
    val itemCount: Int?,
    val visibleViewIds: List<String>,
    val containerHierarchy: List<ContainerNodeSummary>,
    val foregroundPackage: String?,
    val isForegroundConfirmed: Boolean,
    val isScreenInteractive: Boolean,
)
