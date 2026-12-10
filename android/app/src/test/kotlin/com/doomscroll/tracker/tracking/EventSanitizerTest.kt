package com.doomscroll.tracker.tracking

import android.view.accessibility.AccessibilityEvent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class EventSanitizerTest {

    @Test
    fun allowlistAcceptsOnlySupportedTargetPackages() {
        assertTrue(TargetPackages.isSupported("com.zhiliaoapp.musically"))
        assertTrue(TargetPackages.isSupported("com.ss.android.ugc.trill"))
        assertTrue(TargetPackages.isSupported("com.instagram.android"))
        assertTrue(TargetPackages.isSupported("com.facebook.katana"))

        assertFalse(TargetPackages.isSupported(null))
        assertFalse(TargetPackages.isSupported(""))
        assertFalse(TargetPackages.isSupported("com.android.systemui"))
        assertFalse(TargetPackages.isSupported("com.facebook.orca"))
        assertFalse(TargetPackages.isSupported("com.google.android.inputmethod.latin"))
    }

    @Test
    fun mapsOnlySupportedAccessibilityEventTypes() {
        assertEquals(
            NormalizedEventType.WINDOW_STATE_CHANGED,
            EventSanitizer.mapEventType(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED),
        )
        assertEquals(
            NormalizedEventType.WINDOW_CONTENT_CHANGED,
            EventSanitizer.mapEventType(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED),
        )
        assertEquals(
            NormalizedEventType.VIEW_SCROLLED,
            EventSanitizer.mapEventType(AccessibilityEvent.TYPE_VIEW_SCROLLED),
        )
        assertNull(EventSanitizer.mapEventType(AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED))
        assertNull(EventSanitizer.mapEventType(AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED))
    }

    @Test
    fun sanitizeIdentifierDropsUserTextSpacesAndNewlines() {
        assertEquals(
            "androidx.viewpager2.widget.ViewPager2",
            EventSanitizer.sanitizeIdentifier("androidx.viewpager2.widget.ViewPager2"),
        )
        assertEquals(
            "com.instagram.android:id/clips_viewer_view_pager",
            EventSanitizer.sanitizeIdentifier("com.instagram.android:id/clips_viewer_view_pager"),
        )
        assertNull(EventSanitizer.sanitizeIdentifier(null))
        assertNull(EventSanitizer.sanitizeIdentifier("   "))
        assertNull(EventSanitizer.sanitizeIdentifier("Hello world user caption"))
        assertNull(EventSanitizer.sanitizeIdentifier("com.app:id/foo\nsecret"))
        assertNull(EventSanitizer.sanitizeIdentifier("user@handle"))
        assertNull(EventSanitizer.sanitizeIdentifier("caption_with_emoji_🔥"))
    }

    @Test
    fun summarizeRawHierarchyCapsDepthAndNodeCount() {
        val beyondMaxDepthLeaf = EventSanitizer.RawNodeSnapshot(
            className = "android.view.View",
            viewIdResourceName = "com.instagram.android:id/too_deep",
            isScrollable = false,
            isSelected = false,
            children = emptyList(),
        )
        val deepTarget = EventSanitizer.RawNodeSnapshot(
            className = "androidx.viewpager2.widget.ViewPager2",
            viewIdResourceName = "com.instagram.android:id/clips_viewer_view_pager",
            isScrollable = true,
            isSelected = false,
            children = listOf(beyondMaxDepthLeaf),
        )
        // Wrap in 14 plain FrameLayout layers (no viewId) so deepTarget sits at depth 14,
        // and beyondMaxDepthLeaf sits at depth 15.
        val deepRoot = (1..14).fold(deepTarget) { child, _ ->
            EventSanitizer.RawNodeSnapshot(
                className = "android.widget.FrameLayout",
                viewIdResourceName = null,
                isScrollable = false,
                isSelected = false,
                children = listOf(child),
            )
        }

        val depthSummary = EventSanitizer.summarizeRawHierarchy(deepRoot)
        assertTrue(depthSummary.containerHierarchy.all { it.depth <= EventSanitizer.MAX_DEPTH })
        assertTrue(
            depthSummary.visibleViewIds.contains("com.instagram.android:id/clips_viewer_view_pager"),
        )
        assertFalse(depthSummary.visibleViewIds.contains("com.instagram.android:id/too_deep"))

        val manyChildren = (1..100).map { idx ->
            EventSanitizer.RawNodeSnapshot(
                className = "android.view.View",
                viewIdResourceName = "com.facebook.katana:id/node_$idx",
                isScrollable = false,
                isSelected = false,
                children = emptyList(),
            )
        }
        val wideRoot = EventSanitizer.RawNodeSnapshot(
            className = "androidx.recyclerview.widget.RecyclerView",
            viewIdResourceName = "com.facebook.katana:id/root_list",
            isScrollable = true,
            isSelected = false,
            children = manyChildren,
        )

        val wideSummary = EventSanitizer.summarizeRawHierarchy(wideRoot)
        assertEquals(EventSanitizer.MAX_NODES, wideSummary.containerHierarchy.size)
    }
}
