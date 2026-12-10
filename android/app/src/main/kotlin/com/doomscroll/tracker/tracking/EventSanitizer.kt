package com.doomscroll.tracker.tracking

import android.os.Build
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Converts Android accessibility payloads into a text-free [NormalizedEvent].
 * Never accesses text, contentDescription, hintText, paneTitle, tooltipText, or parcelables.
 */
object EventSanitizer {

    const val MAX_DEPTH = 14
    const val MAX_NODES = 64
    private const val MAX_VISITED_NODES = 300
    private const val MAX_IDENTIFIER_LENGTH = 160
    private val IDENTIFIER_PATTERN = Regex("^[A-Za-z0-9_.$:/-]+$")

    data class RawNodeSnapshot(
        val className: CharSequence?,
        val viewIdResourceName: CharSequence?,
        val isScrollable: Boolean,
        val isSelected: Boolean,
        val children: List<RawNodeSnapshot>,
    )

    data class HierarchySummary(
        val visibleViewIds: List<String>,
        val containerHierarchy: List<ContainerNodeSummary>,
    )

    fun mapEventType(androidEventType: Int): NormalizedEventType? = when (androidEventType) {
        AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> NormalizedEventType.WINDOW_STATE_CHANGED
        AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED -> NormalizedEventType.WINDOW_CONTENT_CHANGED
        AccessibilityEvent.TYPE_VIEW_SCROLLED -> NormalizedEventType.VIEW_SCROLLED
        else -> null
    }

    fun sanitizeIdentifier(raw: CharSequence?): String? {
        if (raw == null) return null
        val trimmed = raw.toString().trim()
        if (trimmed.isEmpty() || trimmed.length > MAX_IDENTIFIER_LENGTH) return null
        return if (IDENTIFIER_PATTERN.matches(trimmed)) trimmed else null
    }

    fun summarizeRawHierarchy(root: RawNodeSnapshot?): HierarchySummary {
        if (root == null) return HierarchySummary(emptyList(), emptyList())

        val hierarchy = ArrayList<ContainerNodeSummary>()
        val visibleIds = LinkedHashSet<String>()
        val queue = ArrayDeque<Pair<RawNodeSnapshot, Int>>()
        queue.addLast(root to 0)
        var visitedNodes = 0

        while (queue.isNotEmpty() && hierarchy.size < MAX_NODES && visitedNodes < MAX_VISITED_NODES) {
            val (node, depth) = queue.removeFirst()
            if (depth > MAX_DEPTH) continue
            visitedNodes++

            val className = sanitizeIdentifier(node.className)
            val viewId = sanitizeIdentifier(node.viewIdResourceName)
            if (viewId != null) {
                visibleIds.add(viewId)
            }
            if (depth == 0 || viewId != null || node.isScrollable || node.isSelected) {
                hierarchy.add(
                    ContainerNodeSummary(
                        depth = depth,
                        className = className,
                        viewId = viewId,
                        scrollable = node.isScrollable,
                        selected = node.isSelected,
                    ),
                )
            }
            if (depth < MAX_DEPTH) {
                for (child in node.children) {
                    queue.addLast(child to (depth + 1))
                }
            }
        }

        return HierarchySummary(
            visibleViewIds = visibleIds.toList(),
            containerHierarchy = hierarchy,
        )
    }

    fun summarizeNodeInfoTree(root: AccessibilityNodeInfo?): HierarchySummary {
        if (root == null) return HierarchySummary(emptyList(), emptyList())

        val hierarchy = ArrayList<ContainerNodeSummary>()
        val visibleIds = LinkedHashSet<String>()
        val queue = ArrayDeque<Pair<AccessibilityNodeInfo, Int>>()
        queue.addLast(root to 0)
        var visitedNodes = 0

        while (queue.isNotEmpty() && hierarchy.size < MAX_NODES && visitedNodes < MAX_VISITED_NODES) {
            val (node, depth) = queue.removeFirst()
            try {
                if (depth > MAX_DEPTH) continue
                visitedNodes++

                val className = sanitizeIdentifier(node.className)
                val viewId = sanitizeIdentifier(node.viewIdResourceName)
                if (viewId != null) {
                    visibleIds.add(viewId)
                }
                if (depth == 0 || viewId != null || node.isScrollable || node.isSelected) {
                    hierarchy.add(
                        ContainerNodeSummary(
                            depth = depth,
                            className = className,
                            viewId = viewId,
                            scrollable = node.isScrollable,
                            selected = node.isSelected,
                        ),
                    )
                }
                if (depth < MAX_DEPTH) {
                    val childCount = node.childCount
                    for (i in 0 until childCount) {
                        val child = node.getChild(i) ?: continue
                        queue.addLast(child to (depth + 1))
                    }
                }
            } finally {
                if (node !== root) {
                    recycleLegacy(node)
                }
            }
        }

        while (queue.isNotEmpty()) {
            val (leftover, _) = queue.removeFirst()
            if (leftover !== root) {
                recycleLegacy(leftover)
            }
        }

        return HierarchySummary(
            visibleViewIds = visibleIds.toList(),
            containerHierarchy = hierarchy,
        )
    }

    fun sanitize(
        event: AccessibilityEvent,
        rootNode: AccessibilityNodeInfo?,
        foregroundPackage: String?,
        isScreenInteractive: Boolean,
        elapsedRealtimeMs: Long,
        wallClockEpochMs: Long,
        appVersion: String? = null,
    ): NormalizedEvent? {
        val packageName = sanitizeIdentifier(event.packageName) ?: return null
        if (!TargetPackages.isSupported(packageName)) return null
        val mappedType = mapEventType(event.eventType) ?: return null

        val source = event.source
        var sourceClassName: String? = null
        var sourceViewId: String? = null
        var isScrollable = false
        try {
            sourceClassName = sanitizeIdentifier(source?.className)
            sourceViewId = sanitizeIdentifier(source?.viewIdResourceName)
            isScrollable = source?.isScrollable == true
        } finally {
            if (source != null) {
                recycleLegacy(source)
            }
        }

        val windowClassName = if (mappedType == NormalizedEventType.WINDOW_STATE_CHANGED) {
            sanitizeIdentifier(event.className)
        } else {
            null
        }
        val effectiveSourceClass = sourceClassName ?: sanitizeIdentifier(event.className)
        val hierarchySummary = summarizeNodeInfoTree(rootNode)

        val deltaX = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            event.scrollDeltaX.takeIf { it != Int.MIN_VALUE }
        } else {
            null
        }
        val deltaY = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            event.scrollDeltaY.takeIf { it != Int.MIN_VALUE }
        } else {
            null
        }

        return NormalizedEvent(
            packageName = packageName,
            appLabel = TargetPackages.appLabel(packageName),
            appVersion = appVersion,
            eventType = mappedType,
            elapsedRealtimeMs = elapsedRealtimeMs,
            wallClockEpochMs = wallClockEpochMs,
            windowClassName = windowClassName,
            sourceClassName = effectiveSourceClass,
            sourceViewId = sourceViewId,
            isScrollable = isScrollable,
            scrollDeltaX = deltaX,
            scrollDeltaY = deltaY,
            scrollX = event.scrollX.takeIf { it >= 0 },
            scrollY = event.scrollY.takeIf { it >= 0 },
            maxScrollX = event.maxScrollX.takeIf { it >= 0 },
            maxScrollY = event.maxScrollY.takeIf { it >= 0 },
            fromIndex = event.fromIndex.takeIf { it >= 0 },
            toIndex = event.toIndex.takeIf { it >= 0 },
            itemCount = event.itemCount.takeIf { it >= 0 },
            visibleViewIds = hierarchySummary.visibleViewIds,
            containerHierarchy = hierarchySummary.containerHierarchy,
            foregroundPackage = foregroundPackage,
            isForegroundConfirmed = foregroundPackage == null || foregroundPackage == packageName,
            isScreenInteractive = isScreenInteractive,
        )
    }

    @Suppress("DEPRECATION")
    private fun recycleLegacy(node: AccessibilityNodeInfo) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            try {
                node.recycle()
            } catch (_: IllegalStateException) {
                // Node already recycled by framework.
            }
        }
    }
}
