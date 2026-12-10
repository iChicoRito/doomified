package com.doomscroll.tracker.tracking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class UsageStatsHelperTest {

    @Test
    fun retainsLastForegroundPackageAcrossPassiveWatchGap() {
        val tracker = ForegroundTracker(cacheTtlMs = 750L)

        val initial = tracker.resolveForegroundPackage(
            nowEpochMs = 10_000L,
            isScreenInteractive = true,
        ) { _, _ ->
            listOf(
                UsageEventSample(
                    packageName = "com.ss.android.ugc.trill",
                    timestampMs = 9_500L,
                    isActivityResumed = true,
                ),
            )
        }
        assertEquals("com.ss.android.ugc.trill", initial)

        // 45 seconds later with no touch/activity transitions: UsageEvents returns empty.
        val passiveLater = tracker.resolveForegroundPackage(
            nowEpochMs = 55_000L,
            isScreenInteractive = true,
        ) { _, _ -> emptyList() }
        assertEquals("com.ss.android.ugc.trill", passiveLater)
    }

    @Test
    fun updatesOnAppSwitchAndClearsWhenScreenTurnsOff() {
        val tracker = ForegroundTracker(cacheTtlMs = 750L)

        tracker.resolveForegroundPackage(
            nowEpochMs = 10_000L,
            isScreenInteractive = true,
        ) { _, _ ->
            listOf(UsageEventSample("com.instagram.android", 9_900L, true))
        }

        val switched = tracker.resolveForegroundPackage(
            nowEpochMs = 12_000L,
            isScreenInteractive = true,
        ) { _, _ ->
            listOf(UsageEventSample("com.facebook.katana", 11_800L, true))
        }
        assertEquals("com.facebook.katana", switched)

        val screenOff = tracker.resolveForegroundPackage(
            nowEpochMs = 13_000L,
            isScreenInteractive = false,
        ) { _, _ -> emptyList() }
        assertNull(screenOff)
    }
}
