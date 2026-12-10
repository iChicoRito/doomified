package com.doomscroll.tracker.bridge

import com.doomscroll.tracker.tracking.ContainerNodeSummary
import com.doomscroll.tracker.tracking.NormalizedEvent
import com.doomscroll.tracker.tracking.NormalizedEventType
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import uniffi.doomscroll_core.kotlinBridgeReady

class KotlinRustBridgeTest {

    private var dispatcher: RustEventDispatcher? = null

    @After
    fun tearDown() {
        dispatcher?.shutdown()
    }

    private fun igReelsEvent(
        elapsedMs: Long,
        wallMs: Long,
        type: NormalizedEventType,
        index: Int? = null,
        deltaY: Int? = null,
    ): NormalizedEvent = NormalizedEvent(
        packageName = "com.instagram.android",
        appLabel = "Instagram",
        appVersion = "457.0.0.55.73",
        eventType = type,
        elapsedRealtimeMs = elapsedMs,
        wallClockEpochMs = wallMs,
        windowClassName = null,
        sourceClassName = "androidx.viewpager.widget.ViewPager",
        sourceViewId = "com.instagram.android:id/clips_viewer_view_pager",
        isScrollable = true,
        scrollDeltaX = 0,
        scrollDeltaY = deltaY,
        scrollX = 0,
        scrollY = 0,
        maxScrollX = 0,
        maxScrollY = 0,
        fromIndex = index,
        toIndex = index,
        itemCount = index?.plus(3),
        visibleViewIds = listOf(
            "com.instagram.android:id/clips_tab",
            "com.instagram.android:id/clips_viewer_view_pager",
        ),
        containerHierarchy = listOf(
            ContainerNodeSummary(
                depth = 1,
                className = "android.widget.FrameLayout",
                viewId = "com.instagram.android:id/clips_tab",
                scrollable = false,
                selected = true,
            ),
        ),
        foregroundPackage = "com.instagram.android",
        isForegroundConfirmed = true,
        isScreenInteractive = true,
    )

    private fun igCommentsScroll(elapsedMs: Long, wallMs: Long, row: Int): NormalizedEvent =
        NormalizedEvent(
            packageName = "com.instagram.android",
            appLabel = "Instagram",
            appVersion = "457.0.0.55.73",
            eventType = NormalizedEventType.VIEW_SCROLLED,
            elapsedRealtimeMs = elapsedMs,
            wallClockEpochMs = wallMs,
            windowClassName = null,
            sourceClassName = "androidx.recyclerview.widget.RecyclerView",
            sourceViewId = "android:id/list",
            isScrollable = true,
            scrollDeltaX = 0,
            scrollDeltaY = 420,
            scrollX = 0,
            scrollY = row * 420,
            maxScrollX = 0,
            maxScrollY = 5000,
            fromIndex = row,
            toIndex = row + 4,
            itemCount = 24,
            visibleViewIds = listOf("com.instagram.android:id/clips_tab", "android:id/list"),
            containerHierarchy = listOf(
                ContainerNodeSummary(
                    depth = 1,
                    className = "android.widget.FrameLayout",
                    viewId = "com.instagram.android:id/clips_tab",
                    scrollable = false,
                    selected = true,
                ),
            ),
            foregroundPackage = "com.instagram.android",
            isForegroundConfirmed = true,
            isScreenInteractive = true,
        )

    private fun tikTokSwipe(elapsedMs: Long, wallMs: Long, deltaY: Int): NormalizedEvent =
        NormalizedEvent(
            packageName = "com.ss.android.ugc.trill",
            appLabel = "TikTok",
            appVersion = "48.0.4",
            eventType = NormalizedEventType.VIEW_SCROLLED,
            elapsedRealtimeMs = elapsedMs,
            wallClockEpochMs = wallMs,
            windowClassName = null,
            sourceClassName = "androidx.viewpager.widget.ViewPager",
            sourceViewId = "com.ss.android.ugc.trill:id/viewpager",
            isScrollable = true,
            scrollDeltaX = 0,
            scrollDeltaY = deltaY,
            scrollX = 0,
            scrollY = deltaY,
            maxScrollX = 0,
            maxScrollY = 0,
            fromIndex = null,
            toIndex = null,
            itemCount = null,
            visibleViewIds = listOf(
                "com.ss.android.ugc.trill:id/viewpager",
                "com.ss.android.ugc.trill:id/ose",
            ),
            containerHierarchy = listOf(
                ContainerNodeSummary(
                    depth = 4,
                    className = "android.widget.FrameLayout",
                    viewId = "com.ss.android.ugc.trill:id/ose",
                    scrollable = false,
                    selected = true,
                ),
            ),
            foregroundPackage = "com.ss.android.ugc.trill",
            isForegroundConfirmed = true,
            isScreenInteractive = true,
        )

    @Test
    fun syntheticStreamIngestsNonBlockinglyOverUniffiAndProducesExpectedSessions() {
        assertTrue(kotlinBridgeReady())

        val bridge = RustEventDispatcher(capacity = 512)
        dispatcher = bridge
        bridge.resetCoreForTest()

        val baseWall = 1_700_000_000_000L
        var elapsed = 10_000L
        val syntheticStream = ArrayList<NormalizedEvent>(300)

        // 1. Instagram Reels session: 22 Reels across ~18 minutes with 2-event swipe bursts + comment scrolls
        syntheticStream.add(
            igReelsEvent(elapsed, baseWall + elapsed, NormalizedEventType.WINDOW_CONTENT_CHANGED),
        )
        for (reel in 1..22) {
            elapsed += 49_000L
            syntheticStream.add(
                igReelsEvent(elapsed, baseWall + elapsed, NormalizedEventType.VIEW_SCROLLED, reel, 1517),
            )
            elapsed += 300L
            syntheticStream.add(
                igReelsEvent(elapsed, baseWall + elapsed, NormalizedEventType.VIEW_SCROLLED, reel, 869),
            )
            // Content heartbeat updates + background noise
            for (c in 1..6) {
                elapsed += 100L
                syntheticStream.add(
                    igReelsEvent(elapsed, baseWall + elapsed, NormalizedEventType.WINDOW_CONTENT_CHANGED),
                )
            }
            if (reel % 5 == 0) {
                // Brief 4-second comment peek: 0 transitions and 0 active ms should be counted.
                elapsed += 1_000L
                syntheticStream.add(igCommentsScroll(elapsed, baseWall + elapsed, 1))
                elapsed += 2_000L
                syntheticStream.add(igCommentsScroll(elapsed, baseWall + elapsed, 2))
                elapsed += 1_000L
                syntheticStream.add(
                    igReelsEvent(elapsed, baseWall + elapsed, NormalizedEventType.WINDOW_CONTENT_CHANGED),
                )
            }
        }

        // Measure non-blocking enqueue speed for the stream
        val enqueueStartNs = System.nanoTime()
        for (ev in syntheticStream) {
            assertTrue(bridge.enqueueEvent(ev))
        }
        // Switch foreground to Chrome (unmonitored app) -> closes Instagram Reels session
        elapsed += 1_000L
        assertTrue(bridge.enqueueForegroundApp("com.android.chrome", elapsed, baseWall + elapsed))

        // 2. Casual 3-minute TikTok session with 2-event swipe bursts, then screen off
        elapsed += 5_000L
        bridge.enqueueEvent(tikTokSwipe(elapsed, baseWall + elapsed, 2367))
        elapsed += 150L
        bridge.enqueueEvent(tikTokSwipe(elapsed, baseWall + elapsed, 194))
        elapsed += 180_000L
        bridge.enqueueEvent(tikTokSwipe(elapsed, baseWall + elapsed, 2561))
        elapsed += 5_000L
        bridge.enqueueScreenState(false, elapsed, baseWall + elapsed)
        val enqueueElapsedMs = (System.nanoTime() - enqueueStartNs) / 1_000_000L

        assertTrue("Enqueue should stay non-blocking (<150ms), took ${enqueueElapsedMs}ms", enqueueElapsedMs < 150L)
        assertTrue("Worker should flush queue within 5s", bridge.flushForTest(5_000L))
        assertEquals(0L, bridge.droppedEventsCount())

        val snapshot = bridge.currentSnapshot()
        assertFalse(snapshot.hasActiveSession)
        assertNull(snapshot.activeSession)
        assertEquals(2, snapshot.completedSessions.size)

        val igSession = snapshot.completedSessions[0]
        assertEquals("Instagram", igSession.appName)
        assertEquals(22u, igSession.estimatedTransitions)
        assertEquals("Doomscrolling", igSession.classification)
        assertTrue(igSession.activeMs >= 900_000uL)

        val ttSession = snapshot.completedSessions[1]
        assertEquals("TikTok", ttSession.appName)
        assertEquals(2u, ttSession.estimatedTransitions)
        assertEquals("Casual", ttSession.classification)
        assertEquals(180_150uL, ttSession.activeMs)
    }
}
