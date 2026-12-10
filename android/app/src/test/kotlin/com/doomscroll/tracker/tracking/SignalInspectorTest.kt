package com.doomscroll.tracker.tracking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SignalInspectorTest {

    private fun sampleEvent(
        type: NormalizedEventType = NormalizedEventType.VIEW_SCROLLED,
        elapsedMs: Long = 1000L,
    ): NormalizedEvent = NormalizedEvent(
        packageName = "com.instagram.android",
        appLabel = "Instagram",
        eventType = type,
        elapsedRealtimeMs = elapsedMs,
        wallClockEpochMs = 1_700_000_000_000L + elapsedMs,
        windowClassName = "com.instagram.mainactivity.InstagramMainActivity",
        sourceClassName = "androidx.viewpager2.widget.ViewPager2",
        sourceViewId = "com.instagram.android:id/clips_viewer_view_pager",
        isScrollable = true,
        scrollDeltaX = 0,
        scrollDeltaY = 1200,
        scrollX = 0,
        scrollY = 2400,
        maxScrollX = 0,
        maxScrollY = 10000,
        fromIndex = 1,
        toIndex = 2,
        itemCount = 20,
        visibleViewIds = listOf("com.instagram.android:id/clips_viewer_view_pager"),
        containerHierarchy = listOf(
            ContainerNodeSummary(
                depth = 0,
                className = "androidx.viewpager2.widget.ViewPager2",
                viewId = "com.instagram.android:id/clips_viewer_view_pager",
                scrollable = true,
                selected = false,
            ),
        ),
        foregroundPackage = "com.instagram.android",
        isForegroundConfirmed = true,
        isScreenInteractive = true,
    )

    @Test
    fun emitsNothingWhenNotDebuggable() {
        val logged = mutableListOf<Pair<String, String>>()
        val fileLines = mutableListOf<String>()
        val inspector = SignalInspector(
            isDebuggable = false,
            versionResolver = { "350.0" },
            clockMs = { 1000L },
            logSink = { tag, msg -> logged.add(tag to msg) },
            fileSink = { line -> fileLines.add(line) },
        )

        assertFalse(inspector.inspect(sampleEvent()))
        assertTrue(logged.isEmpty())
        assertTrue(fileLines.isEmpty())
    }

    @Test
    fun emitsSanitizedJsonAndThrottlesIdenticalContentBursts() {
        val logged = mutableListOf<Pair<String, String>>()
        val fileLines = mutableListOf<String>()
        var nowMs = 1000L
        val inspector = SignalInspector(
            isDebuggable = true,
            versionResolver = { "350.0" },
            clockMs = { nowMs },
            logSink = { tag, msg -> logged.add(tag to msg) },
            fileSink = { line -> fileLines.add(line) },
        )

        val content1 = sampleEvent(type = NormalizedEventType.WINDOW_CONTENT_CHANGED, elapsedMs = 1000L)
        val content2 = sampleEvent(type = NormalizedEventType.WINDOW_CONTENT_CHANGED, elapsedMs = 1050L)
        val scroll = sampleEvent(type = NormalizedEventType.VIEW_SCROLLED, elapsedMs = 1060L)

        assertTrue(inspector.inspect(content1))
        nowMs = 1050L
        assertFalse(inspector.inspect(content2))
        nowMs = 1060L
        assertTrue(inspector.inspect(scroll))

        assertEquals(2, logged.size)
        assertEquals(2, fileLines.size)
        assertEquals(logged[1].second, fileLines[1])
        assertEquals(SignalInspector.TAG, logged[0].first)
        val json = logged[1].second
        assertTrue(json.startsWith("{") && json.endsWith("}"))
        assertTrue(json.contains("\"packageName\":\"com.instagram.android\""))
        assertTrue(json.contains("\"appVersion\":\"350.0\""))
        assertTrue(json.contains("\"eventType\":\"VIEW_SCROLLED\""))
        assertFalse(json.contains("contentDescription"))
        assertFalse(json.contains("\"text\""))
    }
}
